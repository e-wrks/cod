import Seed.Source

namespace Seed

/-- A declaration link for this loose invocation, independent of world-local rows. -/
structure Link where
  index : Nat
  deriving BEq, Inhabited

inductive Scalar where
  | byte | word | boolean
  deriving BEq, Inhabited

def Operator.result : Operator → Scalar
  | .lt | .le | .eq => .boolean
  | .add | .sub | .div => .word

inductive Layout where
  | bytes  -- intrinsic array[UInt8, UInt64]
  | array (id : Link) (element : Scalar)
  | record (id : Link) (fields : List String)
  deriving Inhabited

def Layout.sameType : Layout → Layout → Bool
  | .bytes, .bytes => true
  | .array a _, .array b _ | .record a _, .record b _ => a == b
  | _, _ => false

inductive Formal where
  | word
  | borrow (layout : Layout) (owner : String) (writable : Bool)

structure Signature where
  link : Link
  params : List Formal
  fields : List String

inductive Fact where
  | type (layout : Layout)
  | function (signature : Signature)

inductive Operand where
  | literal (n : UInt64)
  | parameter (index : Nat)
  | temporary (index : Nat)
  | field (call index : Nat)
  deriving Inhabited

structure Value where
  kind : Scalar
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

inductive Argument where
  | bits (value : Value)
  | loan (ref : Loan)

/-- A field or checked element keeps a relative position until the access. -/
structure Place where
  kind : Scalar
  base : Loan
  offset : Operand

inductive Step where
  | binary (id : Nat) (site : Site) (op : Operator) (a b : Value)
  | localVal (id : Nat) (init : Value)
  | assign (id : Nat) (value : Value)
  | image (id : Nat) (bytes : List UInt8)
  | array (id : Nat) (site : Site) (size fill : Value)
  | record (id : Nat) (site : Site) (fields : Nat)
  | size (id : Nat) (base : Loan)
  | index (id : Nat) (site : Site) (base : Loan) (index : Value) (element : Scalar)
  | load (id : Nat) (place : Place)
  | store (place : Place) (value : Value)
  | check (site : Site) (condition : Value)
  | branch (condition : Value) (yes no : Array Step)
  | loop (test : Array Step) (condition : Value) (body : Array Step)
  | invoke (id : Nat) (callee : Signature) (args : List Argument)
  | print (value : Value)
  deriving Inhabited

structure Definition where
  signature : Signature
  steps : Array Step
  outputs : List Value

structure Program where
  definitions : List Definition
  entry : Array Step

end Seed
