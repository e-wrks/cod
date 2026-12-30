import Seed.Template
import Seed.Select
import Seed.Supply

namespace Seed.Form

inductive Use where
  | catalog (item : Selector) (family : Operator) (mode : SelectionMode)
  | earlier (step : Nat) (names : List Selector) (mode : SelectionMode) (parent : Bool)
  | textStorage (names : List Selector)
  | exceptions (names : List Selector)
  | output (names : List Selector)
  deriving Inhabited

inductive Intrinsics where
  | none | host | language

structure Library where
  uses : List Use
  declarations : List Declaration
  initializers : List Command
  intrinsic : Intrinsics

private abbrev Bindings := List (String × Fact)
private abbrev Build (σ : Type) := ExceptT String (ST σ)

/-- The representation of each local row stays under the abstract X. -/
private def withWorld (bindings : Bindings)
    (use : ∀ {X : Type}, View X → Except String α) : Build σ α := do
  let rows := bindings.toArray
  let find := fun name => rows.findFinIdx? (fun row => row.1 == name)
  let receiver := fun ty => rows.findFinIdx? fun row =>
    match row.2 with
    | .type other _ => other.sameType ty
    | _ => false
  let record := fun id => rows.findFinIdx? fun row =>
    match row.2 with
    | .type (.record shape) _ => shape.link == id && shape.arguments.isEmpty
    | .type (.storedSum shape) _ => shape.link == id
    | .lexical _ shape _ => shape.link == id
    | _ => false
  let typeName := fun id =>
    (record id <|> receiver (.brand id)).map fun i => rows[i].1
  let evidence := fun (contract : ViewContract) => rows.findFinIdx? fun row =>
    match row.2 with
    | .viewHead family => family.sameOperation contract
    | _ => false
  ofExcept (use (X := Fin rows.size) ⟨find, receiver, record, typeName, evidence, (fun i => rows[i].2), []⟩)

private def unique (names : List Token) : Except String Unit := do
  let mut seen := []
  for t in names do
    if seen.contains t.text then throw (t.error "duplicate name")
    seen := t.text :: seen

private def layout (types : Bindings) (name : Token) : Except String Layout := do
  let some (.type ty _) := types.lookup name.text | throw (name.error "expected a declared type")
  return ty

private def actionType (types : Bindings) (cap : Capability) (input : Option Token) (result : Token) :
    Except String ActionType := do
  let scalar := fun (t : Token) => match t.text with
    | "UInt64" => pure ValueType.word
    | "bool" => pure ValueType.boolean
    | _ => do
      let some (.type (.brand id) _) := types.lookup t.text
        | throw (t.error "unsupported action value type")
      pure (.brand id)
  let argument ← input.mapM scalar
  let output ← match types.lookup result.text with
    | some (.type (.record shape) _) =>
      let some value := shape.valueType? | throw (result.error "expected a bits product result")
      pure value
    | _ => scalar result
  return ⟨cap, argument, output⟩

private def viewComponent (types : Bindings) (roles : List Token) (field : ViewField) :
    Except String (String × ViewPart (ViewTarget String)) := do
  match field with
  | .bits slot ty =>
    let kind ← match ty.text with
      | "bool" => pure ValueType.boolean
      | "UInt64" => pure ValueType.word
      | _ => do
        let .record row ← layout types ty | throw (ty.error "unsupported view value slot")
        let some kind := row.flatProduct? | throw (ty.error "unsupported view product")
        pure kind
    return (slot.text, .bits kind)
  | .fixed target =>
    unless roles.any (·.text == target.owner.text) do throw (target.owner.error "undeclared view owner")
    let find := fun key => types.lookup key
    let ty ← if target.arguments.isEmpty then Prod.fst <$> concreteType find target.ty
      else resolveType find target.ty target.arguments
    if ty matches .text then
      if target.writable then throw (target.ty.error "expected a readonly String")
    else unless ty.target?.isSome do throw (target.ty.error "expected a record or array component")
    return (target.name.text, .fixed ⟨ty, target.owner.text, target.writable⟩)

private def hasViewTarget (shape : LexicalRecord) (role : String) (writable := false) : Bool :=
  shape.components.any fun
    | (_, .fixed t) => t.owner == role && (!writable || t.writable)
    | _ => false

private def applyView (types : Bindings) (owners : List Token) (t : Token) (args : List Token) :
    Except String LexicalRecord := do
  let some (.lexical roles shape _) := types.lookup t.text | throw (t.error "expected a view")
  if roles.length != args.length then throw (t.error "wrong number of view owners")
  for role in args do
    unless owners.any (·.text == role.text) do throw (role.error "undeclared view owner")
  for role in roles do
    unless hasViewTarget shape role do
      throw (t.error "seed needs a fixed reference for each view owner")
  let subst := roles.zip args
  let components ← shape.components.mapM fun (name, part) => do
    let .fixed target := part | return (name, part)
    let some role := subst.lookup target.owner | throw (t.error "unbound component owner")
    return (name, .fixed { target with owner := role.text })
  return { shape with components }

private def scalarType? (types : Bindings) := resolveScalar? (fun key => types.lookup key)

private def bitsInput (types : Bindings) (t : Token) : Except String ValueType := do
  if let some k := scalarType? types t then return k
  let .record row ← layout types t
    | throw (t.error "expected a scalar or flat product value parameter")
  let some kind := row.flatProduct?
    | throw (t.error "expected a flat product of UInt64, branded words or enum tags")
  return kind

private def bitsResult (types : Bindings) (t : Token) (byValue : Bool) : Except String (Single String) := do
  if let some k := scalarType? types t then return .bits k
  match ← layout types t with
  | .record row =>
    let some kind := row.valueType? | throw (t.error "expected a bits product result")
    unless byValue do throw (t.error "expected val for a record result")
    return .bits kind
  | .sum shape => return .bits (.sum shape.link)
  | .storedSum _ => throw (t.error "stored sum requires a reference")
  | _ => throw (t.error "unsupported scalar result")

private def formal (types : Bindings) (owners : List Token) (ty : ParamType)
    (receiver := false) : Except String Formal := do
  let owner := fun (o : Token) => do
    unless owners.any (·.text == o.text) do throw (o.error "undeclared owner")
    pure o.text
  match ty with
  | .locationDefault _ call _ => throw (call.error "expected a trailing procedure default")
  | .pointer p fixed =>
    let ty ← resolveType (fun key => types.lookup key) p.ty p.arguments
    let some target := ty.target? | throw (p.ty.error "expected a stored target")
    return .pointer target (← owner p.owner) fixed p.writable
  | .readonlySelf t o =>
    -- A later actual can edit the selected product before the method reads self.
    if let some (.type ty@(.record _) _) := types.lookup t.text then
      return .borrow ty (← owner o) false
    if scalarType? types t == some .word then return .wordSelf (← owner o)
    return .lexical (← applyView types owners t []) false
  | .lexical t roles writable =>
    return .lexical (← applyView types owners t roles) writable
  | .handle name role =>
    let some (.handle identity _) := types.lookup name.text | throw (name.error "expected a native handle type")
    return .handle identity (← owner role)
  | .action input result qualifier role =>
    let some (.cap cap _) := types.lookup qualifier.text | throw (qualifier.error "expected a cap")
    return .action (← actionType types cap input result) (← owner role)
  | .predicate t =>
    match t.text with
    | "Rune" => return .predicate .rune
    | "UInt8" => return .predicate .byte
    | _ => throw (t.error "seed supports Rune or UInt8 predicates")
  | .named t => return .bits (← bitsInput types t)
  | .observer inputs result raises =>
    if let some ty := raises then requireIOException ty (types.lookup ty.text)
    unique (inputs.map (Sum.elim Prod.fst (·.name)))
    let output ← match result with
      | .void => pure HereResult.void
      | .boolean => pure .boolean
      | .borrow t role writable => do
        let target ← layout types t
        unless target.target?.isSome do throw (t.error "expected a stored callback target")
        pure (.borrow target (← owner role) writable)
    return .observer ⟨(← inputs.mapM fun input => do
      match input with
      | .inl (_, ty) => return .bits (← bitsInput types ty)
      | .inr p =>
        return .loan (← resolveType (fun key => types.lookup key) p.ty p.arguments) (← owner p.owner) p.writable), output, raises.isSome⟩
  | .bytes o => return .borrow .bytes (← owner o) false
  | .borrow t o w args explicitRef =>
    -- A written binder of the same spelling stays abstract.
    if o.text == "static" && !owners.any (·.text == o.text) then
      if w then throw (o.error "the static owner is readonly")
      let (target, _) ← concreteType (fun key => types.lookup key) t
      unless args.isEmpty && (target matches .location _ | .text) do
        throw (t.error "seed needs a SourceLocation or String in static")
      return .staticInput (.required target)
    if !args.isEmpty then return .borrow (← resolveType (fun key => types.lookup key) t args) (← owner o) w
    match scalarType? types t with
    | some .word =>
      if receiver && !w then return .wordSelf (← owner o)
      unless explicitRef do throw (t.error "seed expects a ref to a word")
      return .scalarSlot (← owner o) (.word none w)
    | some .boolean => return .scalarSlot (← owner o) (.boolean w)
    | _ => pure ()
    let (target, _) ← concreteType (fun key => types.lookup key) t
    if target matches .text | .cstring then
      if w then throw (t.error s!"expected a readonly {t.text}")
      return .borrow target (← owner o) false
    if let .enumeration id _ := target then
      if explicitRef then return .scalarSlot (← owner o) (.enumeration id w)
    if let .brand id := target then
      unless explicitRef do throw (t.error "seed expects a ref to a branded word")
      return .scalarSlot (← owner o) (.word (some id) w)
    return .borrow target (← owner o) w

private def fresh (next : ST.Ref σ Nat) : Build σ Link := do
  let n ← next.get
  next.set (n + 1)
  return ⟨n⟩

private def placeFields (id : Link) (name : Token)
    (fields : List (Token × FieldKind)) : Except String RecordShape := do
  unique (fields.map Prod.fst)
  if fields.isEmpty then throw (name.error "empty record is unsupported")
  return RecordShape.place id fields

private def recordLayout (types : Bindings) (ceilings : List (String × Capability))
    (direct : Token → Token) (heads : List (String × Link)) (builtinInt32 : Bool)
    (id : Link) (name : Token)
    (fields : List (Token × FieldMode × Token)) (ownerParameterized : Bool) : Except String RecordShape := do
  let mut kinds := []
  for (label, mode, ty) in fields do
    let kind ← match mode with
      | .action input qualifier => do
        let some cap := ceilings.lookup qualifier.text | throw (qualifier.error "expected a cap")
        pure (.action (← actionType types cap input (direct ty)))
      | .bits writable => do
        match ty.text with
        | "bool" => pure (FieldKind.bits .boolean writable)
        | "UInt8" => pure (FieldKind.bits .byte writable)
        | "UInt64" => pure (.bits .word writable)
        | _ =>
          if builtinInt32 && ty.text == "Int32" then pure (.bits .i32 writable)
          else match ← layout types (direct ty) with
            | .brand link => pure (.bits (.brand link) writable)
            | .record shape =>
              unless writable do throw (ty.error "seed expects a scalar readonly field")
              pure (.embedded shape)
            | .enumeration link _ => pure (.bits (.enumeration link) writable)
            | _ => throw (ty.error "unsupported record field type")
      | .edge access => do
        let target := direct ty
        if let some head := heads.lookup target.text then pure (.edge ⟨head, []⟩ access none)
        else match ← layout types target with
          | .array target shape => pure (.edge ⟨target, []⟩ access (some shape))
          | .record target => pure (.edge target.target access none)
          | .storedSum shape => pure (.edge ⟨shape.link, []⟩ access none)
          | .parameter id => pure (.edge ⟨id, []⟩ access none)
          | _ => throw (ty.error "expected a stored target")
    kinds := (label, kind) :: kinds
  return { (← placeFields id name kinds.reverse) with ownerParameterized }

