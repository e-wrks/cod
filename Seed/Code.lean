import Seed.Syntax

namespace Seed

/-- A declaration link for this loose invocation, independent of world-local rows. -/
structure Link where
  index : Nat
  deriving BEq, Inhabited

/-- The seed admits a flat list of nominal record arguments. A stored
    edge retains the entire application even though only an offset is stored. -/
structure Target where
  head : Link
  arguments : List Link := []
  deriving BEq, Inhabited

/-- Managed arrays and record fields in the seed store only these elements. -/
inductive Element where
  | boolean | byte | i32 | word | brand (id : Link) | enumeration (id : Link)
  deriving BEq, Inhabited

/-- The same declaration can be reached in both graph formats in one invocation. -/
structure Measure where
  narrow : Nat
  wide : Nat
  deriving BEq, Inhabited

mutual
  inductive ValueType where
    | variable (parameter : Link)
    | product (id : Link) (fields : List ProductField) (backing : Option Target)
    | brand (id : Link)
    | enumeration (id : Link)
    | byte | word | boolean | rune | u32 | i32 | sum (id : Link)
    deriving BEq, Inhabited

  structure ProductField where
    name : String
    kind : ValueType
    writable : Bool
    offset : Measure
    deriving BEq, Inhabited
end

def Element.valueType : Element → ValueType
  | .boolean => .boolean
  | .byte => .byte
  | .i32 => .i32
  | .word => .word
  | .brand id => .brand id
  | .enumeration id => .enumeration id

def Element.width : Element → Nat
  | .boolean | .byte | .enumeration _ => 1
  | .i32 => 4
  | .word | .brand _ => 8

def Measure.fixed (bytes : Nat) : Measure := ⟨bytes, bytes⟩

def Measure.zip (a b : Measure) (op : Nat → Nat → Nat) : Measure :=
  ⟨op a.narrow b.narrow, op a.wide b.wide⟩

structure SymbolRef where
  link : Link
  name : String
  deriving Inhabited

structure Capability where
  link : Link
  name : String
  ceiling : List SymbolRef
  /-- The single admitted extends chain, starting at the immediate parent. -/
  ancestors : List Link
  deriving Inhabited

/-- The scalar kinds admitted both for action invocation and for saving
    one bound argument in a receiver. -/
def ValueType.actionScalar? : ValueType → Option Element
  | .word => some .word
  | .brand id => some (.brand id)
  | .boolean => some .boolean
  | _ => none

structure ActionType where
  cap : Capability
  input : Option ValueType
  result : ValueType
  deriving Inhabited

def ActionType.same (a b : ActionType) : Bool :=
  a.cap.link == b.cap.link && a.input == b.input && a.result == b.result

mutual
  inductive ArrayElement where
    | scalar (kind : Element)
    | record (shape : RecordShape)
    | cstring  -- a required readonly edge in the launch owner
    deriving Inhabited

  /-- Preserve the declared axis when a field supplies another loan of the array.
      An unbranded axis in this subset is UInt64. -/
  structure ArrayShape where
    indexBrand : Option Link
    element : ArrayElement
    deriving Inhabited

  inductive FieldKind where
    | action (shape : ActionType)
    | mapper (input result : ValueType)
    | bits (kind : Element) (writable : Bool)
    | edge (target : Target) (mode : EdgeMode) (array : Option ArrayShape)
    | embedded (shape : RecordShape)
    deriving Inhabited

  structure Field where
    name : String
    kind : FieldKind
    offset : Measure
    deriving Inhabited

  structure RecordShape where
    link : Link
    fields : List Field
    size : Measure
    alignment : Measure
    arguments : List Link := []
    /-- A written owner parameter is independent of schema arguments and field layout. -/
    ownerParameterized : Bool := false
    /-- A brand owns its nominal link. Only this exact product backs it. -/
    backing : Option Target := none
    /-- Completed bits fields, in declaration order. Absent for stored edges
        and unsupported layouts. This says nothing about lending a slot. -/
    product : Option (List ProductField) := none
    deriving Inhabited
end

def RecordShape.target (r : RecordShape) : Target := ⟨r.link, r.arguments⟩

def Target.substitute (t : Target) (bindings : List (Link × Link)) : Target :=
  let subst := fun id => (bindings.lookup id).getD id
  ⟨subst t.head, t.arguments.map subst⟩

def RecordShape.substitute (r : RecordShape) (bindings : List (Link × Link)) : RecordShape :=
  let subst := fun id => (bindings.lookup id).getD id
  let fields := r.fields.map fun field => match field.kind with
    | .edge t mode array => { field with kind := .edge (t.substitute bindings) mode array }
    | _ => field
  { r with fields, arguments := r.arguments.map subst }

def RecordShape.valueType? (shape : RecordShape) : Option ValueType := do
  guard shape.arguments.isEmpty
  return .product shape.link (← shape.product) shape.backing

/-- Project a completed value field by field, independent of C padding. -/
def RecordShape.scalarStorage? (shape : RecordShape) :
    Option (ValueType × List (Element × Measure)) := do
  let kind ← shape.valueType?
  let slots ← shape.fields.mapM fun field => do
    let .bits k _ := field.kind | none
    return (k, field.offset)
  return (kind, slots)

/-- Keep the word layout required by lexical loans and ordinary inputs. -/
def RecordShape.flatStorage? (shape : RecordShape) :
    Option (ValueType × List (Element × Measure)) := do
  let storage ← shape.scalarStorage?
  guard (storage.2.all (·.1 matches .word | .brand _ | .enumeration _))
  return storage

def RecordShape.flatProduct? (shape : RecordShape) : Option ValueType :=
  shape.flatStorage?.map Prod.fst

