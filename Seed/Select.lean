import Seed.Syntax
import Seed.Code

namespace Seed

structure View (X : Type) where
  find : String → Option X
  receiver : Layout → Option X
  record : Link → Option X
  typeName : Link → Option String
  evidence : ViewContract → Option X
  read : X → Fact
  slots : List (String × GenericSlot) := []

namespace Select

private def lookup (view : View X) (key : String) : Option Fact :=
  match view.slots.lookup key with
  | some (.parameter id) => some (.type (.parameter id) {})
  | some (.viewParameter _) => none
  | _ => (view.find key).map view.read

private def selected (view : View X) (name : Token) : Except String Fact := do
  let some fact := lookup view name.text | throw (name.error "no selected declaration")
  return fact

private def resolve (view : View X) (name : Token) : Except String Fact := do
  let fact ← selected view name
  if fact matches .template .. then throw (name.error "unsupported generic instantiation")
  return fact

private structure ViewLoan where
  identity : Link
  place : ViewPlace
  writable : Bool
  components : List (String × ViewPart (ViewTarget Owner))

-- The role and access travel through a capture. Project the field from
-- this invocation's place only when the body actually needs the loan.
private def ViewLoan.field (record : ViewLoan) (i : Nat) (t : ViewTarget Owner) : Loan :=
  ⟨t.layout, t.owner, t.writable, .viewField record.place i⟩

private inductive Binding where
  | ownedRegion (controller : Nat) (roots : RecordShape) (root : Nat)
  | handle (identity : Link) (id : Nat)
  | caught
  | action (value : Action)
  | outerAction (value : Action)
  | lexical (record : ViewLoan)
  | constrained (query : ConstrainedView) (index : Nat)
  | observer (source : Callback) (contract : HereContract)
  | outerView (record : ViewLoan)
  | outerBits (value : Value) (home : Option Nat)
  | outerCallback (source : Callback) (contract : HereContract)
  | outer (kind : SlotKind) (slot : Slot)
  | outerLoan (loan : Loan)
  | outerRequired (layout : Layout) (slot : StoredRef)
  | outerPointer (selection : StoredRef) (fixed : Bool)
  | unsupportedCapture
  | bits (value : Value) (home : Option Nat)
  | slot (kind : ValueType) (target : Slot)
  | predicate (input : ValueType) (target : Predicate)
  | loan (ref : Loan)
  | required (layout : Layout) (slot : StoredRef)
  | pointer (ref : StoredRef) (fixed : Bool)

-- Calling a named data receiver uses the same member selection and
-- receiver preparation as writing a method. Do not pack it as an action.
private def Binding.dataReceiver : Binding → Bool
  | .loan l => (l.layout matches .record _)
  | .required (.record _) _ => true
  | _ => false

private abbrev Env := List (String × Binding)

-- A full here body owns its completion. A grouping body can
-- instead deliver to the supplying activation, even through another group.
private inductive Destination where
  | unavailable
  | localVoid
  | outwardVoid
  | localValue (kind : ValueType)
  | outwardValue (kind : ValueType)

private inductive Association where
  | reference (owner : Owner)
  | view (roles : List (String × Owner))
  | payload (owner : PayloadOwner)

-- A throws clause lets an ordinary failure escape to the caller.
-- It cannot cover a checked failure left by the deferred pass.
private inductive IOPropagation where
  | unavailable | caller | deferred
  | supplier (used : Bool)
  | catching (label : Nat) (used : Bool)

private structure Context where
  caller : CallableKind := .procedure
  propagation : IOPropagation := .unavailable
  ownsHandle : Bool := false
  supplied : List Link := []
  associations : List (Link × Association) := []
  -- Only enclosing bodies can contribute saved loans. Dynamic reads at
  -- invocation or cleanup need independent incoming role facts.
  depth : Nat := 0
  demands : List Demand := []
  destination : Destination := .unavailable
  inObserver : Bool := false
  scopeId : Option Nat := none
  -- Only controllers declared in this function are directly addressable.
  -- A new observer starts with none, even when it shares a lexical owner.
  localScopes : List Nat := []
  needsBacking : Bool := false
  usesArguments : Bool := false
  supplier : Option Link := none
  observers : Array HereBody := #[]
  captures : Array (Token × SlotKind) := #[]
  saved : Array Token := #[]
  capturedActions : Array Token := #[]
  capturedCallbacks : Array Token := #[]
  drain : Option (Array Step) := none
  capturedLoans : Array Token := #[]
  capturedRoles : Array Owner := #[]
  ownerParameters : List (Token × Bool) := []
  allocators : List (String × Backing) := []
  next : Nat := 0
  steps : Array Step := #[]

private abbrev Build := StateT Context (Except String)

private def localType (view : View X) (name : Token) (args : List Token) : Build Layout := do
  ofExcept (resolveType (lookup view) name args)

private def nodeType (view : View X) (site : Token) (id : Link) : Build Layout := do
  for (_, slot) in view.slots do
    if let .parameter key := slot then
      if key == id then return .parameter id
  let some row := view.record id | throw (site.error "no visible record for a node type")
  let .type layout _ := view.read row | throw (site.error "expected a record")
  return layout

private def emit (step : Step) : Build Unit :=
  modify fun s => { s with steps := s.steps.push step }

private def nextId : Build Nat := do
  let id := (← get).next
  modify fun s => { s with next := id + 1 }
  return id

private def fresh (make : Nat → Step) : Build Nat := do
  let id ← nextId
  emit (make id)
  return id

