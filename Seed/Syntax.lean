import Seed.Source

namespace Seed

inductive Arithmetic where
  | add | sub
  deriving Inhabited, BEq

structure Infix where
  family : Arithmetic
  rank : Nat
  deriving Inhabited

abbrev Vocabulary := List (String × Infix)

inductive Expr where
  | atom (token : Token)
  | binary (op : Token) (family : Arithmetic) (left right : Expr)
  deriving Inhabited

structure Function where
  name : Token
  params : List Token
  fields : List Token
  results : List (Expr × Token)

structure Selection where
  path : Token
  names : List Token

inductive Command where
  | receive (bindings : List (Token × Token)) (callee : Token) (args : List Expr)
  | print (site : Token) (arg : Expr)

end Seed