def ValueType.wordOf : Option Link → ValueType
  | none => .word
  | some id => .brand id

def ArrayShape.indexType (shape : ArrayShape) : ValueType :=
  .wordOf shape.indexBrand

def ArrayElement.stride : ArrayElement → Measure
  | .cstring => ⟨4, 8⟩
  | .scalar kind => .fixed kind.width
  | .record shape => shape.size

def FieldKind.width : FieldKind → Measure
  | .action _ | .mapper .. => ⟨12, 16⟩
  | .bits k _ => .fixed k.width
  | .edge .. => ⟨4, 8⟩
  | .embedded shape => shape.size

def FieldKind.alignment : FieldKind → Measure
  | .action _ | .mapper .. => .fixed 8
  | .embedded shape => shape.alignment
  | kind => kind.width

private def alignUp (n alignment : Nat) := (n + alignment - 1) / alignment * alignment

-- Both records and stored alternatives place fields in declaration order.
-- An alternative starts after the tag. References never need the size of
-- their target, even when that target is the enclosing sum.
private def placeSlots (fields : List (Token × α)) (start : Measure)
    (width alignment : α → Measure) (slot : String → α → Measure → β) :
    List β × Measure × Measure := Id.run do
  let mut offset := start
  let mut required := Measure.fixed 1
  let mut placed := []
  for (label, kind) in fields do
    offset := offset.zip (alignment kind) alignUp
    required := required.zip (alignment kind) max
    placed := slot label.text kind offset :: placed
    offset := offset.zip (width kind) (· + ·)
  return (placed.reverse, offset, required)

def RecordShape.place (id : Link) (fields : List (Token × FieldKind)) : RecordShape := Id.run do
  let (placed, offset, alignment) :=
    placeSlots fields (.fixed 0) FieldKind.width FieldKind.alignment Field.mk
  -- An embedded type is already complete. Keep its nominal description
  -- with this field, including when the caller cannot name that type.
  let product := placed.mapM fun field => do
    let (kind, writable) ← match field.kind with
      | .bits k writable => do
        guard (k matches .word | .brand _ | .boolean | .enumeration _)
        pure (k.valueType, writable)
      | .embedded child => do pure (← child.valueType?, true)
      | _ => none
    return ProductField.mk field.name kind writable field.offset
  return { link := id, fields := placed, size := offset.zip alignment alignUp, alignment, product }

def Operator.result : Operator → ValueType
  | .lt | .le | .gt | .ge | .eq => .boolean
  | .add | .sub | .mul | .div | .rem => .word

def Operator.resultFor (op : Operator) (operand : ValueType) : ValueType :=
  if op == .add || op == .sub then operand else op.result

structure Variant where
  name : String
  fields : List (String × ValueType)
  deriving Inhabited

structure SumShape where
  link : Link
  variants : List Variant
  deriving Inhabited

/-- A stored reference preserves its formed target, including when
    that target has no visible name in the matching body. -/
inductive PayloadTarget where
  | record (shape : RecordShape)
  | array (id : Link) (shape : ArrayShape)
  | enclosing
  deriving Inhabited

inductive PayloadKind where
  | loan (target : PayloadTarget)
  | scalar (kind : Element)
  deriving Inhabited

def PayloadKind.width : PayloadKind → Measure
  | .loan _ => ⟨4, 8⟩
  | .scalar kind => .fixed kind.width

structure PayloadField where
  name : String
  kind : PayloadKind
  offset : Measure
  deriving Inhabited

structure StoredSum where
  link : Link
  variants : List (String × List PayloadField)
  size : Measure
  deriving Inhabited

def StoredSum.place (id : Link) (choices : List (String × List (Token × PayloadKind))) :
    StoredSum := Id.run do
  let mut extent := Measure.fixed 1
  let mut alignment := Measure.fixed 1
  let mut variants := []
  for (name, fields) in choices do
    let (slots, last, required) :=
      placeSlots fields (.fixed 1) PayloadKind.width PayloadKind.width PayloadField.mk
    extent := extent.zip last max
    alignment := alignment.zip required max
    variants := (name, slots) :: variants
  return ⟨id, variants.reverse, extent.zip alignment alignUp⟩

inductive Layout where
  | parameter (id : Link)
  | contract (id : Link)
  | word
  | builder (id : Link)
  | brand (id : Link)
  | enumeration (id : Link) (members : List String)
  | sum (shape : SumShape)
  | storedSum (shape : StoredSum)
  | text
  | arguments
  | location (uuid : RecordShape)
  | cstring  -- NUL-free text, with the same managed representation
  | bytes  -- intrinsic array[UInt8, UInt64]
  | array (id : Link) (shape : ArrayShape)
  | region (roots : RecordShape)
  | record (shape : RecordShape)
  deriving Inhabited

def Layout.field? (ty : Layout) (name : String) : Option Field := do
  match ty with
  | .record shape => shape.fields.find? (·.name == name)
  | .location uuid =>
    match name with
    | "pkg_uuid" => some ⟨name, .embedded uuid, ⟨0, 0⟩⟩
    | "line" => some ⟨name, .bits .word false, ⟨16, 16⟩⟩
    | "byte_column" => some ⟨name, .bits .word false, ⟨24, 24⟩⟩
    | _ => none
  | _ => none

def Layout.target? : Layout → Option Target
  | .record shape => some shape.target
  | .storedSum shape => some ⟨shape.link, []⟩
  | .parameter id | .array id .. => some ⟨id, []⟩
  | _ => none