private def nested (work : Build α) : Build (α × Array Step) := do
  let outer ← get
  modify fun s => { s with steps := #[] }
  let result ← work
  let steps := (← get).steps
  modify fun s =>
    { s with
      steps := outer.steps, supplied := outer.supplied, scopeId := outer.scopeId
      localScopes := outer.localScopes
      associations := outer.associations, depth := outer.depth, destination := outer.destination }
  return (result, steps)

-- A branch or group contributes its locals to the surrounding scope.
-- A full body, including a callback, has its own declarations.
private def scopedSteps (destination : Destination) (storage : Nat → ScopeStorage)
    (work : Build Unit) : Build (ScopeStorage × Array Step) := do
  let enclosing := (← get).needsBacking
  let owner ← nextId
  let block ← nested do
    modify fun s =>
      { s with scopeId := some owner, localScopes := owner :: s.localScopes
               destination, needsBacking := false }
    work
    return if (← get).needsBacking then storage owner else .empty
  modify fun s => { s with needsBacking := enclosing }
  return block

private def bind (env : Env) (name : Token) (arg : Binding) : Build Env := do
  if (env.lookup name.text).isSome then throw (name.error "duplicate binding")
  return (name.text, arg) :: env

private def localHome : Build (Option Nat) := do
  let home := (← get).scopeId
  if home.isSome then modify fun s => { s with needsBacking := true }
  return home

private def automaticSlot (id : Nat) : Option Nat → Slot
  | none => .localVal id .here
  | some owner => .scoped id owner (.scope owner)

-- A captured word can meet another argument at a repeated receiver
-- owner. Keep the declaring scope even for an immutable operand.
private def localBits (v : Value) : Build Binding := do
  let home ← if v.kind == .word then localHome else pure none
  return .bits v home

private def bindSlot (env : Env) (n : Token) (kind : ValueType) (id : Nat) : Build Env := do
  bind env n (.slot kind (automaticSlot id (← localHome)))

private def bindVal (env : Env) (n : Token) (v : Value) : Build Env := do
  bindSlot env n v.kind (← fresh fun i => .localVal i v)

private def saveIndex (n : Token) : Build Nat := do
  let saved := (← get).saved
  if let some i := saved.findIdx? (·.text == n.text) then return i
  modify fun s => { s with saved := saved.push n }
  return saved.size

/-- Keep live automatic slots distinct from stable owner-relative targets. -/
private def localBinding (env : Env) (n : Token) : Build (Option Binding) := do
  -- An ordinary use of the region selects its root. Capturing that
  -- reference and capturing the allocation controller are independent.
  let binding ← match env.lookup n.text with
    | some (.ownedRegion controller roots id) => do
      let root : Loan := ⟨.record roots, .region controller, true, .temporary id⟩
      pure (some (if (← get).inObserver then Binding.outerLoan root else Binding.loan root))
    | other => pure other
  if binding matches some .caught then throw (n.error "seed does not inspect exception objects")
  if binding matches some .unsupportedCapture then
    throw (n.error "unsupported capture in here body")
  if let some (.outerPointer p fixed) := binding then
    return some (.pointer { p with operand := .capturedPointer (← saveIndex n) fixed } fixed)
  if let some (.outerRequired layout p) := binding then
    return some (.required layout { p with operand := .capturedPointer (← saveIndex n) false })
  if let some (.outerLoan l) := binding then
    let refs := (← get).capturedLoans
    let i ← if let some i := refs.findIdx? (·.text == n.text) then pure i else do
      modify fun s => { s with capturedLoans := refs.push n }
      pure refs.size
    return some (.loan { l with operand := .captured i })
  if let some (.outerAction v) := binding then
    let values := (← get).capturedActions
    let i ← if let some i := values.findIdx? (·.text == n.text) then pure i else do
      modify fun s => { s with capturedActions := values.push n }
      pure values.size
    return some (.action { v with operand := .capturedAction i })
  if let some (.outerBits v home) := binding then
    return some (.bits ⟨v.kind, .capturedBits (← saveIndex n)⟩ home)
  if let some (.outerView record) := binding then
    let place := ViewPlace.captured (← saveIndex n) record.identity record.writable
    return some (.lexical { record with place })
  if let some (.outerCallback cb contract) := binding then
    let callbacks := (← get).capturedCallbacks
    let i ← if let some i := callbacks.findIdx? (·.text == n.text) then pure i else do
      modify fun s => { s with capturedCallbacks := callbacks.push n }
      pure callbacks.size
    return some (.observer (.captured i cb.formal) contract)
  let some (.outer kind slot) := binding | return binding
  let captures := (← get).captures
  let i ← if let some i := captures.findIdx? (·.1.text == n.text) then pure i else do
    modify fun s => { s with captures := captures.push (n, kind) }
    pure captures.size
  return some (.slot kind.valueType (.captured i kind slot.owner))

-- Inspect the producer of a value, call or borrow. Never use this
-- observation to turn a projected scalar back into a place.
private def operandOf : Expr → Expr
  | .group _ inner => operandOf inner
  | e => e

-- Inspect only the syntax and the lexical binding. Looking up a
-- capture through localBinding here would already prepare part of a call.
private def hereActual (env : Env) : Actual → Bool
  | .request _ | .labelled .. => false
  | .callback .. => true
  | .expression e => match operandOf e with
    | .atom t => (env.lookup t.text matches some (.observer ..) | some (.outerCallback ..))
    | _ => false

-- Read only declarations here. Capturing a loan, loading a field or
-- evaluating an earlier argument belongs to preparation after selection.
private def boundRecord? (env : Env) (e : Expr) : Option RecordShape := do
  let .atom name := operandOf e | none
  match ← env.lookup name.text with
  | .loan l | .outerLoan l =>
    let .record shape := l.layout | none
    return shape
  | .required (.record shape) _ | .outerRequired (.record shape) _
  | .ownedRegion _ shape _ => return shape
  | _ => none

private def recordInput? (env : Env) (arg : Actual) : Option Link := do
  let .expression e := arg | none
  let target ← match operandOf e with
    | .field parent name => do
      let base ← boundRecord? env parent
      let field ← (Layout.record base).field? name.text
      match field.kind with
      | .edge target { nullable := false, .. } _ => pure target
      | .embedded shape => pure shape.target
      | _ => none
    | _ => pure (← boundRecord? env e).target
  guard target.arguments.isEmpty
  return target.head

-- Only a typed name can supply this distinction. Neither the value
-- of a number nor the width of its representation identifies its type.
private def arrayActual? (env : Env) (arg : Actual) : Option Bool := do
  let .expression e := arg | none
  let .atom name := operandOf e | none
  match ← env.lookup name.text with
  | .loan l | .outerLoan l => if l.layout matches .array .. then some true else none
  | .required (.array ..) _ | .outerRequired (.array ..) _ => some true
  | .bits ⟨.word, _⟩ _ | .outerBits ⟨.word, _⟩ _
  | .slot .word _ | .outer (.lent (.word none _)) _ => some false
  | _ => none

/-- Each entry names the formal occupied by that written operand.
    The caller supplies the unique parameter names of one fixed head. -/
def bindFixedInputs (site : Token) (names : List String) (labels : List (Option Token))
    (defaultName : Option String := none) : Except String (List Nat) := do
  let mut used := []
  let mut displaced := false
  for label in labels, position in [:labels.length] do
    let slot ← match label with
      | some n => do
        let some i := names.findIdx? (· == n.text) | throw (n.error "unknown parameter")
        pure i
      | none => do
        if displaced then throw (site.error "expected an argument label")
        if position >= names.length then throw (site.error "extra argument")
        pure position
    if used.contains slot then throw ((label.getD site).error "duplicate argument")
    displaced := displaced || slot != position
    used := slot :: used
  if labels.length != names.length then
    for (name, i) in names.zipIdx do
      unless used.contains i || defaultName == some name do
        throw (site.error s!"missing argument '{name}'")
  return used.reverse

-- A permutation is needed only for labelled inputs. Always reorder after
-- preparation, including when a constructor supplies a hidden destination.
private def inFormalOrder (slots : List Nat) (saved : List α) : List α :=
  if slots.isEmpty then saved else
    ((slots.zip saved).mergeSort (fun a b => a.1 <= b.1)).map Prod.snd

private structure BoundCall where
  sig : Signature
  args : List Actual
  /-- Empty for a positional call. Otherwise index by written position. -/
  slots : List Nat := []

private def candidates (env : Env) (site : Token) (heads : List Signature) (args : List Actual)
    (inputs : Signature → List Formal := Signature.params) : Build (List BoundCall) := do
  let arity := args.length
  let labelled := args.any (· matches .labelled ..)
  let mut choices := []
  if labelled then
    -- A request occupies its named slot and participates in displacement,
    -- but supplies no operand. Only the trailing location has a default.
    let some supplied := args.mapM (fun
      | .expression e => some (Actual.expression e, none)
      | .labelled e name => some (.expression e, some name)
      | .request name => some (.request name, some name)
      | .callback .. => none) | return []
    let (written, labels) := supplied.unzip
    for head in heads do
      if head.inputNames.length != head.params.length then continue
      let location := head.locationDefault?.map (·.label)
      match bindFixedInputs site head.inputNames labels location with
      | .error reason => if heads.length == 1 then throw reason
      | .ok slots =>
        if written.any (fun a => match a with
            | .request n => location != some n.text
            | _ => false) then continue
        let (actuals, order) := ((written.zip slots).filter fun (a, _) => !(a matches .request _)).unzip
        choices := ({sig := head, args := actuals, slots := order} : BoundCall) :: choices
  else
    choices := heads.filterMap fun h => do
      let count := (inputs h).length
      guard (count == arity || (count == arity + 1 && h.locationDefault?.isSome))
      return { sig := h, args }
    unless choices matches _ :: _ :: _ do return choices
  let first :: _ := choices | return []
  -- Probe each candidate's own formal without evaluating any operand.
  let mut rows := choices.map fun choice => (choice, (inputs choice.sig).toArray)
  for arg in first.args, i in [:arity] do
    let formal := fun (row : BoundCall × Array Formal) => row.2[row.1.slots[i]?.getD i]?
    let expects := fun row => (formal row).bind Formal.expectsHere
    if rows.any (fun r => expects r == some true) &&
        rows.any (fun r => expects r == some false) then
      let body := hereActual env arg
      rows := rows.filter fun r => (expects r).all (· == body)
    if let some actual := recordInput? env arg then
      rows := rows.filter fun r => ((formal r).bind Formal.readonlyRecord?).all (· == actual)
    if let some actual := arrayActual? env arg then
      rows := rows.filter fun r => ((formal r).bind Formal.expectsArray).all (· == actual)
    if !labelled && rows.length <= 1 then break
  return rows.map Prod.fst

private def nulFree (text : String) : Bool := !text.contains '\x00'

-- Only a loan may widen. Declaration and witness identity stay exact.
private def acceptsInput (formal actual : Layout) : Bool :=
  formal.sameType actual || (formal.sameType .text && actual.sameType .cstring)

-- unaryInput and pieceType establish readonly inputs with no results.
-- For methods pieceType also fixes receiver access and allocation. Compare
-- owner positions, allowing different binder names but no additional roles.
private def sameTextContext (a b : Signature) : Bool :=
  a.kind == b.kind && !a.throwsIO && !b.throwsIO &&
  match a.params, b.params, a.slots, b.slots with
  | [.borrow _ s _], [.borrow _ t _], [(x, .owner)], [(y, .owner)] =>
    s == x && t == y && a.allocators.isEmpty && b.allocators.isEmpty
  | [.borrow r d _, .borrow _ s _], [.borrow q e _, .borrow _ t _],
      [(x, .owner), (y, .owner)], [(u, .owner), (v, .owner)] =>
    r.sameType q && (([d, s] == [x, y] && [e, t] == [u, v]) ||
                    ([s, d] == [x, y] && [t, e] == [u, v]))
  | _, _, _, _ => false

-- Only a known CString can prefer the stricter input. A literal may
-- satisfy both demands independently and still has no chosen type.
private def uniqueInput (name : Token) (role : String) (heads : List Signature)
    (input : Signature → Option Layout) (actuals : List Layout) : Build Signature := do
  let matchesInput := fun head => (input head).any fun ty => actuals.any (acceptsInput ty)
  let choices := heads.filter matchesInput
  if let ([.cstring], [a, b]) := (actuals, choices) then
    if sameTextContext a b then
      if let [exact] := choices.filter (fun h => (input h).any (·.sameType .cstring)) then
        return exact
  match choices with
  | [sig] => return sig
  | [] => throw (name.error s!"no matching {role} input")
  | _ => throw (name.error s!"seed needs a unique {role} input")

private def applicable (env : Env) (name : Token) (heads : List Signature) (args : List Actual)
    (unary : Option (Expr → Build (List Layout)) := none) : Build BoundCall := do
  let call ← match ← candidates env name heads args, unary with
    | [call], _ => pure call
    | choices@(first :: _ :: _), some input => do
      let [.expression arg] := first.args | throw (name.error "expected one input")
      let head ← uniqueInput name "callable" (choices.map (·.sig)) Signature.unaryInput (← input arg)
      pure { first with sig := head } -- Unary input has just one possible slot.
    | _, _ =>
      if let some (.labelled _ t) := args.find? (· matches .labelled ..) then
        throw (t.error "no unique callable for these labelled inputs")
      throw (name.error "no unique callable with this argument count")
  -- The chosen body receives the actuals. Every visible sibling still
  -- contributes incoming requirements in Supply.
  return { call with sig := { call.sig with family := heads.map (·.link) } }

private def directCall (view : View X) (env : Env) (name : Token) (args : List Actual) : Build BoundCall := do
  if (← localBinding env name).isSome then throw (name.error "expected a declared callable")
  let some heads := (← ofExcept (resolve view name)).direct? | throw (name.error "expected a declared callable")
  applicable env name heads args

-- A later actual or a present arm may rebind the live slot.
private def snapshot (ref : StoredRef) : Build StoredRef := do
  let id ← fresh fun i => .readPointer i ref
  return { ref with operand := .temporary id }

-- A fixed binding can keep the result itself. A rebindable record needs
-- its own slot even when initialized from another binding to the same object.
private def bindReference (env : Env) (name : Token) (fixed : Bool) (l : Loan) : Build Env := do
  if fixed then return ← bind env name (.loan l)
  let some target := l.layout.target? | return ← bind env name (.loan l)
  let src : StoredRef := ⟨target, l.owner, false, l.writable, l.operand⟩
  let slot ← fresh fun i => .pointer i (some src)
  bind env name (.required l.layout { src with operand := .temporary slot })

-- Read only when selecting a target. Looking up a layout, capturing
-- a live slot or preparing a rebinding must leave the selection open.
private def selectedBinding (env : Env) (name : Token) : Build (Option Binding) := do
  let binding ← localBinding env name
  let some (.required layout slot) := binding | return binding
  let selected ← snapshot slot
  return some (.loan ⟨layout, selected.owner, selected.writable, selected.operand⟩)

private def loan (env : Env) (name : Token) : Build Loan := do
  let some (.loan l) ← selectedBinding env name | throw (name.error "expected a reference")
  return l

private def member (base : Loan) (name : Token) : Build Field := do
  unless base.layout matches .record _ | .location .. do throw (name.error "expected a record")
  let some f := base.layout.field? name.text | throw (name.error "unknown field")
  return f

private def bitsPlace? (base : Loan) (f : Field) : Option Place := do
  let .bits kind writable := f.kind | none
  return ⟨kind, { base with writable := base.writable && writable }, .field f.offset⟩

private def field (base : Loan) (name : Token) : Build Place := do
  let some p := bitsPlace? base (← member base name) | throw (name.error "expected a bits field")
  return p

private def edge (base : Loan) (name : Token) : Build StoredRef := do
  let f ← member base name
  let .edge target mode _ := f.kind | throw (name.error "expected a stored reference")
  let id ← fresh fun i => .readEdge i base (.field f.offset)
  return ⟨target, base.owner, mode.nullable, mode.writable && base.writable, .temporary id⟩

private def arrayShape? : Layout → Option ArrayShape
  | .arguments => some ⟨none, .cstring⟩
  | .bytes => some ⟨none, .scalar .byte⟩
  | .array _ shape => some shape
  | _ => none

-- The bootstrap UTF-8 operations borrow a named byte array. Both bounds
-- are positions on its axis, independent of the returned width in bytes.
private def byteAxis (site : Token) (bytes : Loan) : Build ValueType := do
  let .array _ (shape@⟨_, .scalar .byte⟩) := bytes.layout
    | throw (site.error "expected a named byte array")
  return shape.indexType

private def indexAt (site : Site) (base : Loan) (read : ValueType → Build Value) :
    Build (ArrayElement × Nat) := do
  let some shape := arrayShape? base.layout | throw s!"{site.describe}: expected an array"
  let index ← read shape.indexType
  return (shape.element, ← fresh fun i => .index i site base index shape.element)

private def element (site : Site) (base : Loan) (read : ValueType → Build Value) : Build Place := do
  let (.scalar kind, id) ← indexAt site base read | throw s!"{site.describe}: expected a scalar element"
  return ⟨kind, base, .element id⟩

private def load (p : Place) : Build Value := do
  return ⟨p.kind.valueType, .temporary (← fresh fun i => .load i p)⟩

private def literal (t : Token) (kind : ValueType) : Build Value := do
  if kind == .i32 then
    let some n := t.text.toInt? | throw (t.error "expected a decimal integer")
    unless -(2^31) ≤ n && n < 2^31 do throw (t.error "integer outside Int32")
    return ⟨.i32, .signed n.toInt32⟩
  let some n := t.text.toNat? | throw (t.error "expected a decimal integer")
  if kind matches .brand _ then throw (t.error "a branded numeral needs its explicit type")
  if (kind != .byte && kind != .word) || n >= (if kind == .byte then 256 else 2^64) then
    throw (t.error "integer outside its operand type")
  return ⟨kind, .literal n.toUInt64⟩

private def exprSite : Expr → Token
  | .handler _ symbol => symbol
  | .group opening _ => opening
  | .placedRecord ty .. => ty
  | .spread t => t
  | .nullAt site _ => site
  | .active _ symbol => symbol
  | .presence subject .. | .index subject _ => exprSite subject
  | .invocation _ t .. | .enumCase t .. => t
  | .negate t _ | .choice t .. | .text t _ | .identity t .. | .logical t .. | .call t _ | .cast t _ | .construct t _ | .rune t _
  | .atom t | .bytes t _ | .field _ t | .binary t .. => t

private def requireKind (e : Expr) (v : Value) (expected : Option ValueType) : Build Value := do
  if let some k := expected then
    if v.kind != k then throw ((exprSite e).error "incompatible value type")
  return v

private def embedded (base : Loan) (shape : RecordShape) (offset : Measure) : Build Loan := do
  let id ← fresh fun i => .embedded i base (.field offset)
  return ⟨.record shape, base.owner, base.writable, .temporary id⟩

-- Read the entire bits value now. A later actual can overwrite the
-- containing record or grow its region before the callee starts.
private def readProduct (base : Loan) (name : Token) : Build Value := do
  let .record shape := base.layout | throw (name.error "expected a product")
  let some (kind, slots) := shape.scalarStorage?
    | throw (name.error "expected a product of Boolean, UInt64, branded word or enum fields")
  let parts ← slots.zipIdx.mapM fun ((element, offset), i) => do
    return (i, ← load ⟨element, base, .field offset⟩)
  return ⟨kind, .temporary (← fresh fun i => .product i shape.link parts)⟩

/-- An explicit conversion copies the prepared value, even when its
    type has no local spelling. Neither padding nor a loan is copied. -/
private def convertProduct (site : Token) (source : Value) (target : RecordShape) : Build Value := do
  let .product id fields backing := source.kind | throw (site.error "expected a bits product")
  let some kind := target.flatProduct? | throw (site.error "expected a flat bits product")
  unless target.backing == some ⟨id, []⟩ || backing == some target.target do
    throw (site.error "expected a product brand and its exact backing")
  let parts ← fields.zipIdx.mapM fun (field, i) => do
    let j ← fresh fun j => .project j source i field.kind
    return (i, Value.mk field.kind (.temporary j))
  return ⟨kind, .temporary (← fresh fun i => .product i target.link parts)⟩

private def storeProduct (dest : Loan) (slots : List (Element × Measure)) (saved : Value) : Build Unit := do
  for ((element, offset), i) in slots.zipIdx do
    let id ← fresh fun j => .project j saved i element.valueType
    emit (.store ⟨element, dest, .field offset⟩ ⟨element.valueType, .temporary id⟩)

-- A ready action is still an action. Describe the selected contract
-- without loading the receiver or implicitly invoking it.
private def actionMismatch (view : View X) (site : Token) (expected : Option ValueType)
    (shape : ActionType) : String :=
  let spelling : ValueType → Option String
    | .boolean => some "bool"
    | .word => some "UInt64"
    | .brand id => some ((view.typeName id).getD "a branded word")
    | .product id .. => view.typeName id
    | _ => none
  let formal := (expected.bind spelling).getD "a value"
  let inputs := ((shape.input.bind spelling).map (· ++ " ")).getD ""
  let result := (spelling shape.result).getD "a bits product"
  site.error s!"expected {formal}, received action [{inputs}-> {result}] with {shape.cap.name}"

private def ioExit (callee : Token) (checked : Bool) : Build IOExit := do
  if !checked then return .propagate
  match (← get).propagation with
  | .catching label _ =>
    modify fun s => { s with propagation := .catching label true }
    return .caught label
  | .supplier _ =>
    modify fun s => { s with propagation := .supplier true }
    return .supplier
  | .caller => return .propagate
  | .unavailable => throw (callee.error "IOException requires a handler or a throws clause")
  | .deferred => throw (callee.error "seed needs IOException handled within deferred work")

private def invokePrepared (callee : Token) (sig : Signature) (prepared : List Argument)
    (destination : Option Backing) : Build Nat := do
  let mut actuals := []
  let mut checked := sig.throwsIO
  for arg in prepared, i in [:prepared.length] do
    match arg with
    | .forward cb => actuals := (i, HereSource.forwarded cb.formal) :: actuals
    | .observer _ index .. =>
      let some body := (← get).observers[index]? | throw (callee.error "missing supplied body")
      checked := checked || body.supplierIO
      actuals := (i, .body index) :: actuals
    | _ => pure ()
  let callbacks := if actuals.isEmpty then none else some (sig.link, actuals)
  modify fun s => { s with demands := .call callee sig.family s.supplied callbacks :: s.demands }
  let handler ← ioExit callee checked
  fresh fun i => .invoke i sig prepared destination handler

-- Select on the actual receiver once. Neither an index nor a product
-- producer is evaluated again to prepare self.
private def readAccessor (view : View X) (row : Option X) (name : Token)
    (prepare : Layout → Build Argument) : Build Value := do
  let some row := row | throw (name.error "unknown field")
  let .type _ members := view.read row | throw (name.error "expected a receiver type")
  let some sig := members.methods.lookup ("@" ++ name.text) | throw (name.error "unknown field")
  let [.borrow ty _ false] := sig.params | throw (name.error "expected a readonly receiver")
  let some (.bits kind) := sig.single | throw (name.error "expected a bits accessor result")
  let id ← invokePrepared name { sig with family := [sig.link] } [← prepare ty] none
  return ⟨kind, .temporary id⟩

private def readField (view : View X) (base : Loan) (name : Token)
    (expected : Option ValueType) : Build Value := do
  let some f := base.layout.field? name.text
    | return ← readAccessor view (view.receiver base.layout) name fun ty => do
        unless ty.sameType base.layout do throw (name.error "incompatible receiver type")
        return .loan { base with writable := false }
  match f.kind with
  | .bits kind _ => load ⟨kind, base, .field f.offset⟩
  | .embedded shape => readProduct (← embedded base shape f.offset) name
  | .action shape => throw (actionMismatch view name expected shape)
  | _ => throw (name.error "expected a bits field")

private def symbolSlot (view : View X) (qualifier : Option Token) (name : Token) : Build SymbolSlot := do
  if (← get).caller != .procedure then throw (name.error "symbol use requires a procedure")
  let some cap := qualifier | do
    let .variable slot ← ofExcept (resolve view name) | throw (name.error "expected a free variable symbol")
    return slot
  let .cap _ members ← ofExcept (resolve view cap) | throw (cap.error "expected a cap")
  let (first, slot) :: rest := members.filter (·.1 == name.text)
    | throw (name.error "no accessible cap member")
  if !rest.isEmpty then throw (name.error s!"ambiguous cap member {first}")
  return slot

private def requireSymbol (name : Token) (symbol : SymbolRef) : Build Unit := do
  unless (← get).supplied.contains symbol.link do
    modify fun s => { s with demands := .read name symbol :: s.demands }

private def procedureSymbol (view : View X) (name : Token) : Build ProcedureSymbol := do
  if (← get).caller != .procedure then throw (name.error "symbol use requires a procedure")
  let .procedure symbol ← ofExcept (resolve view name)
    | throw (name.error "expected a procedure symbol")
  unless symbol.contract matches .niladicWord do
    throw (name.error "seed cannot activate or invoke an open procedure contract")
  return symbol

private def requireFamily (env : Env) (name : Token) (symbol : ProcedureSymbol) : Build Signature := do
  let method := (← applicable env name symbol.method.toList []).sig
  modify fun s => { s with demands := .call name method.family s.supplied none :: s.demands }
  return method

private def callHandler (view : View X) (name : Token) (mode : HandlerCall) : Build Value := do
  let symbol ← procedureSymbol view name
  requireSymbol name symbol.toSymbolRef
  if mode matches .behave then
    modify fun s => { s with demands := .call name symbol.incoming s.supplied none :: s.demands }
  let id ← fresh fun i => .handler i mode symbol.link
  return ⟨.word, .temporary id⟩

-- Read the live receipt once. A later operand may shadow this symbol.
-- An incoming installation has passed the same grant check as a local one.
private def activeReference (slot : SymbolSlot) (sym : Token) : Build (LentSlot × Slot) := do
  let .reference kind allocates := slot.contract | throw (sym.error "expected a reference symbol")
  requireSymbol sym slot.toSymbolRef
  let ctx ← get
  let id ← fresh fun i => .readReference i slot.link kind
  let actual := match ctx.associations.lookup slot.link with
    | some (.reference owner) => owner
    | _ => Owner.reference ctx.depth slot.link id
  let owner := if allocates then actual else .restricted actual
  return (kind, .selected id owner kind)

private def activePayload (slot : SymbolSlot) (sym : Token) : Build Loan := do
  let .bits shape _ := slot.contract | throw (sym.error "expected a product symbol")
  requireSymbol sym slot.toSymbolRef
  let ctx ← get
  let owner := match ctx.associations.lookup slot.link with
    | some (.payload current) => current
    | _ => PayloadOwner.incoming ctx.depth slot.link
  let id ← fresh fun i => .readBits i slot.link
  return ⟨.record shape, .payload owner, true, .temporary id⟩

private def activeField (view : View X) (cap : Option Token) (sym label : Token) : Build Place := do
  let slot ← symbolSlot view cap sym
  field (← activePayload slot sym) label

private def activeComponent (view : View X) (cap : Option Token) (sym label : Token) :
    Build (SymbolSlot × ViewTarget String × Nat × Owner) := do
  let slot ← symbolSlot view cap sym
  let .lexical shape grants := slot.contract | throw (sym.error "expected a view symbol")
  let some ((_, .fixed part), index) := shape.components.zipIdx.find? (fun ((name, _), _) => name == label.text)
    | throw (label.error "unknown view component")
  let ctx ← get
  let owner ← if let some (.view roles) := ctx.associations.lookup slot.link then do
      let some owner := roles.lookup part.owner | throw (sym.error "unbound view role")
      pure owner
    else pure (Owner.incoming ctx.depth slot.link part.owner)
  return (slot, part, index, if grants.contains part.owner then owner else .restricted owner)

private def component? (view : View X) (env : Env) (base : Expr) (name : Token) : Build (Option Loan) := do
  if let .active cap sym := base then
    let (slot, part, index, owner) ← activeComponent view cap sym name
    requireSymbol sym slot.toSymbolRef
    let id ← fresh fun i => .readComponent i slot.link index
    return some ⟨part.layout, owner, part.writable, .temporary id⟩
  let .atom n := base | return none
  let some (.lexical record) ← localBinding env n | return none
  let some ((_, .fixed target), i) := record.components.zipIdx.find? (fun ((key, _), _) => key == name.text)
    | throw (name.error "expected a fixed view reference")
  return some (record.field i target)

private def valueSlot? (env : Env) (base : Expr) (name : Token) :
    Build (Option (ViewLoan × Nat × ValueType)) := do
  let .atom n := base | return none
  let some (.lexical record) ← localBinding env n | return none
  let some ((_, part), i) := record.components.zipIdx.find? (fun ((key, _), _) => key == name.text)
    | throw (name.error "unknown view component")
  let .bits kind := part | return none
  return some (record, i, kind)

-- Follow a path rooted in a local, a lexical slot or a call result. A
-- stored reference takes the separate object path below. Each projection
-- reads the preceding snapshot without invoking the producer again.
private partial def localValue? (view : View X) (env : Env) (e : Expr)
    (read : Expr → Build Value) : Build (Option Value) := do
  let e := operandOf e
  match e with
  | .call .. | .invocation .. | .cast .. => return some (← read e)
  | .atom name =>
    match ← localBinding env name with
    | some (.bits v _) => return some v
    | some (.slot kind target) =>
      return some ⟨kind, .temporary (← fresh fun i => .readSlot i kind target)⟩
    | _ => return none
  | .field base label =>
    if let some (record, i, kind) ← valueSlot? env base label then
      let id ← fresh fun id => .localVal id ⟨kind, .viewField record.place i⟩
      return some ⟨kind, .temporary id⟩
    let some v ← localValue? view env base read | return none
    let .product link fields _ := v.kind | throw (label.error "expected a product")
    let some (field, index) := fields.zipIdx.find? (·.1.name == label.text)
      | return some (← readAccessor view (view.record link) label fun ty => do
          let .record shape := ty | throw (label.error "expected a record receiver")
          unless shape.flatProduct? == some v.kind do
            throw (label.error "expected a flat value receiver")
          return .valueSelf link fields v)
    let id ← fresh fun i => .project i v index field.kind
    return some ⟨field.kind, .temporary id⟩
  | _ => return none

-- Selection needs the declared layout before any receiver is read.
private def edgeLayout (view : View X) (label : Token) (target : Target)
    (array : Option ArrayShape) : Build Layout := do
  if let some shape := array then return .array target.head shape
  unless target.arguments.isEmpty do throw (label.error "unsupported applied record path")
  nodeType view label target.head

private def projectLoan (view : View X) (base : Loan) (label : Token) : Build Loan := do
  if (base.layout matches .location ..) && label.text == "filename" then
    let id ← fresh fun i => .embedded i base (.field ⟨32, 32⟩)
    return ⟨.text, base.owner, false, .temporary id⟩
  let f ← member base label
  match f.kind with
  | .embedded shape => embedded base shape f.offset
  | .edge target { nullable := false, .. } kind =>
    let layout ← edgeLayout view label target kind
    let ref ← edge base label
    return ⟨layout, ref.owner, ref.writable, ref.operand⟩
  | _ => throw (label.error "expected an embedded record or required reference")

private def launchVector (view : View X) (env : Env) (e : Expr) : Bool :=
  match operandOf e with
  | .atom n => (env.lookup n.text).isNone && (lookup view n.text matches some .arguments)
  | _ => false

private def container (view : View X) (env : Env) (e : Expr) : Build Loan := do
  -- A borrowed container keeps its owner and access. A subsequent
  -- field or index can select a new place on that view.
  match e with
  | .group _ inner => container view env inner
  | .atom n =>
    if !launchVector view env e then return ← loan env n
    -- A function may relay a caller's bindings through a here parameter,
    -- but that does not supply launch access to its own body or callbacks.
    if (← get).caller != .procedure then throw (n.error "seed needs a procedure for launch arguments")
    modify fun s => { s with usesArguments := true }
    return ⟨.arguments, .launch, false, .arguments⟩
  | .field parent label =>
    if let some l ← component? view env parent label then return l
    let base ← container view env parent
    projectLoan view base label
  | _ => throw ((exprSite e).error "expected a record or array")

private def object (view : View X) (env : Env) (e : Expr) (read : Expr → ValueType → Build Value) : Build Loan := do
  if let .index parent idx := operandOf e then
    let base ← container view env parent
    let (kind, delta) ← indexAt (exprSite parent).site base (read idx)
    match kind with
    | .cstring =>
      let id ← fresh fun i => .readEdge i base (.element delta)
      return ⟨.cstring, base.owner, false, .temporary id⟩
    | .record shape =>
      let id ← fresh fun i => .embedded i base (.element delta)
      return ⟨.record shape, base.owner, base.writable, .temporary id⟩
    | .scalar _ => throw ((exprSite parent).error "expected a record element")
  container view env e

private def directLoan (view : View X) (env : Env) (e : Expr) (expected : Layout) : Build Loan := do
  match operandOf e with
  | .atom n => loan env n
  | .field base name =>
    if let some l ← component? view env base name then return l
    let parent ← container view env base
    if parent.layout matches .location .. then return ← projectLoan view parent name
    let ref ← edge parent name
    if ref.nullable then throw (name.error "expected a required reference")
    -- Recover the edge's actual application before matching the call's
    -- flexible parameters. A repeated argument must agree at every position.
    let actual ← match expected with
      | .parameter _ => nodeType view name ref.target.head
      | .record shape =>
        if ref.target.arguments.isEmpty then pure expected
        else pure (.record (shape.substitute (shape.arguments.zip ref.target.arguments)))
      | _ => pure expected
    unless actual.target? == some ref.target do
      throw (name.error "expected a matching required reference")
    return ⟨actual, ref.owner, ref.writable, ref.operand⟩
  | .text t contents =>
    -- Only the literal at this use can acquire the refinement.
    let layout ← match expected with
      | .cstring => do
        unless nulFree contents do throw (t.error "CString literal contains NUL")
        pure Layout.cstring
      | _ => pure Layout.text
    let bytes := contents.toUTF8
    if bytes.size > 2^32 - 16 then throw (t.error "String exceeds the seed image limit")
    let id ← fresh fun i => .image i bytes.data.toList
    return ⟨layout, .image, false, .temporary id⟩
  | .bytes _ items =>
    if items.length > 2^32 - 16 then
      throw ((exprSite e).error "byte literal exceeds the seed image limit")
    let bytes ← items.mapM fun t => do
      let ⟨_, .literal n⟩ ← literal t .byte | throw (t.error "expected a byte")
      return n.toUInt8
    let id ← fresh fun i => .image i bytes
    return ⟨.bytes, .image, false, .temporary id⟩
  | _ => throw ((exprSite e).error "expected a storage loan")

-- The seed admits only consecutive UInt8 codes starting at zero.
-- Both case forms resolve a short head in the subject's nominal domain.
private def enumLabels (view : View X) (site : Token) (link : Link) : Build (List String) := do
  let some row := view.receiver (.enumeration link []) | throw (site.error "unknown enum")
  let .type (.enumeration _ labels) _ := view.read row | throw (site.error "expected an enum type")
  return labels

private def enumTag (labels : List String) (label : Token) : Build Nat := do
  let some tag := labels.idxOf? label.text | throw (label.error "unknown enum member")
  return tag

private def payloadType (sum : StoredSum) : PayloadTarget → Layout
  | .enclosing => .storedSum sum
  | .record shape => .record shape
  | .array id shape => .array id shape

/-- A flat product has no tag. The written head checks the nominal
    identity, then each val receives a field of the prepared subject. -/
private def bindProduct (view : View X) (env : Env) (subject : CaseSubject) (head : Token)
    (bindings : List PayloadBinding) : Build Env := do
  let .type (.record shape) _ ← ofExcept (resolve view head)
    | throw (head.error "expected a product type")
  let saved ← match subject with
    | .value v => pure v
    | .stored base => readProduct base head
  let .product _ fields _ := saved.kind | throw (head.error "expected a bits product")
  unless shape.flatProduct? == some saved.kind do throw (head.error "wrong product type")
  if bindings.isEmpty then throw (head.error "expected a product field pattern")
  let mut scope := env
  for binding in bindings do
    let .value dest label := binding | throw (head.error "expected a value binding")
    let some (field, index) := fields.zipIdx.find? (·.1.name == label.text)
      | throw (label.error "unknown product field")
    let id ← fresh fun i => .project i saved index field.kind
    scope ← bindVal scope dest ⟨field.kind, .temporary id⟩
  return scope

/-- Bind only inside the selected alternative. A fixed readonly payload
    cannot supply a writable loan even when the subject is writable. -/
private def bindPayload (env : Env) (subject : CaseSubject) (ctor : Token) (fact : Fact)
    (bindings : List PayloadBinding) : Build (Nat × Nat × Env) := do
  match subject, fact with
  | .value v, .constructor shape tag =>
    unless v.kind == .sum shape.link do throw (ctor.error "wrong sum type")
    let variant := shape.variants[tag]!
    let mut scope := env
    for binding in bindings do
      let .value dest label := binding | throw (ctor.error "expected a value binding")
      let some field := variant.fields.findIdx? (·.1 == label.text)
        | throw (label.error "unknown payload field")
      let kind := variant.fields[field]!.2
      let id ← fresh fun i => .payload i v tag field kind
      scope ← bindSlot scope dest kind id
    return (tag, shape.variants.length, scope)
  | .stored base, .storedConstructor shape tag =>
    unless base.layout.sameType (.storedSum shape) do throw (ctor.error "wrong sum type")
    let fields := shape.variants[tag]!.2
    let mut scope := env
    for binding in bindings do
      let (dest, label) := match binding with
        | .loan d l | .value d l => (d, l)
      let some field := fields.find? (·.name == label.text)
        | throw (label.error "unknown payload field")
      match binding, field.kind with
      | .loan .., .loan target =>
        let id ← fresh fun i => .readEdge i base (.field field.offset)
        let loan := Loan.mk (payloadType shape target) base.owner false (.temporary id)
        scope ← bind scope dest (.loan loan)
      | .value .., .scalar kind =>
        scope ← bindVal scope dest (← load ⟨kind, base, .field field.offset⟩)
      | _, _ => throw (label.error "payload binding does not match field mode")
    return (tag, shape.variants.length, scope)
  | _, _ => throw (ctor.error "expected a constructor of the subject type")

private def predicate (view : View X) (env : Env) (e : Expr) (input : ValueType) : Build Predicate := do
  let .atom name := operandOf e | throw ((exprSite e).error "expected a function name")
  let expected := if input == .byte then "expected func(UInt8) -> bool" else "expected func(Rune) -> bool"
  if let some arg ← localBinding env name then
    let .predicate actual target := arg | throw (name.error expected)
    unless actual == input do throw (name.error expected)
    return target
  -- A predicate value has no supplied arguments at this site.
  let some heads := (← ofExcept (resolve view name)).direct? | throw (name.error "expected a declared callable")
  let [sig] := heads.filter (·.params.length == 1)
    | throw (name.error "no unique callable with this argument count")
  let [.bits actual] := sig.params | throw (name.error expected)
  unless sig.kind == .function && actual == input && (sig.single matches some (.bits .boolean)) do
    throw (name.error expected)
  return .declared sig.link

private def bindOwner (owners : List (String × Owner)) (binder : String) (actual : Owner)
    (e : Expr) : Build (List (String × Owner)) := do
  if let some bound := owners.lookup binder then
    unless bound.shares actual do
      if (bound matches .slot ..) || (actual matches .slot ..) then
        throw ((exprSite e).error "seed cannot establish the same owner for a slot loan")
      throw ((exprSite e).error "expected the same owner")
    -- Retain the weaker permission when both paths supply one binder.
    if actual matches .restricted _ then return (binder, actual) :: owners
    return owners
  return (binder, actual) :: owners

-- Borrowing a readonly path also restricts every loan derived through it.
-- A fixed binding alone says nothing about access to the selected target.
private def viewLoan (shape : LexicalRecord) (place : ViewPlace) (writable : Bool)
    (owner : String → Build Owner) : Build ViewLoan := do
  let fields ← shape.components.mapM fun (name, part) => do
    match part with
    | .bits kind => return (name, ViewPart.bits kind)
    | .fixed t =>
      let l := ViewTarget.mk t.layout (← owner t.owner) (writable && t.writable)
      return (name, ViewPart.fixed l)
  return ⟨shape.link, place, writable, fields⟩

private def receivedView (site : Token) (shape : LexicalRecord)
    (result : Nat × List (String × Owner)) : Build ViewLoan :=
  viewLoan shape (.received result.1) true fun role => do
    let some owner := result.2.lookup role | throw (site.error "unbound component owner")
    return owner

-- Only an invocation supplies this receipt. Its nominal link fixes slot
-- order and access, but the wrapper can bind each owner role differently.
private def forwardView (site : Token) (expected : LexicalRecord) (sig : Signature)
    (result : Nat × List (String × Owner)) : Build Unit := do
  let some (.lexical shape) := sig.single | throw (site.error "expected a fresh view result")
  unless shape.link == expected.link do throw (site.error "wrong view result type")
  let record ← receivedView site shape result
  let mut fields := []
  for (_, part) in expected.components, ((_, actual), i) in record.components.zipIdx do
    if let .fixed t := part then
      let .fixed target := actual | throw (site.error "expected a fixed view reference")
      unless target.owner.shares (.parameter t.owner) do
        throw (site.error "wrong view result owner")
    fields := Operand.viewField record.place i :: fields
  emit (.returnView fields.reverse)

private def borrowView (env : Env) (source : Token) (shape : LexicalRecord) (writable : Bool)
    (owners : List (String × Owner)) : Build (ViewLoan × List (String × Owner)) := do
  let some (.lexical record) ← localBinding env source | throw (source.error "expected a live view")
  unless record.identity == shape.link do throw (source.error "wrong view type")
  if writable && !record.writable then throw (source.error "expected a writable view")
  -- The same declaration fixes field order. Owner names belong to the use.
  let mut roles := owners
  for (_, part) in shape.components, (_, actual) in record.components do
    let .fixed t := part | continue
    let .fixed l := actual | throw (source.error "expected a fixed view reference")
    unless l.layout.sameType t.layout && (!(writable && t.writable) || l.writable) do
      throw (source.error "wrong view component or access")
    roles ← bindOwner roles t.owner l.owner (.atom source)
  return (record, roles)

private def placementOwner (env : Env) (actual : Token) : Build Owner := do
  if actual.text != "here" then
    if let some (.ownedRegion controller ..) := env.lookup actual.text then
      return .region controller
    unless (← get).ownerParameters.any (·.1.text == actual.text) do
      throw (actual.error "undeclared owner")
    return .parameter actual.text
  -- A written here can be the only use of the full scope's controller.
  -- Grouping callbacks share that owner through their supplier.
  let some id := (← get).scopeId | return .frame
  modify fun s => { s with needsBacking := true }
  return .scope id

private def allocator (site : Token) (binder : String) : Build Backing := do
  let some source := (← get).allocators.lookup binder
    | throw (site.error "owner does not grant allocation")
  return source

-- A single-brace body shares its supplier's lexical owner. Its temporary
-- execution frame must not receive allocations belonging to that owner.
private def captureBacking (role : Owner) (source : Backing) : Build Backing := do
  let ctx ← get
  unless ctx.inObserver do return source
  if let .scope owner := role then
    if ctx.localScopes.contains owner then return source
  if let .reference depth .. := role then
    if depth == ctx.depth then return source
  if let some i := ctx.capturedRoles.findIdx? (·.shares role) then return .captured i
  modify fun s => { s with capturedRoles := s.capturedRoles.push role }
  return .captured ctx.capturedRoles.size

private def backing (site : Token) (owner : Owner) : Build Backing := do
  match owner with
  | .frame => captureBacking .frame .here
  -- An observer reaches an enclosing controller through its supplier.
  | .region i => captureBacking owner (.region i)
  | .scope id => captureBacking owner (.scope id)
  | .reference _ _ id => captureBacking owner (.selected id)
  | .payload _ => throw (site.error "a symbol payload supplies no allocation backing")
  | .parameter binder => captureBacking owner (← allocator site binder)
  | .restricted _ => throw (site.error "owner role does not grant allocation")
  | .incoming .. => throw (site.error "expected a named allocation owner")
  | .slot .. => throw (site.error "view slot does not grant allocation")
  | .launch => throw (site.error "cannot allocate in the launch owner")
  | .image => throw (site.error "cannot allocate in the image")
  | .handle _ => throw (site.error "a handle supplies no allocation backing")

-- Only lending an automatic slot needs the backing of its lexical owner.
-- Captured and forwarded receipts already carry it.
private def lendSlot (target : Slot) : Build Slot := do
  if let .localVal id _ := target then return .localVal id (← captureBacking .frame .here)
  if let .scoped id owner source := target then
    return .scoped id owner (← captureBacking (.scope owner) source)
  return target

-- Granting a callee permission needs no later read of a dynamic binding.
-- The selected loan itself carries the actual backing across reinstallation.
private def requireAllocator (site : Token) (owner : Owner) : Build Unit := do
  match owner with
  | .incoming .. | .reference .. | .frame | .scope _ | .region _ => pure ()
  | .parameter binder => discard (allocator site binder)
  | _ => discard (backing site owner)

private def returned (site : Token) (sig : Signature) (result : Nat × List (String × Owner)) :
    Build Loan := do
  let some (.borrow layout binder writable) := sig.single
    | throw (site.error "expected a reference result")
  let some owner := result.2.lookup binder | throw (site.error "unbound result owner")
  return ⟨layout, owner, writable, .temporary result.1⟩

private def pointerOwner (site : Token) (owners : List (String × Owner)) (binder : String) :
    Build Owner := do
  let some owner := owners.lookup binder | throw (site.error "unbound pointer result owner")
  return owner

private abbrev Equations := List (Link × Link)

/-- Only the selected head's parameters are flexible. The right hand side
    is always a fixed identity, including a caller's own type parameter. -/
private def matchIdentity (site : Token) (params : List Link) (known : Equations)
    (key actual : Link) : Build Equations := do
  if params.contains key && (known.lookup key).isNone then return (key, actual) :: known
  if (known.lookup key).getD key != actual then throw (site.error "incompatible type argument")
  return known

private def matchLoan (site : Token) (params : List Link) (known : Equations)
    (formal actual : Layout) : Build Equations := do
  let wrong := site.error "wrong target type"
  let mut equations := known
  let pairs ← match formal, actual with
    | .parameter t, .parameter u => pure [(t, u)]
    | .parameter t, .record row =>
      unless row.arguments.isEmpty do throw (site.error "nested type argument is unsupported")
      pure [(t, row.link)]
    | .record a, .record b =>
      unless a.link == b.link && a.arguments.length == b.arguments.length do throw wrong
      pure (a.arguments.zip b.arguments)
    | _, _ =>
      unless acceptsInput formal actual do throw wrong
      pure []
  for (key, value) in pairs do
    equations ← matchIdentity site params equations key value
  return equations

private def instantiate (view : View X) (site : Token) (sig : Signature) (eqs : Equations) :
    Build Signature := do
  if sig.parameters.isEmpty then return sig
  for (_, key) in sig.parameters do
    if (eqs.lookup key).isNone then throw (site.error "unbound input type parameter")
  let subst := fun (ty : Layout) => do
    match ty with
    | .parameter id =>
      let some actual := eqs.lookup id | throw (site.error "unbound type")
      nodeType view site actual
    | .record shape => return .record (shape.substitute eqs)
    | _ => return ty
  let params ← sig.params.mapM fun param => do
    match param with
    | .constrained query =>
      let some actual := eqs.lookup query.parameter | throw (site.error "unbound view type")
      return .constrained { query with parameter := actual }
    | .pointer t role fixed writable => return .pointer (t.substitute eqs) role fixed writable
    | .borrow layout role writable => return Formal.borrow (← subst layout) role writable
    | .observer contract =>
      let inputs ← contract.inputs.mapM fun input => do
        let .loan layout role writable := input | return input
        return .loan (← subst layout) role writable
      let result ← match contract.result with
        | .borrow layout role writable => do pure (.borrow (← subst layout) role writable)
        | other => pure other
      return .observer { contract with inputs, result }
    | _ => return param
  let single ← sig.single.mapM fun
    | .borrow layout role writable => do pure (Single.borrow (← subst layout) role writable)
    | .pointer layout role writable => do pure (.pointer (← subst layout) role writable)
    | other => pure other
  return { sig with params, single, slots := [] }

private def forwardHere (name : Token) (source : Callback) (actual : HereContract)
    (formal : Formal) (owners : List (String × Owner)) : Build Argument := do
  let .observer expected := formal | throw (name.error "expected a here parameter")
  if actual.throwsIO && !expected.throwsIO then
    throw (name.error "forwarded here input can throw IOException")
  match expected.result, actual.result with
  | .void, .void | .boolean, .boolean => pure ()
  | .borrow ty binder writable, .borrow arg role access =>
    unless ty.sameType arg && (owners.lookup binder).any (·.shares (.parameter role)) && writable == access do
      throw (name.error "incompatible forwarded here result")
  | _, _ => throw (name.error "incompatible forwarded here result")
  if actual.inputs.length != expected.inputs.length then throw (name.error "wrong here input count")
  for input in expected.inputs, received in actual.inputs do
    match input, received with
    | .bits a, .bits b =>
      unless a == b do throw (name.error "incompatible forwarded here input")
    | .loan ty binder writable, .loan arg role access =>
      unless ty.sameType arg && (owners.lookup binder).any (·.shares (.parameter role)) && writable == access do
        throw (name.error "incompatible forwarded here input")
    | _, _ => throw (name.error "incompatible forwarded here input")
  return .forward source

private def presentAction (view : View X) (cap ty : Token) (receiver : Loan) : Build Action := do
  let .cap contract _ ← ofExcept (resolve view cap) | throw (cap.error "expected a cap")
  let some row := view.receiver receiver.layout | throw (ty.error "unknown receiver")
  let .type _ members := view.read row | throw (ty.error "expected a receiver type")
  let some head := members.methods.lookup "()" | throw (ty.error "expected a call operator")
  let .borrow _ _ false :: inputs := head.params | throw (ty.error "expected a readonly receiver")
  let some (.bits result) := head.single | throw (ty.error "expected a scalar action")
  let input ← match inputs with
    | [] => pure none
    | [.bits k] => pure (some k)
    | _ => throw (ty.error "unsupported action inputs")
  unless (result :: input.toList).all (·.actionScalar?.isSome) && head.kind == .procedure do
    throw (ty.error "expected a procedure on bool, UInt64 or UInt64 brands")
  let shape : ActionType := ⟨contract, input, result⟩
  modify fun s => { s with demands := .present cap contract head.link result :: s.demands }
  let id ← fresh fun i => .packAction i { receiver with writable := false } head.link
  return ⟨shape, receiver.owner, .temporary id⟩

private def storedAction (base : Loan) (label : Token) (f : Field) : Build Action := do
  let .action shape := f.kind | throw (label.error "expected an action field")
  let id ← fresh fun i => .readAction i base f.offset
  return ⟨shape, base.owner, .temporary id⟩

private def actionSource (view : View X) (env : Env) (e : Expr) (shape : ActionType) : Build Action := do
  let action ← match operandOf e with
    | .atom name => do
      let some (.action a) ← localBinding env name | throw (name.error "expected a bound action")
      pure a
    | .field receiver label => do
      let base ← container view env receiver
      storedAction base label (← member base label)
    | _ => throw ((exprSite e).error "expected an action")
  unless shape.same action.shape do throw ((exprSite e).error "incompatible action contract")
  return action

private def actionInputs (name : Token) (args : List Actual) : Build (List Expr) :=
  args.mapM fun
    | .expression e => pure e
    | .request t => throw (t.error "unexpected default request")
    | .labelled _ t => throw (t.error "seed needs positional action inputs")
    | .callback .. => throw (name.error "unexpected here argument")

private def invokeAction (t : Token) (action : Action) (args : List Expr)
    (read : Expr → ValueType → Build Value) : Build Value := do
  unless (← get).caller == .procedure do throw (t.error "action invocation requires a procedure")
  let input ← match action.shape.input, args with
    | none, [] => pure none
    | some k, [a] => pure (some (← read a k))
    | _, _ => throw (t.error "wrong action arity")
  for sym in action.shape.cap.ceiling do requireSymbol t sym
  if let .product link .. := action.shape.result then
    modify fun s => { s with demands := .actionEntry link :: s.demands }
  let id ← fresh fun i => .runAction i action input
  return ⟨action.shape.result, .temporary id⟩

private def closedCall (clause : Option CallClause) : Build Unit := do
  if let some c := clause then throw (c.keyword.error "no open generic slots")

private def fieldCall? (env : Env) (receiver : Expr) (name : Token) (args : List Actual)
    (read : Expr → ValueType → Build Value) (clause : Option CallClause := none) :
    Build (Option Value) := do
  let .atom t := operandOf receiver | return none
  let layout ← match ← localBinding env t with
    | some (.loan base) => pure base.layout
    | some (.required layout _) => pure layout
    | _ => return none
  let .record row := layout | return none
  let some f := row.fields.find? (·.name == name.text) | return none
  unless f.kind matches .action _ do return none
  closedCall clause
  let action ← storedAction (← loan env t) name f
  return some (← invokeAction name action (← actionInputs name args) read)

-- Only an ordinary input can borrow this storage. A result carrying
-- its role would let the loan outlive the prepared call.
private def carriesRole (result : Option (Single String)) (role : String) : Bool :=
  match result with
  | some (.pointer _ binder _) | some (.borrow _ binder _) => binder == role
  | some (.lexical record) => record.components.any fun
    | (_, .fixed t) => t.owner == role
    | _ => false
  | _ => false

private def slotArgument? (env : Env) (e : Expr) (layout : Layout) (role : String)
    (result : Option (Single String)) (writable : Bool) : Build (Option Loan) := do
  let .field base name := e | return none
  let some (record, i, .product id ..) ← valueSlot? env base name | return none
  let .record row := layout | throw (name.error "expected a concrete product input")
  unless row.link == id && row.arguments.isEmpty do throw (name.error "wrong product type")
  if carriesRole result role then throw (name.error "seed cannot return a view slot loan")
  if writable && !record.writable then throw (name.error "readonly view slot")
  let ref ← fresh fun j => .lendView j record.place record.identity i writable
  return some ⟨layout, .slot record.place i, writable, .temporary ref⟩

-- A concrete view determines the knowhow implementation. Its operation
-- need not be directly callable (or have a short name) in this world.
private def constrainedArgument (view : View X) (env : Env) (demand : ConstrainedView)
    (actual : Expr) : Build (Link × ViewArgument) := do
  let .atom n := actual | throw ((exprSite actual).error "expected a named view argument")
  match ← localBinding env n with
  | some (.lexical record) =>
    if demand.writable && !record.writable then throw (n.error "expected a writable view")
    let some (.viewHead family) := (view.evidence demand.contract).map view.read
      | throw (n.error "no selected evidence for this requirement")
    let some sig := family.implementations.lookup record.identity
      | throw (n.error "missing implementation for this view")
    modify fun s => { s with demands := .call n [sig.link] s.supplied none :: s.demands }
    return (record.identity, .selected record.place sig.link)
  | some (.constrained given i) =>
    unless given.contract.sameOperation demand.contract do
      throw (n.error "different required view operation")
    if demand.writable && !given.writable then throw (n.error "expected a writable view")
    return (given.parameter, .forwarded i)
  | _ => throw (n.error "expected a live view")

-- A label in the next position advances the same cursor as a
-- positional argument. The first jump ends positional matching.
private def explicitArguments (sig : Signature) (clause : Option CallClause) :
    Build (List (String × GenericSlot × Token)) := do
  let some given := clause | return []
  let mut rest := some sig.slots
  let mut bound := []
  for (actual, label) in given.actuals do
    let (name, slot) ← match label with
      | some n => do
        let some slot := sig.slots.lookup n.text | throw (n.error "unknown generic slot")
        pure (n.text, slot)
      | none => do
        let some slots := rest | throw (actual.error "expected a labeled generic argument")
        let head :: _ := slots | throw (actual.error "extra generic argument")
        pure head
    if (bound.lookup name).isSome then throw ((label.getD actual).error "duplicate generic argument")
    bound := (name, slot, actual) :: bound
    rest := match rest with
      | some ((next, _) :: tail) => if next == name then some tail else none
      | _ => none
  return bound.reverse

private def explicitView (view : View X) (actual : Token) : Build Link := do
  if let some (.viewParameter key) := view.slots.lookup actual.text then return key
  let .lexical [] shape _ ← ofExcept (resolve view actual)
    | throw (actual.error "expected a lexical record type")
  return shape.link

-- Select the location before any later argument can move the backing.
-- The callee receives the field's owner and at most the requested access.
private def scalarArgument (view : View X) (env : Env) (read : Expr → ValueType → Build Value)
    (e : Expr) (slot : LentSlot) : Build Slot := do
  let check := fun (kind : ValueType) (writable : Bool) => do
    unless kind == slot.valueType do throw ((exprSite e).error "incompatible scalar slot type")
    if slot.writable && !writable then throw ((exprSite e).error "expected a writable scalar slot")
  let place ← match e with
    | .group opening _ => throw (opening.error "expected an existing scalar place")
    | .atom name =>
      match ← localBinding env name with
      | some (.slot kind target) =>
        check kind target.writable
        return ← lendSlot target
      | _ => throw (name.error "expected a scalar slot")
    | .active cap sym =>
      let (kind, target) ← activeReference (← symbolSlot view cap sym) sym
      check kind.valueType kind.writable
      return target
    | .field (.active cap sym) label => activeField view cap sym label
    | .field base label => field (← object view env base read) label
    | _ => throw ((exprSite e).error "expected a scalar slot")
  check place.kind.valueType place.base.writable
  let id ← fresh fun i => .embedded i place.base place.offset
  return .managed id place.base.owner slot

-- Keep a place live through the remaining actuals. Only a value like
-- Display's by-value maximum needs a local for the readonly call.
private def wordReceiver (env : Env) (e : Expr) (lend : Expr → LentSlot → Build Slot) :
    Build Slot := do
  if let .atom name := e then
    if let some (.bits v home) ← localBinding env name then
      unless v.kind == .word do throw (name.error "expected a word receiver")
      let id ← fresh fun i => .localVal i v
      return ← lendSlot (automaticSlot id home)
  lend e (.word none false)

-- Use only the written receiver, even if preparing another input has
-- since changed the target of a field.
private def receiverStart : Expr → Token
  | .field parent _ => receiverStart parent
  | .active (some qualifier) _ => qualifier
  | e => exprSite e

private def locationLoan (uuid : RecordShape) (name : Token) : Build Loan := do
  let some file := name.site.loose | throw (name.error "seed needs a loose source for source_location")
  let id ← fresh fun i => .location i file name.site.line (name.site.offset - name.site.start + 1)
  return ⟨.location uuid, .image, false, .temporary id⟩

-- In this subset the one optional site comes after every ordinary input.
-- Supplying a value skips the default, even in a file without a loose site.
private def bindTrailingSite (callee : Token) (sig : Signature) (args : List Actual) :
    Build (List Actual × Option LocationDefault) := do
  let count := sig.params.length
  if args.length == count then
    if let some (.request label) := args.getLast? then
      let some source := sig.locationDefault? | throw (label.error "no location default")
      unless label.text == source.label do throw (label.error "expected the trailing location parameter")
      return (args.dropLast, some source)
    return (args, none)
  if args.length + 1 == count then
    if let some (.request label) := args.getLast? then throw (label.error "missing required argument")
    if let some source := sig.locationDefault? then return (args, some source)
  throw (callee.error s!"expected {count} arguments")

private def prepareCall (view : View X) (env : Env)
    (transfer : Expr → ValueType → Build Value) (lend : Expr → LentSlot → Build Slot)
    (borrow : Expr → Layout → Build Loan) (stored : Expr → Build (Option StoredRef))
    (callee : Token) (call : BoundCall)
    (prepare : List Token → List Command → HereContract → List (String × Owner) → Build Argument)
    (clause : Option CallClause) :
    Build (Signature × Nat × List (String × Owner)) := do
  let sig := call.sig
  if (← get).caller == .function && sig.kind == .procedure then
    throw (callee.error "a function cannot invoke a procedure")
  if let some (.qualified (_, cap)) := sig.rule then
    for sym in cap.ceiling do requireSymbol callee sym
  let (args, requested) ← bindTrailingSite callee sig call.args
  let mut owners : List (String × Owner) := []
  let flexible := sig.parameters.map Prod.snd
  let mut equations := []
  -- Evaluate ordinary arguments in order. Here inputs can depend on
  -- types and owner roles supplied by later ordinary arguments.
  let mut inputs : List (Formal → List (String × Owner) → Build Argument) := []
  let params := sig.params.toArray
  for actual in args, pos in [:args.length] do
    let i := call.slots[pos]?.getD pos
    let some param := params[i]? | throw (callee.error "missing call input")
    if let .callback names body := actual then
      unless param matches .observer _ do throw (callee.error "unexpected here argument")
      inputs := (fun formal roles => do
        let .observer contract := formal | throw (callee.error "expected a here parameter")
        prepare names body contract roles) :: inputs
      continue
    let .expression e := actual | throw (callee.error "expected an expression")
    if param matches .observer _ then
      let .atom name := operandOf e | throw ((exprSite e).error "expected a here parameter")
      let some (.observer source actual) ← localBinding env name
        | throw (name.error "expected a here parameter")
      inputs := forwardHere name source actual :: inputs
      continue
    let arg ← match param with
      | .pointer target binder _ writable => do
        let e := operandOf e
        let site := exprSite e
        -- Read the selection now, before another argument can rebind it.
        let src ← stored e
        if let .nullAt _ role := e then
          owners ← bindOwner owners binder (← placementOwner env role) e
        if let some ref := src then
          unless target.arguments.length == ref.target.arguments.length do throw (site.error "wrong pointer target")
          equations ← matchIdentity site flexible equations target.head ref.target.head
          for a in target.arguments, b in ref.target.arguments do
            equations ← matchIdentity site flexible equations a b
          if writable && !ref.writable then throw (site.error "expected a writable pointer target")
          owners ← bindOwner owners binder ref.owner e
        -- Later inputs can establish the owner of a bare null or
        -- restrict the completed role. Only then request its backing.
        let carrier := sig.allocators.lookup binder == some (.reference i)
        inputs := (fun _ roles => do
          let some actual := roles.lookup binder | throw (site.error "unbound pointer owner")
          let controller ← if carrier then some <$> backing site actual else pure none
          return .pointer src controller) :: inputs
        continue
      | .constrained demand => do
        let (actual, arg) ← constrainedArgument view env demand e
        equations ← matchIdentity (exprSite e) flexible equations demand.parameter actual
        pure (.constrained arg)
      | .lexical shape writable => do
        let .atom name := e | throw ((exprSite e).error "seed expects a named view")
        let (record, roles) ← borrowView env name shape writable owners
        owners := roles
        pure (.lexical record.place)
      | .handle identity role => do
        let id ← match e with
          | .atom name => do
            let some (.handle actual id) ← localBinding env name | throw (name.error "expected an owning handle")
            unless identity == actual do throw (name.error "wrong native handle type")
            pure id
          | .active none name => do
            let slot ← symbolSlot view none name
            let .handle actual := slot.contract | throw (name.error "expected an owning handle symbol")
            unless identity == actual do throw (name.error "wrong native handle type")
            requireSymbol name slot.toSymbolRef
            fresh fun i => .readHandle i slot.link
          | _ => throw ((exprSite e).error "expected a handle")
        owners ← bindOwner owners role (.handle id) e
        pure (Argument.handle id)
      | .observer _ => throw (callee.error "expected a here argument")
      | .action shape role => do
        let action ← actionSource view env e shape
        owners ← bindOwner owners role action.owner e
        pure (.action action)
      | .bits k => do pure (Argument.bits (← transfer e k))
      | .predicate input => do pure (Argument.predicate (← predicate view env e input))
      | .wordSelf binder => do
        let target ← wordReceiver env e lend
        owners ← bindOwner owners binder target.owner e
        pure (.slot (.word none false) target)
      | .scalarSlot binder slot => do
        let target ← lend e slot
        owners ← bindOwner owners binder target.owner e
        pure (.slot slot target)
      | .staticInput input => do
        let layout := input.layout
        let l ← borrow e layout
        equations ← matchLoan (exprSite e) flexible equations layout l.layout
        unless l.owner.shares .image do throw ((exprSite e).error "expected a loan in static")
        pure (.loan { l with writable := false })
      | .borrow layout binder writable => do
        let l ← match ← slotArgument? env e layout binder sig.single writable with
          | some slot => pure slot
          | none => borrow e layout
        equations ← matchLoan (exprSite e) flexible equations layout l.layout
        if writable && !l.writable then throw ((exprSite e).error "expected writable storage")
        owners ← bindOwner owners binder l.owner e
        pure (.loan { l with writable })
    inputs := (fun _ _ => pure arg) :: inputs
  -- Reorder only saved inputs. Each delayed use receives its own
  -- instantiated formal. A default has no written operand to permute.
  let mut saved := inFormalOrder call.slots inputs.reverse
  if let some source := requested then
    -- Only this intrinsic has an immutable answer with no callee-entry
    -- computation. General definition defaults belong in the callee.
    let start ← match source.site with
      | .definition intrinsic => pure intrinsic
      | .callee => pure callee
      | .receiver => do
        let .expression base :: _ := args | throw (callee.error "expected a receiver")
        pure (receiverStart base)
    let site ← locationLoan source.uuid start
    saved := saved.concat fun _ _ => pure (.loan site)
  -- Merge with all ordinary evidence before checking the supplied
  -- bodies. Naming an owner does not supply an allocation grant.
  let explicit ← explicitArguments sig clause
  for (name, slot, actual) in explicit do
    if !(slot matches .owner) && !actual.isIdentifier then
      throw (actual.error "expected a type name")
    match slot with
    | .parameter key =>
      equations ← matchIdentity actual flexible equations key (← ofExcept (recordArgument (lookup view) actual))
    | .viewParameter key =>
      equations ← matchIdentity actual flexible equations key (← explicitView view actual)
    | .owner =>
      owners ← bindOwner owners name (← placementOwner env actual) (.atom actual)
  let mut destination := none
  for (binder, input) in sig.allocators do
    let some actual := owners.lookup binder | throw (callee.error "unbound allocating owner")
    let site := ((explicit.lookup binder).map Prod.snd).getD callee
    if input == .destination then
      destination := some (← backing site actual)
    else requireAllocator site actual
  for (name, slot) in sig.slots do
    if (slot matches .owner) && (owners.lookup name).isNone then
      throw (callee.error s!"unbound owner '{name}'")
  let sig ← instantiate view callee sig equations
  let prepared ← (saved.zip sig.params).mapM fun (build, formal) => build formal owners
  -- The receipt and the emitted invocation share the same instantiation.
  return (sig, ← invokePrepared callee sig prepared destination, owners)

/-- Only inspect the selected input type. Ordinary invocation prepares the
    receiver and argument in order, including any nested call, exactly once. -/
private def bindingLayout (env : Env) (name : Token) : Build Layout := do
  match ← localBinding env name with
  | some (.loan l) => return l.layout
  | some (.required layout _) => return layout
  | some (.bits ⟨.word, _⟩ _) | some (.slot .word _) => return .word
  | _ => throw (name.error "unsupported receiver or argument type")

private def pieceInputs (view : View X) (env : Env) (arg : Expr) : Build (List Layout) := do
  let operand := operandOf arg
  match operand with
  | .text _ s => return if nulFree s then [.text, .cstring] else [.text]
  | .choice _ _ (.text _ yes) (.text _ no) =>
    return if nulFree yes && nulFree no then [.text, .cstring] else [.text]
  | _ => pure ()
  let actual ← match operand with
    | .atom t => bindingLayout env t
    | .index parent _ =>
      unless launchVector view env parent do throw ((exprSite arg).error "unsupported method input")
      pure .cstring
    | .cast t _ => do
      if t.text != "UInt64" then throw (t.error "expected a UInt64")
      pure .word
    | .binary op family .. => do
      unless family.result == .word do throw (op.error "expected an integer")
      pure .word
    | .call t actuals => do
      if (← localBinding env t).isSome then throw (t.error "expected a declared callable")
      match ← ofExcept (resolve view t) with
      | .utf8Slice => pure Layout.text
      | fact =>
        let some heads := fact.direct? | throw (t.error "expected a reference result")
        let some (.borrow ty ..) := (← applicable env t heads (actuals.map .expression)).sig.single
          | throw (t.error "expected a reference result")
        pure ty
    | _ => throw ((exprSite arg).error "unsupported method input")
  return [actual]

-- Look up the member family by name before checking the supported
-- overloads. A missing name and incompatible inputs are separate errors.
private def selectMember (view : View X) (env : Env) (name : Token) (methods : Members)
    (args : List Actual) : Build Signature := do
  let heads := methods.filterMap fun (key, sig) => if key == name.text then some sig else none
  let first :: rest := heads | throw (name.error "no visible method with this name")
  if rest.isEmpty then return { first with family := [first.link] }
  if first.params matches .lexical .. :: _ then
    -- Compare the written actuals only. Keep the receiver in the
    -- selected signature and every visible sibling in the family.
    let [candidate] ← candidates env name heads args (fun h => h.params.drop 1)
      | throw (name.error "no matching view method inputs")
    return { candidate.sig with family := heads.map (·.link) }
  let [.expression arg] := args | throw (name.error "expected one method input")
  let sig ← uniqueInput name "method" heads Signature.pieceType (← pieceInputs view env arg)
  return { sig with family := heads.map (·.link) }

private def method (view : View X) (env : Env) (base : Expr) (name : Token)
    (args : List Actual) : Build Signature := do
  let receiver := exprSite base
  let base := operandOf base
  if let .atom t := base then
    if let some (.lexical record) ← localBinding env t then
      let some row := view.record record.identity | throw (t.error "unknown view receiver")
      let .lexical _ _ methods := view.read row | throw (t.error "expected a view receiver")
      return ← selectMember view env name methods args
  let layout ← match base with
    | .atom t => bindingLayout env t
    | .active cap sym => do
      let .reference (.word none _) _ := (← symbolSlot view cap sym).contract
        | throw (sym.error "expected a word reference receiver")
      pure .word
    | .field (.active cap sym) label => do
      if let .bits shape _ := (← symbolSlot view cap sym).contract then
        let some field := (Layout.record shape).field? label.text
          | throw (label.error "unknown product field")
        unless field.kind matches .bits .word _ do throw (label.error "expected a word field")
        pure .word
      else
        let (_, part, _, _) ← activeComponent view cap sym label
        pure part.layout
    | .field parent@(.atom root) label => do
      if let some part ← component? view env parent label then pure part.layout
      else
        let field ← member (← loan env root) label
        match field.kind with
        | .bits .word _ => pure .word
        | .edge target { nullable := false, .. } array => edgeLayout view label target array
        | _ => throw (label.error "expected a word or required reference receiver")
    | _ => throw (receiver.error "unsupported receiver")
  if layout matches .contract _ then
    throw (receiver.error "seed does not yet support calls through a contract")
  let some row := view.receiver layout | throw (receiver.error "unknown receiver type")
  let .type _ members := view.read row | throw (receiver.error "expected a receiver type")
  selectMember view env name members.methods args

private def writerSymbol (view : View X) (name : Token) : Build Writer := do
  if (← get).caller != .procedure then throw (name.error "writer use requires a procedure")
  let .writer writer ← ofExcept (resolve view name) | throw (name.error "expected a writer symbol")
  return writer

-- Validate once in source order. Value construction needs a member and
-- its C field index, while graph initialization needs the placed field.
private def initializers (members : List β) (name : β → String) (ty : Token)
    (fields : List (Token × α)) : Build (List (Token × β × α)) := do
  let mut seen := []
  let mut result := []
  for (label, e) in fields do
    if seen.contains label.text then throw (label.error "duplicate initializer")
    seen := label.text :: seen
    let some f := members.find? (fun f => name f == label.text) | throw (label.error "unknown field")
    result := (label, f, e) :: result
  if seen.length != members.length then throw (ty.error "missing field initializer")
  return result.reverse

private def checkRecord (view : View X) (name : Token) (shape : RecordShape) : Build Unit := do
  let .type (.record actual) _ ← ofExcept (resolve view name)
    | throw (name.error "expected a record type")
  if actual.target != shape.target then throw (name.error "wrong record type")

private def reserveRecord (ty : Token) (shape : RecordShape) (owner : Owner) : Build Loan := do
  let storage ← backing ty owner
  let id ← fresh fun i => .record i ty.site storage shape.size
  return ⟨.record shape, owner, true, .temporary id⟩

private def combineActions (op : Token) (family : ActionFamily) (a b : Action) : Build Action := do
  let cap := a.shape.cap
  unless b.shape.cap.link == cap.link do throw (op.error "different action caps")
  let some build := family.implementation? cap
    | throw (op.error "no selected implementation for this cap")
  if a.shape.input.isSome then throw (op.error "expected a ready left action")
  match family.equation with
  | .sameResult =>
    unless a.shape.same b.shape do throw (op.error "expected two ready actions with a common result")
  | .continuation =>
    unless b.shape.input == some a.shape.result do throw (op.error "result cannot supply continuation input")
  requireAllocator op b.owner
  let receiver ← reserveRecord op build.receiver a.owner
  for (offset, i) in build.writes do
    emit (.writeAction receiver offset (.action [a, b][i]!))
  -- Check the body against its defining cap. The stored actions keep
  -- their selections and invoking the result still needs the actual cap.
  modify fun s => { s with demands := .present op build.cap build.target b.shape.result :: s.demands }
  let shape : ActionType := ⟨cap, none, b.shape.result⟩
  let id ← fresh fun i => .packAction i { receiver with writable := false } build.target
  return ⟨shape, a.owner, .temporary id⟩

private structure ActionPlan where
  owner : Option Owner
  prepare : Owner → Build Action
  deriving Inhabited

-- The contract is known before the owner. Preparation alone materializes
-- the receiver, without invoking the rule.
private def namedRule (name : Token) (sig : Signature) : Except String (ActionType × ActionPlan) := do
  let some (.qualified (_, cap)) := sig.rule
    | throw (name.error "seed presents only cap-qualified procedure rules")
  let some (.bits result) := sig.single | throw (name.error "expected a bits result")
  unless (result.actionScalar?.isSome || result matches .product ..) && sig.parameters.isEmpty &&
      sig.allocators.isEmpty && !sig.throwsIO do
    throw (name.error "expected a nonthrowing scalar or bits product rule")
  let input ← match sig.params with
    | [] => pure none
    | [.bits kind] => pure (some kind)
    | _ => throw (name.error "expected a scalar continuation")
  let shape : ActionType := ⟨cap, input, result⟩
  return (shape, ⟨none, fun owner => do
    let storage ← backing name owner
    modify fun s => { s with demands := .present name cap sig.link result :: s.demands }
    let id ← fresh fun i => .ruleAction i name.site storage sig.link
    return ⟨shape, owner, .temporary id⟩⟩)

-- The factory supplies a ready source and a stateless unary function.
-- No mapper lookup is left to the call site of the resulting action.
private def mappedAction (op : Token) (factory : ReceiverFactory MapRole) (source : Action)
    (mapper : Signature) (target : Operand) : Build Action := do
  let [.bits input] := mapper.params | throw (op.error "expected a unary bits mapper")
  let some (.bits result) := mapper.single | throw (op.error "expected a bits result")
  unless source.shape.input.isNone && source.shape.result == input do
    throw (op.error "ready action result must supply the mapper input")
  unless result matches .boolean | .word | .product .. do throw (op.error "unsupported mapped result")
  requireAllocator op source.owner
  let fields := factory.fields.map fun (label, role) =>
    (label, if role == .source then FieldKind.action source.shape else .mapper input result)
  let row := RecordShape.place factory.receiver fields
  let some src := row.fields.find? (·.kind matches .action _) | throw (op.error "missing source")
  let some fn := row.fields.find? (·.kind matches .mapper ..) | throw (op.error "missing mapper")
  let receiver ← reserveRecord op row source.owner
  for role in factory.writes do
    match role with
    | .source => emit (.writeAction receiver src.offset (.action source))
    | .mapper => emit (.writeAction receiver fn.offset (.mapper mapper target))
  -- Prepare self.mapper(self.source()) for this mapper. At invocation
  -- the stored mapper tag identifies this specialization of the method.
  let self : Loan := ⟨.record row, source.owner, false, .parameter 0⟩
  let steps : Array Step := #[
    .readAction 0 self src.offset,
    .runAction 1 { source with operand := .temporary 0 } none,
    .invoke 2 mapper [.bits ⟨input, .temporary 1⟩] none .propagate,
    .deliver ⟨result, .temporary 2⟩]
  let call : ReceiverCall := ⟨factory.factory, factory.method, mapper.link, fn.offset, source.shape, result, steps⟩
  modify fun s => { s with demands := .receiver op call :: s.demands }
  let id ← fresh fun i => .packAction i { receiver with writable := false } factory.method
  return ⟨⟨source.shape.cap, none, result⟩, source.owner, .temporary id⟩