private def builtinType (name : Token) : Bool :=
  ["UInt64", "UInt32", "UInt8", "Rune", "String", "bool", "void"].contains name.text

private def checkTypeSpelling (name : Token) : Except String Unit := do
  -- A formal can also spell an intrinsic array application.
  if builtinType name || name.text == "array" then
    throw (name.error "seed cannot shadow a builtin type")

private def typeParameter (next : ST.Ref σ Nat) (name : Token) : Build σ Link := do
  if builtinType name then throw (name.error "seed cannot shadow a builtin type")
  fresh next

private def typeParameters (next : ST.Ref σ Nat) (names : List Token) :
    Build σ (List (String × Link)) :=
  names.mapM fun name => do return (name.text, ← typeParameter next name)

private def withParameters (types : Bindings) (params : List (String × Link)) : Bindings :=
  params.map (fun (key, id) => (key, Fact.type (.parameter id) {})) ++ types

/-- Check authority per declared role before any caller can identify two owners.
    The argument carrying the backing may itself be readonly. -/
private def allocationInputs (fn : Function) (params : List Formal) :
    Except String (List (String × AllocationSource)) := do
  let mut inputs := []
  for (o, canAllocate) in fn.owners do
    unless canAllocate do continue
    if o.text == "there" then throw (o.error "seed does not support forwarded lexical placement")
    let writable := params.any fun
      | .borrow _ binder true | .pointer _ binder _ true => binder == o.text
      | .scalarSlot binder k => k.writable && binder == o.text
      | .lexical shape true => hasViewTarget shape o.text true
      | _ => false
    let returns := match fn.single with
      | some (.borrow _ role _) | some (.pointer _ role _) => role.text == o.text
      | _ => false
    unless writable || returns do
      throw (o.error "allocating owner needs a writable input or a reference result")
    let source : Option AllocationSource := params.zipIdx.findSome? fun (p, i) => do
      match p with
      | .borrow _ binder _ => if binder == o.text then some (.reference i) else none
      | .scalarSlot binder _ => if binder == o.text then some (.scalarSlot i) else none
      | .lexical shape _ =>
        let j ← shape.components.findIdx? fun
          | (_, .fixed target) => target.owner == o.text
          | _ => false
        return .component i j
      | _ => none
    -- Prefer a required carrier. A nullable input must be supplied
    -- with the owner controller even when it has no target.
    let source := source.orElse fun _ => params.zipIdx.findSome? fun (p, i) => do
      let .pointer _ binder .. := p | none
      guard (binder == o.text)
      return .reference i
    inputs := (o.text, source.getD .destination) :: inputs
  return inputs

private structure Selections where
  visible : Bindings
  -- Permission belongs to the imported spelling. It never reaches a checking view.
  imports : List String

private def Selections.checkExtension (selected : Selections) (name : Token) (ty : Layout) :
    Except String Unit := do
  let selectedType := selected.visible.any fun (_, fact) => match fact with
    | .type other _ => other.sameType ty
    | .schema head _ => match ty with
      | .record shape => shape.link == head.link
      | _ => false
    | _ => false
  if selectedType && !selected.imports.contains name.text then
    throw (name.error "extending a selected type requires import")

private def typeView? (types : Bindings) (ty : Layout) : Option TypeView :=
  types.findSome? fun (_, row) => match row with
    | .type other members => if other.sameType ty then some members else none
    | _ => none

private def addType (types : Bindings) (name : Token) (ty : Layout) : Except String Bindings := do
  if (types.lookup name.text).isSome then throw (name.error "duplicate type")
  -- A fresh spelling can denote an already formed application.
  return (name.text, .type ty ((typeView? types ty).getD {})) :: types

private def indexBrand (types : Bindings) (axis : Token) : Except String (Option Link) := do
  if axis.text == "UInt64" then return none
  let .brand id ← layout types axis
    | throw (axis.error "seed expects a UInt64 axis or a numeric brand on UInt64")
  return some id

private def arrayElement (types : Bindings) (element : Token) : Except String ArrayElement := do
  match element.text with
  | "UInt8" => return .scalar .byte
  | "UInt64" => return .scalar .word
  | _ =>
    match ← layout types element with
    | .brand id => return .scalar (.brand id)
    | .enumeration id _ => return .scalar (.enumeration id)
    | .record shape =>
      unless shape.fields.all (fun f => f.kind matches .bits ..) do
        throw (element.error "seed expects scalar fields in an inline row")
      return .record shape
    | _ => throw (element.error "expected a numeric brand, enum or record element")

private def distinguishedByHere (left right : List Formal) : Bool :=
  (left.zip right).any fun (a, b) =>
    a.expectsHere.any fun x => b.expectsHere.any (· != x)

private def addMethod (site : Token) (name : String) (sig : Signature)
    (methods : List (String × Signature)) : Except String (List (String × Signature)) := do
  for (key, prior) in methods do
    if key != name then continue
    if prior.link == sig.link then return methods
    if let (.lexical .. :: xs, .lexical .. :: ys) := (prior.params, sig.params) then
      -- The seed admits only fixed, required inputs on these methods.
      if xs.length != ys.length || distinguishedByHere xs ys then continue
    if let some a := prior.pieceType then
      if let some b := sig.pieceType then
        if !a.sameType b then continue
    throw (site.error s!"unsupported competing methods '{name}'")
  return (name, sig) :: methods

private def checkConformance (bindings : Bindings) (name parent : Token) : Except String Unit := do
  let some (.type _ members) := bindings.lookup name.text | throw (name.error "missing type")
  let some (.type _ requirements) := bindings.lookup parent.text | throw (parent.error "missing contract")
  for (key, required) in requirements.methods do
    if (required.witness key members.methods).isNone then
      throw (name.error s!"missing required method '{key}'")

-- A requirement binds a cap parameter. A concrete implementation may
-- refer to its selected cap under several names in the same equation.
private def equation (matchesCap : Token → Bool) (op : Operation) : Except String ActionEquation := do
  let [(_, x), (_, y)] := op.inputs | throw (op.name.error "expected two operands")
  unique (op.inputs.map Prod.fst)
  unique (op.parameters.map Prod.fst)
  let z := op.output
  for a in [x,y,z] do
    unless matchesCap a.cap && a.owner.text == z.owner.text && !a.spread do
      throw (a.cap.error "expected one cap and owner")
  let [u] := x.errors | throw (op.name.error "expected a checked ceiling")
  let [v] := y.errors | throw (op.name.error "expected a checked ceiling")
  unless x.input.isNone && z.input.isNone && y.result.text == z.result.text &&
      z.errors.map (·.text) == [u.text,v.text] do
    throw (op.name.error "unsupported action result contract")
  let common := [(u.text, GenericMode.plain), (v.text, .plain), (z.owner.text, .owner)]
  let binders := op.parameters.map (fun (t,m) => (t.text,m))
  if let some (p, src, dest) := op.pass then
    unless src.text == x.result.text && dest.text == p.text && y.input.any (·.text == p.text) &&
        !binders.any (·.1 == p.text) &&
        binders == [(x.result.text,.view), (y.result.text,.view)] ++ common do
      throw (p.error "expected a private formal accepting the first result")
    return .continuation
  unless y.input.isNone && x.result.text == y.result.text &&
      binders == (x.result.text,.plain) :: common do
    throw (op.name.error "expected a common result contract")
  return .sameResult

-- The two declarations may spell the owner differently. Compare the
-- actual input type and access, and check each signature's own binder.
private def viewContract (types : Bindings) (arg : Token) (fn : Function) (roles : List Token := []) :
    Except String (Bool × Layout × String) := do
  unless fn.receiver.isNone && !fn.native && fn.raises.isNone && fn.parameters.isEmpty &&
      fn.fields.isEmpty && fn.single.isNone && fn.demands.isEmpty do
    throw (fn.name.error "expected a nonthrowing void operation")
  unique (fn.params.map Prod.fst)
  let [(owner, false)] := fn.owners | throw (fn.name.error "expected one nonallocating owner")
  let [(_, .lexical q args writable), (_, input@(.borrow t _ _ [] _)), (_, .named count)] := fn.params
    | throw (fn.name.error "expected a view, a named borrowed input and a UInt64")
  unless scalarType? types count == some .word do
    if types.lookup count.text matches some (.type (.record _) _) then
      throw (count.error "expected the builtin UInt64 word, resolved a product")
    throw (count.error "expected the builtin UInt64 word")
  unless q.text == arg.text && args.map Token.text == roles.map Token.text do
    throw (q.error "expected the head argument")
  unique (owner :: roles)
  if fn.requirement then
    unique [arg, owner]
    if t.text == arg.text then throw (t.error "expected an independent input type")
  let .borrow ty role false ← formal types [owner] input
    | throw (fn.name.error "expected a readonly input")
  return (writable, ty, role)

private def combineViews (site : Token) (family : ViewFamily) (rows : Bindings) :
    Except String Bindings := do
  let mut evidence := family.implementations
  for (_, row) in rows do
    let .viewHead prior := row | continue
    if prior.head != family.head then continue
    for (actual, sig) in prior.implementations do
      if let some other := evidence.lookup actual then
        if other.link != sig.link then throw (site.error "conflicting implementations for this view")
      else evidence := (actual, sig) :: evidence
  return rows.map fun (name, row) => (name, match row with
    | .viewHead f => if f.head == family.head then .viewHead { f with implementations := evidence } else row
    | _ => row)

private def combineFamily (site : Token) (family : ActionFamily) (rows : Bindings) :
    Except String Bindings := do
  let mut builds := family.implementations
  for (_, row) in rows do
    let prior ← match row with
      | .knowhow f | .operation f => pure f
      | _ => continue
    if prior.head != family.head then continue
    for build in prior.implementations do
      if let some other := builds.find? (·.cap.link == build.cap.link) then
        if other.target != build.target then throw (site.error "conflicting implementations for this cap")
      else builds := build :: builds
  let effective := { family with implementations := builds }
  return rows.map fun (name, row) => (name, match row with
    | .knowhow f => if f.head == family.head then .knowhow effective else row
    | .operation f => if f.head == family.head then .operation effective else row
    | _ => row)

private structure ReceiverDecl where
  name : Token
  parameters : List (Token × GenericMode)
  fields : List (Token × ActionSpec)

/-- The admitted constructor is a sequence of same-owner action initializers.
    Check each source against the corresponding field, retaining order. -/