def Layout.sameType : Layout → Layout → Bool
  | .location a, .location b => a.link == b.link
  | .arguments, .arguments | .word, .word => true
  | .builder a, .builder b | .contract a, .contract b => a == b
  | .sum a, .sum b => a.link == b.link
  | .storedSum a, .storedSum b => a.link == b.link
  | .text, .text | .cstring, .cstring | .bytes, .bytes => true
  | .parameter a, .parameter b => a == b
  | .region a, .region b | .record a, .record b => a.target == b.target
  | .array a _, .array b _
  | .brand a, .brand b | .enumeration a _, .enumeration b _ => a == b
  | _, _ => false

inductive HereInput where
  | bits (kind : ValueType)
  | loan (layout : Layout) (owner : String) (writable : Bool)

structure HereContract where
  inputs : List HereInput
  result : HereResult Layout String
  throwsIO : Bool

/-- The bindings of these view components are fixed. Access applies to
    the selected target, independently of that binding. A signature
    names the role. A borrowed component has the actual owner. -/
structure ViewTarget (α : Type) where
  layout : Layout
  owner : α
  writable : Bool

/-- Only a reference selects a target in a borrowed owner. Bits live
    in the record's own slots for the lifetime of the reception. -/
inductive ViewPart (α : Type) where
  | fixed (target : α)
  | bits (kind : ValueType)

structure LexicalRecord where
  link : Link
  components : List (String × ViewPart (ViewTarget String))

/-- The selected operation without any visibility or implementation facts. -/
structure ViewContract where
  head : Link
  operation : Link
  writable : Bool
  input : Layout

def ViewContract.sameOperation (a b : ViewContract) : Bool :=
  a.head == b.head && a.operation == b.operation

structure ConstrainedView where
  parameter : Link
  contract : ViewContract
  writable : Bool

/-- An ordinary scalar loan can name automatic or managed storage.
    Brands and enums keep their nominal type across capture and forwarding. -/
inductive LentSlot where
  | word (brand : Option Link) (writable : Bool)
  | boolean (writable : Bool)
  | enumeration (link : Link) (writable : Bool)
  deriving Inhabited

def LentSlot.valueType : LentSlot → ValueType
  | .word brand _ => .wordOf brand
  | .boolean _ => .boolean
  | .enumeration link _ => .enumeration link

def LentSlot.writable : LentSlot → Bool
  | .word _ w | .boolean w | .enumeration _ w => w

/-- No lookup at the request. A method call starts at its receiver,
    although the method name itself is used for binding and diagnostics. -/
inductive LocationSite where
  | callee
  | receiver
  | definition (intrinsic : Token)

structure LocationDefault where
  label : String
  uuid : RecordShape
  site : LocationSite

/-- An explicit static input always borrows an image. Only a resolved
    location intrinsic can supply the omitted trailing argument. -/
inductive ImageInput where
  | required (layout : Layout)
  | locationDefault (source : LocationDefault)

def ImageInput.layout : ImageInput → Layout
  | .required ty => ty
  | .locationDefault source => .location source.uuid

inductive Formal where
  | staticInput (input : ImageInput)
  | pointer (target : Target) (owner : String) (fixed writable : Bool)
  | constrained (query : ConstrainedView)
  | lexical (shape : LexicalRecord) (writable : Bool)
  | handle (identity : Link) (role : String)
  | action (shape : ActionType) (owner : String)
  | bits (kind : ValueType)
  | observer (contract : HereContract)
  /-- A readonly word receiver also accepts an immutable word value.
      An ordinary scalar loan always requires a selected place. -/
  | wordSelf (owner : String)
  | scalarSlot (owner : String) (kind : LentSlot)
  | predicate (input : ValueType)
  | borrow (layout : Layout) (owner : String) (writable : Bool)

/-- A Rune or a text loan cannot supply a synchronous body.
    Other formals give no evidence for this particular distinction. -/
def Formal.expectsHere : Formal → Option Bool
  | .observer _ => some true
  | .bits .rune | .borrow .text .. | .borrow .cstring .. => some false
  | _ => none

/-- Only closed, readonly record inputs distinguish these free heads.
    Aliases of the same declaration have the same link. -/
def Formal.readonlyRecord? : Formal → Option Link
  | .borrow (.record shape) _ false => if shape.arguments.isEmpty then some shape.link else none
  | _ => none

/-- A borrowed named array and a UInt64 input are disjoint even
    when the array uses UInt64 indices. No inference from a brand. -/
def Formal.expectsArray : Formal → Option Bool
  | .borrow (.array ..) _ false => some true
  | .bits .word => some false
  | _ => none

inductive Single (Role : Type) where
  | bottom
  | lexical (record : LexicalRecord)
  | pointer (layout : Layout) (owner : Role) (writable : Bool)
  | region (roots : RecordShape)
  | bits (kind : ValueType)
  | borrow (layout : Layout) (owner : Role) (writable : Bool)

/-- Where the callee obtains the backing of one allocating owner role.
    Fixed view references carry their own owner, independently of the view. -/
inductive AllocationSource where
  | destination
  | reference (input : Nat)
  | scalarSlot (input : Nat)
  | component (input field : Nat)
  deriving BEq

inductive GenericSlot where
  | parameter (key : Link)
  | viewParameter (key : Link)
  | owner

def typeSlots (slots : List (String × GenericSlot)) : List (String × Link) :=
  slots.filterMap fun
    | (name, .parameter key) | (name, .viewParameter key) => some (name, key)
    | _ => none

structure Signature where
  kind : CallableKind
  link : Link
  params : List Formal
  fields : List (String × ValueType)
  single : Option (Single String)
  allocators : List (String × AllocationSource)
  /-- Visible inventory at a selected call, including unchosen heads. -/
  family : List Link := []
  slots : List (String × GenericSlot) := []
  throwsIO : Bool := false
  /-- A qualified direct call needs the full ceiling even if the body reads less. -/
  rule : Option (FunctorHead (Token × Capability)) := none
  implements : Option ViewContract := none
  /-- Written input names for binding direct calls, independent of overload identity. -/
  inputNames : List String := []

