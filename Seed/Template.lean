import Seed.Code

namespace Seed

structure SourceTemplate where
  name : Token
  link : Link
  head : TemplateHead
  body : TemplateBody
  published : Bool

private def receiverOf (templates : List SourceTemplate) (ty : Token) :
    Except String (SourceTemplate × SourceTemplate) := do
  let members := templates.filter (·.name.text == ty.text)
  let [receiver] := members.filter (·.head matches .data ..) | throw "expected one receiver declaration"
  let [method] := members.filter (·.head matches .method ..) | throw "expected one receiver method"
  return (receiver, method)

namespace Mapping

-- Parameter positions establish the correspondence between three independently
-- named binders. This subset has two results, two exit sets and one source cap.
private structure Roles where
  input : String
  output : String
  sourceErrors : String
  mapperErrors : String
  cap : String

private def roles (args : TypePattern) : Except String Roles := do
  let [(a,.plain),(b,.plain),(x,.plain),(y,.plain),(f,.plain)] := args
    | throw "expected five mapping parameters"
  unless (args.map (·.1.text)).eraseDups.length == 5 do throw "duplicate mapping parameter"
  return ⟨a.text,b.text,x.text,y.text,f.text⟩

private def owned (args : TypePattern) : Except String (Roles × String) := do
  let (o,.owner false) :: rest := args.reverse | throw "expected an allocating mapping owner"
  if rest.any (·.1.text == o.text) then throw "duplicate mapping owner"
  return (← roles rest.reverse, o.text)

private def argument (r : Roles) (owner : String) (field : Bool)
    (ty : TemplateType) : Except String MapRole := do
  match ty with
  | .callable .procedure [] (.value a false) [x] [f] o =>
    unless [a.text,x.text,f.text,o.text] == [r.input,r.sourceErrors,r.cap,owner] do
      throw "wrong mapping source contract"
    return .source
  | .callable k [.value a false] (.value b false) [y] [] o =>
    -- The factory requires a function. The receiver stores it as an action.
    unless k == (if field then .procedure else .function) &&
        [a.text,b.text,y.text,o.text] == [r.input,r.output,r.mapperErrors,owner] do
      throw "wrong mapping function contract"
    return .mapper
  | _ => throw "expected a ready source and a unary function"

private def pair (r : Roles) (owner : String) (field : Bool)
    (args : List (Token × TemplateType)) : Except String (List (Token × MapRole)) := do
  let [(a,x),(b,y)] := args | throw "expected two mapping operands"
  let first ← argument r owner field x
  let second ← argument r owner field y
  if first == second then throw "repeated mapping operand"
  return [(a,first),(b,second)]

private def application (args : TypePattern) (r : Roles) : Bool :=
  args.all (·.2 matches .plain) &&
    args.map (·.1.text) == [r.input,r.output,r.sourceErrors,r.mapperErrors,r.cap]

private def checkCall (method : SourceTemplate) (fields : List (String × MapRole)) :
    Except String Unit := do
  let .method args true none sig := method.head | throw "expected a readonly mapping method"
  let r ← roles args
  let .value b false := sig.result | throw "expected a mapping result"
  unless sig.kind == .procedure && sig.args.isEmpty && sig.parameters.isEmpty &&
      b.text == r.output && sig.errors.map (·.text) == [r.sourceErrors,r.mapperErrors] &&
      sig.symbols.map (·.text) == [r.cap] do throw "wrong mapping method contract"
  let .commands [.deliver _ (.invocation (some (.atom a)) mapper
      [.expression (.invocation (some (.atom b)) source [] none)] none)] := method.body
    | throw "expected a single mapping of the source result"
  unless a.text == "self" && b.text == "self" &&
      fields.lookup mapper.text == some .mapper && fields.lookup source.text == some .source do
    throw "wrong mapping method operands"

-- Only the selected pair of callable roles distinguishes a mapping
-- candidate. Keep unrelated templates on the generic refusal path.
private def candidate? (family : List SourceTemplate) : Option (SourceTemplate × TemplateMethod) := do
  let [factory] := family.filter (·.head matches .function _) | none
  let .function sig := factory.head | none
  match sig.args with
  | [(_, .callable .function ..), (_, .callable .procedure ..)]
  | [(_, .callable .procedure ..), (_, .callable .function ..)] => return (factory, sig)
  | _ => none

/-- Relate the factory to its own receiver, including a private call method.
    An unsupported template is diagnosed only at a use that demands it. -/
private def checkFactory (templates : List SourceTemplate) (factory : SourceTemplate)
    (sig : TemplateMethod) : Except String ActionFactory := do
  let (r, owner) ← owned sig.parameters
  let .reference ty args false false (some o) := sig.result | throw "expected a mapping receiver"
  unless sig.kind == .procedure && sig.errors.isEmpty && sig.symbols.isEmpty &&
      application args r && o.text == owner do throw "wrong mapping factory result"
  let operands ← pair r owner false sig.args
  let (receiver, method) ← receiverOf templates ty
  let .data params slots := receiver.head | throw "expected mapping fields"
  let (params, role) ← owned params
  let fields ← pair params role true slots
  let labels := fields.map fun (t,k) => (t.text,k)
  checkCall method labels
  let .construct target applied none storage writes := factory.body
    | throw "expected a placed mapping construction"
  unless target.text == ty.text && application applied r && storage.text == owner do
    throw "wrong mapping receiver construction"
  let inputs := operands.map fun (t,k) => (t.text,k)
  let order ← writes.mapM fun (label,init) => do
    let .bind (.atom name) := init | throw "expected a mapping binding"
    let some kind := labels.lookup label.text | throw "unknown mapping field"
    unless inputs.lookup name.text == some kind do throw "wrong mapping binding"
    return kind
  unless order.length == 2 && order.eraseDups.length == 2 do throw "initialize both mapping fields once"
  let (_,first) :: _ := operands | throw "missing mapping operand"
  return .mapping ⟨factory.link, receiver.link, method.link, fields, order⟩ first

