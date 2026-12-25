import Seed.Syntax
import Seed.Code

namespace Seed

/-- The world owns X. A consumer can only follow a name in this completed view. -/
structure View (X : Type) where
  find : String → Option X
  signature : X → Signature

namespace Select

private def resolve (view : View X) (name : Token) : Except String Signature := do
  let some x := view.find name.text | throw (name.error "no selected function")
  return view.signature x

private abbrev Values := List (String × U64)
private abbrev Build := StateT (Array Step) (Except String)

private def append (step : Step) : Build Nat := do
  let n := (← get).size
  modify (·.push step)
  return n

private def value (env : Values) : Expr → Build U64
  | .atom t => do
    if let some n := t.text.toNat? then
      if n >= 2^64 then throw (t.error "literal does not fit UInt64")
      return .literal n.toUInt64
    let some v := env.lookup t.text | throw (t.error "expected a bound UInt64")
    return v
  | .binary op family left right => do
    let a ← value env left
    let b ← value env right
    -- Only a typed operand fixes the arithmetic family in this subset.
    if let (.literal _, .literal _) := (a, b) then
      throw (op.error "seed needs a UInt64 operand for arithmetic")
    let step := match family with
      | .add => Step.add op.site a b
      | .sub => Step.subtract op.site a b
    return .temporary (← append step)

private def body (sig : Signature) (fn : Function) : Build (List U64) := do
  let env := fn.params.zipIdx.map fun (p, i) => (p.text, U64.parameter i)
  let mut saved : Values := []
  for (e, label) in fn.results do
    unless sig.fields.contains label.text do throw (label.error "unknown result label")
    if (saved.lookup label.text).isSome then throw (label.error "duplicate result")
    let v ← value env e
    saved := (label.text, v) :: saved
  sig.fields.mapM fun label => do
    let some v := saved.lookup label | throw (fn.name.error s!"missing result '{label}'")
    return v

def definition (view : View X) (fn : Function) : Except String Definition := do
  let sig ← resolve view fn.name
  let (outputs, steps) ← body sig fn |>.run #[]
  return ⟨sig, steps, outputs⟩

private def commands (view : View X) (cmds : List Command) : Build Unit := do
  let mut env : Values := []
  for cmd in cmds do
    match cmd with
    | .receive bindings callee args =>
      let sig ← ofExcept (resolve view callee)
      if args.length != sig.arity then throw (callee.error s!"expected {sig.arity} arguments")
      let inputs ← args.mapM (value env)
      let call ← append (.invoke sig.link inputs)
      for (dest, label) in bindings do
        if (env.lookup dest.text).isSome then throw (dest.error "duplicate binding")
        let some i := sig.fields.idxOf? label.text | throw (label.error "unknown result label")
        env := (dest.text, .field call i) :: env
    | .print site arg =>
      let v ← value env arg
      if let .literal _ := v then throw (site.error "printing needs a typed UInt64 operand")
      discard (append (.print v))

def entry (view : View X) (cmds : List Command) : Except String (Array Step) := do
  return (← (commands view cmds).run #[]).2

end Select
end Seed