private def buildReceiver (next : ST.Ref σ Nat) (cap : Capability) (matchesCap : Token → Bool)
    (op : Operation) (eq : ActionEquation) (args : List Token)
    (decl : ReceiverDecl) (ctor : Factory) (app : Application) :
    Build σ (ActionBuild × Function × Signature) := do
  let ty := decl.name
  let [(_, left), (_, right)] := ctor.inputs | throw (ty.error "expected two action inputs")
  let [x] := left.errors | throw (ty.error "expected one checked parameter")
  let [y] := right.errors | throw (ty.error "expected one checked parameter")
  let g := ctor.owner
  let a := left.result
  let b := right.result
  let mut expected := [(a.text, GenericMode.plain)]
  if eq == .continuation then
    let some pack := right.input | throw (ty.error "expected a continuation pack")
    unless right.spread do throw (pack.error "expected a continuation pack")
    expected := [(a.text,.view), (pack.text,.pack), (b.text,.view)]
  else if right.input.isSome || right.spread || b.text != a.text then
    throw (ty.error "expected a common result type")
  -- Identify constructor roles by use, independently of private binder order.
  expected := expected ++ [(x.text,.plain), (y.text,.plain), (g.text,.owner)]
  ofExcept (unique (ctor.parameters.map Prod.fst))
  ofExcept (unique (ctor.inputs.map Prod.fst))
  let actual := ctor.parameters.map fun (t,m) => (t.text,m)
  unless left.input.isNone && !left.spread && actual.length == expected.length &&
      actual.all expected.contains do
    throw (ctor.receiver.error "unsupported constructor roles")

  -- The constructor result supplies the arguments at each receiver position.
  -- The field declarations and the call method each bind their own names.
  let supplied := ctor.arguments ++ [g]
  ofExcept (unique supplied)
  ofExcept (unique (decl.parameters.map Prod.fst))
  ofExcept (unique app.args)
  unless supplied.length == actual.length && decl.parameters.length == supplied.length &&
      app.args.length == ctor.arguments.length do
    throw (ty.error "wrong receiver arity")
  let mut fieldsInCtor := []
  for (param, mode) in decl.parameters, arg in supplied do
    let some kind := actual.lookup arg.text | throw (arg.error "unknown receiver argument")
    unless mode == (if kind == .view then .plain else kind) do
      throw (param.error "wrong receiver parameter mode")
    fieldsInCtor := (param.text, arg.text) :: fieldsInCtor
  let callInCtor := (app.args.map (·.text)).zip (ctor.arguments.map (·.text))
  let role := fun (bindings : List (String × String)) (t : Token) => do
    let some key := bindings.lookup t.text | throw (t.error "unbound receiver parameter")
    pure key
  unless (← role callInCtor app.result) == b.text &&
      (← app.errors.mapM (role callInCtor)) == [x.text,y.text] do
    throw (app.receiver.error "incompatible receiver result or checked exits")
  for input in [left,right] do
    unless matchesCap input.cap && input.owner.text == g.text do
      throw (input.cap.error "wrong receiver cap or owner")
  let ids := op.inputs.map (·.1.text)
  unless args.map (·.text) == ids do throw (op.name.error "unsupported constructor argument mapping")
  let first := ValueType.variable (← fresh next)
  let last ← if eq == .continuation then do pure (ValueType.variable (← fresh next)) else pure first
  let shapes : Array ActionType := #[⟨cap, none, first⟩,
    ⟨cap, if eq == .continuation then some first else none, last⟩]
  let mut kinds := []
  let mut labels := []
  let mut indices := []
  for (label, arg) in ctor.fields do
    let some (_, field) := decl.fields.find? (·.1.text == label.text) | throw (label.error "unknown action field")
    let some i := ctor.inputs.findIdx? (·.1.text == arg.text) | throw (arg.error "unknown constructor input")
    let some (_, input) := ctor.inputs[i]? | throw (arg.error "missing input")
    let stored := role fieldsInCtor
    unless matchesCap field.cap && (← stored field.owner) == input.owner.text &&
        (← stored field.result) == input.result.text && field.spread == input.spread &&
        (← field.input.mapM stored) == input.input.map (·.text) &&
        (← field.errors.mapM stored) == input.errors.map (·.text) do
      throw (label.error "incompatible stored action")
    kinds := (label.text, FieldKind.action shapes[i]!) :: kinds
    labels := label :: labels
    indices := (label.text, i) :: indices
  ofExcept (unique labels)
  let fields ← decl.fields.mapM fun (label, _) => do
    let some kind := kinds.lookup label.text | throw (label.error "missing initializer")
    return (label, kind)
  let row ← ofExcept (placeFields (← fresh next) ty fields)
  let writes ← indices.reverse.mapM fun (label,i) => do
    let some f := row.fields.find? (·.name == label) | throw (ty.error "missing field")
    return (f.offset, i)
  let target ← fresh next
  let self : Token := ⟨app.receiver.site, "self"⟩
  let owner : Token := ⟨app.receiver.site, "(self)"⟩
  let fn : Function := ⟨.procedure, app.receiver, [(self,.borrow ty owner false [] false)], some ty,
    [.receiverOwner owner], [], some (.named app.result []), app.body, [], false, false, none, none, none⟩
  let sig : Signature := ⟨.procedure, target, [.borrow (.record row) owner.text false], [],
    some (.bits last), [], [], [], false, none, none, []⟩
  return (⟨cap, target, row, writes⟩, fn, sig)

/-- Retain uninstantiated declarations in their own completed environment.
    A consumer receives only the facts admitted by its selection. -/
private structure Bodies where
  bindings : Bindings
  functions : List (Function × Signature)
  templates : List SourceTemplate
  products : List (Link × List ProductField)

private structure CapHead where
  name : Token
  parent : Option Token
  direct : Capability
  members : List (Token × Bool × CapContract)

-- A record field needs the full nominal ceiling before view members can
-- use the record layout. Keep this order for the later slot contracts.
private def orderCaps (selected : Bindings) (heads : List CapHead) :
    Except String (List (String × Capability) × List (CapHead × Capability)) := do
  let mut ceilings := selected.filterMap fun (key, fact) => match fact with
    | .cap cap _ => some (key, cap)
    | _ => none
  let mut pending := heads
  let mut ordered := []
  for _ in heads do
    let mut waiting := []
    for head in pending do
      let mut cap := head.direct
      if let some parent := head.parent then
        let some base := ceilings.lookup parent.text | do
          waiting := head :: waiting
          continue
        cap := { cap with
          ceiling := cap.ceiling ++ base.ceiling
          ancestors := base.link :: base.ancestors }
      ceilings := (head.name.text, cap) :: ceilings
      ordered := (head, cap) :: ordered
    let first :: _ := waiting | break
    if waiting.length == pending.length then
      for head in waiting do
        if let some parent := head.parent then
          unless heads.any (·.name.text == parent.text) do throw (parent.error "expected a super-cap")
      throw (first.name.error "cyclic cap inheritance")
    pending := waiting.reverse
  return (ceilings, ordered.reverse)

private structure Publication where
  bindings : Bindings
  /-- These operations can currently be called only through a head.
      A free homonym must not silently win an unqualified selection. -/
  qualifiedOnly : List String

private def constrainedFormal (types : Bindings) (fn : Function) (params : List (String × Link)) :
    Except String Formal := do
  let [(head, arg)] := fn.demands | throw (fn.name.error "expected a single view demand")
  let [(name, id)] := params | throw (arg.error "expected one type parameter")
  let [(_, .lexical ty [] writable)] := fn.params | throw (fn.name.error "expected a single view input")
  unless fn.owners.isEmpty && fn.single.isNone && fn.fields.isEmpty && fn.raises.isNone &&
      !fn.native && fn.rule.isNone do throw (fn.name.error "expected a nonthrowing void helper")
  unless ty.text == name && arg.text == name do throw (arg.error "expected the view parameter")
  let some (.viewHead family) := types.lookup head.text | throw (head.error "expected a view operation head")
  return .constrained ⟨id, family.toViewContract, writable⟩

-- An extension belongs to the original family. A second path to the
-- same body adds nothing, but a competing body conflicts even if unused.
private def addBrandMethod (site : Token) (methods : BrandMethods) (inputs : Link × Link)
    (method : Signature) : Except String BrandMethods := do
  if let some old := methods.lookup inputs then
    unless old.link == method.link do throw (site.error "competing operator methods")
    return methods
  return (inputs, method) :: methods

private def extendOperator (fn : Function) (sig : Signature)
    (methods : BrandMethods) : Except String BrandMethods := do
  let site := fn.name
  let [.bits (.brand a), .bits (.brand b)] := sig.params
    | throw (site.error "expected two branded operands")
  unless a != b && (sig.single matches some (.bits (.brand _))) &&
      fn.kind == .function && fn.owners.isEmpty && fn.parameters.isEmpty && !sig.throwsIO do
    throw (site.error "expected distinct brands and a branded operator result")
  addBrandMethod site methods (a,b) sig

-- Ordinary type rows supported for named parent selection, renaming and
-- forwarding. A plain product can contain managed edges.
private def namedType (ty : Layout) : Bool :=
  match ty with
  | .location _ => true
  | .enumeration .. => true
  | .record shape => shape.arguments.isEmpty && !shape.ownerParameterized
  | _ => false

-- Only the generated call carries the reserved destination. It has
-- no source name and grants no authority to allocate in its owner.
private def destination (ty : Layout) : Formal := .borrow ty "(destination)" true

private def productConstructor (types : Bindings) (ty : Layout) (link : Link) (fn : Function)
    (header : List (Token × ParamType)) : Except String ProductConstructor := do
  unique (header.map Prod.fst)
  unless header.length == fn.params.length do throw (fn.name.error "constructor arm arity mismatch")
  let scalar := fun (name : Token) input => do
    let .bits kind ← formal types [] input | throw (name.error "expected a scalar parameter")
    if kind matches .product .. then throw (name.error "expected a scalar parameter")
    pure kind
  let mut params := []
  for (label, t) in header, (localName, input) in fn.params do
    let kind ← scalar label t
    unless (← scalar localName input) == kind do throw (localName.error "constructor arm parameter mismatch")
    if (ty.field? localName.text).isSome then throw (localName.error "arm parameter shadows an initialization place")
    params := Formal.bits kind :: params
  let inputs := params.reverse ++ [destination ty]
  let sig := Signature.mk .function link inputs [] none [] [link] [] false none none []
  return ⟨header.map (·.1.text), sig⟩

/-- Keep the selected constructor family and method. Only the hidden
    destination changes. The backing is not an additional parent. -/
private def productBrand (selected : Bindings) (backing : Token) (id : Link) :
    Except String (RecordShape × TypeView × List ProductField) := do
  let some (.type (.record original) members) := selected.lookup backing.text
    | throw (backing.error "seed expects UInt64 or a selected bits product")
  if original.backing.isSome then throw (backing.error "a brand cannot back a product brand")
  let some (.product _ fields _) := original.flatProduct?
    | throw (backing.error "seed expects a flat bits product of words or enum tags")
  unless !original.ownerParameterized && members.contracts.isEmpty && members.methods.isEmpty do
    throw (backing.error "seed expects a plain product without owner parameters or member methods")
  let shape := { original with link := id, backing := some original.target }
  let ctor := members.ctor.map fun c =>
    let params := c.signature.params.take c.labels.length ++ [destination (.record shape)]
    { c with signature := { c.signature with params } }
  return (shape, { ctor }, fields)