def Signature.locationDefault? (sig : Signature) : Option LocationDefault := do
  let .staticInput (.locationDefault source) ← sig.params.getLast? | none
  return source

def Signature.parameters (sig : Signature) : List (String × Link) := typeSlots sig.slots

def Signature.needsBacking (sig : Signature) : Bool :=
  sig.allocators.any (·.2 == .destination)

abbrev Members := List (String × Signature)

def Signature.unaryInput (sig : Signature) : Option Layout := do
  guard (sig.single.isNone && sig.fields.isEmpty)
  match sig.params with
  | [.bits .word] | [.wordSelf _] => some .word
  | [.borrow layout _ false] => some layout
  | _ => none

def Signature.pieceType (sig : Signature) : Option Layout := do
  let [.borrow _ dest true, .borrow ty source false] := sig.params | none
  guard (dest != source && sig.allocators == [(dest, .reference 0)])
  guard (sig.single.isNone && sig.fields.isEmpty)
  return ty

def Signature.rendererRequirement (sig : Signature) : Bool :=
  sig.params.isEmpty && sig.single.isNone && sig.fields.isEmpty && sig.allocators.isEmpty

private def renderer (head : Signature) : Bool :=
  (head.unaryInput matches some .word | some .text) && head.allocators.isEmpty

def Signature.witness (required : Signature) (name : String) (members : Members) : Option Signature := do
  if required.rendererRequirement then
    let (_, head) ← members.find? fun (label, head) => label == name && renderer head &&
      (required.kind == .procedure || head.kind == .function)
    return head
  let input ← required.pieceType
  let (_, head) ← members.find? (fun (label, head) => label == name &&
    (required.kind == .procedure || head.kind == .function) &&
    head.pieceType.any (·.sameType input))
  return head

structure ProductConstructor where
  labels : List String
  signature : Signature

structure TypeView where
  ctor : Option ProductConstructor := none
  methods : Members := []
  contracts : List Link := []

inductive SymbolValue where
  | handle (identity : Link)
  | reference (kind : LentSlot) (allocates : Bool)
  | scalar (kind : Element)
  | bits (shape : RecordShape) (ctor : Option ProductConstructor)
  | lexical (shape : LexicalRecord) (grants : List String)
  | exit

structure SymbolSlot extends SymbolRef where
  contract : SymbolValue

structure Writer extends SymbolRef where
  contract : Link
  methods : Members

inductive HereSource where
  | forwarded (formal : Nat)
  | body (index : Nat)

/-- Operation-local equations supported for binary action constructors.
    A continuation keeps its own formal. The caller must establish A → P. -/
inductive ActionEquation where
  | sameResult
  | continuation
  deriving BEq

structure ActionBuild where
  cap : Capability
  target : Link
  receiver : RecordShape
  /-- Constructor field initializations in source order, indexing the prepared operands. -/
  writes : List (Measure × Nat)

structure ActionFamily where
  head : Link
  operation : Link
  name : String
  equation : ActionEquation
  implementations : List ActionBuild := []

-- Each selected head has at most one unconditional implementation per
-- cap. A single parent makes its applicable implementations comparable.
def ActionFamily.implementation? (family : ActionFamily) (actual : Capability) : Option ActionBuild :=
  (actual.link :: actual.ancestors).findSome? fun cap =>
    family.implementations.find? (·.cap.link == cap)

/-- One ordinary operation on a lexical argument. The implementation block
    binds the requirement even if direct qualification is unavailable. -/
structure ViewFamily extends ViewContract where
  name : String
  callable : Bool
  implementations : List (Link × Signature) := []

/-- A selected mapping factory in its defining world. The operand order,
    field order and initializer order come from three different declarations. -/
inductive MapRole where
  | source | mapper
  deriving BEq

inductive BoundRole where
  | target | saved
  deriving BEq

structure ReceiverFactory (Role : Type) where
  factory : Link
  receiver : Link
  method : Link
  fields : List (Token × Role)
  writes : List Role

inductive ActionFactory where
  | mapping (plan : ReceiverFactory MapRole) (first : MapRole)
  | binding (plan : ReceiverFactory BoundRole)

/-- A checked extension of a catalog family, indexed by the actual
    operand types. The desired result never participates in selection. -/
abbrev BrandMethods := List ((Link × Link) × Signature)

inductive ProcedureContract where
  | niladicWord
  /-- Two writable loans in the same bound owner, the second of a bound
      type. Void result, no declared checked departure. -/
  | openPair (pool : Link) (poolLabel itemLabel : String)

structure ProcedureFamily where
  link : Link
  method : Option Signature := none

structure ProcedureSymbol extends SymbolRef where
  contract : ProcedureContract
  /-- A selected family can be empty. Identity alone gives no family. -/
  family : Option ProcedureFamily
  /-- In the nonextending subset every possible installation uses this
      inventory. Its requirements survive an identity-only selection,
      which cannot supply a lexical signature. -/
  incoming : List Link := []

def ProcedureSymbol.method (symbol : ProcedureSymbol) : Option Signature :=
  symbol.family.bind (·.method)

/-- Closed builtin identities for seed selection. No layout or handling is implied. -/
inductive StandardException where
  | root | error | assertionFailed | typeAssertionFailed | unsoundRuntimeTyping
  | staticallyUnknownType | inexact | nullPointer | indexOutOfBounds | invalidSliceStep
  | unexpectedCase | missingReturn | invalidCapacity | regionCapacityExceeded | outOfMemory
  | diskSpaceExhausted | backingIO | io | postPublishSync | rethrownException
  | rethrownError | unhandledDefer
  deriving BEq