private def mappingPlan (view : View X) (env : Env) (op : Token) (factory : ReceiverFactory MapRole)
    (first : MapRole) (source : ActionPlan) (mapper : Expr) : Build ActionPlan := do
  let .atom name := mapper | throw ((exprSite mapper).error "expected a named mapper")
  if (← localBinding env name).isSome then throw (name.error "expected a named mapper")
  let some (.owned sig) := lookup view name.text | throw (name.error "expected an owned function")
  unless (sig.rule matches some .plain) && sig.kind == .function && !sig.throwsIO &&
      sig.parameters.isEmpty && sig.allocators.isEmpty do
    throw (name.error "expected a nonthrowing monomorphic function mapper")
  let prepare := fun owner => do
    let storage ← backing name owner
    let id ← fresh fun i => .ruleAction i name.site storage sig.link
    pure (Operand.temporary id)
  return ⟨source.owner, fun owner => do
    match first with
    | .source =>
      let action ← source.prepare owner
      mappedAction op factory action sig (← prepare owner)
    | .mapper =>
      let target ← prepare owner
      mappedAction op factory (← source.prepare owner) sig target⟩

private structure BindingTarget where
  link : Link
  plan : ActionPlan
  input : Element
  residual : ActionType

private def bindingTarget (view : View X) (env : Env) (target : Expr) :
    Except String BindingTarget := do
  let .atom name := target | throw ((exprSite target).error "expected a named binding target")
  if (env.lookup name.text).isSome then throw (name.error "expected a named binding target")
  let some (.owned sig) := lookup view name.text | throw (name.error "expected an owned binding target")
  let (shape, plan) ← namedRule name sig
  let some input := shape.input.bind ValueType.actionScalar?
    | throw (name.error "expected a unary bool, UInt64 or branded word rule")
  return ⟨sig.link, plan, input, { shape with input := none }⟩

