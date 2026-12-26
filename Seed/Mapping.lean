import Seed.Code

namespace Seed

structure SourceTemplate where
  name : Token
  link : Link
  head : TemplateHead
  body : TemplateBody
  published : Bool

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
  let .commands [.deliver _ (.method (.atom a) mapper [.method (.atom b) source []])] := method.body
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

end Mapping

open Mapping in
/-- Relate the factory to its own receiver, including a private call method.
    An unsupported template is diagnosed only at a use that demands it. -/
def mappingFactory (templates family : List SourceTemplate) : Except String MapFactory := do
  let some (factory, sig) := candidate? family | throw "unsupported generic instantiation"
  let (r, owner) ← owned sig.parameters
  let .reference ty args false false (some o) := sig.result | throw "expected a mapping receiver"
  unless sig.kind == .procedure && sig.errors.isEmpty && sig.symbols.isEmpty &&
      application args r && o.text == owner do throw "wrong mapping factory result"
  let operands ← pair r owner false sig.args
  let members := templates.filter (·.name.text == ty.text)
  let [receiver] := members.filter (·.head matches .data ..) | throw "expected one mapping receiver"
  let [method] := members.filter (·.head matches .method ..) | throw "expected one mapping method"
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
  return ⟨factory.link, receiver.link, method.link, first, fields, order⟩

end Seed