inductive Fact where
  /-- The global occupies its name before startup. No readable storage in this subset. -/
  | prefixValue
  | arguments
  | sourceLocation (uuid : RecordShape)
  | hostExit
  | catalog (family : Operator) (methods : BrandMethods)
  | viewHead (family : ViewFamily)
  | exceptionType (identity : StandardException)
  | hostPrint (symbol : SymbolRef)
  | handle (identity : Link) (throwsIO : Bool)
  | template (heads : List (Link × TemplateHead)) (action : Except String ActionFactory)
  | knowhow (family : ActionFamily)
  | operation (family : ActionFamily)
  /-- An unapplied abstract head has identity but no storage layout. -/
  | unaryContract (head : Link)
  | schema (shape : RecordShape) (defaults : List (Option Link))
  | cap (contract : Capability) (members : List (String × SymbolSlot))
  | lexical (roles : List String) (record : LexicalRecord) (methods : Members)
  | variable (slot : SymbolSlot)
  | procedure (symbol : ProcedureSymbol)
  | writer (symbol : Writer)
  | type (layout : Layout) (members : TypeView)
  | constructor (shape : SumShape) (tag : Nat)
  | storedConstructor (shape : StoredSum) (tag : Nat)
  | utf8Slice | appendSpan
  | decodeUtf8 | utf8Byte | utf8Size | builderStorage | appendUtf8
  | family (heads : List Signature)
  | owned (entry : Signature)

-- Public names of std:exceptions in CoD v0.11.0. Each use binds
-- a fact from this table even when the receiving spelling changes.
private def standardExceptions : List (String × StandardException) :=
  [
    ("Exception", .root),
    ("Error", .error),
    ("AssertionFailedError", .assertionFailed),
    ("TypeAssertionFailedError", .typeAssertionFailed),
    ("UnsoundRuntimeTypingError", .unsoundRuntimeTyping),
    ("StaticallyUnknownTypeException", .staticallyUnknownType),
    ("InexactError", .inexact),
    ("NullPointerException", .nullPointer),
    ("IndexOutOfBoundsError", .indexOutOfBounds),
    ("InvalidSliceStepError", .invalidSliceStep),
    ("UnexpectedCaseError", .unexpectedCase),
    ("MissingReturnError", .missingReturn),
    ("InvalidCapacityError", .invalidCapacity),
    ("RegionCapacityExceededError", .regionCapacityExceeded),
    ("OutOfMemoryError", .outOfMemory),
    ("DiskSpaceExhaustedError", .diskSpaceExhausted),
    ("BackingIOError", .backingIO),
    ("IOException", .io),
    ("PostPublishSyncException", .postPublishSync),
    ("RethrownException", .rethrownException),
    ("RethrownError", .rethrownError),
    ("UnhandledDeferError", .unhandledDefer)
  ]

def standardExceptionBindings : List (String × Fact) :=
  standardExceptions.map fun (name, key) => (name, .exceptionType key)

/-- The file ABI carries just one checked exception. Use the selected
    identity for both the promise and its handler, even under renaming. -/
def requireIOException (written : Token) (fact : Option Fact) : Except String Unit := do
  if let some (.exceptionType key) := fact then
    if key == .io then return
    for (name, candidate) in standardExceptions do
      if key == candidate then
        throw s!"{written.site.describe}: seed supports only std:exceptions IOException here, but '{written.text}' selects std:exceptions {name}"
  throw (written.error "expected the selected std:exceptions IOException")

/-- The stateless type has exactly one direct entry. It cannot acquire overloads. -/
def Fact.direct? : Fact → Option (List Signature)
  | .family heads => some heads
  | .procedure symbol => some symbol.method.toList
  | .owned entry => some [entry]
  | _ => none

/-- Each admitted default names an earlier parameter of this declaration. -/
def completeArguments (name : Token) (params : List Link) (defaults : List (Option Link))
    (args : List Link) : Except String (List Link) := do
  if args.length > params.length then throw (name.error "too many type arguments")
  let mut actuals := args
  for prior in defaults.drop args.length do
    let some id := prior.bind (fun key => (params.zip actuals).lookup key)
      | throw (name.error "missing type argument")
    actuals := actuals ++ [id]
  return actuals

def recordArgument (find : String → Option Fact) (arg : Token) : Except String Link := do
  match find arg.text with
  | some (.type (.parameter id) _) => return id
  | some (.type (.record row) _) =>
    unless row.arguments.isEmpty do throw (arg.error "nested type argument is unsupported")
    return row.link
  | _ => throw (arg.error "expected a record type argument")

-- A product selected as UInt64 remains a product. Only an unbound
-- spelling falls back to the intrinsic scalar.
def resolveScalar? (find : String → Option Fact) (t : Token) : Option ValueType :=
  match find t.text with
  | some (.type .word _) => some .word
  | some (.type (.brand id) _) => some (.brand id)
  | some (.type (.enumeration id _) _) => some (.enumeration id)
  | some _ => none
  | none => match t.text with
    | "UInt64" => some .word
    | "UInt8" => some .byte
    | "Int32" => some .i32
    | "Rune" => some .rune
    | "bool" => some .boolean
    | _ => none

/-- A selected type can itself be named String or CString. Text is the
    fallback only when ordinary lookup supplied no binding. -/
def concreteType (find : String → Option Fact) (name : Token) : Except String (Layout × TypeView) := do
  match find name.text with
  | some (.type ty members) => return (ty, members)
  | none => match name.text with
    | "String" => return (.text, {})
    | "CString" => return (.cstring, {})
    | _ => throw (name.error "expected a declared type")
  | _ => throw (name.error "expected a declared type")