private def bitsSymbol (ty : Token) (resolved : Option Fact) : Except String SymbolValue := do
  let shape ← match resolved with
    | some (.type (.brand id) _) => return .scalar (.brand id)
    | some (.type (.enumeration id _) _) => return .scalar (.enumeration id)
    | some (.type .word _) => return .scalar .word
    | some (.type (.record shape) _) => pure shape
    | none =>
      match ty.text with
      | "UInt64" => return .scalar .word
      | "bool" => return .scalar .boolean
      | "UInt8" => return .scalar .byte
      | _ => throw (ty.error "expected a bits type")
    | _ => throw (ty.error "expected a bits type")
  unless shape.arguments.isEmpty && !shape.ownerParameterized &&
      shape.fields.all (·.kind matches .bits ..) do
    throw (ty.error "seed needs a bits product with scalar fields")
  return .bits shape none

private def scalarReference (target : ReferenceContract) (resolved : Option Fact) :
    Except String SymbolValue := do
  let kind ← match ← bitsSymbol target.ty resolved with
    | .scalar .word => pure (LentSlot.word none target.writable)
    | .scalar (.brand id) => pure (.word (some id) target.writable)
    | .scalar (.enumeration id) => pure (.enumeration id target.writable)
    | .scalar .boolean => pure (.boolean target.writable)
    | _ => throw (target.ty.error "expected a supported scalar reference target")
  return .reference kind target.allocates

private def procedureResult (types : Bindings) (result : Token) : Except String (Single String) := do
  let .scalar .word ← bitsSymbol result (types.lookup result.text)
    | throw (result.error "seed expects a UInt64 procedure symbol result")
  return .bits .word

private def procedureContract (types : Bindings) (params : List (Token × ParamType))
    (result : Token) (binders : List Binder) : Except String ProcedureContract := do
  if params.isEmpty && binders.isEmpty then
    discard <| procedureResult types result
    return .niladicWord
  let [(a, .borrow pool first true [] false), (b, .borrow item second true [] false)] := params
    | throw (result.error "seed expects two borrowed procedure inputs")
  unique [a, b]
  unless result.text == "void" do throw (result.error "expected a void result")
  let (parameter, owner) ← match binders with
    | [.parameter t, .owner o true] | [.owner o true, .parameter t] => pure (t, o)
    | _ => throw (result.error "expected a type parameter and an allocating owner")
  unique [parameter, owner]
  for role in [first, second] do
    unless role.text == owner.text do throw (role.error "expected the declared owner")
  unless item.text == parameter.text do throw (item.error "expected the bound item type")
  if pool.text == parameter.text then throw (pool.error "expected a declared pool contract")
  let .contract head ← layout types pool | throw (pool.error "expected an abstract pool contract")
  return .openPair head a.text b.text

private def checkSymbolKind (name : Token) (kind : SymbolKind) (fact : Fact) : Except String Unit :=
  match kind, fact with
  | .procedure, .procedure _ | .procedure, .hostPrint _ | .variable, .variable _ | .variable, .writer _ => pure ()
  | .procedure, _ => throw (name.error "expected a procedure symbol")
  | .variable, _ => throw (name.error "expected a variable symbol")

/-- A selected slot keeps the behavior of its product even without a
    local spelling. Only the defining product supplies a constructor.
    Forwarding a slot alone preserves the already filtered operation. -/
private def slotBehavior (types : Bindings) (fact : Fact) : Fact :=
  let complete := fun (slot : SymbolSlot) => Id.run do
    let .bits shape none := slot.contract | return slot
    for (_, candidate) in types do
      if let .type (.record other) { ctor := some ctor, .. } := candidate then
        if shape.target == other.target then
          return { slot with contract := .bits shape (some ctor) }
    return slot
  match fact with
  | .variable slot => .variable (complete slot)
  | .cap cap members => .cap cap (members.map fun (name, slot) => (name, complete slot))
  | _ => fact

-- A brand can precede a private handle named UInt64. Complete the
-- handle heads before any declaration can fall back to a builtin scalar.
private def handleHeads (next : ST.Ref σ Nat) (incoming : Bindings)
    (items : List Declaration) : Build σ Bindings := do
  let mut handles := []
  let mut acquisitions := []
  for d in items do
    match d.item with
    | .handleType name =>
      if d.published then throw (name.error "expected a private handle type")
      handles := name :: handles
    | .acquire name failure =>
      if d.published then throw (name.error "expected a private handle constructor")
      acquisitions := (name, failure) :: acquisitions
    | _ => pure ()
  let mut types := incoming
  ofExcept (unique (acquisitions.map Prod.fst))
  for (name, _) in acquisitions do
    unless handles.any (·.text == name.text) do throw (name.error "expected a local handle type")
  for name in handles.reverse do
    if (types.lookup name.text).isSome then throw (name.error "expected a private handle type")
    let some (_, failure) := acquisitions.find? (·.1.text == name.text)
      | throw (name.error "missing handle constructor")
    if let some ty := failure then ofExcept (requireIOException ty (types.lookup ty.text))
    types := (name.text, .handle (← fresh next) failure.isSome) :: types
  return types

