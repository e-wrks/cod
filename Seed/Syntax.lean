import Seed.Source

namespace Seed

structure Infix where
  token : Token
  family : Option Operator
  rank : Nat
  right : Bool := false
  deriving Inhabited

abbrev Vocabulary := List (String × Infix)

structure Pattern where
  name : Token
  ty : Token
  owner : Token
  writable : Bool
  arguments : List Token
  deriving Inhabited

/-- Source contracts of generic families. Preserve the complete binder modes,
    applied selectors, argument packs and both kinds of departure. -/
inductive ParameterMode where
  | plain | pack | owner (readonly : Bool) | bits
  | choice (options : List Token)
  | selected (selector : Token)
  deriving Inhabited

abbrev TypePattern := List (Token × ParameterMode)

inductive TemplateType where
  | value (name : Token) (spread : Bool)
  | reference (name : Token) (args : TypePattern) (fixed readonly : Bool) (owner : Option Token)
  | callable (kind : CallableKind) (args : List TemplateType) (result : TemplateType)
      (errors symbols : List Token) (owner : Token)
  deriving Inhabited

structure TemplateMethod where
  kind : CallableKind
  args : List (Token × TemplateType)
  result : TemplateType
  errors : List Token
  symbols : List Token
  parameters : TypePattern
  deriving Inhabited

inductive TemplateHead where
  | data (args : TypePattern) (fields : List (Token × TemplateType))
  | method (args : TypePattern) (readonly : Bool) (owner : Option Token) (signature : TemplateMethod)
  | function (signature : TemplateMethod)
  deriving Inhabited

structure CallClause where
  keyword : Token
  actuals : List (Token × Option Token)

inductive HandlerCall where
  | perform | behave
  deriving Inhabited

mutual
inductive Expr where
  | handler (mode : HandlerCall) (symbol : Token)
  | group (opening : Token) (inner : Expr)
  | nullAt (site owner : Token)
  | active (cap : Option Token) (member : Token)
  | atom (token : Token)
  | spread (token : Token)
  | rune (literal : Token) (value : Char)
  | cast (name : Token) (value : Expr)
  | invocation (receiver : Option Expr) (callee : Token) (args : List Actual)
      (clause : Option CallClause)
  | call (callee : Token) (args : List Expr)
  | construct (name : Token) (fields : List (Token × Expr))
  | placedRecord (ty owner : Token) (fields : List (Token × Initializer))
  | negate (op : Token) (arg : Expr)
  | presence (subject : Expr) (binding : Option Pattern) (absent present : Expr)
  | enumCase (site : Token) (subject : Expr) (arms : List (Token × Expr))
  | choice (site : Token) (test yes no : Expr)
  | text (literal : Token) (contents : String)
  | identity (op : Token) (left right : Expr)
  | logical (op : Token) (conjunction : Bool) (left right : Expr)
  | bytes (site : Token) (items : List Token)
  | field (base : Expr) (name : Token)
  | index (base : Expr) (coordinate : Expr)
  | binary (op : Token) (family : Operator) (left right : Expr)
  deriving Inhabited

inductive Initializer where
  | transfer (value : Expr)
  | bind (source : Expr)

inductive BitsSource where
  | transfer (value : Expr)
  | fields (writes : List (Token × Initializer))
  | ctor (inputs : List (Expr × Option Token))

/-- Rebinding the slot and writing through its target are independent. -/
structure EdgeMode where
  fixed : Bool
  nullable : Bool
  writable : Bool
  deriving Inhabited

inductive FieldMode where
  | action (input : Option Token) (cap : Token)
  | bits (writable : Bool) | edge (mode : EdgeMode)

structure RootInit where
  label : Token
  ty : Token
  fields : List (Token × Initializer)

inductive Actual where
  | labelled (value : Expr) (label : Token)
  | request (label : Token)
  | expression (value : Expr)
  | callback (inputs : List Token) (body : List Command)

inductive PayloadBinding where
  | value (dest label : Token)
  | loan (dest label : Token)

inductive SumField where
  | value (ty : Token)
  | loan (ty : Token)