def resolveType (find : String → Option Fact) (name : Token) (args : List Token) :
    Except String Layout := do
  if args.isEmpty then
    let some (.type ty _) := find name.text | throw (name.error "expected a declared type")
    return ty
  let some (.schema shape defaults) := find name.text | throw (name.error "expected a generic record")
  let actuals ← args.mapM (recordArgument find)
  let actuals ← completeArguments name shape.arguments defaults actuals
  return .record (shape.substitute (shape.arguments.zip actuals))

/-- A fresh reception owns automatic slots. A forwarded borrow still
    designates those slots, including when its selected targets move. -/
inductive ViewPlace where
  | received (call : Nat)
  | formal (index : Nat)
  | captured (index : Nat) (record : Link) (writable : Bool)
  deriving BEq

inductive Operand where
  | viewField (source : ViewPlace) (index : Nat)
  | component (call index : Nat)
  | slotOwner (index : Nat)
  | capturedAction (index : Nat)
  | capturedBits (index : Nat)
  | capturedPointer (index : Nat) (fixed : Bool)
  | captured (index : Nat)
  | literal (n : UInt64)
  | signed (n : Int32)
  | parameter (index : Nat)
  | temporary (index : Nat)
  | arguments
  deriving Inhabited

structure Value where
  kind : ValueType
  operand : Operand
  deriving Inhabited

/-- Identity evidence for a selected installation, independent of each
    runtime load. Neither case supplies an allocation controller. -/
inductive PayloadOwner where
  | published (destination : Nat)
  | incoming (depth : Nat) (symbol : Link)
  deriving BEq, Inhabited

inductive Owner where
  /-- A selected payload grants field access only. -/
  | payload (installation : PayloadOwner)
  /-- Repeated use proves sharing only for this very slot. Separate paths
      need not be disjoint. Neither the text nor the source owns the slot. -/
  | slot (place : ViewPlace) (index : Nat)
  | restricted (actual : Owner)
  | incoming (depth : Nat) (symbol : Link) (role : String)
  /-- Two reads can agree on the owner even though each prepared its
      own reference. The selected slot carries the controller on use. -/
  | reference (depth : Nat) (symbol : Link) (slot : Nat)
  | scope (index : Nat)
  | region (index : Nat)
  | handle (acquisition : Nat)
  | launch | image | frame | parameter (binder : String)
  deriving Inhabited

-- Compare actual owners only. Keep the original path for allocation checks.
def Owner.shares : Owner → Owner → Bool
  | .payload i, .payload j => i == j
  | .restricted a, b => a.shares b
  | a, .restricted b => a.shares b
  | .slot a i, .slot b j => a == b && i == j
  | .reference d s _, .reference e t _ => d == e && s == t
  | .incoming d s r, .incoming e t q => d == e && s == t && r == q
  | .scope i, .scope j | .region i, .region j | .handle i, .handle j => i == j
  | .parameter a, .parameter b => a == b
  | .launch, .launch | .image, .image | .frame, .frame => true
  | _, _ => false

structure Action where
  shape : ActionType
  owner : Owner
  operand : Operand
  deriving Inhabited

/-- Both slots store a selection and a relative receiver. Only the source
    can require supplies, and only the mapper can take a product here. -/
inductive StoredCallable where
  | action (value : Action)
  | mapper (signature : Signature) (receiver : Operand)

structure Loan where
  layout : Layout
  owner : Owner
  writable : Bool
  operand : Operand
  deriving Inhabited

/-- A nullable link becomes a loan only inside the present arm. -/
structure StoredRef where
  target : Target
  owner : Owner
  nullable : Bool
  writable : Bool
  operand : Operand
  deriving Inhabited

/-- The prepared function accepts one scalar and returns bool. -/
inductive Predicate where
  | declared (link : Link)
  | parameter (index : Nat)
  deriving Inhabited

/-- Scalar slots available to a synchronous here body. -/
inductive SlotKind where
  | lent (kind : LentSlot) | rune | i32
  deriving Inhabited

def SlotKind.valueType : SlotKind → ValueType
  | .lent kind => kind.valueType
  | .rune => .rune
  | .i32 => .i32

inductive Backing where
  | destination
  | captured (index : Nat)
  | scope (owner : Nat)
  | selected (slot : Nat)
  | region (index : Nat)
  | here
  | borrowed (source : Operand)
  deriving Inhabited

inductive Slot where
  | selected (index : Nat) (owner : Owner) (kind : LentSlot)
  | managed (index : Nat) (owner : Owner) (kind : LentSlot)
  | scoped (index region : Nat) (storage : Backing)
  | localVal (index : Nat) (storage : Backing)
  | captured (index : Nat) (kind : SlotKind) (owner : Owner)
  | forwarded (index : Nat) (binder : String) (kind : LentSlot)
  deriving Inhabited

def Slot.owner : Slot → Owner
  | .scoped _ region _ => .scope region
  | .selected _ owner _ | .captured _ _ owner | .managed _ owner _ => owner
  | .forwarded _ binder _ => .parameter binder
  | .localVal .. => .frame

def Slot.writable : Slot → Bool
  | .selected _ _ kind | .forwarded _ _ kind | .managed _ _ kind | .captured _ (.lent kind) _ => kind.writable
  | _ => true

inductive Callback where
  | parameter (index : Nat)
  | captured (index formal : Nat)
  deriving Inhabited

/-- Runtime captures can relay a callback through multiple nested bodies.
    Supply follows its original formal position in the lexical supplier. -/
def Callback.formal : Callback → Nat
  | .parameter i | .captured _ i => i

