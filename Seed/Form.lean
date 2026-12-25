import Seed.Select

namespace Seed.Form

structure Library where
  declarations : List Declaration
  selected : List Token

private abbrev Bindings := List (String × Fact)
private abbrev Build (σ : Type) := ExceptT String (ST σ)

/-- The representation of each local row stays under the abstract X. -/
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

private def layout (types : Bindings) (name : Token) : Except String Layout := do
  let some (.type ty) := types.lookup name.text | throw (name.error "expected a declared type")
  return ty

private def formal (types : Bindings) (owners : List Token) (ty : ParamType) :
    Except String Formal := do
  let borrow := fun (t : Layout) (o : Token) (w : Bool) => do
    unless owners.any (·.text == o.text) do throw (o.error "undeclared owner")
    pure (Formal.borrow t o.text w)
  match ty with
  | .number => return .word
  | .bytes o => borrow .bytes o false
  | .borrow t o w => borrow (← layout types t) o w

private def fresh (next : ST.Ref σ Nat) : Build σ Link := do
  let n ← next.get
  next.set (n + 1)
  return ⟨n⟩

private def collect (next : ST.Ref σ Nat) (items : List Declaration) :
    Build σ (Bindings × Bindings × List Function) := do
  let mut types : Bindings := []
  let mut exports : Bindings := []
  let mut functions := []
  let mut synonyms := []
  for d in items do
    let (n, ty) ← match d.item with
      | .function fn =>
        functions := (fn, d.published) :: functions
        continue
      | .array name element => do
        let kind ← match element.text with
          | "UInt8" => pure Scalar.byte
          | "UInt64" => pure Scalar.word
          | _ => throw (element.error "unsupported array element")
        pure (name, Layout.array (← fresh next) kind)
      | .record name fields => do
        ofExcept (unique fields)
        if fields.isEmpty then throw (name.error "empty record is unsupported")
        pure (name, Layout.record (← fresh next) (fields.map (·.text)))
      | .synonym name target =>
        synonyms := (name, target, d.published) :: synonyms
        continue
    if (types.lookup n.text).isSome then throw (n.error "duplicate type")
    types := (n.text, .type ty) :: types
    if d.published then exports := (n.text, .type ty) :: exports

  -- A direct synonym can precede the declaration it names.
  let nominals := types
  for (name, target, published) in synonyms do
    if (types.lookup name.text).isSome then throw (name.error "duplicate type")
    let fact := Fact.type (← ofExcept (layout nominals target))
    types := (name.text, fact) :: types
    if published then exports := (name.text, fact) :: exports

  -- Parameter and result contracts use the completed type table. No body participates.
  let mut bindings := types
  for (fn, published) in functions do
    if (bindings.lookup fn.name.text).isSome then throw (fn.name.error "duplicate name")
    ofExcept (unique (fn.params.map Prod.fst))
    ofExcept (unique fn.owners)
    ofExcept (unique fn.fields)
    let params ← ofExcept (fn.params.mapM fun p => formal types fn.owners p.2)
    let fact := Fact.function ⟨← fresh next, params, fn.fields.map (·.text)⟩
    bindings := (fn.name.text, fact) :: bindings
    if published then exports := (fn.name.text, fact) :: exports
  return (bindings, exports, functions.reverse.map Prod.fst)

private def sameDeclaration (a b : Fact) : Bool :=
  match a, b with
  | .function f, .function g => f.link == g.link
  | .type t, .type u => t.sameType u
  | _, _ => false

private def assemble (libraries : List Library) (cmds : List Command) :
    Build σ Program := do
  let next ← ST.mkRef 0
  let mut visible : Bindings := []
  let mut definitions := []
  for lib in libraries do
    let (bindings, published, functions) ← collect next lib.declarations
    for t in lib.selected do
      let some fact := published.lookup t.text | throw (t.error "no such exported name")
      if let some old := visible.lookup t.text then
        unless sameDeclaration old fact do throw (t.error "conflicting selections")
      else
        visible := (t.text, fact) :: visible
    let bodies ← withWorld bindings fun view => functions.mapM (Select.definition view)
    definitions := definitions ++ bodies
  let entry ← withWorld visible fun view => Select.entry view cmds
  return ⟨definitions, entry⟩

def translate (libraries : List Library) (cmds : List Command) : Except String Program :=
  runST fun _ => (assemble libraries cmds).run

end Seed.Form