inductive Command where
  | activate (symbol : Token)
  | handler (mode : HandlerCall) (symbol : Token) (args : List Expr)
  | alias (name : Token) (target : Expr)
  | installBits (cap : Option Token) (member : Token) (source : BitsSource)
  | bindMember (cap member : Token) (source : Expr)
  | installExit (cap member value : Token)
  | exit (cap member : Token)
  | receiveView (name callee : Token) (args : List Expr)
  | returnView (site : Token) (items : List (Expr × Token))
  | install (symbol : Token) (source : Expr)
  | send (symbol method : Token) (input : Expr)
  | onExit (site : Token) (body : List Command)
  | discardCall (name : Token) (args : List Actual) (clause : Option CallClause)
  | returnNull (site owner : Token)
  | group (body : List Command)
  | scope (body : List Command)
  | ownHandle (name ty ctor : Token)
  | installHandle (symbol ctor : Token)
  | protectedCall (error ty : Token) (body handler : List Command)
  | ownRegion (name schema callee : Token) (args : List Expr)
  | returnRegion (site : Token) (width : Expr) (roots : List RootInit)
  | receive (bindings : List (Token × Token)) (callee : Token) (args : List Actual)
  | qualifiedCall (head callee : Token) (args : List Actual)
  | invoke (receiver : Option Expr) (callee : Token) (args : List Actual) (clause : Option CallClause)
  | localVal (name : Token) (init : Expr)
  | makeByCtor (fixed : Bool) (name ty : Token) (args : List (Expr × Option Token)) (owner : Option Token)
  | constant (name : Token) (init : Expr)
  | makeScalar (name ty : Token) (init : Expr)
  | receiveRef (fixed : Bool) (name : Token) (source : Expr)
  | pointer (binding : Pattern) (init : Expr)
  | rebind (dest : Expr) (source : Expr)
  | bindAction (name : Token) (placement : Option Token) (source : Expr)
  | bindView (name : Token) (source : Expr)
  | makeAction (cap name ty : Token) (owner : Option Token) (fields : List (Token × Initializer))
  | makeRecord (fixed : Bool) (name ty : Token) (args : List Token) (owner : Option Token) (fields : List (Token × Initializer))
  | store (dest value : Expr)
  | finish (site : Token)
  | returnBlock (site : Token) (body : List Command) (result : Expr)
  | deliver (site : Token) (value : Expr)
  | presence (subject : Expr) (binding : Option Pattern) (absent present : List Command)
  | cases (site : Token) (subject : Expr)
      (arms : List (Token × List PayloadBinding × Option Expr × List Command))
  | check (site : Token) (condition : Expr)
  | branch (condition : Expr) (yes no : List Command)
  | range (index : Token) (start stop : Expr) (body : List Command)
  | loop (condition : Expr) (body : List Command)
  deriving Inhabited

end

def Expr.bareNumeral? : Expr → Option Token
  | .group _ inner => inner.bareNumeral?
  | .atom t => if t.text.toInt?.isSome then some t else none
  | _ => none

inductive SymbolKind where
  | variable | procedure
  deriving Inhabited

structure Selector where
  name : Token
  members : List Token := []
  rename : Option Token := none
  /-- `symbol from` selects the identity without requesting a family. -/
  kind : Option SymbolKind := none
  deriving Inhabited

def Selector.binding (item : Selector) : Token := item.rename.getD item.name

inductive SelectionMode where
  | use | extend | exportImport | exportFrom
  deriving BEq, Inhabited

structure Selection where
  path : Token
  mode : SelectionMode
  names : List Selector

inductive HereResult (Ty Role : Type) where
  | void | boolean
  | borrow (target : Ty) (owner : Role) (writable : Bool)

inductive DefaultContext where
  | caller | definition

inductive ParamType where
  | locationDefault (ty intrinsic : Token) (context : DefaultContext)
  | pointer (target : Pattern) (fixed : Bool)
  | lexical (ty : Token) (roles : List Token) (writable : Bool)
  | handle (ty role : Token)
  | action (input : Option Token) (result cap owner : Token)
  | predicate (input : Token)
  | named (ty : Token)
  | readonlySelf (ty owner : Token)
  | observer (inputs : List ((Token × Token) ⊕ Pattern)) (result : HereResult Token Token)
      (raises : Option Token)
  | bytes (owner : Token)
  | borrow (ty owner : Token) (writable : Bool) (args : List Token) (explicitRef : Bool)

inductive ResultType where
  | bottom
  | named (ty : Token) (arguments : List Token)
  | pointer (ty owner : Token) (writable : Bool)
  | byValue (ty : Token)
  | borrow (ty owner : Token) (writable : Bool)
  | region (schema : Token)

/-- Both functor forms name a stateless type. Only the procedure has a cap. -/
inductive FunctorHead (α : Type) where
  | plain
  | qualified (cap : α)

