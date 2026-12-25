import Seed.Source

namespace Seed

structure Infix where
  family : Operator
  rank : Nat
  deriving Inhabited

abbrev Vocabulary := List (String × Infix)

inductive Expr where
  | atom (token : Token)
  | word (literal : Token)
  | bytes (site : Token) (items : List Token)
  | field (base name : Token)
  | index (base : Token) (coordinate : Expr)
  | binary (op : Token) (family : Operator) (left right : Expr)
  deriving Inhabited

def Expr.bareNumeral? : Expr → Option Token
  | .atom t => if t.text.toNat?.isSome then some t else none
  | _ => none

structure Selection where
  path : Token
  names : List Token

inductive Command where
  | receive (bindings : List (Token × Token)) (callee : Token) (args : List Expr)
  | invoke (callee : Token) (args : List Expr)
  | print (site : Token) (arg : Expr)
  | localVal (name : Token) (init : Expr)
  | makeArray (name ty : Token) (size fill : Expr)
  | makeRecord (name ty : Token) (fields : List (Token × Expr))
  | store (dest value : Expr)
  | check (site : Token) (condition : Expr)
  | branch (condition : Expr) (yes no : List Command)
  | loop (condition : Expr) (body : List Command)
  deriving Inhabited

inductive ParamType where
  | number
  | bytes (owner : Token)
  | borrow (ty owner : Token) (writable : Bool)

structure Function where
  name : Token
  params : List (Token × ParamType)
  owners : List Token
  fields : List Token
  body : List Command
  results : List (Expr × Token)

inductive Item where
  | publication (name : Token)
  | function (fn : Function)
  | array (name element : Token)
  | synonym (name target : Token)
  | record (name : Token) (fields : List Token)

structure Declaration where
  published : Bool
  item : Item

end Seed
