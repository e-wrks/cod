import Seed.Syntax
import Seed.Code

namespace Seed

structure View (X : Type) where
  find : String → Option X
  read : X → Fact

namespace Select

private def resolve (view : View X) (name : Token) : Except String Fact := do
  let some x := view.find name.text | throw (name.error "no selected declaration")
  return view.read x

private def signature (view : View X) (name : Token) : Except String Signature := do
  let .function sig ← resolve view name | throw (name.error "expected a function")
  return sig

private abbrev Env := List (String × Argument)

private structure Context where
  next : Nat := 0
  steps : Array Step := #[]

private abbrev Build := StateT Context (Except String)

private def emit (step : Step) : Build Unit :=
  modify fun s => { s with steps := s.steps.push step }

private def fresh (make : Nat → Step) : Build Nat := do
  let id := (← get).next
  modify fun s => { s with next := id + 1 }
  emit (make id)
  return id

private def nested (work : Build α) : Build (α × Array Step) := do
  let outer := (← get).steps
  modify fun s => { s with steps := #[] }
  let result ← work
  let steps := (← get).steps
  modify fun s => { s with steps := outer }
  return (result, steps)

private def bind (env : Env) (name : Token) (arg : Argument) : Build Env := do
  if (env.lookup name.text).isSome then throw (name.error "duplicate binding")
  return (name.text, arg) :: env

private def loan (env : Env) (name : Token) : Build Loan := do
  let some (.loan l) := env.lookup name.text | throw (name.error "expected a reference")
  return l

private def field (base : Loan) (name : Token) : Build Place := do
  let .record _ fields := base.layout | throw (name.error "expected a record")
  let some i := fields.idxOf? name.text | throw (name.error "unknown field")
  return ⟨.word, base, .literal (8 * i).toUInt64⟩

private def element (site : Site) (base : Loan) (index : Value) : Build Place := do
  let width ← match base.layout with
    | .bytes => pure Scalar.byte
    | .array _ w => pure w
    | _ => throw s!"{site.describe}: expected an array"
  let id ← fresh fun i => .index i site base index width
  return ⟨width, base, .temporary id⟩

private def load (p : Place) : Build Value := do
  return ⟨p.kind, .temporary (← fresh fun i => .load i p)⟩

private def literal (t : Token) (kind : Scalar) : Build Value := do
  let some n := t.text.toNat? | throw (t.error "expected a decimal integer")
  if kind == .boolean || n >= (if kind == .byte then 256 else 2^64) then
    throw (t.error "integer outside its operand type")
  return ⟨kind, .literal n.toUInt64⟩

private def exprSite : Expr → Token
  | .atom t | .word t | .bytes t _ | .field t _ | .index t _ | .binary t .. => t

private def requireKind (e : Expr) (v : Value) (expected : Option Scalar) : Build Value := do
  if let some k := expected then
    if v.kind != k then throw ((exprSite e).error "incompatible scalar operand")
  return v

private def value (env : Env) (e : Expr) (expected : Option Scalar := none) : Build Value := do
  let v ← match e with
    | .word t => literal t .word
    | .atom t => do
      if t.text.toNat?.isSome then
        let some kind := expected | throw (t.error "seed needs a typed integer context")
        literal t kind
      else
        let some (.bits v) := env.lookup t.text | throw (t.error "expected a scalar")
        pure v
    | .field n f => do
      let l ← loan env n
      if f.text == "size" && !(l.layout matches .record ..) then
        pure (Value.mk .word (.temporary (← fresh fun i => .size i l)))
      else load (← field l f)
    | .index n idx => do
      let l ← loan env n
      let k ← value env idx (some .word)
      load (← element n.site l k)
    | .bytes t _ => throw (t.error "expected an array context")
    | .binary op family left right => do
      -- A bare numeral emits no steps. Its peer supplies the operand type.
      let (a, b) ← if let some t := left.bareNumeral? then do
          let b ← value env right none
          pure (← literal t b.kind, b)
        else do
          let a ← value env left none
          pure (a, ← value env right (some a.kind))
      if a.kind != .word && !(a.kind == .byte && family.result == .boolean) then
        throw (op.error "unsupported operand type")
      let id ← fresh fun i => .binary i op.site family a b
      pure (Value.mk family.result (.temporary id))
  requireKind e v expected

private def reference (env : Env) (e : Expr) : Build Loan := do
  match e with
  | .atom n => loan env n
  | .bytes _ items =>
    if items.length > 2^32 - 16 then
      throw ((exprSite e).error "byte literal exceeds the seed image limit")
    let bytes ← items.mapM fun t => do
      let ⟨_, .literal n⟩ ← literal t .byte | throw (t.error "expected a byte")
      return n.toUInt8
    let id ← fresh fun i => .image i bytes
    return ⟨.bytes, .image, false, .temporary id⟩
  | _ => throw ((exprSite e).error "expected an array or record loan")

private def call (view : View X) (env : Env) (callee : Token) (args : List Expr) :
    Build (Nat × Signature) := do
  let sig ← ofExcept (signature view callee)
  if args.length != sig.params.length then
    throw (callee.error s!"expected {sig.params.length} arguments")
  let mut owners : List (String × Owner) := []
  let mut inputs := []
  for e in args, param in sig.params do
    match param with
    | .word => inputs := Argument.bits (← value env e (some .word)) :: inputs
    | .borrow layout binder writable =>
      let l ← reference env e
      unless l.layout.sameType layout do throw ((exprSite e).error "wrong target type")
      if writable && !l.writable then throw ((exprSite e).error "expected writable storage")
      if let some bound := owners.lookup binder then
        if bound != l.owner then throw ((exprSite e).error "expected the same owner")
      else owners := (binder, l.owner) :: owners
      inputs := Argument.loan { l with writable } :: inputs
  let id ← fresh fun i => .invoke i sig inputs.reverse
  return (id, sig)

private def store (env : Env) (dest e : Expr) : Build Unit := do
  if let .atom n := dest then
    let some (.bits ⟨kind, .temporary id⟩) := env.lookup n.text
      | throw (n.error "expected a writable local")
    emit (.assign id (← value env e (some kind)))
    return
  -- Select and bounds-check before evaluating the right operand.
  let p ← match dest with
    | .field n f => field (← loan env n) f
    | .index n idx => element n.site (← loan env n) (← value env idx (some .word))
    | _ => throw ((exprSite dest).error "expected a writable destination")
  unless p.base.writable do throw ((exprSite dest).error "readonly destination")
  emit (.store p (← value env e (some p.kind)))

private partial def commands (view : View X) (initial : Env) (cmds : List Command) :
    Build Env := do
  let mut env := initial
  for cmd in cmds do
    match cmd with
    | .receive bindings callee args =>
      let (id, sig) ← call view env callee args
      for (dest, label) in bindings do
        let some i := sig.fields.idxOf? label.text | throw (label.error "unknown result label")
        env ← bind env dest (.bits ⟨.word, .field id i⟩)
    | .invoke callee args =>
      let (_, sig) ← call view env callee args
      unless sig.fields.isEmpty do throw (callee.error "expected a void call")
    | .print _ arg => emit (.print (← requireKind arg (← value env arg) (some .word)))
    | .localVal n e =>
      let v ← value env e
      let id ← fresh fun i => .localVal i v
      env ← bind env n (.bits ⟨v.kind, .temporary id⟩)
    | .makeArray n ty size fill =>
      let .type (layout@(.array _ kind)) ← ofExcept (resolve view ty)
        | throw (ty.error "expected a named array")
      let count ← value env size (some .word)
      let init ← value env fill (some kind)
      let id ← fresh fun i => .array i ty.site count init
      env ← bind env n (.loan ⟨layout, .frame, true, .temporary id⟩)
    | .makeRecord n ty fields =>
      let .type (layout@(.record _ labels)) ← ofExcept (resolve view ty)
        | throw (ty.error "expected a record")
      let id ← fresh fun i => .record i ty.site labels.length
      let l : Loan := ⟨layout, .frame, true, .temporary id⟩
      let mut seen := []
      for (label, e) in fields do
        if seen.contains label.text then throw (label.error "duplicate initializer")
        seen := label.text :: seen
        let p ← field l label
        emit (.store p (← value env e (some .word)))
      if seen.length != labels.length then throw (ty.error "missing field initializer")
      env ← bind env n (.loan l)
    | .store dest e => store env dest e
    | .check site test => emit (.check site.site (← value env test (some .boolean)))
    | .branch test yes no =>
      let cond ← value env test (some .boolean)
      let (_, a) ← nested (commands view env yes)
      let (_, b) ← nested (commands view env no)
      emit (.branch cond a b)
    | .loop test body =>
      let (cond, setup) ← nested (value env test (some .boolean))
      let (_, steps) ← nested (commands view env body)
      emit (.loop setup cond steps)
  return env

private def body (view : View X) (sig : Signature) (fn : Function) : Build (List Value) := do
  let mut env := []
  for (p, _) in fn.params, formal in sig.params, i in [:sig.params.length] do
    let arg := match formal with
      | .word => Argument.bits ⟨.word, .parameter i⟩
      | .borrow layout owner writable => .loan ⟨layout, .parameter owner, writable, .parameter i⟩
    env := (p.text, arg) :: env
  let locals ← commands view env fn.body
  let mut saved := []
  for (e, label) in fn.results do
    unless sig.fields.contains label.text do throw (label.error "unknown result label")
    if (saved.lookup label.text).isSome then throw (label.error "duplicate result")
    let v ← value locals e (some .word)
    saved := (label.text, v) :: saved
  sig.fields.mapM fun label => do
    let some v := saved.lookup label | throw (fn.name.error s!"missing result '{label}'")
    return v

def definition (view : View X) (fn : Function) : Except String Definition := do
  let sig ← signature view fn.name
  let (outputs, state) ← (body view sig fn).run {}
  return ⟨sig, state.steps, outputs⟩

def entry (view : View X) (cmds : List Command) : Except String (Array Step) := do
  return (← (commands view [] cmds).run {}).2.steps

end Select
end Seed
