import Seed.Source

namespace Seed

/-- A declaration link for this loose invocation, independent of world-local rows. -/
structure Link where
  index : Nat
  deriving BEq, Inhabited

inductive ValueType where
  | brand (id : Link)
  | enumeration (id : Link)
  | byte | word | boolean | rune | u32 | sum (id : Link)
  deriving BEq, Inhabited

/-- Managed arrays and record fields in the seed store only these elements. -/
inductive Element where
  | byte | word | brand (id : Link) | enumeration (id : Link)
  deriving Inhabited

def Element.valueType : Element → ValueType
  | .byte => .byte
  | .word => .word
  | .brand id => .brand id
  | .enumeration id => .enumeration id

def Element.width : Element → Nat
  | .byte | .enumeration _ => 1
  | .word | .brand _ => 8

mutual
  inductive FieldKind where
    | bits (kind : Element)
    | edge (target : Link) (nullable writable : Bool)
    | embedded (shape : RecordShape)
    deriving Inhabited

  structure Field where
    name : String
    kind : FieldKind
    offset : Nat
    deriving Inhabited

  structure RecordShape where
    link : Link
    fields : List Field
    size : Nat
    alignment : Nat
    deriving Inhabited
end

def FieldKind.width : FieldKind → Nat
  | .bits k => k.width
  | .edge .. => 4  -- the seed currently admits only 32-bit lexical backing
  | .embedded shape => shape.size

def FieldKind.alignment : FieldKind → Nat
  | .embedded shape => shape.alignment
  | kind => kind.width

def Operator.result : Operator → ValueType
  | .lt | .le | .ge | .eq => .boolean
  | .add | .sub | .mul | .div | .rem => .word

structure Variant where
  name : String
  fields : List (String × ValueType)
  deriving Inhabited

structure SumShape where
  link : Link
  variants : List Variant
  deriving Inhabited

inductive Layout where
  | brand (id : Link)
  | enumeration (id : Link) (members : List String)
  | sum (shape : SumShape)
  | text
  | bytes  -- intrinsic array[UInt8, UInt64]
  | array (id : Link) (element : Element)
  | record (shape : RecordShape)
  deriving Inhabited

def Layout.target? : Layout → Option Link
  | .record shape => some shape.link
  | .array id .. => some id
  | _ => none

def Layout.sameType : Layout → Layout → Bool
  | .sum a, .sum b => a.link == b.link
  | .text, .text | .bytes, .bytes => true
  | .record a, .record b => a.link == b.link
  | .array a _, .array b _
  | .brand a, .brand b | .enumeration a _, .enumeration b _ => a == b
  | _, _ => false

inductive Formal where
  | bits (kind : ValueType)
  | observer (layout : Layout) (owner : String)
  | wordSlot (owner : String)
  | predicate
  | borrow (layout : Layout) (owner : String) (writable : Bool)

inductive Single where
  | bits (kind : ValueType)
  | borrow (layout : Layout) (owner : String) (writable : Bool)

structure Signature where
  kind : CallableKind
  link : Link
  params : List Formal
  fields : List String
  single : Option Single
  /-- Allocating owner binders and the arguments that supply their backing. -/
  allocators : List (String × Nat)

inductive Fact where
  | type (layout : Layout) (methods : List (String × Signature))
  | constructor (shape : SumShape) (tag : Nat)
  | decodeUtf8 | utf8Byte
  | function (signature : Signature)

inductive Operand where
  | literal (n : UInt64)
  | parameter (index : Nat)
  | temporary (index : Nat)
  deriving Inhabited

structure Value where
  kind : ValueType
  operand : Operand
  deriving Inhabited

inductive Owner where
  | image | frame | parameter (binder : String)
  deriving BEq, Inhabited

structure Loan where
  layout : Layout
  owner : Owner
  writable : Bool
  operand : Operand
  deriving Inhabited

/-- A nullable link becomes a loan only inside the present arm. -/
structure StoredRef where
  target : Link
  owner : Owner
  nullable : Bool
  writable : Bool
  operand : Operand
  deriving Inhabited

/-- The closed signature func(Rune) -> bool needed for predicate scans. -/
inductive Predicate where
  | declared (link : Link)
  | parameter (index : Nat)
  deriving Inhabited

/-- Only writable lexical scalar slots. Managed places use relative offsets. -/
inductive Slot where
  | localVal (index : Nat)
  | field (call index : Nat)
  | captured (index : Nat) (owner : Owner)
  | forwarded (index : Nat) (binder : String)
  deriving Inhabited

def Slot.owner : Slot → Owner
  | .captured _ owner => owner
  | .forwarded _ binder => .parameter binder
  | .localVal _ | .field .. => .frame

inductive Argument where
  | observer (supplier : Link) (index : Nat) (loans : List Slot)
  | slot (kind : ValueType) (target : Slot)
  | predicate (target : Predicate)
  | bits (value : Value)
  | loan (ref : Loan)

/-- A field or checked element keeps a relative position until the access. -/
structure Place where
  kind : Element
  base : Loan
  offset : Operand

inductive Backing where
  | here
  | parameter (index : Nat)
  deriving Inhabited

inductive Step where
  | binary (id : Nat) (site : Site) (op : Operator) (a b : Value)
  | cast (id : Nat) (kind : ValueType) (value : Value)
  | construct (id : Nat) (shape : SumShape) (tag : Nat) (fields : List Value)
  | cases (subject : Value) (arms : List (Nat × Array Step)) (fallback : Option (Array Step))
  | negate (id : Nat) (arg : Value)
  | decide (id : Nat) (condition : Value) (yes no : Array Step) (whenYes whenNo : Value)
  | apply (id : Nat) (target : Predicate) (arg : Value)
  | payload (id : Nat) (subject : Value) (tag field : Nat) (kind : ValueType)
  | deliver (value : Value)
  | deliverRef (loan : Loan)
  | decodeUtf8 (id target : Nat) (first limit : Value) (source : Loan) (site : Site)
  | localVal (id : Nat) (init : Value)
  | readSlot (id : Nat) (kind : ValueType) (target : Slot)
  | assign (target : Slot) (value : Value)
  | image (id : Nat) (bytes : List UInt8)
  | array (id : Nat) (site : Site) (kind : Element) (size fill : Value)
  | record (id : Nat) (site : Site) (backing : Backing) (size : Nat)
  | size (id : Nat) (base : Loan)
  | index (id : Nat) (site : Site) (base : Loan) (index : Value) (element : Element)
  | embedded (id : Nat) (base : Loan) (offset : Nat)
  | pointer (id : Nat) (source : Option StoredRef)
  | readPointer (id : Nat) (source : StoredRef)
  | setPointer (target : StoredRef) (source : Option StoredRef)
  | readEdge (id : Nat) (base : Loan) (offset : Nat)
  | writeEdge (base : Loan) (offset : Nat) (source : Option StoredRef)
  | present (id : Nat) (ref : StoredRef)
  | load (id : Nat) (place : Place)
  | store (place : Place) (value : Value)
  | check (site : Site) (condition : Value)
  | branch (condition : Value) (yes no : Array Step)
  | range (id : Nat) (start stop : Value) (body : Array Step)
  | loop (test : Array Step) (condition : Value) (body : Array Step)
  | observe (index : Nat) (input : Loan)
  | invoke (id : Nat) (callee : Signature) (args : List Argument)
  | print (value : Value)
  deriving Inhabited

structure Definition where
  signature : Signature
  steps : Array Step
  outputs : List Value
  observers : Array (Array Step)

structure Program where
  sums : List SumShape
  definitions : List Definition
  entry : Array Step

end Seed