-- Bind the leading bits of a unary owned rule, leaving an empty tail.
-- The target, the saved value and the receiver are prepared in that order.
private def bindingPlan (view : View X) (env : Env) (op : Token) (factory : ReceiverFactory BoundRole)
    (target actual : Expr) (read : Expr → ValueType → Build Value) : Build ActionPlan := do
  let rule ← ofExcept (bindingTarget view env target)
  let kind := rule.input
  return ⟨none, fun owner => do
    let action ← rule.plan.prepare owner
    let value ← read actual kind.valueType
    let fields := factory.fields.map fun (label, role) =>
      (label, if role == .target then FieldKind.action action.shape else .bits kind true)
    let row := RecordShape.place factory.receiver fields
    let some slot := row.fields.find? (·.kind matches .action _) | throw (op.error "missing target")
    let some saved := row.fields.find? (·.kind matches .bits ..) | throw (op.error "missing saved input")
    let receiver ← reserveRecord op row owner
    for role in factory.writes do
      match role with
      | .target => emit (.writeAction receiver slot.offset (.action action))
      | .saved => emit (.store ⟨kind, receiver, .field saved.offset⟩ value)
    let self : Loan := ⟨.record row, owner, false, .parameter 0⟩
    let steps : Array Step := #[
      .readAction 0 self slot.offset,
      .load 1 ⟨kind, self, .field saved.offset⟩,
      .runAction 2 { action with operand := .temporary 0 } (some ⟨kind.valueType, .temporary 1⟩),
      .deliver ⟨action.shape.result, .temporary 2⟩]
    let call : ReceiverCall := ⟨factory.factory, factory.method, rule.link, slot.offset,
      action.shape, action.shape.result, steps⟩
    modify fun s => { s with demands := .receiver op call :: s.demands }
    let id ← fresh fun i => .packAction i { receiver with writable := false } factory.method
    return ⟨rule.residual, owner, .temporary id⟩⟩