end Mapping

namespace Binding

-- The reference and action overloads cannot receive a scalar value. Do
-- not guess between two possible value overloads or an unknown sibling.
private def candidate? (family : List SourceTemplate) : Option (SourceTemplate × TemplateMethod) := do
  let mut bits := none
  for member in family do
    let .function sig := member.head | continue
    match sig.args with
    | [(_, .callable .procedure (.value .. :: _) ..), (_, .value _ false)] =>
      guard bits.isNone
      bits := some (member, sig)
    | [(_, .callable .procedure (.reference .. :: _) ..), (_, .reference ..)]
    | [(_, .callable .procedure (.callable .. :: _) ..), (_, .callable ..)] => continue
    | _ => none
  bits

private structure Roles where
  input : String
  rest : String
  result : String
  errors : String
  cap : String

private def roles (args : TypePattern) (declaresPack : Bool) : Except String Roles := do
  let [(i,.plain),(r,mode),(a,.plain),(x,.plain),(f,.plain)] := args
    | throw "expected five binding parameters"
  unless (if declaresPack then mode matches .pack else mode matches .plain) &&
      (args.map (·.1.text)).eraseDups.length == 5 do throw "expected a distinct parameter pack"
  return ⟨i.text,r.text,a.text,x.text,f.text⟩

private def owned (args : TypePattern) : Except String (Roles × String) := do
  let (o,.owner false) :: rest := args.reverse | throw "expected an allocating binding owner"
  if rest.any (·.1.text == o.text) then throw "duplicate binding owner"
  return (← roles rest.reverse true, o.text)

private def application (args : TypePattern) (r : Roles) : Bool :=
  args.all (·.2 matches .plain) &&
    args.map (·.1.text) == [r.input,r.rest,r.result,r.errors,r.cap]

private def checkTarget (r : Roles) (owner : String) (t : TemplateType) : Except String Unit := do
  let .callable .procedure [.value i false, .value rest true] (.value a false) [x] [f] o := t
    | throw "expected a leading value and remaining parameter pack"
  unless [i.text,rest.text,a.text,x.text,f.text,o.text] ==
      [r.input,r.rest,r.result,r.errors,r.cap,owner] do throw "wrong binding target contract"

private def checkCall (method : SourceTemplate) (fields : List (String × BoundRole)) :
    Except String Unit := do
  let .method args true none sig := method.head | throw "expected a readonly bound method"
  let r ← roles args false
  let [(rest, .value pack true)] := sig.args | throw "expected the remaining parameters"
  let .value a false := sig.result | throw "expected a bound result"
  unless sig.kind == .procedure && sig.parameters.isEmpty && pack.text == r.rest &&
      a.text == r.result && sig.errors.map (·.text) == [r.errors] &&
      sig.symbols.map (·.text) == [r.cap] do throw "wrong bound method contract"
  let .commands [.deliver _ (.invocation (some (.atom lhs)) target
      [.expression (.field (.atom rhs) saved), .expression (.spread tail)] none)] :=
      method.body | throw "expected one invocation with the stored input and remaining parameters"
  unless lhs.text == "self" && rhs.text == "self" && tail.text == rest.text &&
      fields.lookup target.text == some .target && fields.lookup saved.text == some .saved do
    throw "wrong bound method operands"

private def checkFactory (templates : List SourceTemplate) (factory : SourceTemplate)
    (sig : TemplateMethod) : Except String ActionFactory := do
  let (r, owner) ← owned sig.parameters
  let .reference ty args false false (some o) := sig.result | throw "expected a bound receiver"
  unless sig.kind == .procedure && sig.errors.isEmpty && sig.symbols.isEmpty &&
      application args r && o.text == owner do throw "wrong binding factory result"
  let [(target, t), (value, .value i false)] := sig.args | throw "expected a target and a value"
  checkTarget r owner t
  unless i.text == r.input do throw "wrong binding input"
  let (receiver, method) ← receiverOf templates ty
  let .data params slots := receiver.head | throw "expected bound fields"
  let (params, role) ← owned params
  let fields ← slots.mapM fun (label, kind) => do
    if let .value name false := kind then
      unless name.text == params.input do throw "wrong saved input type"
      return (label, BoundRole.saved)
    checkTarget params role kind
    return (label, BoundRole.target)
  let labels := fields.map fun (t,k) => (t.text,k)
  unless labels.length == 2 do throw "expected two bound fields"
  checkCall method labels
  let .construct head applied none storage writes := factory.body
    | throw "expected a placed binding construction"
  unless head.text == ty.text && application applied r && storage.text == owner do
    throw "wrong bound receiver construction"
  let order ← writes.mapM fun (label, init) => do
    match labels.lookup label.text, init with
    | some .target, .bind (.atom n) => if n.text == target.text then return BoundRole.target
    | some .saved, .transfer (.atom n) => if n.text == value.text then return BoundRole.saved
    | _, _ => pure ()
    throw "wrong bound receiver initializer"
  unless order.length == 2 && order.eraseDups.length == 2 do throw "initialize both bound fields once"
  return .binding ⟨factory.link, receiver.link, method.link, fields, order⟩

end Binding

def actionFactory (templates family : List SourceTemplate) : Except String ActionFactory := do
  if let some (factory, sig) := Mapping.candidate? family then
    return ← Mapping.checkFactory templates factory sig
  if let some (factory, sig) := Binding.candidate? family then
    return ← Binding.checkFactory templates factory sig
  throw "unsupported generic instantiation"

end Seed