inductive Binder where
  | parameter (name : Token)
  | owner (name : Token) (allocating : Bool)
  | receiverOwner (name : Token)
  | demand (head argument : Token)

structure Function where
  kind : CallableKind
  name : Token
  params : List (Token × ParamType)
  receiver : Option Token
  binders : List Binder
  fields : List (Token × Token)
  single : Option ResultType
  body : List Command
  results : List (Expr × Token)
  requirement : Bool
  native : Bool
  raises : Option Token
  rule : Option (FunctorHead Token) := none
  /-- An arm binds params locally. The header alone names the caller's slots. -/
  constructorHeader : Option (List (Token × ParamType)) := none

def Function.parameters (f : Function) : List Token :=
  f.binders.filterMap fun | .parameter name => some name | _ => none

def Function.owners (f : Function) : List (Token × Bool) :=
  f.binders.filterMap fun
    | .owner name alloc => some (name, alloc)
    | .receiverOwner name => some (name, false)
    | _ => none

def Function.demands (f : Function) : List (Token × Token) :=
  f.binders.filterMap fun | .demand head arg => some (head, arg) | _ => none

inductive ViewField where
  | fixed (target : Pattern)
  | bits (slot ty : Token)

def ViewField.name : ViewField → Token
  | .fixed p => p.name
  | .bits n _ => n

structure ReferenceContract where
  ty : Token
  writable : Bool
  allocates : Bool

inductive CapContract where
  | reference (target : ReferenceContract)
  | bits (ty : Token)
  | lexical (ty : Token) (roles : List Token) (owners : List (Token × Bool))
  | exit

inductive GenericMode where
  | plain | view | pack | owner
  deriving BEq

structure ActionSpec where
  input : Option Token
  spread : Bool
  result : Token
  cap : Token
  errors : List Token
  owner : Token

structure Operation where
  name : Token
  inputs : List (Token × ActionSpec)
  pass : Option (Token × Token × Token)
  output : ActionSpec
  parameters : List (Token × GenericMode)

structure Factory where
  receiver : Token
  inputs : List (Token × ActionSpec)
  arguments : List Token
  owner : Token
  parameters : List (Token × GenericMode)
  fields : List (Token × Token)

structure Application where
  receiver : Token
  args : List Token
  result : Token
  errors : List Token
  body : List Command

inductive TemplateBody where
  | fields
  | initialize (writes : List (Token × Initializer))
  | construct (ty : Token) (args : TypePattern) (inputs : Option (List Expr))
      (owner : Token) (fields : List (Token × Initializer))
  | commands (body : List Command)

inductive Item where
  | handleType (name : Token)
  | acquire (name : Token) (failure : Option Token)
  | template (name : Token) (head : TemplateHead) (body : TemplateBody)
  | receiver (name : Token) (parameters : List (Token × GenericMode)) (fields : List (Token × ActionSpec))
  | factory (decl : Factory)
  | application (decl : Application)
  | viewOperation (head argument : Token) (borrowed : Option Token) (visible : Bool) (fn : Function)
  | requirement (head param : Token) (operation : Operation)
  | implementation (head cap : Token) (operation : Operation)
      (receiver : Token) (operands : List Token) (owner : Token)
  | cap (name : Token) (parent : Option Token) (members : List (Token × Bool × CapContract))
  | lexical (name : Token) (roles : List Token) (components : List ViewField)
  | handleSymbol (symbol ty : Token)
  | bitsSymbol (symbol ty : Token)
  | refSymbol (symbol : Token) (target : ReferenceContract)
  | procSymbol (symbol : Token) (params : List (Token × ParamType)) (result : Token) (binders : List Binder)
  | symbolMark (symbol : Token) (kind : SymbolKind)
  | conformance (name parent : Token)
  | contract (name : Token) (parameter : Option Token)
  | publication (name : Token)
  | function (fn : Function)
  | array (name axis element : Token)
  | synonym (name target : Token) (args : List Token)
  | schema (name : Token) (parameters : List (Token × Option Token))
      (fields : List (Token × FieldMode × Token × List Token))
  | sum (name : Token) (variants : List (Token × List (Token × SumField)))
  | brand (name backing : Token)
  | enumeration (name : Token) (members : List Token)
  | region (name : Token) (roots : List (Token × FieldMode × Token))
  | record (name : Token) (parent : Option Token) (ownerParameterized : Bool)
      (fields : List (Token × FieldMode × Token))

structure Declaration where
  published : Bool
  item : Item

end Seed