-- Every admitted operation relates both operands and its result to one
-- owner. A right operand may establish it for the entire left subtree.
private partial def planAction (view : View X) (env : Env) (read : Expr → ValueType → Build Value)
    (e : Expr) : Build ActionPlan := do
  match operandOf e with
  | .atom t =>
    match ← localBinding env t with
    | some (.action a) => return ⟨some a.owner, fun _ => pure a⟩
    | some _ => throw (t.error "expected an action")
    | none =>
      let some (.owned sig) := lookup view t.text | throw (t.error "expected an action")
      return (← ofExcept (namedRule t sig)).2
  | .field receiver name =>
    let (action, reads) ← nested do
      let base ← container view env receiver
      storedAction base name (← member base name)
    return ⟨some action.owner, fun _ => do
      for step in reads do emit step
      return action⟩
  | .call op [x, y] =>
    if (← get).caller != .procedure then throw (op.error "procedure operation in a function")
    if (← localBinding env op).isSome then throw (op.error "expected a selected operation")
    if let some (.template _ checked) := lookup view op.text then
      match ← ofExcept (checked.mapError op.error) with
      | .mapping factory first =>
        let (source, mapper) := if first == .source then (x, y) else (y, x)
        return ← mappingPlan view env op factory first (← planAction view env read source) mapper
      | .binding factory => return ← bindingPlan view env op factory x y read
    let .operation family ← ofExcept (resolve view op) | throw (op.error "expected an action operation")
    let left ← planAction view env read x
    let right ← planAction view env read y
    if let (some a, some b) := (left.owner, right.owner) then
      unless a.shares b do throw (op.error "expected a common action owner")
    return ⟨left.owner <|> right.owner, fun owner => do
      let a ← left.prepare owner
      let b ← right.prepare owner
      combineActions op family a b⟩
  | _ => throw ((exprSite e).error "expected an action expression")

private def compose (view : View X) (env : Env) (e : Expr) (placement : Option Token)
    (read : Expr → ValueType → Build Value) : Build Action := do
  let plan ← planAction view env read e
  if let some site := placement then
    let owner ← placementOwner env site
    if let some prior := plan.owner then
      unless prior.shares owner do throw (site.error "expected the same action owner")
    return ← plan.prepare owner
  let some owner := plan.owner | throw ((exprSite e).error "expected an action owner")
  plan.prepare owner

-- Both operands have already run, in source order. The result context
-- cannot choose an extension or reinterpret same-brand arithmetic.
private def applyOperator (view : View X) (op : Token) (family : Operator)
    (a b : Value) : Build Value := do
  if a.kind != b.kind then
    let (.brand first, .brand second) := (a.kind, b.kind)
      | throw (op.error "incompatible value type")
    let some (.catalog selected methods) := lookup view op.text
      | throw (op.error "expected a selected operator family")
    unless selected == family do throw (op.error "different operator family")
    let some sig := methods.lookup (first,second)
      | throw (op.error "no matching operator method for these brands")
    let some (.bits result) := sig.single | throw (op.error "expected a bits result")
    let sig := { sig with family := methods.map (·.2.link) }
    let id ← invokePrepared op sig [.bits a, .bits b] none
    return ⟨result, .temporary id⟩
  let supported : Bool := match a.kind with
    | .word => true
    -- Addition and subtraction retain the operand brand.
    | .brand _ => family == .add || family == .sub || family.result == .boolean
    | .byte => family.result == .boolean || family == .sub
    | .boolean | .i32 | .enumeration _ => family == .eq
    | _ => false
  unless supported do
    throw (op.error "unsupported operand type")
  let id ← fresh fun i => .binary i op.site family a b
  pure (Value.mk (family.resultFor a.kind) (.temporary id))

-- The result of a statement call is known only after selection. In
-- particular a bottom call has no normal continuation. Later steps
-- were checked too, but cannot make that sequence fall through.
private partial def completes (steps : Array Step) : Bool :=
  steps.any fun
  | .terminate .. | .exit .. | .deliver .. | .returnView .. | .returnRegion ..
  | .deliverPointer .. | .deliverRef .. => true
  | .protect _ body handler => completes body && completes handler
  | .invoke _ head _ _ _ => (head.single matches some .bottom)
  | .branch _ yes no => completes yes && completes no
  | .cases _ arms fallback =>
    -- Selection has established coverage. A guarded alternative already
    -- contains its fallback on the false branch.
    arms.all (fun (_, body) => completes body) && fallback.all completes
  | _ => false

private def hereArguments (read : Expr → ValueType → Build Value) (borrow : Expr → Layout → Build Loan)
    (callee : Token) (cb : Callback) (inputs : List HereInput) (args : List Actual) :
    Build (List HereArgument) := do
  if inputs.length != args.length then throw (callee.error "wrong callback input count")
  modify fun s => { s with demands := .invoke callee cb.formal s.supplied :: s.demands }
  let mut prepared := []
  for actual in args, input in inputs do
    let .expression e := actual | throw (callee.error "expected a here input")
    let arg ← match input with
      | .bits kind => do pure (HereArgument.bits (← read e kind))
      | .loan layout binder writable => do
        let l ← borrow e layout
        unless l.layout.sameType layout && l.owner.shares (.parameter binder) &&
            (!writable || l.writable) do
          throw (callee.error "wrong callback input, owner or access")
        pure (.loan { l with writable })
    prepared := arg :: prepared
  return prepared.reverse

private def observeBool (read : Expr → ValueType → Build Value) (borrow : Expr → Layout → Build Loan)
    (callee : Token) (cb : Callback) (contract : HereContract) (args : List Actual) : Build Value := do
  unless contract.result matches .boolean do throw (callee.error "expected a Boolean callback")
  let actuals ← hereArguments read borrow callee cb contract.inputs args
  let handler ← ioExit callee contract.throwsIO
  let id ← fresh fun i => .observe cb actuals (.boolean i) handler
  return ⟨.boolean, .temporary id⟩

private def observeLoan (read : Expr → ValueType → Build Value) (borrow : Expr → Layout → Build Loan)
    (callee : Token) (cb : Callback) (contract : HereContract) (args : List Actual) : Build Loan := do
  let .borrow layout role writable := contract.result
    | throw (callee.error "expected a reference callback")
  let actuals ← hereArguments read borrow callee cb contract.inputs args
  let handler ← ioExit callee contract.throwsIO
  let id ← fresh fun i => .observe cb actuals (.borrow i) handler
  return ⟨layout, .parameter role, writable, .temporary id⟩

-- Only if-groups inherit the callable's registration site in this slice.
-- A shorter-lived binding must never be referenced from its drain.
private inductive CommandSite where
  | unavailable
  | full
  | callable
  | group (outerCount : Nat)

-- Both forms own the same single disposal slot. The new handle is
-- available to its binding only after successful preparation.
private def acquireHandle (view : View X) (site : CommandSite) (name : Token)
    (identity : Link) (ctor : Token) : Build Nat := do
  unless (site matches .callable) && !(← get).ownsHandle do
    throw (name.error "seed supports one owning handle in the callable scope")
  let .handle actual throwsIO ← ofExcept (resolve view ctor) | throw (ctor.error "expected a handle constructor")
  unless identity == actual do throw (ctor.error "wrong handle constructor")
  if throwsIO then
    unless (← get).propagation matches .caller do
      throw (ctor.error "seed needs a throws clause for checked handle acquisition")
  let index ← fresh fun i => .acquire i ctor.text
  modify fun s => { s with ownsHandle := true }
  return index

private inductive VoidUse where
  | statement
  | discard
  | returned

private def finishVoid (site : Token) : Build Unit := do
  match (← get).destination with
  | .localVoid => emit .finish
  | .outwardVoid => emit .outwardVoid
  | _ => throw (site.error "expected a void callable")

mutual
-- The result owner is already determined by the supplied body or
-- the selected intrinsic. No placement clause can redirect either.
private partial def boundLoan? (view : View X) (env : Env) (e : Expr) : Build (Option Loan) := do
  let .call name args := e | return none
  match ← localBinding env name with
  | some (.observer cb contract) =>
    return some (← observeLoan (transferValue view env) (reference view env) name cb contract (args.map .expression))
  | some _ => return none
  | none =>
    let some (.sourceLocation uuid) := lookup view name.text | return none
    unless args.isEmpty do throw (name.error "source_location takes no arguments")
    return some (← locationLoan uuid name)

private partial def textInput (view : View X) (env : Env) (e : Expr) : Build Loan := do
  if let .index .. := operandOf e then
    return ← object view env e (fun input k => value view env input (some k))
  directLoan view env e .text

private partial def textLoan (view : View X) (env : Env) (e : Expr) : Build Loan := do
  let input ← textInput view env e
  unless input.layout matches .text | .cstring do throw ((exprSite e).error "expected a String")
  return input

private partial def textPiece (view : View X) (env : Env) (e : Expr) : Build TextPiece := do
  let input ← textInput view env e
  match input.layout with
  | .text | .cstring => return .immutable input
  | .builder .. => return .builder input
  | _ => throw ((exprSite e).error "expected a String or builder")

private partial def reference (view : View X) (env : Env)
    (e : Expr) (expected : Layout) : Build Loan := do
  let read := fun e k => value view env e (some k)
  let e := operandOf e
  match e with
  | .placedRecord ty owner fields => makeRecord view env ty [] (some owner) fields
  | .choice _ test (yes@(.text ..)) (no@(.text ..)) =>
    let cond ← read test .boolean
    let (a, left) ← nested (directLoan view env yes expected)
    let (b, right) ← nested (directLoan view env no expected)
    let id ← fresh fun i => .chooseText i cond left right a b
    return ⟨a.layout, .image, false, .temporary id⟩
  | .call name args =>
    if let some ref ← boundLoan? view env e then return ref
    if (env.lookup name.text).isSome then throw (name.error "expected a declared callable")
    match ← ofExcept (resolve view name) with
    | .utf8Slice =>
      if (← get).scopeId.isSome then throw (name.error "seed needs a callable scope for a text slice")
      let [source, first, past] := args | throw (name.error "expected text and byte bounds")
      let text ← textLoan view env source
      let start ← read first .word
      let stop ← read past .word
      let storage ← backing name .frame
      let id ← fresh fun i => .slice i name.site storage text start stop
      return ⟨.text, .frame, false, .temporary id⟩
    | fact =>
      let some heads := fact.direct? | throw (name.error "expected a reference result")
      let actuals := args.map Actual.expression
      let call ← applicable env name heads actuals
      let (actual, result) ← invoke view env name call
      returned name actual result
  | .invocation .. =>
    -- The inner call supplies its own owner and access. The receiving
    -- argument checks that loan only after ordinary delivery.
    let (sig, result) ← invokeResult view env e
    returned (exprSite e) sig result
  | .index .. => object view env e read
  | _ => directLoan view env e expected

private partial def invoke (view : View X) (env : Env) (callee : Token) (call : BoundCall)
    (clause : Option CallClause := none) :
    Build (Signature × Nat × List (String × Owner)) :=
  let lend := scalarArgument view env (fun e k => value view env e (some k))
  prepareCall view env (transferValue view env) lend (reference view env) (storedSource view env)
    callee call (prepareObserver view env callee) clause

-- The destination is already selected. Convert its source once, without
-- changing how an index, a loan or an operator operand is checked.
private partial def transferValue (view : View X) (env : Env) (e : Expr)
    (kind : ValueType) : Build Value :=
  value view env e (some kind) (transfer := true)