inductive ReturnTarget where
  | unavailable | localFrame | enclosing
  deriving Inhabited

/-- The evidence travels with this exact synchronous loan. Forwarding
    cannot replace it with an implementation from an intermediate world. -/
inductive ViewArgument where
  | selected (place : ViewPlace) (target : Link)
  | forwarded (formal : Nat)

/-- An immutable value or a synchronous borrow of automatic storage.
    A capture never contains an address into regional storage. -/
inductive Saved where
  | pointer (place : Operand) (fixed : Bool)
  | bits (value : Value)
  | lexical (place : ViewPlace) (record : Link) (writable : Bool)

inductive Argument where
  /-- A pointer can supply an allocating role even at offset zero. -/
  | pointer (source : Option StoredRef) (controller : Option Backing)
  /-- One readonly accessor invocation on an already received flat product.
      This temporary has no independently usable owner or loan. -/
  | valueSelf (record : Link) (fields : List ProductField) (source : Value)
  | constrained (arg : ViewArgument)
  | lexical (source : ViewPlace)
  | handle (id : Nat)
  | action (value : Action)
  | forward (source : Callback)
  | observer (supplier : Link) (index : Nat) (slots : List (SlotKind × Slot))
      (loans : List Loan) (callbacks : List Callback) (values : List Saved) (actions : List Action)
      (allocators : List Backing) (target : ReturnTarget)
  | slot (kind : LentSlot) (target : Slot)
  | predicate (target : Predicate)
  | bits (value : Value)
  | loan (ref : Loan)

inductive HereReceipt where
  | void | boolean (id : Nat) | borrow (id : Nat)

inductive HereArgument where
  | bits (value : Value)
  | loan (target : Loan)

inductive Displacement where
  | field (offset : Measure)
  | element (id : Nat)
  deriving Inhabited

/-- A field or checked element keeps a relative position until the access. -/
structure Place where
  kind : Element
  base : Loan
  offset : Displacement

structure Cell where
  kind : Element
  offset : Measure
  value : Value
  deriving Inhabited

inductive TextPiece where
  | immutable (source : Loan)
  | builder (source : Loan)
  deriving Inhabited

/-- The leading handle is borrowed in either form. -/
inductive NativeInputs where
  | words (count : Nat)
  | bytes (writable : Bool)
  deriving Inhabited

inductive NativeResult where
  | unit | boolean | word
  deriving Inhabited

/-- A checked error from a single-braced here body bypasses intervening
    handlers until it reaches the particular supplying activation. -/
inductive IOExit where
  | propagate
  | caught (label : Nat)
  | supplier
  deriving Inhabited

inductive CaseSubject where
  | value (subject : Value)
  | stored (subject : Loan)

inductive ScopeStorage where
  | empty
  | observer (owner : Nat)
  | nested (owner : Nat)