private def collect (next : ST.Ref σ Nat) (selected : Selections) (items : List Declaration)
    (catalog : Intrinsics) (initializers : List Command) :
    Build σ (Bodies × Publication × Bindings × List SumShape) := do
  let mut intrinsic : Bindings := match catalog with
    | .host => [("argv", .arguments), ("exit", .hostExit)]
    | _ => []
  for (name, _) in intrinsic do
    if (selected.visible.lookup name).isSome then throw s!"duplicate builtin name '{name}'"
  let mut types := intrinsic ++ selected.visible
  for cmd in initializers do
    if let .localVal name _ := cmd then
      if (types.lookup name.text).isSome then throw (name.error "duplicate name")
      types := (name.text, .prefixValue) :: types
  let mut publish : List Token := []
  let mut sums := []
  let mut products := []
  let mut functions := []
  let mut synonyms := []
  let mut applications := []
  let mut arrays := []
  let mut schemas := []
  let mut records := []
  let mut storedSums := []
  let mut builders := []
  let mut conformances := []
  let mut handleSymbols := []
  let mut variables := []
  let mut references := []
  let mut procedures := []
  let mut symbolMarks := []
  let mut views := []
  let mut templates : List SourceTemplate := []
  let mut receivers : List ReceiverDecl := []
  let mut factories := []
  let mut calls := []
  let mut viewHeads := []
  let mut viewBodies := []
  let mut implementations := []
  let mut caps : List CapHead := []
  types ← handleHeads next types items
  for d in items do
    let (n, ty) ← match d.item with
      | .handleType .. | .acquire .. => continue
      | .template name head body =>
        let fields := match head with
          | .data _ fields => fields
          | .method _ _ _ sig | .function sig => sig.args
        ofExcept (unique (fields.map Prod.fst))
        templates := ⟨name, ← fresh next, head, body, d.published⟩ :: templates
        continue
      | .receiver name params fields =>
        if d.published then throw (name.error "unsupported public generic receiver")
        receivers := ⟨name,params,fields⟩ :: receivers
        continue
      | .application app =>
        if d.published then throw (app.receiver.error "unsupported public generic method")
        calls := app :: calls
        continue
      | .factory factory =>
        if d.published then throw (factory.receiver.error "unsupported public constructor")
        factories := factory :: factories
        continue
      | .viewOperation head arg borrowed visible fn =>
        if fn.requirement then
          viewHeads := (head, arg, visible, fn) :: viewHeads
        else
          if visible then throw (fn.name.error "unsupported operation publication on a body")
          viewBodies := (head, arg, borrowed, fn) :: viewBodies
        if d.published then publish := head :: publish
        continue
      | .requirement head param op =>
        unless d.published do throw (head.error "expected a published requirement")
        if (types.lookup head.text).isSome || (types.lookup op.name.text).isSome then
          throw (head.error "duplicate operation")
        let rule ← ofExcept (equation (·.text == param.text) op)
        let family := ActionFamily.mk (← fresh next) (← fresh next) op.name.text rule []
        types := (head.text, .knowhow family) :: (op.name.text, .operation family) :: types
        publish := head :: op.name :: publish
        continue
      | .implementation head cap op ty args owner =>
        unless d.published do throw (head.error "expected a published implementation")
        implementations := (head,cap,op,ty,args,owner) :: implementations
        continue
      | .cap name parent members =>
        if d.published then publish := name :: publish
        if (types.lookup name.text).isSome || caps.any (·.name.text == name.text) then
          throw (name.error "duplicate cap")
        ofExcept (unique (members.map Prod.fst))
        let symbols ← members.mapM fun (sym, _, _) => do
          return SymbolRef.mk (← fresh next) (name.text ++ "::" ++ sym.text)
        let cap := Capability.mk (← fresh next) name.text symbols []
        caps := ⟨name, parent, cap, members⟩ :: caps
        continue
      | .lexical name roles fields =>
        if d.published then publish := name :: publish
        views := (name, roles, fields) :: views
        continue
      | .handleSymbol name ty =>
        if d.published then publish := name :: publish
        handleSymbols := (name, ty) :: handleSymbols
        continue
      | .bitsSymbol name ty =>
        if d.published then publish := name :: publish
        variables := (name, ty) :: variables
        continue
      | .refSymbol name target =>
        if d.published then publish := name :: publish
        references := (name, target) :: references
        continue
      | .procSymbol name params result binders =>
        if d.published then publish := name :: publish
        procedures := (name, params, result, binders) :: procedures
        continue
      | .symbolMark name kind =>
        symbolMarks := (name, kind) :: symbolMarks
        continue
      | .publication name =>
        publish := name :: publish
        continue
      | .function fn =>
        functions := (fn, d.published) :: functions
        continue
      | .array name axis element =>
        if d.published then publish := name :: publish
        arrays := (name, axis, element) :: arrays
        continue
      | .sum name variants => do
        ofExcept (unique (variants.map Prod.fst))
        if variants.any (fun (_, fields) => fields.any (fun (_, field) => field matches .loan _)) then
          if variants.length > 256 then throw (name.error "seed supports at most 256 stored alternatives")
          if d.published then publish := name :: publish
          storedSums := (name, ← fresh next, variants) :: storedSums
          continue
        let choices ← ofExcept (variants.mapM fun (ctor, fields) => do
          unique (fields.map Prod.fst)
          let payload ← fields.mapM fun (label, field) => do
            let .value t := field | throw (label.error "expected a value field")
            let kind ← match t.text with
              | "Rune" => pure ValueType.rune
              | "UInt64" => pure ValueType.word
              | _ =>
                let some (.type (.brand id) _) := types.lookup t.text
                  | throw (t.error "unsupported constructor field")
                pure (.brand id)
            return (label.text, kind)
          return Variant.mk ctor.text payload)
        let shape := SumShape.mk (← fresh next) choices
        for (ctor, _) in variants, tag in [:variants.length] do
          if (types.lookup ctor.text).isSome then throw (ctor.error "duplicate constructor")
          types := (ctor.text, .constructor shape tag) :: types
        sums := shape :: sums
        pure (name, Layout.sum shape)
      | .brand name backing =>
        let id ← fresh next
        if scalarType? types backing == some .word then
          pure (name, Layout.brand id)
        else
          ofExcept (checkTypeSpelling name)
          if (types.lookup name.text).isSome then throw (name.error "duplicate type")
          let (shape, surface, fields) ← ofExcept (productBrand selected.visible backing id)
          types := (name.text, .type (.record shape) surface) :: types
          products := (id, fields) :: products
          if d.published then publish := name :: publish
          continue
      | .enumeration name members => do
        ofExcept (unique members)
        if members.isEmpty || members.length > 256 then throw (name.error "invalid UInt8 enum size")
        pure (name, Layout.enumeration (← fresh next) (members.map (·.text)))
      | .conformance name parent =>
        if d.published then throw (name.error "publish the concrete type separately")
        conformances := (name, parent) :: conformances
        continue
      | .contract name none =>
        ofExcept (checkTypeSpelling name)
        pure (name, Layout.contract (← fresh next))
      | .contract name (some _) =>
        ofExcept (checkTypeSpelling name)
        if (types.lookup name.text).isSome then throw (name.error "duplicate type")
        if d.published then publish := name :: publish
        types := (name.text, .unaryContract (← fresh next)) :: types
        continue
      | .record name (some parent) _ fields =>
        if d.published then publish := name :: publish
        builders := (name, parent, fields) :: builders
        continue
      | .region name fields | .record name none _ fields =>
        if d.published then publish := name :: publish
        let ownerParameterized := d.item matches .record _ _ true _
        records := (name, ← fresh next, fields, ownerParameterized, d.item matches .region ..) :: records
        continue
      | .schema name parameters fields =>
        let names := parameters.map Prod.fst
        ofExcept (unique (name :: names))
        let params ← typeParameters next names
        let mut defaults := []
        for (_, prior) in parameters do
          if let some t := prior then
            let some key := (params.take defaults.length).lookup t.text
              | throw (t.error "expected an earlier type parameter")
            defaults := some key :: defaults
          else defaults := none :: defaults
        schemas := (name, ← fresh next, params, defaults.reverse, fields) :: schemas
        if d.published then publish := name :: publish
        continue
      | .synonym name target args =>
        if !args.isEmpty then
          applications := (name, target, args) :: applications
          if d.published then publish := name :: publish
          continue
        if d.published then publish := name :: publish
        synonyms := (name, target) :: synonyms
        continue
    types ← ofExcept (addType types n ty)
    if d.published then publish := n :: publish
  let (ceilings, orderedCaps) ← ofExcept (orderCaps selected.visible caps.reverse)

  let mut publicTemplates := []
  for t in templates.reverse do
    let key := t.name.text
    if (publicTemplates.lookup key).isSome then continue
    if (types.lookup key).isSome then throw (t.name.error "conflicting generic declaration")
    let family := templates.reverse.filter (·.name.text == key)
    let contract := fun (member : SourceTemplate) => (member.link, member.head)
    let localFamily := Fact.template (family.map contract) (actionFactory templates family)
    types := (key, localFamily) :: types
    let visible := family.filter (·.published)
    let exported := if visible.length == family.length then localFamily else
      Fact.template (visible.map contract) (actionFactory templates visible)
    publicTemplates := (key, exported) :: publicTemplates
    unless visible.isEmpty do publish := t.name :: publish

  -- An edge needs only the target head and arguments, even for a recursive
  -- link. No target layout is needed to place it at either width.
  let mut schemaHeads := types.filterMap fun (key, fact) => match fact with
    | .schema shape defaults => some (key, (shape.link, shape.arguments, defaults))
    | _ => none
  for (name, id, params, defaults, _) in schemas do
    if (types.lookup name.text).isSome || (schemaHeads.lookup name.text).isSome then
      throw (name.error "duplicate type")
    schemaHeads := (name.text, id, params.map Prod.snd, defaults) :: schemaHeads
  for (name, id, params, defaults, fields) in schemas do
    let parameter := fun (arg : Token) => do
      let some key := params.lookup arg.text | throw (arg.error "expected a type parameter")
      pure key
    let mut kinds := []
    for (label, mode, ty, args) in fields do
      let .edge access := mode | throw (ty.error "expected a reference field")
      let target ← if args.isEmpty then pure (Target.mk (← parameter ty) []) else do
        if (params.lookup ty.text).isSome then throw (ty.error "cannot apply a type parameter")
        let some (head, keys, ds) := schemaHeads.lookup ty.text | throw (ty.error "expected a generic record")
        let actuals ← ofExcept (completeArguments ty keys ds (← args.mapM parameter))
        pure (Target.mk head actuals)
      kinds := (label, FieldKind.edge target access none) :: kinds
    let row ← ofExcept (placeFields id name kinds.reverse)
    let shape := { row with arguments := params.map Prod.snd }
    types := (name.text, .schema shape defaults) :: types

  -- A stored record link needs only its head. Inline fields and array
  -- elements still need the completed layout, through either spelling.
  let heads := records.filterMap fun (name, id, _, _, region) =>
    if region then none else some (name.text, id)
  let heads := (storedSums.map fun (name, id, _) => (name.text, id)) ++ heads
  let targets := synonyms.map fun (name, target) => (name.text, target)
  let direct := fun (ty : Token) => (targets.lookup ty.text).getD ty
  -- An unfinished local layout can shadow the builtin just as a selection can.
  let builtinInt32 := (types.lookup "Int32").isNone && (targets.lookup "Int32").isNone &&
    !records.any (·.1.text == "Int32") && !storedSums.any (·.1.text == "Int32") &&
    !arrays.any (·.1.text == "Int32") && !applications.any (·.1.text == "Int32") &&
    !builders.any (·.1.text == "Int32") && !views.any (·.1.text == "Int32")
  let elements := arrays.reverse.map fun (name, axis, element) => (name, direct axis, direct element)
  let (rows, containers) := records.reverse.partition fun (name, _, _, _, region) =>
    !region && elements.any (fun (_, _, element) => element.text == name.text)
  -- Only definitions contribute C types. Layout order puts every embedded
  -- product before its containers, independently of imports and synonyms.
  for (name, id, fields, ownerParameterized, _) in rows do
    let shape ← ofExcept (recordLayout types ceilings direct heads builtinInt32 id name fields ownerParameterized)
    if let some members := shape.product then products := (id, members) :: products
    types ← ofExcept (addType types name (.record shape))
  for (name, axis, element) in elements do
    let brand ← ofExcept (indexBrand types axis)
    let kind ← ofExcept (arrayElement types element)
    types ← ofExcept (addType types name (.array (← fresh next) ⟨brand, kind⟩))
  for (name, id, fields, ownerParameterized, region) in containers do
    let shape ← ofExcept (recordLayout types ceilings direct heads builtinInt32 id name fields ownerParameterized)
    unless region do
      if let some members := shape.product then products := (id, members) :: products
    types ← ofExcept (addType types name (if region then .region shape else .record shape))

  if catalog matches .language then
    -- The completed types include imports. Only a link issued to this
    -- catalog's own public record can identify the embedded UUID.
    let some (.type (.record uuid) _) := types.lookup "UUID"
      | throw "seed needs the builtin UUID for SourceLocation"
    unless heads.lookup "UUID" == some uuid.link && publish.any (·.text == "UUID") do
      throw "seed needs UUID defined and published by cod/lang for SourceLocation"
    unless !uuid.ownerParameterized && uuid.fields.map (·.name) == ["high", "low"] &&
        uuid.fields.all (fun f => f.kind matches .bits .word _) do
      throw "seed needs the two-word UUID layout"
    intrinsic := [("SourceLocation", .type (.location uuid) {}), ("source_location", .sourceLocation uuid)]
    for (key, _) in intrinsic do
      if (types.lookup key).isSome then throw s!"duplicate builtin name '{key}'"
    types := intrinsic ++ types

  -- A record can already link to the sum. Resolve the payloads only once
  -- their records and arrays are available, including forward references.
  for (name, id, variants) in storedSums.reverse do
    let choices ← ofExcept (variants.mapM fun (ctor, fields) => do
      unique (fields.map Prod.fst)
      let payload ← fields.mapM fun (label, field) => do
        let kind ← match field with
          | .loan ty => do
            let t := direct ty
            if heads.lookup t.text == some id then pure (PayloadKind.loan .enclosing)
            else match ← layout types t with
              | .array link shape => pure (.loan (.array link shape))
              | .record shape => pure (.loan (.record shape))
              | _ => throw (ty.error "expected a record, array or enclosing sum payload")
          | .value ty => do
            match scalarType? types (direct ty) with
            | some .word => pure (.scalar .word)
            | some (.brand link) => pure (.scalar (.brand link))
            | _ => throw (ty.error "expected a UInt64 or branded word payload")
        return (label, kind)
      return (ctor.text, payload))
    let shape := StoredSum.place id choices
    types ← ofExcept (addType types name (.storedSum shape))
    for (ctor, _) in variants, tag in [:variants.length] do
      if (types.lookup ctor.text).isSome then throw (ctor.error "duplicate constructor")
      types := (ctor.text, .storedConstructor shape tag) :: types

  for (name, parent, fields) in builders do
    conformances := (name, parent) :: conformances
    let [(_, .bits true, field)] := fields | throw (name.error "unsupported conforming record")
    let some .builderStorage := types.lookup field.text | throw (field.error "expected builder storage")
    types ← ofExcept (addType types name (.builder (← fresh next)))

  for (name, parent) in conformances do
    let .contract id ← ofExcept (layout types parent) | throw (parent.error "expected a contract")
    if (types.lookup name.text).isNone then
      let builtin ← match name.text with
        | "UInt64" => pure Layout.word
        | "String" => pure Layout.text
        | _ => throw (name.error "unsupported conformance target")
      types ← ofExcept (addType types name builtin)
    let ty ← ofExcept (layout types name)
    unless ty matches .builder .. | .word | .text do throw (name.error "unsupported conformance target")
    ofExcept (selected.checkExtension name ty)
    types ← ofExcept (types.mapM fun (key, fact) => do
      if let .type other members := fact then
        if ty.sameType other then
          if members.contracts.contains id then throw (parent.error "duplicate conformance")
          return (key, .type ty { members with contracts := id :: members.contracts })
      return (key, fact))

  -- A direct synonym can precede the declaration it names.
  let nominals := types
  for (name, target) in synonyms do
    if (types.lookup name.text).isSome then throw (name.error "duplicate type")
    let some (fact@(.type ..)) := nominals.lookup target.text
      | throw (target.error "expected a declared type")
    if fact matches .type (.contract _) _ | .type (.record { backing := some _, .. }) _ then
      ofExcept (checkTypeSpelling name)
    types := (name.text, fact) :: types

  let arguments := types
  for (name, target, args) in applications do
    let applied ← ofExcept (resolveType (fun key => arguments.lookup key) target args)
    types ← ofExcept (addType types name applied)

  for (name, roles, fields) in views do
    if (types.lookup name.text).isSome then throw (name.error "duplicate type")
    ofExcept (unique roles)
    ofExcept (unique (fields.map (·.name)))
    if fields.isEmpty then throw (name.error "empty lexical record")
    let components ← ofExcept (fields.mapM (viewComponent types roles))
    let shape : LexicalRecord := ⟨← fresh next, components⟩
    types := (name.text, .lexical (roles.map (·.text)) shape []) :: types

  let mut privateOperations := []
  let mut qualifiedOnly := []
  for (head, arg, visible, fn) in viewHeads do
    if (types.lookup head.text).isSome then throw (head.error "duplicate head")
    let (writable, input, _) ← ofExcept (viewContract types arg fn)
    let family := ViewFamily.mk ⟨← fresh next, ← fresh next, writable, input⟩ fn.name.text true []
    if visible then qualifiedOnly := fn.name.text :: qualifiedOnly
    else privateOperations := family.operation :: privateOperations
    types := (head.text, .viewHead family) :: types

  -- The declaring world sees its entire cap. The publication carries
  -- only accessible members, with their original symbol identities.
  let mut publicCaps : Bindings := []
  for (head, cap) in orderedCaps do
    let name := head.name
    if (types.lookup name.text).isSome then throw (name.error "duplicate cap")
    let mut all := []
    let mut visible := []
    if let some parent := head.parent then
      let some (.cap _ localSlots) := types.lookup parent.text | throw (parent.error "expected a cap")
      all := localSlots
      -- Local parents can have private slots. A selected parent already
      -- exposes just the public names, with the full ceiling above.
      visible := match publicCaps.lookup parent.text with
        | some (.cap _ slots) => slots
        | _ => localSlots
    for (sym, publicName, decl) in head.members, symbol in head.direct.ceiling do
      let contract ← match decl with
        | .bits ty => ofExcept (bitsSymbol ty (types.lookup ty.text))
        | .reference target => ofExcept (scalarReference target (types.lookup target.ty.text))
        | .exit => pure SymbolValue.exit
        | .lexical ty roles owners => do
          ofExcept (unique (owners.map Prod.fst))
          let shape ← ofExcept (applyView types (owners.map Prod.fst) ty roles)
          -- The symbol table currently stores fixed reference selections only.
          if shape.components.any (fun (_, part) => part matches .bits _) then
            throw (ty.error "seed cannot install a view with mutable slots")
          let mut grants := []
          for (role, allocates) in owners do
            if allocates then
              unless hasViewTarget shape role.text (writable := true) do
                throw (role.error "allocating view owner needs a writable target")
              grants := role.text :: grants
          pure (.lexical shape grants)
      let slot := SymbolSlot.mk symbol contract
      all := (sym.text, slot) :: all
      if publicName then visible := (sym.text, slot) :: visible
    types := (name.text, .cap cap all) :: types
    publicCaps := (name.text, Fact.cap cap visible) :: publicCaps

  -- Parameter and result contracts use the completed type table. No body participates.
  let mut publicMethods := []
  let mut privateCalls := []
  let mut bindings := types
  let mut definitions := []
  let mut localSymbols := []
  for (name, params, result, binders) in procedures do
    if (bindings.lookup name.text).isSome then throw (name.error "duplicate symbol")
    let contract ← ofExcept (procedureContract types params result binders)
    let link ← fresh next
    let family : ProcedureFamily := { link := ← fresh next }
    localSymbols := link :: localSymbols
    bindings := (name.text, .procedure { link, name := name.text, contract, family := some family }) :: bindings
  for (head, actual, borrowed, fn) in viewBodies do
    let some (.viewHead family) := bindings.lookup head.text | throw (head.error "expected a view operation head")
    unless selected.imports.contains head.text || viewHeads.any (fun h => h.1.text == head.text) do
      throw (head.error "implementing a selected head requires import")
    -- Index by the view link only for a uniform implementation. Every
    -- declared slot must use the bound owner, independently of the input.
    let roles := borrowed.toList
    let shape ← ofExcept (applyView types roles actual roles)
    let (writable, input, role) ← ofExcept (viewContract types actual fn roles)
    unless fn.name.text == family.name && writable == family.writable && input.sameType family.input do
      throw (fn.name.error "incompatible view operation")
    let params := [Formal.lexical shape writable, .borrow input role false, .bits .word]
    let sig := Signature.mk .function (← fresh next) params [] none [] [] [] false none (some family.toViewContract) []
    definitions := (fn, sig) :: definitions
    bindings ← ofExcept (combineViews head { family with implementations := [(shape.link, sig)] } bindings)
  ofExcept (unique (receivers.map (·.name)))
  ofExcept (unique (factories.map (·.receiver)))
  ofExcept (unique (calls.map (·.receiver)))
  for (head, cap, op, ty, args, owner) in implementations.reverse do
    let some (.knowhow f) := bindings.lookup head.text | throw (head.error "expected a knowhow")
    unless selected.imports.contains head.text do throw (head.error "implementing a selected head requires import")
    let some (.cap contract _) := bindings.lookup cap.text | throw (cap.error "expected a cap")
    let matchesCap := fun (name : Token) => match bindings.lookup name.text with
      | some (.cap actual _) => actual.link == contract.link
      | _ => false
    unless op.name.text == f.name && (← ofExcept (equation matchesCap op)) == f.equation &&
        op.output.owner.text == owner.text do throw (op.name.error "incompatible implementation")
    let some decl := receivers.find? (·.name.text == ty.text) | throw (ty.error "unknown receiver")
    let some ctor := factories.find? (·.receiver.text == ty.text) | throw (ty.error "missing constructor")
    let some app := calls.find? (·.receiver.text == ty.text) | throw (ty.error "missing call method")
    let (build, fn, sig) ← buildReceiver next contract matchesCap op f.equation args decl ctor app
    definitions := (fn, sig) :: definitions
    if let some prior := bindings.lookup op.name.text then
      let .operation g := prior | throw (op.name.error "conflicting operation")
      unless g.operation == f.operation do
        throw (op.name.error "conflicting operation")
    else bindings := (op.name.text, .operation f) :: bindings
    bindings ← ofExcept (combineFamily head { f with implementations := [build] } bindings)
    publish := head :: op.name :: publish
  for name in receivers.map (·.name) ++ factories.map (·.receiver) ++ calls.map (·.receiver) do
    unless implementations.any (fun (_,_,_,ty,_,_) => ty.text == name.text) do
      throw (name.error "unsupported independent generic receiver")
  let mut families : List (String × Bool × List Signature) := []
  for (fn, publicHead) in functions do
    let owners := fn.owners.map Prod.fst
    ofExcept (unique (fn.params.map Prod.fst))
    if let some header := fn.constructorHeader then
      let ty ← ofExcept (layout types fn.name)
      let .record shape := ty | throw (fn.name.error "expected a product")
      unless namedType ty && records.any (fun (_, id, _, _, _) => id == shape.link) &&
          shape.fields.all (·.kind matches .bits ..) do
        throw (fn.name.error "expected a local product with scalar fields")
      let ctor ← ofExcept (productConstructor types ty (← fresh next) fn header)
      if !publicHead then privateCalls := ctor.signature.link :: privateCalls
      bindings ← ofExcept (bindings.mapM fun (key, fact) => do
        if let .type other members := fact then
          if other.sameType ty then
            if members.ctor.isSome then throw (fn.name.error "duplicate product constructor")
            return (key, .type other { members with ctor := some ctor })
        return (key, fact))
      definitions := (fn, ctor.signature) :: definitions
      continue
    ofExcept (unique (fn.parameters ++ owners))
    if !fn.parameters.isEmpty && (fn.receiver.isSome || fn.requirement) then
      throw (fn.name.error "seed expects a free generic callable")
    -- Only declared slots participate in positional matching.
    let slots ← fn.binders.filterMapM fun
      | .parameter name => do
        let key ← typeParameter next name
        -- constrainedFormal checks the single demanded view and its binder below.
        let slot := if fn.demands.isEmpty then GenericSlot.parameter key else .viewParameter key
        return some (name.text, slot)
      | .owner name _ => pure (some (name.text, .owner))
      | .demand .. | .receiverOwner .. => pure none
    let parameters := typeSlots slots
    let localTypes := withParameters types parameters
    ofExcept (unique (fn.fields.map Prod.fst))
    let fields ← fn.fields.mapM fun (label, ty) => do
      match scalarType? localTypes ty with
      | some .word => return (label.text, ValueType.word)
      | some (.brand id) => return (label.text, ValueType.brand id)
      | _ => throw (ty.error "expected UInt64 or a numeric brand on UInt64")
    let params ← if fn.demands.isEmpty then
        ofExcept (fn.params.zipIdx.mapM fun ((label, ty), i) => do
          let .locationDefault t call context := ty
            | return ← formal localTypes owners ty (fn.receiver.isSome && i == 0)
          unless fn.kind == .procedure && fn.rule.isNone &&
              !fn.native && !fn.requirement && i + 1 == fn.params.length do
            throw (call.error "seed needs a trailing procedure default")
          if let some receiver := fn.receiver then
            unless (← layout localTypes receiver) matches .record _ do
              throw (receiver.error "seed needs a record method for a location default")
          if owners.any (·.text == "static") then throw (t.error "expected the static image owner")
          let some (.sourceLocation uuid) := localTypes.lookup call.text
            | throw (call.error "seed needs the source_location intrinsic")
          unless (← layout localTypes t).sameType (.location uuid) do
            throw (t.error "expected SourceLocation")
          let site : LocationSite ← match context with
            | .caller => pure (if fn.receiver.isSome then .receiver else .callee)
            | .definition => do
              if (fn.params.take i).any (·.1.text == call.text) then
                throw (call.error "seed needs an unshadowed source_location intrinsic")
              pure (.definition call)
          return .staticInput (.locationDefault ⟨label.text, uuid, site⟩))
      else pure [← ofExcept (constrainedFormal localTypes fn parameters)]
    for (n, input) in fn.params do
      if fn.native && (input matches .lexical ..) then
        throw (n.error "seed does not lend views to C")
    if let some ty := fn.raises then
      ofExcept (requireIOException ty (localTypes.lookup ty.text))
      unless fn.kind == .procedure && !fn.requirement do
        throw (fn.name.error "expected a checked procedure definition")
      if fn.receiver.isSome && (fn.native || !(fn.single matches some (.borrow ..))) then
        throw (fn.name.error "seed expects a CoD procedure method returning a reference")
    if fn.native then
      unless !publicHead && fn.raises.isSome && fn.owners.all (fun o => !o.2) && parameters.isEmpty do
        throw (fn.name.error "expected a private checked C procedure borrowing its inputs")
    let allocators ← ofExcept (allocationInputs fn params)
    let symbolic := fn.receiver.isNone && fn.name.text.startsWith "@"
    let single ← ofExcept (fn.single.mapM fun result => do
      if symbolic then
        let .named ty [] := result | throw (fn.name.error "expected a UInt64 result")
        return ← procedureResult localTypes ty
      match result with
      | .bottom => return .bottom
      | .region t =>
        let .region roots ← layout localTypes t | throw (t.error "expected a region schema")
        return Single.region roots
      | .pointer t o writable =>
        unless owners.any (·.text == o.text) do throw (o.error "undeclared result owner")
        let ty ← layout localTypes t
        if ty.target?.isNone then throw (t.error "expected a stored target")
        return .pointer ty o.text writable
      | .borrow t o writable =>
        unless owners.any (·.text == o.text) do throw (o.error "undeclared result owner")
        let ty ← layout localTypes t
        return .borrow ty o.text writable
      | .byValue t => bitsResult localTypes t true
      | .named t args =>
        -- An owner-free view has no brackets to distinguish it from a bits result.
        if !args.isEmpty || (localTypes.lookup t.text matches some (.lexical ..)) then
          return .lexical (← applyView localTypes owners t args)
        bitsResult localTypes t false)
    let rule ← fn.rule.mapM fun
      | .plain => do
        unless parameters.isEmpty && owners.isEmpty && (params matches [] | [.bits _]) &&
            (single matches some (.bits _)) do
          throw (fn.name.error "seed expects a bits function with zero or one bits input")
        pure FunctorHead.plain
      | .qualified name => do
        let some (.cap cap _) := types.lookup name.text | throw (name.error "expected a cap")
        unless params.isEmpty do
          let [.bits kind] := params | throw (fn.name.error "expected one scalar rule input")
          unless kind.actionScalar?.isSome do
            throw (fn.name.error "expected bool, UInt64 or a UInt64 brand")
        pure (.qualified (fn.name, cap))
    let inputNames := if fn.receiver.isNone && !symbolic then fn.params.map (·.1.text) else []
    let sig := Signature.mk fn.kind (← fresh next) params fields single
      allocators [] slots fn.raises.isSome rule none inputNames
    if fn.requirement then
      if fn.receiver.isNone || (!sig.rendererRequirement && sig.pieceType.isNone) then
        throw (fn.name.error "unsupported bodyless declaration")
    else definitions := (fn, sig) :: definitions
    if symbolic then
      let some (.procedure symbol) := bindings.lookup fn.name.text
        | throw (fn.name.error "expected a declared procedure symbol")
      unless localSymbols.contains symbol.link do
        throw (fn.name.error "seed cannot extend a selected procedure symbol")
      let some family := symbol.family | throw (fn.name.error "expected a procedure family")
      unless symbol.contract matches .niladicWord do
        throw (fn.name.error "seed cannot implement an open procedure contract")
      if family.method.isSome then throw (fn.name.error "duplicate symbolic method")
      unless fn.kind == .procedure && params.isEmpty && fn.binders.isEmpty && !sig.throwsIO &&
          rule.isNone && !fn.native && single.isSome do
        throw (fn.name.error "incompatible symbolic procedure method")
      if publicHead then publish := fn.name :: publish
      let fact := Fact.procedure { symbol with
        incoming := [sig.link], family := some { family with method := some sig } }
      bindings := (fn.name.text, fact) :: bindings.filter (·.1 != fn.name.text)
    else if rule.isSome then
      let key := fn.name.text
      if (bindings.lookup key).isSome || (families.lookup key).isSome then
        throw (fn.name.error "duplicate name")
      if publicHead then publish := fn.name :: publish
      bindings := (key, .owned sig) :: bindings
    else if let (some receiver, .lexical shape _ :: _) := (fn.receiver, params) then
      unless views.any (fun (name, _, _) => name.text == receiver.text) do
        throw (receiver.error "seed expects a locally declared view receiver")
      if publicHead then publicMethods := (shape.link, fn.name.text) :: publicMethods
      bindings ← ofExcept (bindings.mapM fun (key, fact) => do
        if let .lexical roles other methods := fact then
          if shape.link == other.link then
            return (key, .lexical roles other (← addMethod fn.name fn.name.text sig methods))
        return (key, fact))
    else if let some receiver := fn.receiver then
      unless publicHead || fn.name.text == "()" do throw (fn.name.error "seed expects a public method")
      let ty ← ofExcept (layout types receiver)
      if fn.name.text.startsWith "@" then
        unless single matches some (.bits _) do throw (fn.name.error "expected a bits accessor result")
        let key := (fn.name.text.drop 1).toString
        let stored ← match ty with
          | .array .. => pure (key == "size")
          | .record _ => pure (ty.field? key).isSome
          | _ => throw (receiver.error "expected an array or record receiver")
        if stored then throw (fn.name.error "accessor conflicts with a stored member")
      if fn.requirement != (ty matches .contract _) then
        throw (receiver.error "only a contract declares bodyless methods")
      ofExcept (selected.checkExtension receiver ty)
      if !publicHead then
        if namedType ty then
          privateCalls := sig.link :: privateCalls
        else if publish.any (fun name => match types.lookup name.text with
            | some (.type other _) => ty.sameType other
            | _ => false) then
          throw (fn.name.error "private call operator on a published type is unsupported")
      bindings ← ofExcept (bindings.mapM fun (key, fact) => do
        if let .type other members := fact then
          if other.sameType ty then
            let heads ← addMethod fn.name fn.name.text sig members.methods
            return (key, .type other { members with methods := heads })
        return (key, fact))
    else if let some (.catalog op methods) := bindings.lookup fn.name.text then
      unless selected.imports.contains fn.name.text do
        throw (fn.name.error "extending a selected operator requires import")
      let extended ← ofExcept (extendOperator fn sig methods)
      bindings := (fn.name.text, .catalog op extended) :: bindings.filter (·.1 != fn.name.text)
      if publicHead then publish := fn.name :: publish
    else
      if (bindings.lookup fn.name.text).isSome then throw (fn.name.error "duplicate name")
      let key := fn.name.text
      let heads ← match families.lookup key with
        | none => do
          if publicHead then publish := fn.name :: publish
          pure []
        | some (visible, prior) => do
          if publicHead && !visible then publish := fn.name :: publish
          for head in prior do
            if head.locationDefault?.isSome || sig.locationDefault?.isSome then
              throw (fn.name.error "seed needs a single head for a location default")
            if head.params.length != sig.params.length then continue
            if distinguishedByHere head.params sig.params then continue
            if (head.params.zip sig.params).any (fun (a, b) =>
                a.readonlyRecord?.any fun x => b.readonlyRecord?.any (· != x)) then continue
            if (head.params.zip sig.params).any (fun (a, b) =>
                a.expectsArray.any fun x => b.expectsArray.any (· != x)) then continue
            if let some a := head.unaryInput then
              if let some b := sig.unaryInput then
                unless a.sameType b do continue
            throw (fn.name.error "seed does not resolve overlapping callable inputs")
          pure prior
      let visible := publicHead || (families.lookup key).any (·.1)
      families := (key, visible, sig :: heads) :: families.filter (·.1 != key)

  for (key, _, heads) in families do
    bindings := (key, .family heads) :: bindings

  for (name, parent) in conformances do
    ofExcept (checkConformance bindings name parent)

  for (symbol, ty) in handleSymbols do
    if (bindings.lookup symbol.text).isSome then throw (symbol.error "duplicate symbol")
    let some (.handle id _) := types.lookup ty.text | throw (ty.error "expected a native handle type")
    let slot := SymbolSlot.mk ⟨← fresh next, symbol.text⟩ (.handle id)
    bindings := (symbol.text, .variable slot) :: bindings
  for (symbol, ty) in variables do
    if (bindings.lookup symbol.text).isSome then throw (symbol.error "duplicate symbol")
    let slot := SymbolSlot.mk ⟨← fresh next, symbol.text⟩ (← ofExcept (bitsSymbol ty (types.lookup ty.text)))
    bindings := (symbol.text, .variable slot) :: bindings
  for (symbol, target) in references do
    if (bindings.lookup symbol.text).isSome then throw (symbol.error "duplicate symbol")
    let ty := target.ty
    let resolved := bindings.lookup ty.text
    let origin := SymbolRef.mk (← fresh next) symbol.text
    if let some (.type (.contract id) members) := resolved then
      unless target.writable && target.allocates do
        throw (ty.error "seed needs a writable writer with allocation authority")
      unless members.methods.all (fun (_, head) => head.pieceType.isSome) do
        throw (ty.error "expected writer methods")
      bindings := (symbol.text, .writer ⟨origin, id, members.methods⟩) :: bindings
    else
      let contract ← ofExcept (scalarReference target resolved)
      bindings := (symbol.text, .variable ⟨origin, contract⟩) :: bindings
  -- The body environment keeps private methods. Even a parent allowed
  -- to name the record gets only marked families on the defining type.
  -- A selected record already carries the available surface.
  let accessible : Bindings := bindings.filterMap fun (key, fact) =>
    match fact with
    | .family _ | .unaryContract _ => some (key, fact)
    | .type ty surface => do
      guard (namedType ty)
      -- A private constructor or call operator belongs only to this body environment,
      -- including when the parent selects a second spelling of the type.
      let methods := surface.methods.filter fun (_, head) => !privateCalls.contains head.link
      let ctor := surface.ctor.filter fun c => !privateCalls.contains c.signature.link
      return (key, .type ty { surface with methods, ctor })
    | .lexical roles shape methods =>
      let members := if views.any (fun (n, _, _) => n.text == key) then
          methods.filter fun (label, _) => publicMethods.contains (shape.link, label)
        else methods
      some (key, .lexical roles shape members)
    | _ => none
  for (name, kind) in symbolMarks do
    let some fact := bindings.lookup name.text | throw (name.error "unknown publication")
    ofExcept (checkSymbolKind name kind fact)
    publish := name :: publish
  let mut exports := intrinsic
  for name in publish.reverse do
    let some fact := bindings.lookup name.text | throw (name.error "unknown publication")
    if fact matches .prefixValue then throw (name.error "seed needs private prefix values")
    if fact matches .handle .. then throw (name.error "seed needs private handles")
    if let .variable slot := fact then
      if slot.contract matches .handle .. then throw (name.error "seed needs private handle symbols")
    let exposed := (publicCaps.lookup name.text <|> publicTemplates.lookup name.text <|>
      accessible.lookup name.text).getD fact
    let exposed := match exposed with
      | .viewHead f => if privateOperations.contains f.operation then .viewHead { f with callable := false } else exposed
      | _ => exposed
    exports := (name.text, slotBehavior accessible exposed) :: exports
  -- Private constructors belong only to the defining body environment.
  let localRows := bindings.map fun (key, fact) => (key, slotBehavior bindings fact)
  return (⟨localRows, definitions, templates.reverse, products.reverse⟩, ⟨exports, qualifiedOnly⟩, accessible, sums.reverse)

