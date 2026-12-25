import Seed.Select

namespace Seed.Form

/-- All functions in this first subset have one exported definition per family. -/
structure Library where
  functions : List Function
  selected : List Token

private abbrev Bindings := List (String × Signature)
private abbrev Build (σ : Type) := ExceptT String (ST σ)

/-- Open a distinct abstract reference type for each completed set of bindings.
    Neither the continuation's result nor a published signature can contain X. -/
private def withWorld (bindings : Bindings)
    (use : ∀ {X : Type}, View X → Except String α) : Build σ α := do
  let rows := bindings.toArray
  let find := fun name => rows.findFinIdx? (fun row => row.1 == name)
  ofExcept (use (X := Fin rows.size) ⟨find, fun i => rows[i].2⟩)

private def unique (names : List Token) : Except String Unit := do
  let mut seen := []
  for t in names do
    if seen.contains t.text then throw (t.error "duplicate name")
    seen := t.text :: seen

private def publish (next : ST.Ref σ Nat) (fns : List Function) : Build σ Bindings := do
  ofExcept (unique (fns.map (·.name)))
  fns.mapM fun fn => do
    ofExcept (unique fn.params)
    ofExcept (unique fn.fields)
    let n ← next.get
    next.set (n + 1)
    return (fn.name.text, ⟨⟨n⟩, fn.params.length, fn.fields.map (·.text)⟩)

private def assemble (libraries : List Library) (cmds : List Command) :
    Build σ Program := do
  let next ← ST.mkRef 0
  let mut visible : Bindings := []
  let mut definitions := []
  for lib in libraries do
    let published ← publish next lib.functions
    for t in lib.selected do
      let some sig := published.lookup t.text | throw (t.error "no such exported function")
      if let some old := visible.lookup t.text then
        if old.link != sig.link then throw (t.error "conflicting function selections")
      else
        visible := (t.text, sig) :: visible
    let bodies ← withWorld published fun view =>
      lib.functions.mapM (Select.definition view)
    definitions := definitions ++ bodies
  let entry ← withWorld visible fun view => Select.entry view cmds
  return ⟨definitions, entry⟩

def translate (libraries : List Library) (cmds : List Command) : Except String Program :=
  runST fun _ => (assemble libraries cmds).run

end Seed.Form
