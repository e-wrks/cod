import Seed.Syntax
import Seed.Code

namespace Seed

structure View (X : Type) where
  find : String → Option X
  receiver : Layout → Option X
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
  caller : CallableKind := .procedure
  allocators : List (String × Nat) := []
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

private def member (base : Loan) (name : Token) : Build Field := do
  let .record shape := base.layout | throw (name.error "expected a record")
  let some f := shape.fields.find? (·.name == name.text) | throw (name.error "unknown field")
  return f

private def field (base : Loan) (name : Token) : Build Place := do
  let f ← member base name
  let .bits kind := f.kind | throw (name.error "expected a bits field")
  return ⟨kind, base, .literal f.offset.toUInt64⟩

private def edge (base : Loan) (name : Token) : Build StoredRef := do
  let f ← member base name
  let .edge target nullable := f.kind | throw (name.error "expected a stored reference")
  let id ← fresh fun i => .readEdge i base f.offset
  return ⟨target, base.owner, nullable, .temporary id⟩

private def element (site : Site) (base : Loan) (index : Value) : Build Place := do
  let kind ← match base.layout with
    | .bytes => pure Element.byte
    | .array _ w => pure w
    | _ => throw s!"{site.describe}: expected an array"
  let id ← fresh fun i => .index i site base index kind
  return ⟨kind, base, .temporary id⟩

private def load (p : Place) : Build Value := do
  return ⟨p.kind.valueType, .temporary (← fresh fun i => .load i p)⟩

private def literal (t : Token) (kind : ValueType) : Build Value := do
  let some n := t.text.toNat? | throw (t.error "expected a decimal integer")
  if kind matches .brand _ then throw (t.error "a branded numeral needs its explicit type")
  if (kind != .byte && kind != .word) || n >= (if kind == .byte then 256 else 2^64) then
    throw (t.error "integer outside its operand type")
  return ⟨kind, .literal n.toUInt64⟩

private def exprSite : Expr → Token
  | .negate t _ | .choice t .. | .text t _ | .logical t .. | .call t _ | .cast t _ | .construct t _ | .rune t _
  | .atom t | .bytes t _ | .field _ t | .index t _ | .binary t .. => t

private def requireKind (e : Expr) (v : Value) (expected : Option ValueType) : Build Value := do
  if let some k := expected then
    if v.kind != k then throw ((exprSite e).error "incompatible value type")
  return v

private def embedded (base : Loan) (shape : RecordShape) (offset : Nat) : Build Loan := do
  let id ← fresh fun i => .embedded i base offset
  return ⟨.record shape, base.owner, base.writable, .temporary id⟩

private def container (env : Env) (e : Expr) : Build Loan := do
  match e with
  | .atom n => loan env n
  | .field parent label =>
    let base ← container env parent
    let f ← member base label
    let .embedded shape := f.kind | throw (label.error "expected an embedded record")
    embedded base shape f.offset
  | _ => throw ((exprSite e).error "expected a record or array")

private def reference (env : Env) (e : Expr) (expected : Layout) : Build Loan := do
  match e with
  | .atom n => loan env n
  | .field base name =>
    let ref ← edge (← container env base) name
    if ref.nullable || expected.target? != some ref.target then
      throw (name.error "expected a matching required reference")
    return ⟨expected, ref.owner, false, ref.operand⟩
  | .text t contents =>
    let bytes := contents.toUTF8
    if bytes.size > 2^32 - 16 then throw (t.error "String exceeds the seed image limit")
    let id ← fresh fun i => .image i bytes.data.toList
    return ⟨.text, .image, false, .temporary id⟩
  | .bytes _ items =>
    if items.length > 2^32 - 16 then
      throw ((exprSite e).error "byte literal exceeds the seed image limit")
    let bytes ← items.mapM fun t => do
      let ⟨_, .literal n⟩ ← literal t .byte | throw (t.error "expected a byte")
      return n.toUInt8
    let id ← fresh fun i => .image i bytes
    return ⟨.bytes, .image, false, .temporary id⟩
  | _ => throw ((exprSite e).error "expected a storage loan")