inductive Step where
  | invokeEvidence (formal : Nat) (source : Loan) (offset : Value)
  | acquire (id : Nat) (name : String)
  | installHandle (symbol : Link) (id : Nat)
  | readHandle (id : Nat) (symbol : Link)
  | native (name : String) (inputs : NativeInputs) (result : NativeResult)
  | protect (id : Nat) (body handler : Array Step)
  | readAction (id : Nat) (base : Loan) (delta : Measure)
  | writeAction (base : Loan) (delta : Measure) (value : StoredCallable)
  | ruleAction (id : Nat) (site : Site) (owner : Backing) (rule : Link)
  /-- Pair the receiver with the method fixed at presentation. -/
  | packAction (id : Nat) (receiver : Loan) (method : Link)
  | runAction (id : Nat) (value : Action) (input : Option Value)
  | readReference (id : Nat) (symbol : Link) (kind : LentSlot)
  | installReference (symbol : Link) (kind : LentSlot) (target : Slot)
  | installRecord (symbol : Link) (components : List Loan)
  | installScalar (symbol : Link) (source : Value)
  | activate (symbol : Link)
  | handler (id : Nat) (mode : HandlerCall) (symbol : Link)
  | readScalar (id : Nat) (symbol : Link) (kind : Element)
  | installBits (symbol : Link) (dest : Operand)
  | readBits (id : Nat) (symbol : Link)
  | installExit (symbol : Link) (value : Bool)
  | exit (symbol : Link)
  | terminate (status : Operand)
  | readComponent (id : Nat) (symbol : Link) (index : Nat)
  | lendView (id : Nat) (record : ViewPlace) (shape : Link) (index : Nat) (writable : Bool)
  | writeView (record : ViewPlace) (index : Nat) (value : Value)
  | returnView (fields : List Operand)
  | builder (id : Nat) (site : Site) (storage : Backing)
  | freeze (id : Nat) (site : Site) (storage : Backing) (piece : TextPiece)
  | append (site : Site) (dest : Loan) (piece : TextPiece)
  | slice (id : Nat) (site : Site) (storage : Backing) (text : Loan) (first past : Value)
  | appendSpan (id : Nat) (site : Site) (out bytes : Loan) (first past : Value)
  | chooseText (id : Nat) (test : Value) (yes no : Array Step) (left right : Loan)
  | enumCase (id : Nat) (subject : Value) (kind : ValueType) (arms : List (Nat × Array Step × Value))
      (fallback : Option (Array Step × Value))
  | install (writer : Writer) (loan : Loan) (targets : List (Link × Signature))
  | write (writer : Writer) (method : Signature) (input : Loan)
  | registerDrain
  | deliverPointer (source : Option StoredRef)
  | scope (storage : ScopeStorage) (body : Array Step)
  | beginRegion (id : Nat) (site : Site) (width : Value)
  | returnRegion (id : Nat) (roots : Loan)
  | receiveRegion (id region : Nat) (home : Option Nat)
  | binary (id : Nat) (site : Site) (op : Operator) (a b : Value)
  | cast (id : Nat) (kind : ValueType) (value : Value)
  | narrowInt32 (id : Nat) (site : Site) (value : Value)
  | product (id : Nat) (link : Link) (fields : List (Nat × Value))
  | project (id : Nat) (base : Value) (index : Nat) (kind : ValueType)
  | construct (id : Nat) (shape : SumShape) (tag : Nat) (fields : List Value)
  | cases (subject : CaseSubject) (arms : List (Nat × Array Step)) (fallback : Option (Array Step))
  | negate (id : Nat) (arg : Value)
  | decide (id : Nat) (condition : Value) (yes no : Array Step) (whenYes whenNo : Value)
  | apply (id : Nat) (target : Predicate) (arg : Value)
  | payload (id : Nat) (subject : Value) (tag field : Nat) (kind : ValueType)
  | finish
  | outwardVoid
  | outward (value : Value)
  | deliver (value : Value)
  | deliverRef (loan : Loan)
  | decodeUtf8 (id target : Nat) (first limit : Value) (source : Loan) (site : Site)
  | localVal (id : Nat) (init : Value)
  | readSlot (id : Nat) (kind : ValueType) (target : Slot)
  | assign (target : Slot) (value : Value)
  | writeLocalField (localId index : Nat) (value : Value)
  | image (id : Nat) (bytes : List UInt8)
  | location (id : Nat) (filename : String) (line column : Nat)
  | array (id : Nat) (site : Site) (backing : Backing) (element : ArrayElement) (size : Value) (fill : List Cell)
  | record (id : Nat) (site : Site) (backing : Backing) (size : Measure)
  | size (id : Nat) (base : Loan)
  | index (id : Nat) (site : Site) (base : Loan) (index : Value) (element : ArrayElement)
  | embedded (id : Nat) (base : Loan) (offset : Displacement)
  | pointer (id : Nat) (source : Option StoredRef)
  | readPointer (id : Nat) (source : StoredRef)
  | setPointer (target : StoredRef) (source : Option StoredRef)
  | readEdge (id : Nat) (base : Loan) (offset : Displacement)
  | writeEdge (base : Loan) (offset : Measure) (source : Option StoredRef)
  | sameTarget (id : Nat) (left right : Operand)
  | present (id : Nat) (ref : StoredRef)
  | load (id : Nat) (place : Place)
  | store (place : Place) (value : Value)
  | check (site : Site) (condition : Value)
  | branch (condition : Value) (yes no : Array Step)
  | range (id : Nat) (start stop : Value) (body : Array Step)
  | loop (test : Array Step) (condition : Value) (body : Array Step)
  /-- A value call needs a fresh receipt even when discarded.
      A departure bypasses every use of that slot. -/
  | observe (source : Callback) (inputs : List HereArgument) (answer : HereReceipt) (handler : IOExit)
  | invoke (id : Nat) (callee : Signature) (args : List Argument) (destination : Option Backing)
      (handler : IOExit)
  | print (value : Value)
  deriving Inhabited

/-- A monomorphic stored target determines one specialization of the method.
    Each use keeps the actual source cap even if emission shares the body. -/
structure ReceiverCall where
  factory : Link
  method : Link
  target : Link
  targetOffset : Measure
  source : ActionType
  result : ValueType
  steps : Array Step

/-- Facts recorded at each use, separate from the installed runtime loan. -/
inductive Demand where
  | capture (site : Token) (symbol : Link) (method : Signature)
  | receiver (site : Token) (body : ReceiverCall)
  /-- An invocation needs an entry point for its product result. -/
  | actionEntry (product : Link)
  | present (site : Token) (declared : Capability) (target : Link) (result : ValueType)
  | read (site : Token) (symbol : SymbolRef)
  | invoke (site : Token) (formal : Nat) (supplied : List Link)
  | call (site : Token) (family supplied : List Link)
      (callbacks : Option (Link × List (Nat × HereSource)))

structure HereBody where
  /-- Only a full body has its own return destination. -/
  localReturn : Option (HereResult Layout Owner)
  /-- A group can add a checked departure at the supplying call. -/
  supplierIO : Bool
  inputs : List HereInput
  demands : List Demand
  steps : Array Step

structure Definition where
  signature : Signature
  demands : List Demand
  steps : Array Step
  outputs : List Value
  observers : Array HereBody
  /-- One nonrepeated registration in the callable scope, drained before owner release. -/
  drain : Option (Array Step)
  usesArguments : Bool

/-- The body of a named rule has no receiver parameter. -/
structure ActionEntry where
  /-- Concrete product at presentation, if any. The declared result below
      retains the receiver's binder for emission of the selected body. -/
  product : Option Link
  receiver : Bool
  input : Bool
  result : ValueType

/-- A callable can invoke a formal even when this program never presents
    a matching target. It still needs a typed entry point. -/
structure ActionEntries where
  targets : List (Link × ActionEntry)
  invoked : List Link
  receivers : List ReceiverCall

inductive CapturedSlot where
  | bits (shape : RecordShape)
  | scalar (kind : Element)
  | reference (kind : LentSlot)
  | exit
  | handler

structure HandlerPlan where
  method : Link
  captures : List (Link × CapturedSlot)

structure Program where
  actions : ActionEntries
  handlers : List (Link × Option HandlerPlan)
  slots : List SymbolSlot
  writers : List Writer
  records : List LexicalRecord
  products : List (Link × List ProductField)
  sums : List SumShape
  definitions : List Definition
  entry : Array Step
  usesArguments : Bool

end Seed