private def sameDeclaration (a b : Fact) : Bool :=
  match a, b with
  | .template a _, .template b _ => a.map Prod.fst == b.map Prod.fst
  | .viewHead a, .viewHead b => a.head == b.head
  | .knowhow a, .knowhow b | .operation a, .operation b => a.head == b.head
  | .unaryContract a, .unaryContract b => a == b
  | .schema a _, .schema b _ => a.link == b.link
  | .cap a _, .cap b _ => a.link == b.link
  | .lexical _ x _, .lexical _ y _ => x.link == y.link
  | .variable x, .variable y => x.link == y.link
  | .procedure x, .procedure y => x.link == y.link
  | .writer x, .writer y => x.link == y.link
  | .owned f, .owned g => f.link == g.link
  | .family fs, .family gs => fs.map (·.link) == gs.map (·.link)
  | .type t _, .type u _ => t.sameType u
  | .constructor a i, .constructor b j => a.link == b.link && i == j
  | .storedConstructor a i, .storedConstructor b j => a.link == b.link && i == j
  | .hostPrint x, .hostPrint y => x.link == y.link
  | .sourceLocation x, .sourceLocation y => x.link == y.link
  | .arguments, .arguments | .hostExit, .hostExit => true
  | .exceptionType a, .exceptionType b => a == b
  | .utf8Slice, .utf8Slice | .appendSpan, .appendSpan
  | .builderStorage, .builderStorage | .appendUtf8, .appendUtf8
  | .decodeUtf8, .decodeUtf8 | .utf8Byte, .utf8Byte | .utf8Size, .utf8Size => true
  | _, _ => false