private def constructor (view : View X) (t : Token) : Build (SumShape × Nat × Variant) := do
  let .constructor shape tag ← ofExcept (resolve view t) | throw (t.error "expected a constructor")
  return (shape, tag, shape.variants[tag]!)

private def predicate (view : View X) (env : Env) (e : Expr) : Build Predicate := do
  let .atom name := e | throw ((exprSite e).error "expected a function name")
  if let some arg := env.lookup name.text then
    let .predicate target := arg | throw (name.error "expected a Rune predicate")
    return target
  let sig ← ofExcept (signature view name)
  unless sig.kind == .function && (sig.params matches [.bits .rune]) &&
      (sig.single matches some (.bits .boolean)) do
    throw (name.error "expected func(Rune) -> bool")
  return .declared sig.link

private def bindOwner (owners : List (String × Owner)) (binder : String) (actual : Owner)
    (e : Expr) : Build (List (String × Owner)) := do
  if let some bound := owners.lookup binder then
    if bound != actual then throw ((exprSite e).error "expected the same owner")
    return owners
  return (binder, actual) :: owners

private def backing (site : Token) (owner : Owner) : Build Backing := do
  match owner with
  | .frame => return .here
  | .parameter binder =>
    if let some i := (← get).allocators.lookup binder then return .parameter i
    throw (site.error "owner does not grant allocation")
  | .image => throw (site.error "cannot allocate in the image")

private def invoke (view : View X) (env : Env) (read : Expr → ValueType → Build Value)
    (callee : Token) (sig : Signature) (args : List Expr) : Build (Nat × List (String × Owner)) := do
  if (← get).caller == .function && sig.kind == .procedure then
    throw (callee.error "a function cannot invoke a procedure")
  if args.length != sig.params.length then
    throw (callee.error s!"expected {sig.params.length} arguments")
  let mut owners : List (String × Owner) := []
  let mut inputs := []
  for e in args, param in sig.params do
    match param with
    | .bits k => inputs := Argument.bits (← read e k) :: inputs
    | .predicate => inputs := Argument.predicate (← predicate view env e) :: inputs
    | .wordSlot binder =>
      let .atom name := e | throw ((exprSite e).error "expected a lexical UInt64 slot")
      let some (.slot .word target) := env.lookup name.text
        | throw (name.error "expected a writable UInt64 slot")
      owners ← bindOwner owners binder target.owner e
      inputs := Argument.slot .word target :: inputs
    | .borrow layout binder writable =>
      let l ← reference env e layout
      unless l.layout.sameType layout do throw ((exprSite e).error "wrong target type")
      if writable && !l.writable then throw ((exprSite e).error "expected writable storage")
      owners ← bindOwner owners binder l.owner e
      inputs := Argument.loan { l with writable } :: inputs
  for (binder, _) in sig.allocators do
    let some actual := owners.lookup binder | throw (callee.error "unbound allocating owner")
    discard (backing callee actual)
  return (← fresh fun i => .invoke i sig inputs.reverse, owners)

