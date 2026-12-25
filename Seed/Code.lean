import Seed.Source

namespace Seed

/-- One invocation-local definition. Loose sources carry no stable package identity. -/
structure Link where
  index : Nat
  deriving BEq

structure Signature where
  link : Link
  arity : Nat
  fields : List String

/-- Only independent UInt64 bits reach this slice of the seed. -/
inductive U64 where
  | literal (n : UInt64)
  | parameter (index : Nat)
  | temporary (index : Nat)
  | field (call index : Nat)

inductive Step where
  | add (site : Site) (a b : U64)
  | subtract (site : Site) (a b : U64)
  | invoke (callee : Link) (args : List U64)
  | print (value : U64)

structure Definition where
  signature : Signature
  steps : Array Step
  /-- Saved values in signature order, after evaluation in written order. -/
  outputs : List U64

structure Program where
  definitions : List Definition
  entry : Array Step

end Seed