private def incorporate (visible : Bindings) (t : Token) (fact : Fact) : Except String Bindings := do
  let existing := visible.lookup t.text
  if let (.catalog op additions, some (.catalog prior methods)) := (fact, existing) then
    unless op == prior do throw (t.error "conflicting operator families")
    let mut merged := methods
    for (inputs, method) in additions do
      merged ← addBrandMethod t merged inputs method
    return (t.text, .catalog op merged) :: visible.filter (·.1 != t.text)
  let rows ← match existing with
    | some old => do
      unless sameDeclaration old fact do throw (t.error "conflicting selections")
      pure visible
    | none => pure ((t.text, fact) :: visible)
  match fact with
  | .procedure symbol =>
    -- Combine only the receiving world's selections. An identity-only
    -- spelling can arrive before or after the method under another name.
    let prior := visible.findSome? fun (_, f) => match f with
      | .procedure p => if p.link == symbol.link then p.family else none
      | _ => none
    -- Only the defining module contributes a body in this subset.
    let family := Fact.procedure { symbol with family := prior <|> symbol.family }
    return rows.map fun (key, f) => match f with
      | .procedure p => (key, if p.link == symbol.link then family else f)
      | _ => (key, f)
  | .viewHead f => return ← combineViews t f rows
  | .operation f | .knowhow f => return ← combineFamily t f rows
  | _ => pure ()
  let .type ty additions := fact | return rows
  -- Combine with the existing view once, then share it through every spelling.
  let some prior := typeView? visible ty | return rows
  let mut heads := prior.methods
  for (name, sig) in additions.methods do
    heads ← addMethod t name sig heads
  -- Only the declaring product contributes a constructor in this subset.
  let merged : TypeView := {
    ctor := prior.ctor <|> additions.ctor
    methods := heads
    contracts := (prior.contracts ++ additions.contracts).eraseDups
  }
  return rows.map fun (key, row) => match row with
    | .type other _ => (key, if other.sameType ty then .type ty merged else row)
    | _ => (key, row)