private partial def value (view : View X) (env : Env) (e : Expr)
    (expected : Option ValueType := none) : Build Value := do
  let v ← match e with
    | .rune _ c => pure ⟨.rune, .literal c.toNat.toUInt64⟩
    | .cast t arg => do
      let kind ← match t.text with
        | "UInt8" => pure ValueType.byte
        | "UInt32" => pure ValueType.u32
        | "UInt64" => pure ValueType.word
        | _ => do
          match ← ofExcept (resolve view t) with
          | .type (.brand id) _ => pure (.brand id)
          | .type (.enumeration id members) _ =>
            let .atom member := arg | throw (t.error "expected an enum member")
            if (env.lookup member.text).isSome || (view.find member.text).isSome then
              throw (member.error "seed does not convert a bound value to an enum")
            let some code := members.idxOf? member.text | throw (member.error "unknown enum member")
            return ← requireKind e ⟨.enumeration id, .literal code.toUInt64⟩ expected
          | _ => throw (t.error "unsupported scalar type")
      if let some number := arg.bareNumeral? then
        let rep := if kind matches .brand _ then ValueType.word else kind
        let v ← literal number rep
        pure { v with kind }
      else
        let v ← value view env arg none
        match v.kind, kind with
        | .rune, .u32 | .byte, .word | .u32, .word | .word, .brand _ | .brand _, .word =>
          pure ⟨kind, .temporary (← fresh fun i => .cast i kind v)⟩
        | _, _ => throw (t.error "unsupported conversion")
    | .negate _ arg => do
      let v ← value view env arg (some .boolean)
      pure ⟨.boolean, .temporary (← fresh fun i => .negate i v)⟩
    | .choice _ test yes no => do
      let cond ← value view env test (some .boolean)
      let (a, left) ← nested (value view env yes expected)
      let (b, right) ← nested (value view env no (some a.kind))
      pure ⟨a.kind, .temporary (← fresh fun i => .decide i cond left right a b)⟩
    | .logical op left right => do
      let a ← value view env left (some .boolean)
      let id ← fresh fun i => .localVal i a
      let (_, rhs) ← nested do
        emit (.assign (.localVal id) (← value view env right (some .boolean)))
      emit (if op.text == "&&" then .branch a rhs #[] else .branch a #[] rhs)
      pure ⟨.boolean, .temporary id⟩
    | .construct t fields => do
      let (shape, tag, variant) ← constructor view t
      let mut saved := []
      for (label, arg) in fields do
        let some kind := variant.fields.lookup label.text | throw (label.error "unknown payload field")
        if (saved.lookup label.text).isSome then throw (label.error "duplicate payload field")
        let v ← value view env arg (some kind)
        saved := (label.text, v) :: saved
      let payload ← variant.fields.mapM fun (label, _) => do
        let some v := saved.lookup label | throw (t.error s!"missing field '{label}'")
        return v
      let id ← fresh fun i => .construct i shape tag payload
      pure ⟨.sum shape.link, .temporary id⟩
    | .call t args => do
      let read := fun a k => value view env a (some k)
      if let some arg := env.lookup t.text then
        let .predicate target := arg | throw (t.error "expected a callable value")
        let [a] := args | throw (t.error "expected one Rune argument")
        let operand ← read a .rune
        let id ← fresh fun i => .apply i target operand
        pure ⟨.boolean, .temporary id⟩
      else
        match ← ofExcept (resolve view t) with
        | .function sig =>
          let some (.bits kind) := sig.single | throw (t.error "expected a single value result")
          let (id, _) ← invoke view env read t sig args
          pure ⟨kind, .temporary id⟩
        | .utf8Byte =>
          let [source, index] := args | throw (t.error "expected a String and an offset")
          let text ← reference env source .text
          unless text.layout matches .text do throw ((exprSite source).error "expected a String")
          let atByte ← read index .word
          let id ← fresh fun i => .index i t.site text atByte .byte
          load ⟨.byte, text, .temporary id⟩
        | .decodeUtf8 =>
          let [.atom dest, first, limit, .atom source] := args
            | throw (t.error "expected a Rune slot, first, limit and byte array")
          let some (.slot .rune (.localVal target)) := env.lookup dest.text
            | throw (dest.error "expected a writable Rune local")
          let start ← read first .word
          let stop ← read limit .word
          let bytes ← loan env source
          unless bytes.layout matches .array _ .byte do throw (source.error "expected a named byte array")
          let id ← fresh fun i => .decodeUtf8 i target start stop bytes t.site
          pure ⟨.word, .temporary id⟩
        | _ => throw (t.error "expected a function")
    | .atom t => do
      if t.text.toNat?.isSome then
        let some kind := expected | throw (t.error "seed needs a typed integer context")
        literal t kind
      else
        match t.text with
        | "true" => pure ⟨.boolean, .literal 1⟩
        | "false" => pure ⟨.boolean, .literal 0⟩
        | _ =>
          match env.lookup t.text with
          | some (.bits v) => pure v
          | some (.slot k target) =>
            -- A later argument can write this same slot through a loan.
            pure ⟨k, .temporary (← fresh fun i => .readSlot i k target)⟩
          | _ => throw (t.error "expected a scalar")
    | .field n f => do
      let l ← container env n
      if f.text == "size" && (l.layout matches .array .. | .bytes) then
        pure (Value.mk .word (.temporary (← fresh fun i => .size i l)))
      else load (← field l f)
    | .index n idx => do
      let l ← loan env n
      let k ← value view env idx (some .word)
      load (← element n.site l k)
    | .text t _ => throw (t.error "expected a String loan context")
    | .bytes t _ => throw (t.error "expected an array context")
    | .binary op family left right => do
      -- A bare numeral emits no steps. Its peer supplies the operand type.
      let (a, b) ← if let some t := left.bareNumeral? then do
          let b ← value view env right none
          pure (← literal t b.kind, b)
        else do
          let a ← value view env left none
          pure (a, ← value view env right (some a.kind))
      let supported : Bool := match a.kind with
        | .word => true
        | .byte => family.result == .boolean
        | .enumeration _ => family == .eq
        | _ => false
      unless supported do
        throw (op.error "unsupported operand type")
      let id ← fresh fun i => .binary i op.site family a b
      pure (Value.mk family.result (.temporary id))
  requireKind e v expected

private def call (view : View X) (env : Env) (callee : Token) (args : List Expr) :
    Build (Nat × Signature) := do
  let sig ← ofExcept (signature view callee)
  if sig.single.isSome then throw (callee.error "expected a void or named result")
  let (id, _) ← invoke view env (fun e k => value view env e (some k)) callee sig args
  return (id, sig)

private def store (view : View X) (env : Env) (dest e : Expr) : Build Unit := do
  if let .atom n := dest then
    let some (.slot kind target) := env.lookup n.text
      | throw (n.error "expected a writable local")
    emit (.assign target (← value view env e (some kind)))
    return
  -- Select and bounds-check before evaluating the right operand.
  let p ← match dest with
    | .field n f => field (← container env n) f
    | .index n idx => element n.site (← loan env n) (← value view env idx (some .word))
    | _ => throw ((exprSite dest).error "expected a writable destination")
  unless p.base.writable do throw ((exprSite dest).error "readonly destination")
  emit (.store p (← value view env e (some p.kind.valueType)))

private def linkField (env : Env) (base : Loan) (label : Token) (f : Field) (e : Expr)
    (initializing : Bool) : Build Unit := do
  let .edge target nullable := f.kind | throw (label.error "expected a stored reference")
  unless base.writable && (initializing || nullable) do throw (label.error "readonly binding")
  let source ← match e with
    | .atom name => do
      if name.text == "null" then
        unless nullable do throw (name.error "required reference cannot be null")
        pure none
      else
        let src ← loan env name
        let some id := src.layout.target? | throw (name.error "expected a stored target")
        pure (some (StoredRef.mk id src.owner false src.operand))
    | .field n fieldName => do pure (some (← edge (← container env n) fieldName))
    | _ => throw ((exprSite e).error "unsupported binding")
  if let some src := source then
    unless src.owner == base.owner && src.target == target && (!src.nullable || nullable) do
      throw ((exprSite e).error "expected the field target type in the containing owner")
  emit (.writeEdge base f.offset source)

private def method (view : View X) (env : Env) (receiver name : Token) : Build Signature := do
  let base ← loan env receiver
  let some row := view.receiver base.layout | throw (receiver.error "unknown receiver type")
  let .type _ methods := view.read row | throw (receiver.error "expected a receiver type")
  let some sig := methods.lookup name.text | throw (name.error "no selected method")
  return sig

private partial def initializeRecord (view : View X) (env : Env) (l : Loan) (ty : Token)
    (shape : RecordShape) (fields : List (Token × Initializer)) : Build Unit := do
  let mut seen := []
  for (label, e) in fields do
    if seen.contains label.text then throw (label.error "duplicate initializer")
    seen := label.text :: seen
    let f ← member l label
    match f.kind, e with
    | .bits kind, .transfer arg =>
      let p := Place.mk kind l (.literal f.offset.toUInt64)
      emit (.store p (← value view env arg (some kind.valueType)))
    | .embedded child, .transfer (.construct name args) =>
      let .type (.record actual) _ ← ofExcept (resolve view name)
        | throw (name.error "expected a record type")
      if actual.link != child.link then throw (name.error "wrong embedded record type")
      let part ← embedded l child f.offset
      initializeRecord view env part name child (args.map fun (n, v) => (n, .transfer v))
    | .edge .., .bind arg => linkField env l label f arg true
    | _, _ => throw (label.error "unsupported field initializer")
  if seen.length != shape.fields.length then throw (ty.error "missing field initializer")

private partial def commands (view : View X) (initial : Env) (cmds : List Command)
    (result : Option Single) :
    Build Env := do
  let mut env := initial
  for cmd in cmds do
    match cmd with
    | .receive bindings callee args =>
      let (id, sig) ← call view env callee args
      for (dest, label) in bindings do
        let some i := sig.fields.idxOf? label.text | throw (label.error "unknown result label")
        env ← bind env dest (.slot .word (.field id i))
    | .invokeMethod receiver callee args =>
      let sig ← method view env receiver callee
      if sig.single.isSome || !sig.fields.isEmpty then throw (callee.error "expected a void method")
      discard (invoke view env (fun e k => value view env e (some k)) callee sig (.atom receiver :: args))
    | .invoke callee args =>
      let (_, sig) ← call view env callee args
      unless sig.fields.isEmpty do throw (callee.error "expected a void call")
    | .print _ arg => emit (.print (← requireKind arg (← value view env arg) (some .word)))
    | .localVal n e =>
      let v ← value view env e
      let id ← fresh fun i => .localVal i v
      env ← bind env n (.slot v.kind (.localVal id))
    | .makeArray n ty size fill =>
      let .type (layout@(.array _ kind)) _ ← ofExcept (resolve view ty)
        | throw (ty.error "expected a named array")
      let count ← value view env size (some .word)
      let init ← value view env fill (some kind.valueType)
      let id ← fresh fun i => .array i ty.site kind count init
      env ← bind env n (.loan ⟨layout, .frame, true, .temporary id⟩)
    | .receiveRef n base name args =>
      let sig ← method view env base name
      let some (.borrow layout binder) := sig.single | throw (name.error "expected a reference result")
      let (id, owners) ← invoke view env (fun e k => value view env e (some k)) name sig (.atom base :: args)
      let some owner := owners.lookup binder | throw (name.error "unbound result owner")
      env ← bind env n (.loan ⟨layout, owner, false, .temporary id⟩)
    | .makeRecord n ty placement fields =>
      let .type (layout@(.record shape)) _ ← ofExcept (resolve view ty)
        | throw (ty.error "expected a record")
      let owner := placement.map (fun t => Owner.parameter t.text) |>.getD .frame
      let storage ← backing (placement.getD ty) owner
      let id ← fresh fun i => .record i ty.site storage shape.size
      let l : Loan := ⟨layout, owner, true, .temporary id⟩
      initializeRecord view env l ty shape fields
      env ← bind env n (.loan l)
    | .store dest e => store view env dest e
    | .rebind base label rhs =>
      let l ← container env base
      linkField env l label (← member l label) rhs false
    | .deliver site e =>
      match result with
      | some (.bits kind) => emit (.deliver (← value view env e (some kind)))
      | some (.borrow layout binder) =>
        let ref ← reference env e layout
        unless ref.layout.sameType layout && ref.owner == .parameter binder do
          throw ((exprSite e).error "expected the declared target and result owner")
        emit (.deliverRef { ref with writable := false })
      | none => throw (site.error "expected a single value return context")
    | .presence subject name ty owner absent present =>
      let .field base label := subject | throw ((exprSite subject).error "expected a pointer field")
      let .type layout _ ← ofExcept (resolve view ty) | throw (ty.error "expected a type")
      let target ← edge (← container env base) label
      unless target.nullable && layout.target? == some target.target do
        throw (label.error "expected a matching pointer field")
      unless target.owner == .parameter owner.text do throw (owner.error "expected the field owner")
      let id ← fresh fun i => .present i target
      let (_, no) ← nested (commands view env absent result)
      let scope ← bind env name (.loan ⟨layout, target.owner, false, target.operand⟩)
      let (_, yes) ← nested (commands view scope present result)
      emit (.branch ⟨.boolean, .temporary id⟩ yes no)
    | .cases site subject arms =>
      let v ← value view env subject
      let .sum link := v.kind | throw (site.error "expected a sum value")
      let mut branches := []
      let mut count := 0
      let mut fallback := none
      for (ctor, bindings, body) in arms do
        if fallback.isSome then throw (ctor.error "expected the wildcard arm last")
        if ctor.text == "_" then
          unless bindings.isEmpty do throw (ctor.error "unexpected wildcard fields")
          let (_, steps) ← nested (commands view env body result)
          fallback := some steps
          continue
        let (shape, tag, variant) ← constructor view ctor
        unless shape.link == link do throw (ctor.error "wrong sum type")
        if (branches.lookup tag).isSome then throw (ctor.error "duplicate arm")
        count := shape.variants.length
        let (_, arm) ← nested do
          let mut scope := env
          for (dest, label) in bindings do
            let some field := variant.fields.findIdx? (·.1 == label.text)
              | throw (label.error "unknown payload field")
            let kind := variant.fields[field]!.2
            let id ← fresh fun i => .payload i v tag field kind
            scope ← bind scope dest (.slot kind (.localVal id))
          commands view scope body result
        branches := (tag, arm) :: branches
      if fallback.isNone && (count == 0 || count != branches.length) then throw (site.error "seed requires exhaustive cases")
      emit (.cases v branches.reverse fallback)
    | .check site test => emit (.check site.site (← value view env test (some .boolean)))
    | .branch test yes no =>
      let cond ← value view env test (some .boolean)
      let (_, a) ← nested (commands view env yes result)
      let (_, b) ← nested (commands view env no result)
      emit (.branch cond a b)
    | .loop test body =>
      let (cond, setup) ← nested (value view env test (some .boolean))
      let (_, steps) ← nested (commands view env body result)
      emit (.loop setup cond steps)
  return env

private def body (view : View X) (sig : Signature) (fn : Function) : Build (List Value) := do
  let mut env := []
  for (p, _) in fn.params, formal in sig.params, i in [:sig.params.length] do
    let arg := match formal with
      | .bits k => Argument.bits ⟨k, .parameter i⟩
      | .wordSlot owner => .slot .word (.forwarded i owner)
      | .predicate => Argument.predicate (.parameter i)
      | .borrow layout owner writable => .loan ⟨layout, .parameter owner, writable, .parameter i⟩
    env := (p.text, arg) :: env
  let locals ← commands view env fn.body sig.single
  let mut saved := []
  for (e, label) in fn.results do
    unless sig.fields.contains label.text do throw (label.error "unknown result label")
    if (saved.lookup label.text).isSome then throw (label.error "duplicate result")
    let v ← value view locals e (some .word)
    saved := (label.text, v) :: saved
  sig.fields.mapM fun label => do
    let some v := saved.lookup label | throw (fn.name.error s!"missing result '{label}'")
    return v

def definition (view : View X) (fn : Function) (sig : Signature) : Except String Definition := do
  let (outputs, state) ← (body view sig fn).run { caller := sig.kind, allocators := sig.allocators }
  return ⟨sig, state.steps, outputs⟩

def entry (view : View X) (cmds : List Command) : Except String (Array Step) := do
  return (← (commands view [] cmds none).run {}).2.steps

end Select
end Seed