private partial def value (view : View X) (env : Env) (e : Expr)
    (expected : Option ValueType := none) (transfer := false)
    (numeralDefault : Option ValueType := none) : Build Value := do
  let v ← match e with
    | .handler mode sym => callHandler view sym mode
    | .group _ inner => return ← value view env inner expected transfer numeralDefault
    | .placedRecord ty .. => throw (ty.error "expected a reference result")
    | .spread t => throw (t.error "unsupported argument pack")
    | .nullAt t _ => throw (t.error "expected a pointer context")
    | .active cap sym => do
      let slot ← symbolSlot view cap sym
      if slot.contract matches .reference .. then
        let (kind, target) ← activeReference slot sym
        pure ⟨kind.valueType, .temporary (← fresh fun i => .readSlot i kind.valueType target)⟩
      else if let .scalar kind := slot.contract then
        requireSymbol sym slot.toSymbolRef
        let id ← fresh fun i => .readScalar i slot.link kind
        pure ⟨kind.valueType, .temporary id⟩
      else readProduct (← activePayload slot sym) sym
    | .rune _ c => pure ⟨.rune, .literal c.toNat.toUInt64⟩
    | .cast t arg => do
      let annotation := lookup view t.text
      if let some (.type (.record target) _) := annotation then
        let converted ← convertProduct t (← value view env arg) target
        return ← requireKind e converted expected
      let kind ← match t.text, annotation with
        | "UInt8", _ => pure ValueType.byte
        | "UInt32", _ => pure ValueType.u32
        | "UInt64", _ => pure ValueType.word
        | "Int32", none => pure ValueType.i32
        | _, _ => do
          match ← ofExcept (resolve view t) with
          | .type (.brand id) _ => pure (.brand id)
          | .type (.enumeration id members) _ =>
            let .atom member := arg | throw (t.error "expected an enum member")
            if (env.lookup member.text).isSome || (lookup view member.text).isSome then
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
        | .word, .i32 =>
          pure ⟨kind, .temporary (← fresh fun i => .narrowInt32 i t.site v)⟩
        | .rune, .u32 | .byte, .word | .u32, .word | .word, .brand _ | .brand _, .word =>
          pure ⟨kind, .temporary (← fresh fun i => .cast i kind v)⟩
        | _, _ => throw (t.error "unsupported conversion")
    | .negate _ arg => do
      let v ← value view env arg (some .boolean)
      pure ⟨.boolean, .temporary (← fresh fun i => .negate i v)⟩
    | .enumCase site subject arms => do
      let test ← value view env subject
      let .enumeration link := test.kind | throw (site.error "expected an enum value")
      let labels ← enumLabels view site link
      let mut choices := []
      let mut kind := expected
      let mut fallback := none
      for (label, expr) in arms do
        if fallback.isSome then throw (label.error "expected the wildcard arm last")
        let tag ← if label.text == "_" then pure none else do
          let tag ← enumTag labels label
          if (choices.lookup tag).isSome then throw (label.error "duplicate enum arm")
          pure (some tag)
        let (item, body) ← nested (value view env expr kind transfer numeralDefault)
        kind := some item.kind
        match tag with
        | some t => choices := (t, body, item) :: choices
        | none => fallback := some (body, item)
      if fallback.isNone && choices.length != labels.length then
        throw (site.error "seed requires exhaustive enum cases")
      let some k := kind | throw (site.error "empty enum case")
      pure ⟨k, .temporary (← fresh fun i => .enumCase i test k choices.reverse fallback)⟩
    | .presence subject binding absent present => do
      let (cond, scope) ← presence view env subject binding
      let (a, left) ← nested (value view scope present expected transfer numeralDefault)
      let (b, right) ← nested (value view env absent (some a.kind) transfer)
      pure ⟨a.kind, .temporary (← fresh fun i => .decide i cond left right a b)⟩
    | .choice _ test yes no => do
      let cond ← value view env test (some .boolean)
      let (a, left) ← nested (value view env yes expected transfer numeralDefault)
      let (b, right) ← nested (value view env no (some a.kind) transfer)
      pure ⟨a.kind, .temporary (← fresh fun i => .decide i cond left right a b)⟩
    | .identity site left right => do
      let a ← identityTarget view env left
      let b ← identityTarget view env right
      unless a.owner.shares b.owner do throw (site.error "reference identity needs a proven shared owner")
      -- A record and its first embedded field can start at the same offset.
      unless a.layout.sameType b.layout do throw (site.error "seed compares only targets of the same type")
      let id ← fresh fun i => .sameTarget i a.operand b.operand
      pure ⟨.boolean, .temporary id⟩
    | .logical _ conjunction left right => do
      let a ← value view env left (some .boolean)
      let id ← fresh fun i => .localVal i a
      let (_, rhs) ← nested do
        emit (.assign (.localVal id .here) (← value view env right (some .boolean)))
      emit (if conjunction then .branch a rhs #[] else .branch a #[] rhs)
      pure ⟨.boolean, .temporary id⟩
    | .construct t fields => do
      let fact ← ofExcept (resolve view t)
      if let .type (.record row) _ := fact then
        let some (kind@(.product link members _)) := row.valueType? | throw (t.error "expected a bits product")
        let args ← initializers members.zipIdx (·.1.name) t fields
        let parts ← args.mapM fun (_, (field, i), arg) => do
          return (i, ← transferValue view env arg field.kind)
        let id ← fresh fun i => .product i link parts
        return ← requireKind e ⟨kind, .temporary id⟩ expected
      if fact matches .storedConstructor .. then throw (t.error "stored sum requires a reference")
      let .constructor shape tag := fact | throw (t.error "expected a constructor")
      let variant := shape.variants[tag]!
      let mut saved := []
      for (label, arg) in fields do
        let some kind := variant.fields.lookup label.text | throw (label.error "unknown payload field")
        if (saved.lookup label.text).isSome then throw (label.error "duplicate payload field")
        let v ← transferValue view env arg kind
        saved := (label.text, v) :: saved
      let payload ← variant.fields.mapM fun (label, _) => do
        let some v := saved.lookup label | throw (t.error s!"missing field '{label}'")
        return v
      let id ← fresh fun i => .construct i shape tag payload
      pure ⟨.sum shape.link, .temporary id⟩
    | .invocation (some receiver) name args clause => do
      if let some result ← fieldCall? env receiver name args (transferValue view env) clause then
        pure result
      else
        let sig ← method view env receiver name args
        let some (.bits kind) := sig.single | throw (name.error "expected a single value result")
        let (_, id, _) ← invoke view env name {sig, args := .expression receiver :: args} clause
        pure ⟨kind, .temporary id⟩
    | .invocation none t args clause => do
      let call ← directCall view env t args
      let some (.bits kind) := call.sig.single | throw (t.error "expected a single value result")
      let (_, id, _) ← invoke view env t call clause
      pure ⟨kind, .temporary id⟩
    | .call t args => do
      let read := fun a k => value view env a (some k)
      if let some arg ← localBinding env t then
        if arg.dataReceiver then
          let op := Expr.invocation (some (.atom t)) { t with text := "()" } (args.map .expression) none
          return ← value view env op expected transfer numeralDefault
        match arg with
        | .observer cb contract =>
          observeBool (transferValue view env) (reference view env) t cb contract (args.map .expression)
        | .action action =>
          invokeAction t action args (transferValue view env)
        | .predicate input target =>
          let [a] := args | throw (t.error "expected one predicate argument")
          let operand ← read a input
          let id ← fresh fun i => .apply i target operand
          pure ⟨.boolean, .temporary id⟩
        | _ => throw (t.error "expected a callable value")
      else
        match ← ofExcept (selected view t) with
        | .template _ checked =>
          -- Check the inner actual once before attributing a residual
          -- signature to f $ (g $ x). No receiver is needed on this path.
          if let (.ok (.binding _), [target, actual]) := (checked, args) then
            if let .ok rule := bindingTarget view env target then
              discard (read actual rule.input.valueType)
              throw (actionMismatch view t expected rule.residual)
          throw (t.error "unsupported generic instantiation")
        | .utf8Size =>
          let [source] := args | throw (t.error "expected one String")
          let text ← textLoan view env source
          pure ⟨.word, .temporary (← fresh fun i => .size i text)⟩
        | .utf8Byte =>
          let [source, index] := args | throw (t.error "expected a String and an offset")
          let text ← textLoan view env source
          let atByte ← read index .word
          let id ← fresh fun i => .index i t.site text atByte (.scalar .byte)
          load ⟨.byte, text, .element id⟩
        | .appendSpan =>
          let [.atom dest, source, first, past] := args
            | throw (t.error "expected a builder, bytes and byte bounds")
          let out ← loan env dest
          unless out.writable && (out.layout matches .builder ..) do
            throw (dest.error "expected a writable builder")
          requireAllocator dest out.owner
          let bytes ← container view env source
          let axis ← byteAxis (exprSite source) bytes
          let start ← read first axis
          let stop ← read past axis
          let id ← fresh fun i => .appendSpan i t.site out bytes start stop
          pure ⟨.boolean, .temporary id⟩
        | .decodeUtf8 =>
          let [.atom dest, first, limit, .atom source] := args
            | throw (t.error "expected a Rune slot, first, limit and byte array")
          let some (.slot .rune (.localVal target _)) := env.lookup dest.text
            | throw (dest.error "expected a writable Rune local")
          -- Looking up the named loan emits no evaluation steps.
          let bytes ← loan env source
          let axis ← byteAxis source bytes
          let start ← read first axis
          let stop ← read limit axis
          let id ← fresh fun i => .decodeUtf8 i target start stop bytes t.site
          pure ⟨.word, .temporary id⟩
        | fact =>
          let some heads := fact.direct? | throw (t.error "expected a function")
          let actuals := args.map Actual.expression
          let call ← applicable env t heads actuals
          let some (.bits kind) := call.sig.single | throw (t.error "expected a single value result")
          let (_, id, _) ← invoke view env t call
          pure ⟨kind, .temporary id⟩
    | .atom t => do
      if t.text.toInt?.isSome then
        let some kind := expected <|> numeralDefault | throw (t.error "seed needs a typed integer context")
        literal t kind
      else
        match t.text with
        | "true" => pure ⟨.boolean, .literal 1⟩
        | "false" => pure ⟨.boolean, .literal 0⟩
        | _ =>
          match ← selectedBinding env t with
          | some (.bits v _) => pure v
          | some (.loan l) =>
            match l.layout with
            | .record _ => readProduct l t
            | _ => throw (t.error "expected a scalar or flat product")
          | some (.slot k target) =>
            -- A later argument can write this same slot through a loan.
            pure ⟨k, .temporary (← fresh fun i => .readSlot i k target)⟩
          | some (.action action) => throw (actionMismatch view t expected action.shape)
          | none =>
            if lookup view t.text matches some .prefixValue then
              throw (t.error "seed cannot read a module value")
            throw (t.error "expected a scalar")
          | _ => throw (t.error "expected a scalar")
    | .field (.active cap sym) f => load (← activeField view cap sym f)
    | .field n f => do
      if let some v ← localValue? view env e (fun arg => value view env arg) then pure v
      else
        let l ← object view env n (fun e k => value view env e (some k))
        match f.text, arrayShape? l.layout with
        | "size", some shape => pure ⟨shape.indexType, .temporary (← fresh fun i => .size i l)⟩
        | _, _ => readField view l f expected
    | .index n idx => do
      let l ← container view env n
      load (← element (exprSite n).site l fun axis => value view env idx (some axis))
    | .text t _ => throw (t.error "expected a String loan context")
    | .bytes t _ => throw (t.error "expected an array context")
    | .binary op family left right => do
      -- A bare numeral emits no steps. Its peer supplies the operand type.
      let (a, b) ← if let some t := left.bareNumeral? then do
          let b ← value view env right none
          pure (← literal t b.kind, b)
        else do
          let a ← value view env left none
          -- For a possible extension, read the other typed operand on
          -- its own. A bare numeral still needs its original context.
          let independent := (a.kind matches .brand _) && (family matches .add | .sub) &&
            right.bareNumeral?.isNone
          pure (a, ← value view env right (if independent then none else some a.kind))
      applyOperator view op family a b
  if transfer && expected == some .word && (v.kind matches .byte | .u32) then
    return ⟨.word, .temporary (← fresh fun i => .cast i .word v)⟩
  requireKind e v expected

-- A wildcard can be the only arm. Choose from the subject, and keep the
-- prepared base when a field turns out to be an accessor.
private partial def caseSubject (view : View X) (env : Env) (e : Expr) : Build CaseSubject := do
  match e with
  | .atom n =>
    if env.lookup n.text matches some (.loan _) | some (.outerLoan _) | some (.ownedRegion ..)
        | some (.required ..) | some (.outerRequired ..) then
      return .stored (← loan env n)
  | .field parent label =>
    if let some v ← localValue? view env e (fun arg => value view env arg) then return .value v
    if let some l ← component? view env parent label then return .stored l
    let base ← object view env parent (fun arg kind => value view env arg (some kind))
    if (base.layout.field? label.text).any (fun f => f.kind matches .edge ..) then
      return .stored (← projectLoan view base label)
    return .value (← readField view base label none)
  | _ => pure ()
  return .value (← value view env e)

private partial def call (view : View X) (env : Env) (callee : Token) (args : List Actual) :
    Build (Nat × Signature) := do
  let selected ← directCall view env callee args
  if selected.sig.single.isSome then throw (callee.error "expected a void or named result")
  let (_, id, _) ← invoke view env callee selected
  return (id, selected.sig)

private partial def store (view : View X) (env : Env) (dest e : Expr) : Build Unit := do
  if let .active cap sym := dest then
    let (kind, target) ← activeReference (← symbolSlot view cap sym) sym
    unless kind.writable do throw (sym.error "readonly reference target")
    emit (.assign target (← transferValue view env e kind.valueType))
    return
  let replace := fun (n : Token) (dest : Loan) => do
    unless dest.writable do throw (n.error "readonly destination")
    let .record shape := dest.layout | throw (n.error "expected a product")
    let some (kind, slots) := shape.scalarStorage?
      | throw (n.error "expected a product of Boolean, UInt64, branded word or enum fields")
    unless shape.fields.all (·.kind matches .bits _ true) do
      throw (n.error "seed needs writable fields for product replacement")
    -- Keep the selected loan. Even an aliased source must be complete
    -- before the first write, and a failed call must leave no writes.
    let saved ← transferValue view env e kind
    storeProduct dest slots saved
  if let .atom n := dest then
    match ← selectedBinding env n with
    | some (.slot kind target) =>
      unless target.writable do throw (n.error "readonly slot")
      emit (.assign target (← transferValue view env e kind))
    | some (.loan target) =>
      -- localBinding projects a region's roots for field access.
      -- Transferring the holder itself requires a region operation.
      if env.lookup n.text matches some (.ownedRegion ..) then
        throw (n.error "seed does not transfer whole regions")
      replace n target
    | _ => throw (n.error "expected a writable local")
    return
  if let .field n f := dest then
    if let some (record, i, kind) ← valueSlot? env n f then
      unless record.writable do throw (f.error "readonly view slot")
      emit (.writeView record.place i (← transferValue view env e kind))
      return
    -- localValue? would read a copy. Select the actual automatic slot
    -- and keep the declared field permission even on a mutable val.
    if let .atom key := n then
      if let some (.slot (.product _ fields _) target) := env.lookup key.text then
        let i ← match target with
          | .localVal i _ | .scoped i .. => pure i
          | _ => throw (key.error "expected an automatic product")
        let some (field, j) := fields.zipIdx.find? (·.1.name == f.text)
          | throw (f.error "unknown product field")
        unless field.writable do throw (f.error "readonly product field")
        if field.kind matches .product .. then throw (f.error "expected a scalar field")
        emit (.writeLocalField i j (← transferValue view env e field.kind))
        return
  -- Select and bounds-check before evaluating the right operand.
  let write := fun (p : Place) => do
    unless p.base.writable do throw ((exprSite dest).error "readonly destination")
    emit (.store p (← transferValue view env e p.kind.valueType))
  match dest with
  | .field (.active cap sym) f => write (← activeField view cap sym f)
  | .field n f =>
    let base ← object view env n (fun e k => value view env e (some k))
    if let some p := bitsPlace? base (← member base f) then write p
    else replace f (← projectLoan view base f)
  | .index n idx =>
    write (← element (exprSite n).site (← container view env n) fun axis => value view env idx (some axis))
  | _ => throw ((exprSite dest).error "expected a writable destination")

-- Named receipts, direct bindings and forwarders prepare the same call.
-- The destination constrains the result only after selection.
private partial def invokeResult (view : View X) (env : Env) (e : Expr)
    (missing := "expected a call returning a reference") :
    Build (Signature × Nat × List (String × Owner)) := do
  let name := exprSite e
  let (call, clause) ← match e with
    | .invocation (some receiver) _ args clause => do
      let sig ← method view env receiver name args
      pure (({sig, args := .expression receiver :: args} : BoundCall), clause)
    | .invocation none _ args clause => do pure (← directCall view env name args, clause)
    | .call _ args => do pure (← directCall view env name (args.map Actual.expression), none)
    | _ => throw (name.error missing)
  invoke view env name call clause

private partial def storedSource (view : View X) (env : Env) (e : Expr) : Build (Option StoredRef) := do
  if e matches .nullAt .. then return none
  if let .atom n := e then
    if n.text == "null" then return none
  let asStored := fun (n : Token) (l : Loan) => do
    let some id := l.layout.target? | throw (n.error "expected a stored target")
    pure (StoredRef.mk id l.owner false l.writable l.operand)
  let src ← match e with
    | .placedRecord ty owner fields => do
      -- Complete the fresh target before the caller updates any edge.
      asStored ty (← makeRecord view env ty [] (some owner) fields)
    | .atom n =>
      match ← localBinding env n with
      | some (.pointer ref _) | some (.required _ ref) => snapshot ref
      | some (.loan l) => asStored n l
      | _ => throw (n.error "expected a reference")
    | .call .. | .invocation .. => do
      let name := exprSite e
      if let some ref ← boundLoan? view env e then return some (← asStored name ref)
      let (sig, res) ← invokeResult view env e
      if let some (.pointer layout binder access) := sig.single then
        let role ← pointerOwner name res.2 binder
        let some id := layout.target? | throw (name.error "expected stored target")
        pure (StoredRef.mk id role true access (.temporary res.1))
      else asStored name (← returned name sig res)
    | .field base label => edge (← container view env base) label
    | _ => throw ((exprSite e).error "expected a pointer")
  return some src

private partial def presence (view : View X) (env : Env) (subject : Expr) (binding : Option Pattern) :
    Build (Value × Env) := do
  -- Select once before branching. A returned pointer carries the same
  -- owner and access here as it would in a pointer initializer.
  let some target := (← storedSource view env (operandOf subject)).filter (·.nullable)
    | throw ((exprSite subject).error "expected a pointer")
  let id ← fresh fun i => .present i target
  let some p := binding | return (⟨.boolean, .temporary id⟩, env)
  let layout ← localType view p.ty p.arguments
  unless layout.target? == some target.target && (!p.writable || target.writable) do
    throw (p.ty.error "expected a matching pointer target and access")
  unless target.owner.shares (← placementOwner env p.owner) do throw (p.owner.error "expected the pointer owner")
  let scope ← bind env p.name (.loan ⟨layout, target.owner, p.writable, target.operand⟩)
  return (⟨.boolean, .temporary id⟩, scope)

-- Keep the layout of the selected loan. Converting it to a stored edge
-- loses the named array shape, which a record lookup cannot recover.
private partial def identityTarget (view : View X) (env : Env) (e : Expr) : Build Loan := do
  let e := operandOf e
  let site := exprSite e
  let src ← match e with
    | .placedRecord ty owner fields => makeRecord view env ty [] (some owner) fields
    | .call .. | .invocation .. => do
      if let some ref ← boundLoan? view env e then pure ref
      else
        let (sig, res) ← invokeResult view env e
        returned site sig res
    | _ => container view env e
  -- Distinct arrays reserve separate headers even at length zero.
  -- A nonempty record cannot nest inline within its own type.
  match src.layout with
  | .array .. => return src
  | .record shape =>
    unless shape.target.arguments.isEmpty && shape.size.narrow > 0 && shape.size.wide > 0 do
      throw (site.error "seed needs a nonempty plain record")
    return src
  | _ => throw (site.error "seed needs a required record or named array reference")

private partial def linkSource (view : View X) (env : Env) (e : Expr) (target : Target) (owner : Owner)
    (nullable writable : Bool) : Build (Option StoredRef) := do
  let e := operandOf e
  let some src ← storedSource view env e | do
    unless nullable do throw ((exprSite e).error "required reference cannot be null")
    if let .nullAt _ role := e then
      unless owner.shares (← placementOwner env role) do throw (role.error "wrong null owner")
    return none
  unless src.owner.shares owner && src.target == target && (!src.nullable || nullable) &&
      (!writable || src.writable) do
    throw ((exprSite e).error "expected matching target, owner and access")
  return some src

private partial def linkField (view : View X) (env : Env) (base : Loan) (label : Token) (f : Field)
    (e : Expr) (initializing : Bool) : Build Unit := do
  if let .action shape := f.kind then
    unless base.writable do throw (label.error "readonly binding")
    let source ← actionSource view env e shape
    unless source.owner.shares base.owner do throw (label.error "expected the same action owner")
    emit (.writeAction base f.offset (.action source))
    return
  let .edge target mode _ := f.kind | throw (label.error "expected a stored reference")
  unless base.writable && (initializing || !mode.fixed) do throw (label.error "readonly binding")
  let src ← linkSource view env e target base.owner mode.nullable mode.writable
  emit (.writeEdge base f.offset src)

private partial def fillCells (view : View X) (env : Env) (kind : ArrayElement) (fill : Expr) :
    Build (List Cell) := do
  match kind with
  | .cstring => throw ((exprSite fill).error "seed cannot construct launch arguments")
  | .scalar k => return [⟨k, .fixed 0, ← transferValue view env fill k.valueType⟩]
  | .record shape =>
    let .construct name fields := fill | throw ((exprSite fill).error "expected an inline record fill")
    checkRecord view name shape
    (← initializers shape.fields (·.name) name fields).mapM fun (label, f, e) => do
      let .bits k _ := f.kind | throw (label.error "expected a scalar field")
      return ⟨k, f.offset, ← transferValue view env e k.valueType⟩

private partial def initializeRecord (view : View X) (env : Env) (l : Loan) (ty : Token)
    (shape : RecordShape) (fields : List (Token × Initializer)) : Build Unit := do
  for (label, f, e) in ← initializers shape.fields (·.name) ty fields do
    match f.kind, e with
    | .bits kind _, .transfer arg =>
      let p := Place.mk kind l (.field f.offset)
      emit (.store p (← transferValue view env arg kind.valueType))
    | .embedded child, .transfer (.construct name args) =>
      checkRecord view name child
      let part ← embedded l child f.offset
      initializeRecord view env part name child (args.map fun (n, v) => (n, .transfer v))
    | .embedded child, .transfer arg =>
      let some (kind, slots) := child.flatStorage?
        | throw (label.error "expected a flat product of UInt64, branded words or enum tags")
      -- Prepare the value once, before projecting its fields into the destination.
      let saved ← transferValue view env arg kind
      let part ← embedded l child f.offset
      storeProduct part slots saved
    | .action .., .bind arg | .edge .., .bind arg => linkField view env l label f arg true
    | _, _ => throw (label.error "unsupported field initializer")

-- The destination already exists. Prepare the written inputs once, in
-- source order. Only the resulting operands move into signature order.
private partial def runConstructor (view : View X) (env : Env) (ty : Token) (dest : Loan)
    (ctor : ProductConstructor) (args : List (Expr × Option Token)) : Build Unit := do
  let slots ← ofExcept (bindFixedInputs ty ctor.labels (args.map Prod.snd))
  let prepared ← (args.zip slots).mapM fun ((arg, _), slot) => do
    let some (.bits kind) := ctor.signature.params[slot]?
      | throw (ty.error "expected a value parameter")
    return Argument.bits (← transferValue view env arg kind)
  let ordered := inFormalOrder slots prepared
  discard (invokePrepared ty ctor.signature (ordered ++ [.loan dest]) none)

private partial def makeByCtor (view : View X) (env : Env) (ty : Token)
    (args : List (Expr × Option Token)) (placement : Option Token) : Build Loan := do
  let owner := (← placement.mapM (placementOwner env)).getD .frame
  let (layout, surface) ← ofExcept (concreteType (lookup view) ty)
  match layout with
  | .text =>
    let [(source, none)] := args | throw (ty.error "expected a text input")
    let storage ← backing (placement.getD ty) owner
    let piece ← textPiece view env source
    let id ← fresh fun i => .freeze i ty.site storage piece
    return ⟨.text, owner, false, .temporary id⟩
  | .record shape =>
    let some ctor := surface.ctor | throw (ty.error "no visible product constructor")
    let dest ← reserveRecord ty shape owner
    runConstructor view env ty dest ctor args
    return dest
  | .builder .. =>
    unless args.isEmpty do throw (ty.error "expected empty builder construction")
    let storage ← backing (placement.getD ty) owner
    let id ← fresh fun i => .builder i ty.site storage
    return ⟨layout, owner, true, .temporary id⟩
  | .array _ shape =>
    let [(size, none), (fill, none)] := args | throw (ty.error "expected array size and fill")
    let count ← value view env size (some shape.indexType)
    let init ← fillCells view env shape.element fill
    let storage ← backing (placement.getD ty) owner
    let id ← fresh fun i => .array i ty.site storage shape.element count init
    return ⟨layout, owner, true, .temporary id⟩
  | _ => throw (ty.error "unsupported construction")

private partial def makeRecord (view : View X) (env : Env) (ty : Token) (args : List Token)
    (placement : Option Token) (fields : List (Token × Initializer)) : Build Loan := do
  let owner := (← placement.mapM (placementOwner env)).getD .frame
  if let some (.storedConstructor shape tag) := lookup view ty.text then
    unless args.isEmpty do throw (ty.error "unexpected constructor arguments")
    let fields ← initializers shape.variants[tag]!.2 (·.name) ty fields
    let storage ← backing ty owner
    let id ← fresh fun i => .record i ty.site storage shape.size
    let base := Loan.mk (.storedSum shape) owner true (.temporary id)
    for (label, field, init) in fields do
      match field.kind, init with
      | .loan target, .bind arg =>
        let some link := (payloadType shape target).target? | throw (label.error "expected a stored target")
        let src ← linkSource view env arg link owner false false
        emit (.writeEdge base field.offset src)
      | .scalar kind, .transfer arg =>
        emit (.store ⟨kind, base, .field field.offset⟩ (← transferValue view env arg kind.valueType))
      | _, _ => throw (label.error "initializer does not match payload field mode")
    emit (.store ⟨.byte, base, .field (.fixed 0)⟩ ⟨.byte, .literal tag.toUInt64⟩)
    return base
  let .record shape ← localType view ty args | throw (ty.error "expected a record")
  let target ← reserveRecord ty shape owner
  initializeRecord view env target ty shape fields
  return target

private partial def constructRegion (view : View X) (env : Env) (site : Token) (width : Expr)
    (roots : RecordShape) (initializers : List RootInit) : Build Unit := do
  let bits ← value view env width (some .word)
  let region ← fresh fun i => .beginRegion i site.site bits
  let owner := Owner.region region
  let root ← reserveRecord site roots owner
  let mut seen := []
  for init in initializers do
    if seen.contains init.label.text then throw (init.label.error "duplicate root")
    seen := init.label.text :: seen
    let f ← member root init.label
    let .edge target { nullable := false, writable, .. } _ := f.kind | throw (init.label.error "expected a reference root")
    let .type (.record shape) _ ← ofExcept (resolve view init.ty)
      | throw (init.ty.error "expected a record")
    unless target == shape.target do throw (init.ty.error "wrong root target")
    let child ← reserveRecord init.ty shape owner
    initializeRecord view env child init.ty shape init.fields
    emit (.writeEdge root f.offset (some ⟨target, owner, false, writable, child.operand⟩))
  if seen.length != roots.fields.length then throw (site.error "missing region root")
  emit (.returnRegion region root)

-- Check the call before introducing the new binding. Its result
-- distinguishes fresh lexical slots from an ordinary scalar snapshot.
private partial def viewSource (view : View X) (env : Env) (n : Token) (e : Expr) : Build Binding := do
  let scalar := fun (v : Value) => do
    unless v.kind matches .word | .boolean | .variable _ do throw (n.error "expected a scalar view")
    let id ← fresh fun i => .localVal i v
    localBits ⟨v.kind, .temporary id⟩
  if let .invocation receiver name args clause := e then
    if let some base := receiver then
      if let some v ← fieldCall? env base name args (transferValue view env) clause then
        return ← scalar v
    let (sig, receipt) ← invokeResult view env e
    match sig.single with
    | some (.lexical shape) => return .lexical (← receivedView name shape receipt)
    | some (.bits kind) =>
      return ← scalar ⟨kind, .temporary receipt.1⟩
    | _ => throw (name.error "expected a single value or fresh view result")
  scalar (← value view env e)

-- An ordinary statement can ignore a result. A returned call must
-- produce void itself unless its own operand carries an explicit discard.
private partial def voidCall (view : View X) (env : Env) (receiver : Option Expr)
    (callee : Token) (args : List Actual) (clause : Option CallClause)
    (use : VoidUse) : Build Unit := do
  let transfer := transferValue view env
  let call ← if let some base := receiver then do
    if let some _ ← fieldCall? env base callee args transfer clause then
      if use matches .returned then throw (callee.error "expected a void result")
      return
    pure ({sig := ← method view env base callee args, args := .expression base :: args} : BoundCall)
  else do
    let binding ← localBinding env callee
    if binding.any Binding.dataReceiver then
      return ← voidCall view env (some (.atom callee)) { callee with text := "()" } args clause use
    if let some (.action action) := binding then
      closedCall clause
      if use matches .returned then throw (callee.error "expected a void result")
      discard (invokeAction callee action (← actionInputs callee args) transfer)
      return
    if let some (.observer cb contract) := binding then
      closedCall clause
      match contract.result, use with
      | .void, _ =>
        let actuals ← hereArguments transfer (reference view env) callee cb contract.inputs args
        emit (.observe cb actuals .void (← ioExit callee contract.throwsIO))
      | .boolean, .discard => discard (observeBool transfer (reference view env) callee cb contract args)
      | .borrow .., .discard => discard (observeLoan transfer (reference view env) callee cb contract args)
      | _, _ => throw (callee.error "expected a void callback")
      return
    if binding.isSome then throw (callee.error "expected a callable")
    let fact ← ofExcept (resolve view callee)
    if fact matches .hostExit then
      closedCall clause
      unless (← get).caller == .procedure do throw (callee.error "a function cannot invoke a procedure")
      let [.expression status] := args | throw (callee.error "expected one Int32 status")
      -- Preparation may depart. Only its normal continuation terminates the process.
      emit (.terminate (← transfer status .i32).operand)
      return
    if fact matches .appendUtf8 then
      closedCall clause
      let [.expression (.atom dest), .expression input] := args
        | throw (callee.error "expected a builder and a piece")
      let out ← loan env dest
      unless out.writable && (out.layout matches .builder ..) do
        throw (dest.error "expected a writable builder")
      requireAllocator dest out.owner
      emit (.append callee.site out (← textPiece view env input))
      return
    let some heads := fact.direct? | throw (callee.error "expected a declared callable")
    applicable env callee heads args (some (pieceInputs view env))
  let sig := call.sig
  unless sig.fields.isEmpty do throw (callee.error "unexpected named results")
  match sig.single, use with
  | none, _ | some .bottom, _ => pure ()
  | _, .returned => throw (callee.error "expected a void result")
  | some (.bits _), .discard | some (.borrow ..), .discard | some (.pointer ..), .discard => pure ()
  | some (.bits kind), .statement =>
    unless kind matches .word | .byte | .boolean | .rune | .u32 | .i32 | .brand _ | .enumeration _ | .product .. do
      throw (callee.error "expected a scalar or flat product")
  | _, _ => throw (callee.error "unsupported discarded result")
  let (sig, res) ← invoke view env callee call clause
  -- Discard needs no target access, but the call must still determine its result owner.
  match sig.single with
  | some (.borrow ..) => discard (returned callee sig res)
  | some (.pointer _ binder _) => discard (pointerOwner callee res.2 binder)
  | _ => pure ()

private partial def bindSymbol (view : View X) (env : Env) (sym : Token)
    (slot : SymbolSlot) (source : Expr) : Build Unit := do
  let association ← match slot.contract with
    | .reference kind allocates => do
      let target ← scalarArgument view env (fun e k => value view env e (some k)) source kind
      if allocates then requireAllocator sym target.owner
      emit (.installReference slot.link kind target)
      pure (Association.reference target.owner)
    | .lexical shape grants => do
      let .atom source := source | throw (sym.error "expected a lexical record name")
      let (record, roles) ← borrowView env source shape true []
      for role in grants do
        let some owner := roles.lookup role | throw (sym.error "unbound view role")
        requireAllocator sym owner
      let refs ← record.components.zipIdx.mapM fun ((_, part), i) => do
        let .fixed target := part | throw (sym.error "expected fixed view references")
        return record.field i target
      emit (.installRecord slot.link refs)
      pure (.view roles)
    | _ => throw (sym.error "expected a reference or view symbol")
  modify fun s =>
    { s with supplied := slot.link :: s.supplied, associations := (slot.link, association) :: s.associations }

private partial def commands (view : View X) (initial : Env) (cmds : List Command)
    (result : Option (Single Owner))
    (site : CommandSite := .unavailable) :
    Build Env := do
  let mut env := initial
  for cmd in cmds do
    match cmd with
    | .ownHandle n ty ctor =>
      let .handle id _ ← ofExcept (resolve view ty) | throw (ty.error "expected a handle type")
      let index ← acquireHandle view site n id ctor
      env ← bind env n (.handle id index)
    | .installHandle sym ctor =>
      let slot ← symbolSlot view none sym
      let .handle id := slot.contract | throw (sym.error "expected an owning handle symbol")
      let index ← acquireHandle view site sym id ctor
      emit (.installHandle slot.link index)
      modify fun s => { s with supplied := slot.link :: s.supplied }
    | .protectedCall error ty body handler =>
      ofExcept (requireIOException ty (lookup view ty.text))
      unless site matches .callable do throw (ty.error "seed needs a callable-level try")
      let outer := (← get).propagation
      let id ← nextId
      modify fun s => { s with propagation := .catching id false }
      let (_, attempt) ← nested (commands view env body result)
      let .catching label true := (← get).propagation
        | throw (ty.error "seed needs a checked call in try")
      modify fun s => { s with propagation := outer }
      let scope ← bind env error .caught
      let (_, recover) ← nested (commands view scope handler result)
      emit (.protect label attempt recover)
    | .onExit token body =>
      let valid := match site with
        | .unavailable | .full => false
        | .callable => true
        | .group n => n == env.length
      let ctx ← get
      let direct := result matches some (.bits (.product ..)) | some (.bits .i32)
      unless valid && ((ctx.destination matches .localVoid) || direct) && ctx.drain.isNone do
        throw (token.error "seed needs one nonrepeated defer with function locals and a void, Int32 or bits product result")
      modify fun s => { s with destination := .unavailable, propagation := .deferred }
      let (_, drain) ← nested do
        -- A later installation may be current when this action runs.
        modify fun s => { s with associations := [], depth := ctx.depth + 1 }
        commands view env body none
      modify fun s => { s with destination := ctx.destination, propagation := ctx.propagation, drain := some drain }
      emit .registerDrain
    | .alias n target =>
      unless target matches .field .. do throw (n.error "seed expects a field alias")
      let selected ← scalarArgument view env (fun e k => value view env e (some k)) target (.word none true)
      env ← bind env n (.slot .word selected)
    | .activate name =>
      unless site matches .callable | .full do throw (name.error "expected a full installation scope")
      let symbol ← procedureSymbol view name
      let method ← requireFamily env name symbol
      emit (.activate symbol.link)
      modify fun s => { s with supplied := symbol.link :: s.supplied,
                               demands := .capture name symbol.link method :: s.demands }
    | .handler mode sym args =>
      match mode, args with
      | _, [] => discard (callHandler view sym mode)
      | .behave, [arg] =>
        unless (← get).caller == .procedure do throw (sym.error "symbol use requires a procedure")
        let .hostPrint output ← ofExcept (resolve view sym) | throw (sym.error "expected the host output symbol")
        requireSymbol sym output
        emit (.print (← transferValue view env arg .word))
      | _, _ => throw (sym.error "unsupported handler arguments")
    | .installBits cap sym source =>
      unless site matches .callable | .full do throw (sym.error "expected a full installation scope")
      let slot ← symbolSlot view cap sym
      if let .scalar kind := slot.contract then
        let .transfer rhs := source | throw (sym.error "expected a scalar transfer")
        let saved ← transferValue view env rhs kind.valueType
        emit (.installScalar slot.link saved)
      else
        let .bits shape ctor := slot.contract | throw (sym.error "expected a bits symbol")
        -- The executing frame owns this private destination even in a full
        -- callback. Only publication changes the supply seen by helpers.
        let install := fun (prepare : Loan → Build Unit) => do
          let id ← fresh fun i => .record i sym.site .here shape.size
          let owner := PayloadOwner.published id
          let dest : Loan := ⟨.record shape, .payload owner, true, .temporary id⟩
          prepare dest
          emit (.installBits slot.link dest.operand)
          modify fun s => { s with associations := (slot.link, .payload owner) :: s.associations }
        match source with
        | .transfer rhs =>
          let some (kind, slots) := shape.scalarStorage?
            | throw (sym.error "unsupported bits transfer")
          let saved ← transferValue view env rhs kind
          install fun dest => storeProduct dest slots saved
        | .fields writes =>
          install fun dest => initializeRecord view env dest sym shape writes
        | .ctor args => install fun dest => do
          let some ctor := ctor | throw (sym.error "no visible product constructor")
          runConstructor view env sym dest ctor args
      modify fun s => { s with supplied := slot.link :: s.supplied }
    | .bindMember cap sym source =>
      unless site matches .callable | .full do throw (sym.error "expected a full installation scope")
      let slot ← symbolSlot view (some cap) sym
      bindSymbol view env sym slot source
    | .installExit cap sym v =>
      unless site matches .callable | .full do throw (sym.error "expected a full installation scope")
      unless result matches some (.bits .boolean) do throw (sym.error "seed requires a Boolean supplier")
      let slot ← symbolSlot view (some cap) sym
      unless slot.contract matches .exit do throw (sym.error "expected a bottom here symbol")
      emit (.installExit slot.link (v.text == "true"))
      modify fun s => { s with supplied := slot.link :: s.supplied }
    | .exit cap sym =>
      let slot ← symbolSlot view (some cap) sym
      unless slot.contract matches .exit do throw (sym.error "expected a bottom here symbol")
      requireSymbol sym slot.toSymbolRef
      emit (.exit slot.link)
    | .install sym source =>
      unless site matches .callable | .full do
        throw (sym.error "seed needs a direct installation in a full scope")
      if (← get).caller != .procedure then throw (sym.error "symbol use requires a procedure")
      let fact ← ofExcept (resolve view sym)
      if let .variable slot := fact then
        bindSymbol view env sym slot source
        continue
      let .writer writer := fact | throw (sym.error "expected a reference symbol")
      let target ← reference view env source (.contract writer.contract)
      let .builder _ := target.layout | throw (sym.error "expected a concrete writer")
      requireAllocator sym target.owner
      let some row := view.receiver target.layout | throw (sym.error "unknown writer type")
      let .type _ members := view.read row | throw (sym.error "expected a writer type")
      unless target.writable && members.contracts.contains writer.contract do
        throw (sym.error "expected a writable conforming writer")
      let methods := members.methods
      let targets ← writer.methods.mapM fun (key, requirement) => do
        let some head := requirement.witness key methods | throw (sym.error "missing writer method")
        return (requirement.link, head)
      let inventory := methods.filterMap fun (key, head) =>
        if (writer.methods.lookup key).isSome then some head.link else none
      let supplied := writer.link :: (← get).supplied
      modify fun s => { s with supplied, demands := .call sym inventory supplied none :: s.demands }
      emit (.install writer target targets)
    | .send sym name arg =>
      let writer ← writerSymbol view sym
      let head ← selectMember view env name writer.methods [.expression arg]
      let some input := head.pieceType | throw (name.error "unsupported writer requirement")
      requireSymbol sym writer.toSymbolRef
      let piece ← reference view env arg input
      unless acceptsInput input piece.layout do throw (name.error "wrong writer input")
      emit (.write writer head { piece with writable := false })
    | .group body => discard (commands view env body result site)
    | .scope body => fullScope view (pure env) body none
    | .receive bindings callee args =>
      let (id, sig) ← call view env callee args
      for (dest, label) in bindings do
        let some i := sig.fields.findFinIdx? (·.1 == label.text)
          | throw (label.error "unknown result label")
        env ← bindVal env dest ⟨sig.fields[i].2, .component id i.val⟩
    | .discardCall callee args clause => voidCall view env none callee args clause .discard
    | .qualifiedCall head callee args =>
      let .viewHead family ← ofExcept (resolve view head) | throw (head.error "expected a view operation head")
      unless family.callable && family.name == callee.text do
        throw (callee.error "no visible operation on this head")
      let .expression (.atom n) :: _ := args | throw (callee.error "expected a named view argument")
      let arg ← localBinding env n
      if let some (.constrained query i) := arg then
        unless query.contract.sameOperation family.toViewContract do
          throw (callee.error "different required view operation")
        if family.writable && !query.writable then throw (n.error "expected a writable view")
        let [_, .expression source, .expression atByte] := args
          | throw (callee.error "expected a view, input and offset")
        let read := fun e k => value view env e (some k)
        let input ← reference view env source family.input
        unless input.layout.sameType family.input do throw ((exprSite source).error "wrong operation input type")
        let offset ← read atByte .word
        emit (.invokeEvidence i { input with writable := false } offset)
        continue
      let some (.lexical record) := arg | throw (n.error "expected a live view")
      let some sig := family.implementations.lookup record.identity
        | throw (callee.error "missing implementation for this view")
      discard (invoke view env callee
        { sig := { sig with family := [sig.link] }, args })
    | .invoke receiver callee args clause =>
      voidCall view env receiver callee args clause .statement
    | .localVal n e =>
      env ← bindVal env n (← value view env e)
    | .bindView n e => env ← bind env n (← viewSource view env n e)
    | .constant n e =>
      let v ← value view env e
      let id ← fresh fun i => .localVal i v
      env ← bind env n (← localBits ⟨v.kind, .temporary id⟩)
    | .makeScalar n ty init =>
      let (kind, width) ← match resolveScalar? (lookup view) ty with
        | some .word => pure (LentSlot.word none true, 8)
        | some .boolean => pure (.boolean true, 1)
        | _ => throw (ty.error "expected the builtin UInt64 word or bool for a scalar initializer")
      let id ← fresh fun i => .record i ty.site .here (.fixed width)
      let slot := Slot.managed id .frame kind
      emit (.assign slot (← transferValue view env init kind.valueType))
      env ← bind env n (.slot kind.valueType slot)
    | .makeByCtor fixed n ty args placement =>
      env ← bindReference env n fixed (← makeByCtor view env ty args placement)
    | .bindAction n placement source =>
      env ← bind env n (.action (← compose view env source placement (fun e k => value view env e (some k))))
    | .receiveView n callee args =>
      let actuals := args.map Actual.expression
      let selected ← directCall view env callee actuals
      let sig := selected.sig
      let some (.lexical shape) := sig.single | throw (callee.error "expected a fresh view result")
      let (_, result) ← invoke view env callee selected
      env ← bind env n (.lexical (← receivedView callee shape result))
    | .receiveRef fixed n e =>
      let ref ← match e with
        | .atom source => loan env source
        | .field .. => container view env e
        | .text .. => directLoan view env e .text
        | .index parent _ =>
          unless launchVector view env parent do throw ((exprSite e).error "expected a call returning a reference")
          object view env e (fun input k => value view env input (some k))
        | _ => do
          if let some ref ← boundLoan? view env e then pure ref
          else
            let (sig, res) ← invokeResult view env e
            returned (exprSite e) sig res
      env ← bindReference env n fixed ref
    | .ownRegion n schema callee args =>
      -- A grouping block can end the controller's C lifetime before the
      -- enclosing full scope drains. Only accept direct declarations.
      unless (site matches .callable | .full) && !(← get).inObserver do
        throw (n.error "seed needs a direct region binding in the callable or an explicit full scope")
      let .type (.region roots) _ ← ofExcept (resolve view schema)
        | throw (schema.error "expected a region schema")
      let actuals := args.map Actual.expression
      let selected ← directCall view env callee actuals
      let sig := selected.sig
      let some (.region actual) := sig.single | throw (callee.error "expected an owning result")
      unless roots.link == actual.link do throw (schema.error "different region schema")
      let (_, region, _) ← invoke view env callee selected
      let home ← localHome
      let id ← fresh fun i => .receiveRegion i region home
      env ← bind env n (.ownedRegion region roots id)
    | .returnRegion site width initializers =>
      let some (.region roots) := result | throw (site.error "expected an owning region return")
      constructRegion view env site width roots initializers
    | .makeAction cap n ty placement fields =>
      let l ← makeRecord view env ty [] placement fields
      env ← bind env n (.action (← presentAction view cap ty l))
    | .makeRecord fixed n ty args placement fields =>
      let l ← makeRecord view env ty args placement fields
      env ← bindReference env n fixed l
    | .store dest e => store view env dest e
    | .pointer p init =>
      let layout ← localType view p.ty p.arguments
      let some id := layout.target? | throw (p.ty.error "expected a stored target")
      let owner ← placementOwner env p.owner
      let src ← linkSource view env init id owner true p.writable
      let slot ← fresh fun i => .pointer i src
      env ← bind env p.name (.pointer ⟨id, owner, true, p.writable, .temporary slot⟩ false)
    | .rebind (.atom name) rhs =>
      let dest ← match ← localBinding env name with
        | some (.pointer _ true) => throw (name.error "fixed pointer binding")
        | some (.pointer p false) | some (.required _ p) => pure p
        | some (.loan _) => throw (name.error "expected a rebindable reference")
        | _ => throw (name.error "expected a pointer slot")
      let src ← linkSource view env rhs dest.target dest.owner dest.nullable dest.writable
      emit (.setPointer dest src)
    | .rebind (.field base label) rhs =>
      if (← component? view env base label).isSome then throw (label.error "fixed view binding")
      let l ← container view env base
      linkField view env l label (← member l label) rhs false
    | .rebind dest _ => throw ((exprSite dest).error "unsupported binding destination")
    | .finish site => finishVoid site
    | .returnNull token owner =>
      let some (.pointer _ role _) := result | throw (token.error "expected a pointer result")
      unless role.shares (← placementOwner env owner) do throw (owner.error "wrong null owner")
      emit (.deliverPointer none)
    | .returnView site items =>
      let some (.lexical shape) := result | throw (site.error "expected a view result")
      -- Evaluate in source order and deliver the complete record by label.
      let mut saved := []
      for (e, label) in items do
        let some part := shape.components.lookup label.text
          | throw (label.error "unknown view component")
        if (saved.lookup label.text).isSome then throw (label.error "duplicate view component")
        let field ← match part with
          | .bits k => do pure (← value view env e (some k)).operand
          | .fixed t => do
            let l ← reference view env e t.layout
            unless l.layout.sameType t.layout && l.owner.shares (.parameter t.owner) &&
                (!t.writable || l.writable) do
              throw ((exprSite e).error "wrong view target, owner or access")
            pure l.operand
        saved := (label.text, field) :: saved
      let fields ← shape.components.mapM fun (name, _) => do
        let some field := saved.lookup name | throw (site.error s!"missing view component '{name}'")
        return field
      emit (.returnView fields)
    | .returnBlock site body e =>
      let ctx ← get
      let .outwardValue kind := ctx.destination | throw (site.error "unsupported return destination")
      unless ctx.inObserver do throw (site.error "expected an outward result block")
      let (storage, block) ← scopedSteps .unavailable .nested do
        let locals ← commands view env body none .full
        emit (.outward (← value view locals e (some kind)))
      emit (.scope storage block)
    | .deliver site e =>
      if (← get).destination matches .localVoid | .outwardVoid then
        let e := operandOf e
        let (operand, use) := match e with
          | .cast ty arg => if ty.text == "void" then (operandOf arg, VoidUse.discard) else (e, VoidUse.returned)
          | _ => (e, VoidUse.returned)
        match operand with
        | .handler mode sym =>
          unless use matches .discard do throw (sym.error "expected a void result")
          discard (callHandler view sym mode)
        | .call name args => voidCall view env none name (args.map .expression) none use
        | .invocation receiver name args clause => voidCall view env receiver name args clause use
        | _ => throw (site.error "expected a void call")
        finishVoid site
        continue
      match result with
      | some .bottom => throw (site.error "bottom callable cannot return normally")
      | some (.lexical shape) =>
        let (sig, receipt) ← invokeResult view env e "expected a labelled view return or fresh invocation"
        forwardView (exprSite e) shape sig receipt
      | some (.region _) => throw (site.error "seed expects direct region construction")
      | some (.bits kind) => emit (.deliver (← value view env e (some kind)))
      | some (.pointer layout binder writable) =>
        let some target := layout.target? | throw (site.error "expected stored target")
        emit (.deliverPointer (← linkSource view env e target binder true writable))
      | some (.borrow layout binder writable) =>
        let ref ← reference view env e layout
        unless ref.layout.sameType layout && ref.owner.shares binder && (!writable || ref.writable) do
          throw ((exprSite e).error "expected the declared target and result owner")
        emit (.deliverRef { ref with writable })
      | none =>
        let ctx ← get
        unless ctx.inObserver do throw (site.error "expected a single value return context")
        let .outwardValue kind := ctx.destination | throw (site.error "unsupported here return destination")
        emit (.outward (← value view env e (some kind)))
    | .presence subject binding absent present =>
      let (cond, scope) ← presence view env subject binding
      let (_, no) ← nested (commands view env absent result)
      let (_, yes) ← nested (commands view scope present result)
      emit (.branch cond yes no)
    | .cases site subject arms =>
      let input ← caseSubject view env subject
      if input matches .value ⟨.product .., _⟩ | .stored { layout := .record _, .. } then
        let [(head, bindings, none, body)] := arms
          | throw (site.error "seed expects one unguarded product arm")
        let (_, steps) ← nested do
          let scope ← bindProduct view env input head bindings
          commands view scope body result
        for step in steps do emit step
        continue
      let domain ← match input with
        | .value ⟨.enumeration link, _⟩ => pure (some (← enumLabels view site link))
        | .value ⟨.sum _, _⟩ | .stored { layout := .storedSum _, .. } => pure none
        | .value _ => throw (site.error "expected an enum or sum value")
        | .stored _ => throw (site.error "expected a stored sum")
      let mut branches := []
      let mut count := 0
      let mut fallback := none
      for (ctor, bindings, test, body) in arms do
        if fallback.isSome then throw (ctor.error "expected the wildcard arm last")
        if ctor.text == "_" then
          unless bindings.isEmpty && test.isNone do throw (ctor.error "expected a plain wildcard")
          let (_, steps) ← nested (commands view env body result)
          fallback := some steps
          continue
        let ((tag, total, condition, selected), setup) ← nested do
          let (tag, total, scope) ← match domain with
            | some labels => do
              unless bindings.isEmpty do throw (ctor.error "enum members have no payload")
              pure (← enumTag labels ctor, labels.length, env)
            | none => bindPayload env input ctor (← ofExcept (resolve view ctor)) bindings
          if (branches.lookup tag).isSome then throw (ctor.error "duplicate arm")
          let condition ← test.mapM fun e => value view scope e (some .boolean)
          let (_, selected) ← nested (commands view scope body result)
          pure (tag, total, condition, selected)
        count := total
        branches := (tag, setup, condition, selected) :: branches
      if fallback.isNone && (count == 0 || count != branches.length) then throw (site.error "seed requires exhaustive cases")
      let ready ← branches.reverse.mapM fun (tag, setup, condition, selected) => do
        let some test := condition | return (tag, setup ++ selected)
        let some other := fallback | throw (site.error "a guarded arm needs a wildcard")
        return (tag, setup.push (.branch test selected other))
      emit (.cases input ready fallback)
    | .check site test => emit (.check site.site (← value view env test (some .boolean)))
    | .branch test yes no =>
      let cond ← value view env test (some .boolean)
      let child := match site with
        | .callable => CommandSite.group env.length
        | .group n => .group n
        | .full | .unavailable => .unavailable
      let (_, a) ← nested (commands view env yes result child)
      let (_, b) ← nested (commands view env no result child)
      emit (.branch cond a b)
    | .range index start stop body =>
      -- A bare numeral, including one in a conditional, keeps the seed's
      -- UInt64 context. A typed bound supplies its own coordinate type.
      let lo ← value view env start (numeralDefault := some .word)
      unless lo.kind matches .word | .brand _ do
        throw ((exprSite start).error "seed expects a UInt64 range or a numeric brand on UInt64")
      let hi ← value view env stop (some lo.kind)
      let id ← nextId
      let scope ← bind env index (← localBits ⟨lo.kind, .temporary id⟩)
      let (_, steps) ← nested (commands view scope body result)
      emit (.range id lo hi steps)
    | .loop test body =>
      let (cond, setup) ← nested (value view env test (some .boolean))
      let (_, steps) ← nested (commands view env body result)
      emit (.loop setup cond steps)
  return env

private partial def fullScope (view : View X) (bindings : Build Env) (body : List Command)
    (callback : Option (Token × HereResult Layout Owner)) : Build Unit := do
  let (destination, result) := match callback with
    | none => (Destination.unavailable, none)
    | some (_, .void) => (.localVoid, none)
    | some (_, .boolean) => (.localValue .boolean, some (Single.bits .boolean))
    | some (_, .borrow layout role writable) => (.unavailable, some (.borrow layout role writable))
  let origin := if callback.isSome then ScopeStorage.observer else ScopeStorage.nested
  let (storage, steps) ← scopedSteps destination origin do
    discard (commands view (← bindings) body result .full)
  if let some (callee, output) := callback then
    unless completes steps do
      match output with
      | .void => pure ()
      | .boolean => throw (callee.error "missing Boolean callback result")
      | .borrow .. => throw (callee.error "missing reference callback result")
  emit (.scope storage steps)

private partial def prepareObserver (view : View X) (env : Env) (callee : Token)
    (names : List Token) (body : List Command) (contract : HereContract)
    (owners : List (String × Owner)) : Build Argument := do
  let ctx ← get
  let some supplier := ctx.supplier
    | throw (callee.error "seed needs a here supplier inside a callable")
  let inputs := contract.inputs
  if names.length != inputs.length then throw (callee.error "wrong here parameter count")
  let outer := env.map fun (key, arg) => match arg with
    | .action v => (key, Binding.outerAction v)
    | .lexical record => (key, Binding.outerView record)
    | .ownedRegion .. | .outerView .. | .outerAction .. | .outer .. | .outerBits ..
    | .outerLoan .. | .outerCallback .. | .outerPointer .. | .outerRequired .. => (key, arg)
    | .slot (.enumeration id) target => (key, Binding.outer (.lent (.enumeration id target.writable)) target)
    | .slot .word target => (key, Binding.outer (.lent (.word none target.writable)) target)
    | .slot (.brand id) target => (key, Binding.outer (.lent (.word (some id) target.writable)) target)
    | .slot .boolean target => (key, Binding.outer (.lent (.boolean target.writable)) target)
    | .slot .rune target => (key, Binding.outer .rune target)
    | .slot .i32 target => (key, Binding.outer .i32 target)
    | .observer cb ty => (key, Binding.outerCallback cb ty)
    | .bits v home => match v.kind with
      | .word | .brand _ | .boolean | .rune | .enumeration _ | .variable _ | .product .. =>
        (key, Binding.outerBits v home)
      | _ => (key, Binding.unsupportedCapture)
    | .loan l => (key, Binding.outerLoan l)
    | .required layout p => (key, Binding.outerRequired layout p)
    | .pointer p fixed => (key, Binding.outerPointer p fixed)
    | _ => (key, Binding.unsupportedCapture)
  -- Enter a full callback's own scope before binding its inputs.
  let bindings : Build Env := do
    let mut scope := []
    for name in names, input in inputs, i in [:names.length] do
      let binding ← match input with
        | .bits kind => localBits ⟨kind, .parameter i⟩
        | .loan layout binder writable => do
          let some owner := owners.lookup binder | throw (name.error "unbound here owner")
          pure (.loan ⟨layout, owner, writable, .parameter i⟩)
      scope ← bind scope name binding
    return scope ++ outer
  let full := body matches [.scope ..]
  let destination := match ctx.destination with
    | .localVoid => Destination.outwardVoid
    | .localValue kind => .outwardValue kind
    | other => other
  -- Only a full callback checks its escaping calls against the
  -- receiver's contract. A group adds them at its supplying call.
  let propagation := if full then
      if contract.throwsIO then IOPropagation.caller else .unavailable
    else match ctx.propagation with
      | .catching .. | .caller | .supplier _ => .supplier false
      | other => other
  let target := if full || ((destination matches .unavailable) && !(propagation matches .supplier _)) then ReturnTarget.unavailable
    else if !ctx.inObserver || (ctx.propagation matches .caller) ||
        (ctx.destination matches .localVoid | .localValue _) then .localFrame
    else .enclosing
  -- A captured slot and a local may meet at a repeated owner parameter.
  -- Keep scope numbers distinct throughout this supplier and its here bodies.
  let result : HereResult Layout Owner ← match contract.result with
    | .void => pure .void
    | .boolean => do
      unless full do throw (callee.error "expected a full Boolean callback")
      pure .boolean
    | .borrow layout role writable => do
      unless full do throw (callee.error "expected a full reference callback")
      let some actual := owners.lookup role | throw (callee.error "unbound callback result owner")
      pure (.borrow layout actual writable)
  let read := match body with
    | [.scope items] => fullScope view bindings items (some (callee, result))
    | _ => do discard (commands view (← bindings) body none)
  let (_, state) ← ofExcept (read.run
    { caller := ctx.caller, depth := ctx.depth + 1, next := ctx.next, scopeId := ctx.scopeId,
      ownerParameters := ctx.ownerParameters, allocators := ctx.allocators,
      supplier := some supplier, observers := ctx.observers,
      destination, propagation, inObserver := true })
  -- Form children first. Only the bindings a child actually uses need a
  -- route through its immediate supplier. An outer slot remains a loan.
  let index := state.observers.size
  let localReturn := if full then some result else none
  let supplierIO := state.propagation matches .supplier true
  -- A grouped payload or explicit here placement can be the enclosing
  -- full scope's only reason to provide a controller.
  let inherited := !full && ctx.scopeId.isSome && state.needsBacking
  modify fun s =>
    { s with next := state.next, needsBacking := s.needsBacking || inherited
             usesArguments := s.usesArguments || state.usesArguments
             observers := state.observers.push ⟨localReturn, supplierIO, inputs, state.demands, state.steps⟩ }
  let slots ← state.captures.toList.mapM fun (key, kind) => do
    let some (.slot _ target) ← localBinding env key | throw (key.error "expected an enclosing slot")
    return (kind, ← if kind matches .lent _ then lendSlot target else pure target)
  let loans ← state.capturedLoans.toList.mapM fun key => do
    let some (.loan l) ← localBinding env key | throw (key.error "expected an enclosing loan")
    return l
  let callbacks ← state.capturedCallbacks.toList.mapM fun key => do
    let some (.observer cb _) ← localBinding env key | throw (key.error "expected an enclosing callback")
    return cb
  let saved ← state.saved.toList.mapM fun key => do
    match ← localBinding env key with
    | some (.pointer p fixed) => return Saved.pointer p.operand fixed
    | some (.required _ p) => return Saved.pointer p.operand false
    | some (.bits v _) => return Saved.bits v
    | some (.lexical r) => return Saved.lexical r.place r.identity r.writable
    | _ => throw (key.error "expected an enclosing capture")
  let actions ← state.capturedActions.toList.mapM fun key => do
    let some (.action action) ← localBinding env key | throw (key.error "expected an enclosing action")
    return action
  let allocators ← state.capturedRoles.toList.mapM (backing callee)
  return .observer supplier index slots loans callbacks saved actions allocators target

end

private def body (view : View X) (sig : Signature) (fn : Function) : Build (List Value) := do
  let mut env := []
  for (p, _) in fn.params, formal in sig.params, i in [:sig.params.length] do
    -- A by-value word belongs to this invocation. A later use can edit
    -- or lend the local just like a val initialized from the same input.
    if formal matches .bits .word then
      env ← bindVal env p ⟨.word, .parameter i⟩
      continue
    let arg ← match formal with
      | .constrained query => pure (Binding.constrained query i)
      | .lexical shape writable =>
        Binding.lexical <$> viewLoan shape (.formal i) writable (pure ∘ Owner.parameter)
      | .handle .. => throw (p.error "seed supports handle loans only to C procedures")
      | .action shape binder => pure (Binding.action ⟨shape, .parameter binder, .parameter i⟩)
      | .bits k => localBits ⟨k, .parameter i⟩
      | .wordSelf owner => pure (.slot .word (.forwarded i owner (.word none false)))
      | .scalarSlot owner slot => pure (.slot slot.valueType (.forwarded i owner slot))
      | .observer contract => pure (.observer (.parameter i) contract)
      | .predicate input => pure (Binding.predicate input (.parameter i))
      | .pointer target role fixed writable => do
        let initial : StoredRef := ⟨target, .parameter role, true, writable, .parameter i⟩
        if fixed then pure (.pointer initial true)
        else
          -- Rebinding the local slot cannot change the incoming carrier.
          let slot ← fresh fun j => .pointer j (some initial)
          pure (.pointer { initial with operand := .temporary slot } false)
      | .staticInput input => pure (.loan ⟨input.layout, .image, false, .parameter i⟩)
      | .borrow layout owner writable => pure (.loan ⟨layout, .parameter owner, writable, .parameter i⟩)
    env := (p.text, arg) :: env
  if fn.constructorHeader.isSome then
    let some (.borrow (.record shape) role true) := sig.params.getLast?
      | throw (fn.name.error "missing constructor destination")
    let dest : Loan := ⟨.record shape, .parameter role, true, .parameter fn.params.length⟩
    let fields ← fn.body.mapM fun
      | .store (.atom field) rhs => pure (field, Initializer.transfer rhs)
      | _ => throw (fn.name.error "expected constructor field initialization")
    initializeRecord view env dest fn.name shape fields
    return []
  -- A routine checks against its own declared roles. A full here body
  -- checks against the actual owners at the supplying invocation.
  let result : Option (Single Owner) := sig.single.map fun
    | .borrow ty role writable => .borrow ty (.parameter role) writable
    | .pointer ty role writable => .pointer ty (.parameter role) writable
    | .bits k => .bits k
    | .lexical shape => .lexical shape
    | .bottom => .bottom
    | .region roots => .region roots
  let locals ← commands view env fn.body result .callable
  let mut saved := []
  for (e, label) in fn.results do
    let some kind := sig.fields.lookup label.text | throw (label.error "unknown result label")
    if (saved.lookup label.text).isSome then throw (label.error "duplicate result")
    let v ← value view locals e (some kind)
    saved := (label.text, v) :: saved
  sig.fields.mapM fun (label, _) => do
    let some v := saved.lookup label | throw (fn.name.error s!"missing result '{label}'")
    return v

def definition (view : View X) (fn : Function) (sig : Signature) : Except String Definition := do
  if fn.native then
    let inputs ← match sig.params with
      | [.handle _ lender, .borrow (.array _ ⟨_, .scalar .byte⟩) role writable] =>
        if lender == role then throw (fn.name.error "expected independent native loans")
        pure (NativeInputs.bytes writable)
      | .handle .. :: rest =>
        unless rest.all (· matches .bits .word) do
          throw (fn.name.error "expected UInt64 inputs or one byte array after the native handle")
        pure (.words rest.length)
      | _ => throw (fn.name.error "expected a native handle")
    unless sig.fields.isEmpty do throw (fn.name.error "expected a scalar or void native result")
    let result ← match sig.single with
      | none => pure NativeResult.unit
      | some (.bits .boolean) => pure .boolean
      | some (.bits .word) => pure .word
      | _ => throw (fn.name.error "unsupported native result")
    return ⟨sig, [], #[.native fn.name.text inputs result], [], #[], none, false⟩
  let allocators := sig.allocators.map fun (role, source) =>
    let backing := match source with
      | .destination => Backing.destination
      | .reference i => .borrowed (.parameter i)
      | .scalarSlot i => .borrowed (.slotOwner i)
      | .component i j => .borrowed (.viewField (.formal i) j)
    (role, backing)
  let destination := match sig.single with
    | none => if sig.fields.isEmpty then Destination.localVoid else .unavailable
    | some (.bits kind) => match kind with
      | .boolean | .word | .brand _ | .variable _ => .localValue kind
      | _ => .unavailable
    | _ => .unavailable
  let (outputs, state) ← (body { view with slots := sig.slots } sig fn).run {
    caller := sig.kind, propagation := if sig.throwsIO then .caller else .unavailable, supplier := some sig.link,
    ownerParameters := fn.owners, allocators, destination }
  if sig.single.isSome && !completes state.steps then
    throw (fn.name.error "seed needs a final value return or bottom call")
  return ⟨sig, state.demands, state.steps, outputs, state.observers, state.drain, state.usesArguments⟩

private def startup (select : Build α) : Except String (Array Step × List Demand × Bool) := do
  let (_, state) ← select.run {}
  return (state.steps, state.demands, state.usesArguments)

-- Evaluate even an unused value at its written position. Keep the
-- steps and demands, but never lend its temporary as module storage.
def dependency (view : View X) (cmds : List Command) : Except String (Array Step × List Demand × Bool) :=
  startup do
    for cmd in cmds do discard (commands view [] [cmd] none .full)

def entry (view : View X) (cmds : List Command) : Except String (Array Step × List Demand × Bool) :=
  startup (commands view [] cmds none .full)

end Select
end Seed