-- Only local selections are input to declaration formation. Direct
-- publications travel separately to the completed public table.
private def merge (output : SymbolRef) (earlier : Array (Publication × Bindings)) (uses : List Use) :
    Except String (Selections × List (Token × Fact)) := do
  let mut visible : Bindings := []
  let mut imports := []
  let mut forwarded := []
  for use in uses do
    let (published, selectors, mode, privateScope) ← match use with
      | .catalog item family mode =>
        pure (Publication.mk [(item.name.text, Fact.catalog family [])] [], [item], mode, [])
      | .earlier step names mode parent => do
        let some (facts, bindings) := earlier[step]? | throw "missing preceding publication"
        let scope := if parent && mode != .exportFrom then bindings else []
        pure (facts, names, mode, scope)
      | .output names => pure (Publication.mk [(output.name, Fact.hostPrint output)] [], names, .use, [])
      | .exceptions names => pure (Publication.mk standardExceptionBindings [], names, .use, [])
      | .textStorage names =>
        pure (Publication.mk [("utf8_slice", Fact.utf8Slice), ("try_append_utf8_span", Fact.appendSpan),
               ("Utf8BuilderStorage", Fact.builderStorage), ("append_utf8", Fact.appendUtf8),
               ("try_decode_utf8", Fact.decodeUtf8), ("utf8_byte", Fact.utf8Byte),
               ("utf8_size", Fact.utf8Size)] [], names, .use, [])
    for item in selectors do
      let t := item.name
      if published.qualifiedOnly.contains t.text then
        throw (t.error "seed requires a qualified view operation")
      -- A public homonym wins even when the subsequent use is ill-formed.
      let fact ← match published.bindings.lookup t.text with
        | some fact => pure fact
        | none => do
          unless t.isName do throw (t.error "no such exported name")
          let some fact := privateScope.lookup t.text | throw (t.error "no such exported name")
          pure fact
      if let some kind := item.kind then ofExcept (checkSymbolKind t kind fact)
      let fact := match fact, item.kind with
        | .procedure symbol, none => Fact.procedure { symbol with family := none }
        | _, _ => fact
      -- Receiving a named type by another name preserves its published
      -- requirements. It changes no parent's private selection rights.
      let named ← match fact with
        | .exceptionType _ | .unaryContract _ | .type (.contract _) _ | .type (.location _) _
        | .type (.record { backing := some _, .. }) _ => do
          checkTypeSpelling item.binding
          pure true
        | .lexical .. => pure true
        | .type ty _ => pure (namedType ty)
        | _ => pure false
      if named then
        unless item.binding.isIdentifier do throw (item.binding.error "expected a type name")
      else if fact matches .cap .. then
        -- The public member table travels with the original ceiling.
        -- Changing the receiving spelling introduces no new symbols.
        unless item.binding.isIdentifier do throw (item.binding.error "expected a cap name")
      else if item.rename.isSome && !(use matches .textStorage _) then
        unless fact matches .arguments | .sourceLocation _ | .hostExit | .family _ | .procedure _ | .variable _ | .writer _ | .hostPrint _ do
          throw (item.binding.error "seed renames only globals, symbols, caps, ordinary routine families, abstract types, enums, plain products and lexical records")
      if mode == .exportFrom then
        unless named || (fact matches .arguments | .sourceLocation _ | .hostExit | .procedure _ | .variable _ | .writer _ | .hostPrint _ | .cap .. | .family _ | .viewHead _) do
          throw (t.error "seed forwards only globals, symbols, caps, ordinary routines, view operation heads, abstract types, enums, plain products and lexical records")
        forwarded := (item.binding, fact) :: forwarded
        continue
      if mode == .extend || mode == .exportImport then imports := item.binding.text :: imports
      visible ← incorporate visible item.binding fact
      for member in item.members do
        let ctor ← match fact with
          | .type (.sum shape) _ => do
            let some tag := shape.variants.findIdx? (·.name == member.text)
              | throw (member.error "unknown constructor")
            pure (Fact.constructor shape tag)
          | .type (.storedSum shape) _ => do
            let some tag := shape.variants.findIdx? (·.1 == member.text)
              | throw (member.error "unknown constructor")
            pure (.storedConstructor shape tag)
          | _ => throw (t.error "expected a sum type")
        visible ← incorporate visible member ctor
  return (⟨visible, imports⟩, forwarded.reverse)

private def publish (surface : Publication) (forwarded : List (Token × Fact)) :
    Except String Publication := do
  let mut names := surface.bindings
  for (site, fact) in forwarded do
    names ← incorporate names site fact
  return { surface with bindings := names }

private def assemble (libraries : Array Library) (uses : List Use) (marks : List Token)
    (cmds : List Command) :
    Build σ Program := do
  let next ← ST.mkRef 0
  let output : SymbolRef := ⟨← fresh next, "@print"⟩
  let mut writers : List Writer := []
  let mut slots : List SymbolSlot := []
  let mut records : List LexicalRecord := []
  let mut products := []
  let mut sums := []
  let mut earlier := #[]
  let mut work := #[]
  let mut procedures := []
  for lib in libraries do
    let (selected, forwarded) ← ofExcept (merge output earlier lib.uses)
    let (localBodies, published, accessible, shapes) ←
      collect next selected lib.declarations lib.intrinsic lib.initializers
    work := work.push (localBodies, lib.initializers)
    products := products ++ localBodies.products
    for (_, fact) in localBodies.bindings do
      if let .procedure symbol := fact then
        unless procedures.any (fun (s : ProcedureSymbol) => s.link == symbol.link) do
          procedures := symbol :: procedures
      if let .lexical _ shape _ := fact then
        unless records.any (·.link == shape.link) do records := shape :: records
      let selectedSlots := match fact with
        | .cap _ members => members.map Prod.snd
        | .variable slot => [slot]
        | _ => []
      for slot in selectedSlots do
        unless slots.any (·.link == slot.link) do slots := slot :: slots
      if let .writer writer := fact then
        unless writers.any (·.link == writer.link) do writers := writer :: writers
    sums := sums ++ shapes
    earlier := earlier.push (← ofExcept (publish published forwarded), accessible)
  -- Keep the defining environments live while checking their consumers.
  let mut definitions := []
  let mut initializers := #[]
  let mut usesArguments := false
  let mut needs := []
  for (localBodies, commands) in work do
    let (bodies, steps, demands, launch) ← withWorld localBodies.bindings fun view => do
      let bodies ← localBodies.functions.mapM fun (fn, sig) => Select.definition view fn sig
      return (bodies, ← Select.dependency view commands)
    usesArguments := usesArguments || launch || bodies.any (·.usesArguments)
    definitions := definitions ++ bodies
    if !steps.isEmpty then
      initializers := initializers.push (Step.scope .empty steps)
    -- Selection prepends demands. Supply checks the reverse list.
    needs := demands ++ needs
  let (entryScope, forwarded) ← ofExcept (merge output earlier uses)
  -- Libraries apply export import marks during declaration collection. An
  -- entry has no declarations, so its marks select directly from local scope.
  let published := entryScope.visible.filter fun (name, _) => marks.any (·.text == name)
  discard <| ofExcept (publish ⟨published, []⟩ forwarded)
  let (entry, demands, launch) ← withWorld entryScope.visible fun view => Select.entry view cmds
  let variables := writers.map Writer.toSymbolRef ++ slots.map SymbolSlot.toSymbolRef
  let selected := entryScope.visible.filterMap fun (_, fact) => match fact with
    | .procedure symbol => some symbol
    | _ => none
  let (actions, plans, startup) ← ofExcept
    (checkSupply definitions output variables (procedures.map (·.toSymbolRef)) slots selected (demands ++ needs))
  let entry := (startup.map Step.activate).toArray ++ initializers ++ entry
  let handlers := procedures.filterMap fun s => match s.contract with
    | .niladicWord => some (s.link, plans.lookup s.link)
    | .openPair .. => none
  return ⟨actions, handlers, slots, writers, records, products, sums, definitions, entry, usesArguments || launch⟩

def translate (libraries : Array Library) (uses : List Use) (marks : List Token)
    (cmds : List Command) :
    Except String Program :=
  runST fun _ => (assemble libraries uses marks cmds).run

end Seed.Form
