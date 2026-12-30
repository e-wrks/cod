import Seed.Code
import Seed.Runtime

namespace Seed.Emit

private def viewMember (record : Link) (writable : Bool) : String :=
  (if writable then "w" else "r") ++ toString record.index

private def viewAddress : ViewPlace → String
  | .received call => s!"&v{call}"
  | .formal p => s!"p{p}"
  | .captured i record writable => s!"self->values[{i}].{viewMember record writable}"

private def pointerMember (fixed : Bool) : String := if fixed then "fixed" else "pointer"

private def operand : Operand → String
  | .arguments => "active->arguments"
  | .viewField (.received call) i => s!"v{call}.f{i}"
  | .viewField place i => s!"{viewAddress place}->f{i}"
  | .component call i => s!"v{call}.f{i}"
  | .slotOwner i => s!"p{i}.relative"
  | .capturedAction i => s!"self->actions[{i}]"
  | .capturedPointer i fixed => s!"(*self->values[{i}].{pointerMember fixed})"
  | .capturedBits i => s!"self->values[{i}].word"
  | .captured i => s!"self->refs[{i}]"
  | .literal n => s!"UINT64_C({n})"
  | .signed n => s!"((int32_t)({n}))"
  | .parameter i => s!"p{i}"
  | .temporary i => s!"v{i}"

private def piece : TextPiece → String
  | .immutable l => s!"text_piece({operand l.operand})"
  | .builder l => s!"builder_piece({operand l.operand})"

private inductive Access where
  | direct (place : String)
  | receipt (kind : LentSlot) (target : String)

private def slotType : LentSlot → String
  | .word .. => "WordSlot"
  | .boolean _ => "BoolSlot"
  | .enumeration .. => "TagSlot"

private def slotField : LentSlot → String
  | .word .. => "word"
  | .boolean _ => "boolean"
  | .enumeration .. => "tag"

private def slot : Slot → Access
  | .localVal i _ | .scoped i _ _ => .direct s!"v{i}"
  | .captured i .rune _ => .direct s!"*self->slots[{i}].rune"
  | .captured i .i32 _ => .direct s!"*self->slots[{i}].i32"
  | .managed i _ k => .receipt k s!"({slotType k})\{ .relative = v{i} }"
  | .selected i _ k => .receipt k s!"v{i}"
  | .forwarded i _ k => .receipt k s!"p{i}"
  | .captured i (.lent k) _ => .receipt k s!"self->slots[{i}].{slotField k}"

private def readSlot (target : Slot) : String :=
  match slot target with
  | .direct place => place
  | .receipt k t => s!"load_{slotField k}({t})"

private def controller : Backing → String
  | .destination => "destination"
  | .captured i => s!"self->allocators[{i}]"
  | .here => "&frame"
  | .scope owner => s!"scope{owner}"
  | .selected i => s!"v{i}.relative.frame"
  | .region n => s!"&v{n}"
  | .borrowed source => s!"{operand source}.frame"

private def slotTarget (target : Slot) (kind : LentSlot) : String :=
  match slot target with
  | .direct place =>
    let frame := match target with
      | .localVal _ storage | .scoped _ _ storage => controller storage
      | _ => "NULL"
    s!"({slotType kind})\{ .direct = &{place}, .relative.frame = {frame} }"
  | .receipt _ t => t

private def scalar (v : Value) := operand v.operand

private def measure (owner : String) (bytes : Measure) : String :=
  if bytes.narrow == bytes.wide then toString bytes.narrow
  else s!"(({owner})->wide ? {bytes.wide} : {bytes.narrow})"

private def fieldOffset (base : Loan) (delta : Measure) : String :=
  measure s!"{operand base.operand}.frame" delta

private def displacement (base : Loan) : Displacement → String
  | .field delta => fieldOffset base delta
  | .element id => s!"v{id}"

private def cType : ValueType → String
  | .word | .brand _ | .variable _ => "uint64_t"
  | .byte | .enumeration _ => "uint8_t"
  | .boolean => "bool"
  | .rune | .u32 => "uint32_t"
  | .i32 => "int32_t"
  | .product link .. => s!"product{link.index}"
  | .sum link => s!"sum{link.index}"

/-- Instantiate only the result variable of a selected receiver. A separate
    input binder can still denote a scalar in the same invocation. -/
private structure ProductResult where
  binder : Link
  product : Link

-- Direct calls and the common scalar body need no substitution.
private abbrev Specialization := Option ProductResult

private def suffix (s : Specialization) := match s with
  | some ⟨_, product⟩ => s!"_p{product.index}"
  | none => ""

private def productOf (s : Specialization) (kind : ValueType) : Option Link :=
  match s, kind with
  | _, .product link .. => some link
  | some ⟨binder, link⟩, .variable formal => if binder == formal then some link else none
  | _, _ => none

private def concrete (s : Specialization) (kind : ValueType) :=
  match productOf s kind with
  | some link => s!"product{link.index}"
  | none => cType kind

private def readValue (s : Specialization) (v : Value) : String :=
  match productOf s v.kind, v.operand with
  | some link, .capturedBits i => s!"(*self->values[{i}].p{link.index})"
  | _, _ => scalar v

private def location (site : Site) : String :=
  -- C11 replaces trigraphs before it recognizes string literals.
  let escaped := ((site.describe.replace "\\" "\\\\").replace "\"" "\\\"").replace "?" "\\?"
  (escaped.replace "\n" "\\n").replace "\r" "\\r"

-- Statically known saves on this path. A catch leaves only intervening
-- scopes. A callable's own installations remain live through its defer.
private structure Exits where
  depth : Nat := 0
  restore : String := ""
  caught : String := ""
  drain : Bool := false

private def leave (path : Exits) (status : String) : String :=
  -- Read an installed return site before restoring its predecessor.
  if path.drain then s!"\{ status = {status}; {path.restore}goto drain; }"
  else if path.restore.isEmpty then s!"return finish(&frame, {status});"
  else s!"\{ Departure leaving = {status}; {path.restore}return finish(&frame, leaving); }"

private def failed (pending : Exits) := leave pending "(Departure){.failed = true}"

-- An escaping group skips receiver catches. It reaches an enclosing
-- handler at the supplying call, before finish clears that frame's target.
private def routeIO (pending : Exits) : IOExit → String
  | .propagate => ""
  | .caught id =>
    s!"if (d.io_error && (!d.target || d.target == &frame)) \{ {pending.caught}release_to(&frame, owners{id}); goto caught{id}; } "
  | .supplier => "if (d.io_error && !d.target) d.target = self->supplier; "

private def checked (pending : Exits) (call : String) (handler : IOExit := .propagate)
    (setup := "") (bottom := false) : String :=
  let exit := if bottom then leave pending "d"
    else s!"if (d.failed || d.target) {leave pending "d"}"
  s!"\{ {setup}Departure d = {call}; {routeIO pending handler}{exit} }\n"

private def failure (pending : Exits) (test : String) (site : Site) (msg : String) : String :=
  s!"if ({test}) \{\n    fputs(\"{location site}: {msg}\\n\", stderr);\n" ++
  s!"    {failed pending}\n}\n"

private def binary (pending : Exits) (i : Nat) (site : Site) (op : Operator) (a b : Value) : String :=
  -- C diagnoses a literal zero divisor even in an unreachable branch.
  -- Keep literal operands in typed locals for guards and the operation.
  let prepare := fun (v : Value) (name : String) =>
    if v.operand matches .literal _ then (s!"{cType v.kind} {name} = {scalar v};\n", name)
    else ("", scalar v)
  let (left, x) := prepare a s!"left{i}"
  let (right, y) := prepare b s!"right{i}"
  let (symbol, check) := match op with
    | .add => ("+", failure pending s!"{x} > UINT64_MAX - {y}" site "UInt64 + out of range")
    | .sub => ("-", failure pending s!"{x} < {y}" site
        (if a.kind == ValueType.byte then "UInt8 - out of range" else "UInt64 - out of range"))
    | .mul => ("*", failure pending s!"{x} != 0 && {y} > UINT64_MAX / {x}" site "UInt64 * out of range")
    | .rem => ("%", failure pending s!"{y} == 0" site "remainder by zero")
    | .gt => (">", "")
    | .ge => (">=", "")
    | .div => ("/", failure pending s!"{y} == 0" site "division by zero")
    | .eq => ("==", "")
    | .lt => ("<", "")
    | .le => ("<=", "")
  let ty := cType (op.resultFor a.kind)
  left ++ right ++ check ++ s!"{ty} v{i} = {x} {symbol} {y};\n"

private def image (i : Nat) (bytes : List UInt8) : String :=
  let elements := if bytes.isEmpty then "0" else String.intercalate ", " (bytes.map toString)
  let count := bytes.length
  s!"static const struct \{ uint64_t magic, count; uint8_t data[{max count 1}]; } " ++
  s!"image{i} = \{UINT64_C(0x436f44696d616765), {count}, \{{elements}}};\n" ++
  s!"Ref v{i} = \{NULL, (const unsigned char *)&image{i}, 8};\n"

-- Like a literal, the filename starts with its byte count. It shares
-- this immutable image with the loose package UUID and both coordinates.
private def locationImage (i : Nat) (file : String) (line column : Nat) : String :=
  let bytes := file.toUTF8
  let elements := String.intercalate ", " (bytes.data.toList.map toString)
  s!"struct Site{i} \{ uint64_t magic, high, low, line, column, count; uint8_t data[{bytes.size}]; };\n" ++
  s!"_Static_assert(offsetof(struct Site{i}, data) == 48, \"source location layout\");\n" ++
  s!"static const struct Site{i} site{i} = \{UINT64_C(0x436f44696d616765), 0, 0, " ++
  s!"{line}, {column}, {bytes.size}, \{{elements}}};\n" ++
  s!"Ref v{i} = \{NULL, (const unsigned char *)&site{i}, 8};\n(void)v{i};\n"

private def resultType (sig : Signature) : Option String :=
  match sig.single with
  | some .bottom => none
  | some (.bits k) => some (cType k)
  | some (.borrow ..) | some (.pointer ..) => some "Ref"
  | some (.region ..) => some "Frame"
  | some (.lexical shape) => some s!"view{shape.link.index}"
  | none => if sig.fields.isEmpty then none else some s!"result{sig.link.index}"

private def sumType (shape : SumShape) : String :=
  let members := shape.variants.zipIdx.filterMap fun (v, tag) =>
    if v.fields.isEmpty then none else
      let fields := v.fields.zipIdx.map fun ((_, k), i) => s!"{cType k} f{i}; "
      some ("        struct { " ++ String.join fields ++ s!"} a{tag};\n")
  let payload := if members.isEmpty then "" else
    "    union {\n" ++ String.join members ++ "    } data;\n"
  "typedef struct {\n    uint32_t tag;\n" ++ payload ++ s!"} sum{shape.link.index};\n"

private def predicate : Predicate → String
  | .declared link => s!"call{link.index}"
  | .parameter index => s!"p{index}"

private def references (loans : List Loan) : String :=
  if loans.isEmpty then "NULL" else
    "(Ref[]){ " ++ String.intercalate ", " (loans.map fun l => operand l.operand) ++ " }"

private def callback : Callback → String
  | .parameter i => s!"p{i}"
  | .captured i _ => s!"self->callbacks[{i}]"

/-- A function can relay the current supplies to a caller's synchronous body.
    Selection still forbids the function itself from using a writer. -/
private def carriesBindings (sig : Signature) : Bool :=
  sig.kind == .procedure || sig.params.any (· matches .observer _)

-- Graph loads on automatic storage need the same field offsets on both
-- widths. A slot at zero would look absent after weakening to a pointer.
private def checkProductSlot (offset : String) (id : Link) (members : List ProductField) : String :=
  let offsets := members.zipIdx.map fun (field, j) =>
    let atField := s!"offsetof(product{id.index}, f{j})"
    let fixed := field.offset.narrow
    let agrees := if fixed == field.offset.wide then s!"{atField} == {fixed}" else "0"
    s!"_Static_assert({agrees}, \"product layout\");\n"
  s!"_Static_assert({offset} != 0, \"present slot\");\n" ++ String.join offsets

private def pointer (source : Option StoredRef) : String :=
  (source.map fun r => operand r.operand).getD "(Ref){0}"

private def invoke (spec : Specialization) (pending : Exits) (id : Nat) (sig : Signature) (args : List Argument)
    (destination : Option Backing) (handler : IOExit) : String :=
  let scalar := readValue spec
  let n := sig.link.index
  -- The const image lives through this one synchronous call, including
  -- any nested calls and cleanup. Only the bits result outlives the block.
  let setup := match args with
    | [.valueSelf link fields source] =>
      let v := scalar source
      s!"const struct Receipt \{ unsigned char reserved; product{link.index} value; } receipt = \{.value = {v}};\n" ++
      checkProductSlot "offsetof(struct Receipt, value)" link fields
    | _ => ""
  let params := args.map fun
    | .valueSelf .. => "(Ref){NULL, (const unsigned char *)&receipt, offsetof(struct Receipt, value)}"
    | .constrained (.selected place target) => s!"{viewAddress place}, evidence{target.index}"
    | .constrained (.forwarded i) => s!"p{i}, operation{i}"
    | .lexical record => viewAddress record
    | .handle i => s!"v{i}"
    | .forward cb => callback cb
    | .action value => operand value.operand
    | .observer supplier i slots loans callbacks values actions allocators target =>
      let backings := if allocators.isEmpty then "NULL" else
        "(Frame *[]){ " ++ String.intercalate ", " (allocators.map controller) ++ " }"
      let selections := if actions.isEmpty then "NULL" else
        "(Action[]){ " ++ String.intercalate ", " (actions.map (operand ·.operand)) ++ " }"
      let destination := match target with
        | .localFrame => "&frame"
        | .enclosing => "self->supplier"
        | .unavailable => "NULL"
      let slotArgs := slots.map fun (k, t) => match k with
        | .lent k => s!"\{ .{slotField k} = {slotTarget t k} }"
        | .rune => s!"\{ .rune = &{readSlot t} }"
        | .i32 => s!"\{ .i32 = &{readSlot t} }"
      let saved := if slots.isEmpty then "NULL" else
        "(Slot[]){ " ++ String.intercalate ", " slotArgs ++ " }"
      let nested := if callbacks.isEmpty then "NULL" else
        "(Observer[]){ " ++ String.intercalate ", " (callbacks.map callback) ++ " }"
      let captures := if values.isEmpty then "NULL" else
        let items := values.map fun
          | .pointer slot fixed => s!"\{.{pointerMember fixed} = &{operand slot}}"
          | .lexical place record writable =>
            s!"\{.{viewMember record writable} = {viewAddress place}}"
          | .bits v =>
            -- The immutable receipt lives in the synchronous supplier.
            match productOf spec v.kind, v.operand with
            | some _, .capturedBits j => s!"self->values[{j}]"
            | some link, _ => s!"\{.p{link.index} = &{scalar v}}"
            | none, _ => s!"\{.word = {scalar v}}"
        "(Saved[]){ " ++ String.intercalate ", " items ++ " }"
      s!"(Observer)\{ observe{supplier.index}_{i}{suffix spec}, {saved}, {references loans}, {nested}, {captures}, {selections}, {backings}, {destination} }"
    | .bits v => scalar v
    | .slot kind target => slotTarget target kind
    | .predicate f => predicate f
    | .pointer src none => pointer src
    | .pointer src (some owner) =>
      let v := pointer src
      s!"(Ref)\{{controller owner}, {v}.image, {v}.offset}"
    | .loan l => operand l.operand
  let params := if carriesBindings sig then "active" :: params else params
  let params := params ++ destination.toList.map controller
  let (decl, actuals) := match resultType sig with
    | none => ("", params)
    -- GCC may lose the result/status relationship through a cleanup loop.
    -- Only a successful call delivers the initialized result to CoD.
    | some ty => (s!"{ty} v{id} = \{0};\n", params ++ [s!"&v{id}"])
  let call := s!"call{n}({String.intercalate ", " actuals})"
  decl ++ checked pending call handler setup (sig.single matches some .bottom)

private def indent (s : String) : String :=
  String.join (s.splitOn "\n" |>.filterMap fun line =>
    if line.isEmpty then none else some ("    " ++ line ++ "\n"))

private def success := "return success(&frame);\n"

private def boundaryFailure := "native_failure((NativeStatus){COD_NATIVE_BOUNDARY_ERROR, 0})"

-- A provider never writes the caller's result directly. A failed transport
-- makes even a previously filled temporary unavailable.
private def nativeAdapter (name : String) (inputs : NativeInputs) (result : NativeResult) : String :=
  let (loan, part, input) := match inputs with
    | .words count =>
      let params := (List.range count).map fun i => s!", p{i+1}"
      ("", String.join (List.replicate count ", uint64_t"), String.join params)
    | .bytes writable =>
      let ty := if writable then "NativeOutput" else "NativeInput"
      ("uint64_t size;\n" ++ s!"if (!byte_extent(p1, &size)) return finish(&frame, {boundaryFailure});\n",
       ", " ++ ty, s!", ({ty})\{p1.frame, p1.offset + 8, size}")
  let (decl, output, arg, deliver) := match result with
    | .unit => ("", "", "", "")
    | .boolean => ("uint8_t value;\n", ", uint8_t *", ", &value",
        s!"if (value > 1) return finish(&frame, {boundaryFailure});\n*out = value != 0;\n" ++ success)
    | .word => ("uint64_t value;\n", ", uint64_t *", ", &value", "*out = value;\n" ++ success)
  s!"extern NativeStatus cod_native_{name}(void *{part}{output});\n" ++ loan ++ decl ++
  s!"NativeStatus status = cod_native_{name}(p0{input}{arg});\n" ++
  "if (status.code != COD_NATIVE_OK) return finish(&frame, native_failure(status));\n" ++ deliver

private def installedSlot : Step → Option Link
  | .activate sym => some sym
  | .installHandle sym _ | .installReference sym .. | .installScalar sym _ | .installBits sym _ | .installRecord sym _ | .installExit sym _ => some sym
  | .install writer .. => some writer.link
  | _ => none

private partial def steps (spec : Specialization) (ops : Array Step) (path : Exits := {})
    (deferred : Option (Array Step) := none) : String := Id.run do
  let steps := fun body exits => steps spec body exits none
  let scalar := readValue spec
  let cType := concrete spec
  let mut declarations := ""
  let mut code := ""
  let mut restore := ""
  let mut depth := path.depth
  for op in ops do
    -- Save at publication, after preparation. Keep the complete row,
    -- including any owner-relative references, in this lexical C block.
    if let some sym := installedSlot op then
      let slot := s!"active->s{sym.index}"
      let saved := s!"saved{depth}"
      let decl := s!"unsigned char {saved}[sizeof {slot}];\n"
      let save := s!"memcpy({saved}, &{slot}, sizeof {saved});\n"
      let undo := s!"memcpy(&{slot}, {saved}, sizeof {saved}); "
      if deferred.isSome then
        -- An earlier departure can enter the shared drain before this site.
        declarations := declarations ++ decl ++ s!"bool installed{depth} = false;\n"
        code := code ++ save ++ s!"installed{depth} = true;\n"
        restore := s!"if (installed{depth}) \{ {undo}} " ++ restore
      else
        code := code ++ decl ++ save
        restore := undo ++ restore
      depth := depth + 1
    let pending := if deferred.isSome then { path with depth, drain := true } else
      { path with depth, restore := restore ++ path.restore, caught := restore ++ path.caught }
    -- A value return saves the bits in the call's private result slot.
    -- Its caller cannot receive them until the registered work finishes.
    let success := pending.restore ++ (if pending.drain then "goto drain;\n" else success)
    code := code ++ match op with
      | .acquire i name =>
        s!"extern NativeStatus cod_new_{name}(void **);\nextern void cod_dispose_{name}(void *);\n" ++
        s!"void *v{i} = NULL;\nNativeStatus acquired{i} = cod_new_{name}(&v{i});\n" ++
        s!"if (acquired{i}.code != COD_NATIVE_OK) {leave pending s!"native_failure(acquired{i})"}\n" ++
        s!"if (!v{i}) {leave pending boundaryFailure}\n" ++
        s!"frame.handle = v{i};\nframe.dispose = cod_dispose_{name};\n"
      | .native name inputs result => nativeAdapter name inputs result
      | .protect id body handler =>
        -- The initializer of a region return can raise before delivery.
        -- Its controller lives in the try block, unlike earlier receipts.
        s!"Frame *const owners{id} = frame.owned;\n" ++
        "{\n" ++ indent (steps body { pending with caught := "" }) ++ s!"    goto done{id};\n}\ncaught{id}: \{\n" ++
        indent (steps handler pending) ++ s!"}\ndone{id}: ;\n"
      | .readAction i base delta =>
        let src := s!"{operand base.operand}, {fieldOffset base delta}"
        s!"Action v{i} = \{read_edge({src} + 8), read64({src})};\n(void)v{i};\n"
      | .writeAction base delta action =>
        let dest := s!"{operand base.operand}, {fieldOffset base delta}"
        let src := match action with
          | .action a => operand a.operand
          | .mapper _ receiver => operand receiver
        s!"write64({dest}, {src}.tag);\nwrite_edge({dest} + 8, {src}.receiver.offset);\n"
      | .ruleAction i site storage target =>
        let owner := controller storage
        s!"Action v{i} = \{.tag = {target.index}};\n" ++
        failure pending s!"!rule_receiver({owner}, {target.index}, &v{i}.receiver)" site "allocation failed"
      | .packAction i receiver target =>
        s!"Action v{i} = \{{operand receiver.operand}, {target.index}};\n(void)v{i};\n"
      | .runAction i action input =>
        let x := (input.map scalar).getD "0"
        if let some link := productOf spec action.shape.result then
          s!"product{link.index} v{i} = \{0};\n" ++
          checked pending s!"run_p{link.index}(active, {operand action.operand}, {x}, &v{i})"
        else
          s!"uint64_t bits{i} = 0;\n" ++
          checked pending s!"run_action(active, {operand action.operand}, {x}, &bits{i})" ++
          s!"{cType action.shape.result} v{i} = bits{i};\n(void)v{i};\n"
      | .binary i site op a b => binary pending i site op a b
      | .cast i k v => s!"{cType k} v{i} = ({cType k}){scalar v};\n"
      | .narrowInt32 i site v =>
        s!"uint64_t source{i} = {scalar v};\n" ++
        failure pending s!"source{i} > INT32_MAX" site "InexactError: UInt64 outside Int32" ++
        s!"int32_t v{i} = (int32_t)source{i};\n"
      | .product i link fields =>
        let data := fields.map fun (index, v) => s!".f{index} = {scalar v}"
        s!"product{link.index} v{i} = \{ " ++ String.intercalate ", " data ++ " };\n"
      | .project i base index kind => s!"{cType kind} v{i} = {scalar base}.f{index};\n"
      | .construct i shape tag values =>
        let payload := if values.isEmpty then "" else
          s!", .data.a{tag} = \{ " ++ String.intercalate ", " (values.map scalar) ++ " }"
        s!"sum{shape.link.index} v{i} = \{ .tag = {tag}{payload} };\n"
      | .beginRegion i site width =>
        let w := scalar width
        failure pending s!"{w} != 32 && {w} != 64" site "unsupported region pointer width" ++
        s!"Frame v{i} = \{.wide = {w} == 64};\nattach(&frame, &v{i});\n"
      | .lendView i record shape j writable =>
        let base := viewAddress record
        let offset := s!"offsetof(view{shape.index}, f{j})"
        -- Keep the same automatic base through every synchronous loan.
        -- A temporary write controller supplies access only.
        let selected := s!"(const unsigned char *){base}, {offset}"
        if writable then
          -- Automatic storage. Never reserve, attach or release it.
          s!"Frame slot{i} = \{.data = (unsigned char *){base}};\n" ++
          s!"Ref v{i} = \{&slot{i}, {selected}};\n"
        else
          s!"Ref v{i} = \{NULL, {selected}};\n"
      | .writeView place j v => s!"{operand (.viewField place j)} = {scalar v};\n"
      | .returnView fields =>
        let slots := fields.zipIdx.map fun (field, j) => s!"out->f{j} = {operand field};\n"
        String.join slots ++ success
      | .returnRegion i roots =>
        s!"*out = (Frame)\{.data = v{i}.data, .used = v{i}.used, .wide = v{i}.wide, " ++
        s!".rules = v{i}.rules, .root = {operand roots.operand}.offset};\nv{i}.data = NULL;\n" ++
        success
      | .receiveRegion i region home =>
        let frame := controller (home.elim .here .scope)
        s!"attach({frame}, &v{region});\nRef v{i} = \{&v{region}, NULL, v{region}.root};\n(void)v{i};\n"
      | .terminate status => s!"(void)frame; exit({operand status});\n"
      | .registerDrain => "registered = true;\n"
      | .finish => success
      | .deliverPointer src => s!"*out = {pointer src};\n" ++ success
      | .deliverRef ref => s!"*out = {operand ref.operand};\n" ++ success
      | .outwardVoid => leave pending "(Departure){.target = self->supplier}" ++ "\n"
      | .outward v =>
        if let some id := productOf spec v.kind then
          s!"*self->supplier->delivery.p{id.index} = {scalar v};\n" ++
          leave pending "(Departure){.target = self->supplier}" ++ "\n"
        else leave pending s!"(Departure)\{.target = self->supplier, .value = {scalar v}}" ++ "\n"
      | .deliver v => s!"*out = {scalar v};\n" ++ success
      | .payload i v tag field k =>
        s!"{cType k} v{i} = {scalar v}.data.a{tag}.f{field};\n(void)v{i};\n"
      | .apply i f v =>
        s!"bool v{i} = false;\n" ++ checked pending s!"{predicate f}({scalar v}, &v{i})"
      | .negate i v => s!"bool v{i} = !{scalar v};\n"
      | .decide i cond left right a b =>
        s!"{cType a.kind} v{i};\nif ({scalar cond}) \{\n" ++ indent (steps left pending ++ s!"v{i} = {scalar a};\n") ++
        "} else {\n" ++ indent (steps right pending ++ s!"v{i} = {scalar b};\n") ++ "}\n"
      | .chooseText i cond left right a b =>
        s!"Ref v{i};\nif ({scalar cond}) \{\n" ++
        indent (steps left pending ++ s!"v{i} = {operand a.operand};\n") ++ "} else {\n" ++
        indent (steps right pending ++ s!"v{i} = {operand b.operand};\n") ++ "}\n"
      | .enumCase i subject kind arms fallback =>
        let branch := fun body result =>
          "{\n" ++ indent (steps body pending ++ s!"v{i} = {scalar result};\nbreak;\n") ++ "}\n"
        let cases := arms.map fun (tag, body, result) => s!"case {tag}: " ++ branch body result
        let rest := match fallback with
          | none => s!"default: {failed pending}\n"
          | some (body, result) => "default: " ++ branch body result
        s!"{cType kind} v{i};\nswitch ({scalar subject}) \{\n" ++ String.join cases ++ rest ++ "}\n"
      | .cases subject arms fallback =>
        let cases := arms.map fun (tag, body) =>
          s!"case {tag}: \{\n" ++ indent (steps body pending ++ "break;\n") ++ "}\n"
        let rest := match fallback with
          | none => s!"default: {failed pending}\n"
          | some body => "default: {\n" ++ indent (steps body pending ++ "break;\n") ++ "}\n"
        let tag := match subject with
          | .value v => if v.kind matches .enumeration _ then scalar v else s!"{scalar v}.tag"
          | .stored l => s!"read8({operand l.operand}, 0)"
        s!"switch ({tag}) \{\n" ++ String.join cases ++ rest ++ "}\n"
      | .decodeUtf8 i target first limit src site =>
        let args := s!"&v{target}, {scalar first}, {scalar limit}, {operand src.operand}, &v{i}"
        s!"uint64_t v{i};\n" ++ failure pending s!"!decode_utf8({args})" site "invalid UTF-8 input bounds"
      | .localVal i v =>
        -- A saved local can be unused after a caller edit. Still run its initializer.
        s!"{cType v.kind} v{i} = {scalar v};\n(void)v{i};\n"
      | .readSlot i k target => s!"{cType k} v{i} = {readSlot target};\n"
      | .writeLocalField i j v => s!"v{i}.f{j} = {scalar v};\n"
      | .assign target v => match slot target with
        | .direct place => s!"{place} = {scalar v};\n"
        | .receipt k t => s!"store_{slotField k}({t}, {scalar v});\n"
      | .image i bytes => image i bytes
      | .location i name line column => locationImage i name line column
      | .slice i site storage text first past =>
        let args := s!"{operand text.operand}, {scalar first}, {scalar past}"
        s!"Ref v{i};\n" ++ failure pending s!"!text_bounds({args})" site "invalid text slice" ++
        failure pending s!"!freeze_text({controller storage}, byte_span({args}), &v{i})" site "String allocation failed"
      | .appendSpan i site out bytes first past =>
        let args := s!"{operand bytes.operand}, {scalar first}, {scalar past}"
        let write := s!"append_utf8({operand out.operand}, byte_span({args}))"
        s!"bool v{i} = valid_span({args});\n" ++ failure pending s!"v{i} && !{write}" site "builder growth failed"
      | .builder i site storage =>
        s!"Ref v{i};\n" ++ failure pending s!"!init_builder({controller storage}, &v{i})" site "builder allocation failed"
      | .freeze i site storage input =>
        let args := s!"{controller storage}, {piece input}, &v{i}"
        s!"Ref v{i};\n" ++ failure pending s!"!freeze_text({args})" site "String allocation failed"
      | .append site out input =>
        failure pending s!"!append_utf8({operand out.operand}, {piece input})" site "builder growth failed"
      | .array i site backing kind size fill =>
        let owner := controller backing
        let stride := measure owner kind.stride
        let args := s!"{scalar size}, {stride}, &v{i}"
        let stores := fill.map fun cell =>
          let offset := measure owner cell.offset
          s!"write{cell.kind.width * 8}(v{i}, 8 + row{i} * {stride} + {offset}, {scalar cell.value});\n"
        s!"Ref v{i};\n" ++ failure pending s!"!reserve_array({owner}, {args})" site "array allocation failed" ++
        s!"for (uint64_t row{i} = 0, count{i} = {scalar size}; row{i} < count{i}; ++row{i}) \{\n" ++
        indent (String.join stores) ++ "}\n"
      | .record i site backing size =>
        let owner := controller backing
        s!"Ref v{i};\n" ++ failure pending s!"!reserve({owner}, {measure owner size}, &v{i})" site "allocation failed"
      | .size i base => s!"uint64_t v{i} = read64({operand base.operand}, 0);\n"
      | .index i site base idx kind =>
        let args := s!"{operand base.operand}, {scalar idx}, {fieldOffset base kind.stride}, &v{i}"
        s!"uint64_t v{i};\n" ++
        s!"if (!element({args}, \"{location site}\")) {failed pending}\n"
      | .embedded i base delta =>
        s!"Ref v{i} = {operand base.operand};\nv{i}.offset += {displacement base delta};\n"
      | .pointer i src => s!"Ref v{i} = {pointer src};\n(void)v{i};\n"
      | .readPointer i src => s!"Ref v{i} = {operand src.operand};\n"
      | .setPointer dest src => s!"{operand dest.operand} = {pointer src};\n"
      | .readEdge i base delta =>
        s!"Ref v{i} = read_edge({operand base.operand}, {displacement base delta});\n(void)v{i};\n"
      | .writeEdge base delta source =>
        let offset := source.map (fun r => s!"{operand r.operand}.offset") |>.getD "0"
        s!"write_edge({operand base.operand}, {fieldOffset base delta}, {offset});\n"
      | .sameTarget i left right =>
        s!"bool v{i} = same_target({operand left}, {operand right});\n"
      | .present i r => s!"bool v{i} = {operand r.operand}.offset != 0;\n"
      | .load i p =>
        let read := s!"read{p.kind.width * 8}({operand p.base.operand}, {displacement p.base p.offset})"
        s!"{cType p.kind.valueType} v{i} = {read};\n"
      | .store p v =>
        s!"write{p.kind.width * 8}({operand p.base.operand}, {displacement p.base p.offset}, {scalar v});\n"
      | .check site cond => failure pending s!"!{scalar cond}" site "assertion failed"
      | .branch cond yes no =>
        s!"if ({scalar cond}) \{\n" ++ indent (steps yes pending) ++ "}" ++
          (if no.isEmpty then "" else " else {\n" ++ indent (steps no pending) ++ "}") ++ "\n"
      | .scope .empty body => "{\n" ++ indent (steps body pending) ++ "}\n"
      | .scope (.observer owner) body =>
        let enter := s!"Frame *const scope{owner} = &frame; (void)scope{owner};\n"
        "{\n" ++ indent (enter ++ steps body pending) ++ "}\n"
      | .scope (.nested owner) body =>
        let release := s!"cleanup(scope{owner}); "
        let exits := { pending with
          restore := release ++ pending.restore, caught := release ++ pending.caught }
        let enter := s!"Frame local{owner} = \{0}; Frame *const scope{owner} = &local{owner};\n"
        "{\n" ++ indent (enter ++ steps body exits ++ release ++ "\n") ++ "}\n"
      | .readComponent i sym index => s!"Ref v{i} = active->s{sym.index}[{index}];\n(void)v{i};\n"
      | .readReference i sym kind => s!"{slotType kind} v{i} = active->s{sym.index}; (void)v{i};\n"
      | .installHandle sym i => s!"active->s{sym.index} = v{i};\n"
      | .readHandle i sym => s!"void *v{i} = active->s{sym.index};\n"
      | .installReference sym kind target => s!"active->s{sym.index} = {slotTarget target kind};\n"
      | .readScalar i sym kind => s!"{cType kind.valueType} v{i} = active->s{sym.index};\n"
      | .activate sym =>
        let n := sym.index
        s!"const Handler{n} handler{depth} = capture{n}(active);\nactive->s{n} = &handler{depth};\n"
      | .handler i mode sym =>
        let entry := match mode with
          | .perform => "perform"
          | .behave => "behave"
        s!"uint64_t v{i} = 0;\n" ++ checked pending s!"active->s{sym.index}->{entry}(active, &v{i})"
      | .installScalar sym source => s!"active->s{sym.index} = {scalar source};\n"
      | .readBits i sym => s!"Ref v{i} = active->s{sym.index};\n"
      | .installBits sym dest => s!"active->s{sym.index} = {operand dest};\n"
      | .installRecord sym fields =>
        String.join (fields.zipIdx.map fun (l, i) => s!"active->s{sym.index}[{i}] = {operand l.operand};\n")
      | .installExit sym v =>
        s!"frame.delivery = (Delivery)\{.kind = BOOL_RESULT, .flag = out};\nactive->s{sym.index} = (ReturnSite)\{&frame, {v}};\n"
      | .exit sym =>
        let target := s!"active->s{sym.index}"
        leave pending s!"(Departure)\{.target = {target}.frame, .value = {target}.value}" ++ "\n"
      | .install writer loan targets =>
        let dest := s!"active->s{writer.link.index}"
        let methods := targets.map fun (required, target) =>
          let entry := if target.kind == .function then "adapt" else "call"
          s!"{dest}.m{required.index} = {entry}{target.link.index};\n"
        s!"{dest}.receiver = {operand loan.operand};\n" ++ String.join methods
      | .write writer method input =>
        let dest := s!"active->s{writer.link.index}"
        let args := s!"active, {dest}.receiver, {operand input.operand}"
        checked pending s!"{dest}.m{method.link.index}({args})"
      | .range i lo hi body =>
        s!"for (uint64_t v{i} = {scalar lo}, stop{i} = {scalar hi}; v{i} < stop{i}; ++v{i}) \{\n" ++
          indent (steps body pending) ++ "}\n"
      | .loop test cond body =>
        "for (;;) {\n" ++ indent (steps test pending ++ s!"if (!{scalar cond}) break;\n" ++ steps body pending) ++ "}\n"
      | .observe cb inputs answer handler =>
        let f := callback cb
        let cells := inputs.map fun
          | .bits v => s!"\{ .as_{cType v.kind} = {scalar v} }"
          | .loan l => s!"\{ .loan = {operand l.operand} }"
        let args := if cells.isEmpty then "NULL" else
          "(HereInput[]){ " ++ String.intercalate ", " cells ++ " }"
        let (decl, out) := match answer with
          | .void => ("", "(HereOutput){0}")
          | .boolean i => (s!"bool v{i};\n", s!"(HereOutput)\{.flag = &v{i}}")
          | .borrow i => (s!"Ref v{i};\n", s!"(HereOutput)\{.loan = &v{i}}")
        let call := s!"{f}.call(&{f}, {args}, active, {out})"
        decl ++ checked pending call handler
      | .invokeEvidence i source offset =>
        checked pending s!"operation{i}(p{i}, {operand source.operand}, {scalar offset})"
      | .invoke i sig args dest handler => invoke spec pending i sig args dest handler
      | .print v =>
        s!"if (printf(\"%\" PRIu64 \"\\n\", {scalar v}) < 0) {failed pending}\n"
  if let some body := deferred then
    let drain := steps body { depth, restore }
    return declarations ++ "bool registered = false;\nDeparture status = {0};\n" ++ code ++
      "goto drain;\ndrain:\nif (registered) {\n" ++ indent drain ++ "}\n" ++
      restore ++ "return finish(&frame, status);\n"
  return code ++ (if restore.isEmpty then "" else restore ++ "\n")

private def borrowedView (writable : Bool) : String :=
  if writable then "void *" else "const void *"

private def header (spec : Specialization) (sig : Signature) : String :=
  let params := sig.params.zipIdx.map fun (param, i) =>
    match param with
    | .handle .. => s!"void *p{i}"
    | .action .. => s!"Action p{i}"
    | .observer .. => s!"Observer p{i}"
    | .bits k => s!"{cType k} p{i}"
    | .wordSelf _ => s!"WordSlot p{i}"
    | .scalarSlot _ k => s!"{slotType k} p{i}"
    | .constrained query =>
      s!"{borrowedView query.writable}p{i}, Departure (*operation{i})({borrowedView query.contract.writable}, Ref, uint64_t)"
    | .lexical shape writable =>
      (if writable then "" else "const ") ++ s!"view{shape.link.index} *p{i}"
    | .pointer .. | .borrow .. | .staticInput _ => s!"Ref p{i}"
    | .predicate input => s!"Departure (*p{i})({cType input}, bool *)"
  let n := sig.link.index
  let params := if carriesBindings sig then "Bindings *active" :: params else params
  let params := if sig.needsBacking then params ++ ["Frame *destination"] else params
  let params := match spec, resultType sig with
    | some ⟨_, link⟩, _ => params ++ [s!"product{link.index} *out"]
    | none, some ty => params ++ [s!"{ty} *out"]
    | none, none => params
  let args := if params.isEmpty then "void" else String.intercalate ", " params
  s!"static inline Departure call{n}{suffix spec}({args})"

private def viewType (shape : LexicalRecord) : String :=
  let fields := shape.components.zipIdx.map fun ((_, part), i) =>
    let ty := match part with
      | .fixed _ => "Ref"
      | .bits kind => cType kind
    s!"{ty} f{i}; "
  -- Offset zero denotes absence, including after weakening to a pointer.
  let lead := match shape.components.head? with
    | some (_, .bits (.product ..)) => "unsigned char reserved; "
    | _ => ""
  -- Only a loan of the slot uses graph field offsets on automatic
  -- product storage. Check this target's layout at the exposed slots.
  let checks := shape.components.zipIdx.map fun ((_, part), i) =>
    match part with
    | .bits (.product id members _) =>
      checkProductSlot s!"offsetof(view{shape.link.index}, f{i})" id members
    | _ => ""
  s!"typedef struct view{shape.link.index} \{ " ++ lead ++ String.join fields ++ s!"} view{shape.link.index};\n" ++ String.join checks

private def prototype (sig : Signature) : String :=
  let fields := sig.fields.zipIdx.map fun ((_, kind), i) => s!"{cType kind} f{i}; "
  let decl := if fields.isEmpty then "" else
    "typedef struct { " ++ String.join fields ++ s!"} result{sig.link.index};\n"
  let adapter := if sig.kind == .function && sig.pieceType.isSome then
      s!"static inline Departure adapt{sig.link.index}(Bindings *b, Ref dest, Ref piece) \{\n" ++
      s!"    (void)b;\n    return call{sig.link.index}(dest, piece);\n" ++ "}\n"
    else ""
  -- Only the synchronous view pointer is erased at this boundary.
  -- The adapter itself has exactly the required function pointer type.
  let evidence := match sig.implements with
    | none => ""
    | some op =>
      s!"static inline Departure evidence{sig.link.index}({borrowedView op.writable}q, Ref input, uint64_t offset) \{\n" ++
      s!"    return call{sig.link.index}(q, input, offset);\n}\n"
  decl ++ header none sig ++ ";\n" ++ adapter ++ evidence

private def definition (spec : Specialization) (fn : Definition) : String :=
  let result := if fn.outputs.isEmpty then "" else
    let outputs := String.intercalate ", " (fn.outputs.map scalar)
    s!"    *out = (result{fn.signature.link.index})\{ {outputs} };\n"
  let observers := fn.observers.toList.zipIdx.map fun (body, i) =>
    let params := body.inputs.zipIdx.map fun (input, j) => match input with
      | .bits kind => s!"{cType kind} p{j} = inputs[{j}].as_{cType kind};\n(void)p{j};\n"
      | .loan .. => s!"Ref p{j} = inputs[{j}].loan;\n(void)p{j};\n"
    let (destination, tail) := match body.localReturn with
      | some .void => ("    frame.delivery.kind = VOID_RESULT;\n", indent success)
      | some .boolean =>
        ("    bool *out = result.flag;\n    frame.delivery = (Delivery){.kind = BOOL_RESULT, .flag = out};\n", "")
      | some (.borrow ..) => ("    Ref *out = result.loan;\n    (void)out;\n", "")
      | none => ("", indent success)
    s!"static Departure observe{fn.signature.link.index}_{i}{suffix spec}(const Observer *self, const HereInput *inputs, Bindings *active, HereOutput result) \{\n" ++
    "    Frame frame = {0};\n    (void)self; (void)inputs; (void)active; (void)result;\n" ++ destination ++ indent (String.join params ++ steps spec body.steps) ++
    tail ++ "}\n\n"
  let params := fn.signature.params.zipIdx.map fun (param, i) =>
    s!"    (void)p{i};\n" ++ (if param matches .constrained _ then s!"    (void)operation{i};\n" else "")
  let params := if fn.signature.needsBacking then "    (void)destination;\n" :: params else params
  let run := match fn.drain with
    | none =>
      indent (steps spec fn.steps) ++ result ++
      (if fn.signature.single.isSome then "" else indent success)
    | some drain => indent (steps spec fn.steps {} (some drain))
  -- A bottom call may be the only exit, leaving the normal result unused.
  let receipt := if (resultType fn.signature).isSome then "    (void)out;\n" else ""
  let destination := if fn.observers.isEmpty then "" else match spec, fn.signature.single with
    | some r, _ => s!"    frame.delivery = (Delivery)\{.kind = PRODUCT_RESULT, .p{r.product.index} = out};\n"
    | _, some (.bits .boolean) => "    frame.delivery = (Delivery){.kind = BOOL_RESULT, .flag = out};\n"
    | _, some (.bits .word) | _, some (.bits (.brand _)) | _, some (.bits (.variable _)) =>
      "    frame.delivery = (Delivery){.kind = WORD_RESULT, .word = out};\n"
    | _, none => if fn.signature.fields.isEmpty then "    frame.delivery.kind = VOID_RESULT;\n" else ""
    | _, _ => ""
  let context := if carriesBindings fn.signature then "    (void)active;\n"
    -- Only a here parameter can bring a procedural callback into a
    -- function. Even a wrapper around that parameter must relay active.
    -- Without one, locally authored callbacks have no such permissions.
    else if !fn.observers.isEmpty then "    Bindings *const active = NULL;\n" else ""
  String.join observers ++ header spec fn.signature ++ " {\n    Frame frame = {0};\n" ++
  receipt ++ destination ++ context ++ String.join params ++ run ++ "}\n\n"

private def rowType (id : Link) : CapturedSlot → String
  | .bits _ => "Ref"
  | .scalar k => cType k.valueType
  | .reference k => slotType k
  | .exit => "ReturnSite"
  | .handler => s!"const struct Handler{id.index} *"

private def handlerType (id : Link) (plan : Option HandlerPlan) : String :=
  let fields := plan.toList.flatMap (·.captures)
  s!"typedef struct Handler{id.index} \{\n    Departure (*perform)(Bindings *, uint64_t *);\n" ++
  "    Departure (*behave)(Bindings *, uint64_t *);\n" ++
  String.join (fields.map fun (sym, k) => match k with
    | .bits shape => s!"    unsigned char s{sym.index}[{shape.size.narrow}];\n"
    | _ => s!"    {rowType sym k} s{sym.index};\n") ++
  s!"} Handler{id.index};\n"

-- Formation admits only scalar fields here. Their placement is the
-- same at both widths. Never read padding from the live installation.
private def captureField (sym : Link) (kind : CapturedSlot) : String :=
  let i := sym.index
  match kind with
  | .bits shape =>
    let source := s!"active->s{i}"
    String.join (shape.fields.map fun field =>
      let offset := field.offset.narrow
      s!"    memcpy(saved.s{i} + {offset}, {source}.frame->data + {source}.offset + {offset}, {field.kind.width.narrow});\n")
  | _ => s!"    saved.s{i} = active->s{i};\n"

-- The private backing cannot supply allocation. A nonzero offset
-- keeps a loan of its first field distinct from a null pointer.
private def replayField (sym : Link) (kind : CapturedSlot) : String :=
  let i := sym.index
  let save := s!"    {rowType sym kind} old{i} = active->s{i};\n"
  match kind with
  | .bits _ =>
    save ++ s!"    unsigned char bytes{i}[8 + sizeof handler->s{i}];\n" ++
    s!"    memcpy(bytes{i} + 8, handler->s{i}, sizeof handler->s{i});\n" ++
    s!"    Frame owner{i} = \{.data = bytes{i}, .used = sizeof bytes{i}};\n" ++
    s!"    active->s{i} = (Ref)\{&owner{i}, NULL, 8};\n"
  | _ => save ++ s!"    active->s{i} = handler->s{i};\n"

-- The callee drains under replay. Restore before its caller inspects
-- the departure, even if it targets an earlier synchronous supplier.
private def handlerCode (id : Link) (plan : HandlerPlan) : String :=
  let n := id.index
  let fields := plan.captures
  let save := fields.map fun (sym, k) => replayField sym k
  let restore := fields.reverse.map fun (sym, _) => s!"    active->s{sym.index} = old{sym.index};\n"
  let capture := fields.map fun (sym, k) => captureField sym k
  s!"static inline Departure replay{n}(Bindings *active, uint64_t *out) \{\n" ++
  s!"    const Handler{n} *handler = active->s{n};\n" ++ String.join save ++
  "    Departure result = handler->behave(active, out);\n" ++ String.join restore ++
  "    return result;\n}\n" ++
  s!"static inline Handler{n} capture{n}(Bindings *active) \{\n    (void)active;\n" ++
  s!"    Handler{n} saved = \{.perform = replay{n}, .behave = call{plan.method.index}};\n" ++
  String.join capture ++ "    return saved;\n}\n"

private def bindingType (usesArguments : Bool) (writers : List Writer) (slots : List SymbolSlot)
    (handlers : List (Link × Option HandlerPlan)) : String :=
  let fields := writers.map fun writer =>
    let methods := writer.methods.map fun (_, head) => s!"Write m{head.link.index}; "
    "    struct { Ref receiver; " ++ String.join methods ++ s!"} s{writer.link.index};\n"
  let fixed := slots.map fun slot => match slot.contract with
    | .handle _ => s!"    void *s{slot.link.index};\n"
    | .reference kind _ => s!"    {slotType kind} s{slot.link.index};\n"
    | .scalar kind => s!"    {cType kind.valueType} s{slot.link.index};\n"
    | .bits .. => s!"    Ref s{slot.link.index};\n"
    | .lexical shape _ => s!"    Ref s{slot.link.index}[{shape.components.length}];\n"
    | .exit => s!"    ReturnSite s{slot.link.index};\n"
  let fields := if usesArguments then "    const Ref arguments;\n" :: fields else fields
  let fields := fields ++ fixed ++ handlers.map fun (id, _) => s!"    const Handler{id.index} *s{id.index};\n"
  "typedef struct { Frame *frame; bool value; } ReturnSite;\n" ++
  "typedef struct Bindings Bindings;\ntypedef Departure (*Write)(Bindings *, Ref, Ref);\n" ++
  String.join (handlers.map fun (id, plan) => handlerType id plan) ++
  "struct Bindings {\n" ++ (if fields.isEmpty then "    char empty;\n" else String.join fields) ++ "};\n"

private def slotTypes := r#"
/* Only automatic scalar slots have a direct address. A managed scalar
   keeps its owner and offset even when forwarded through another call.
   Both forms carry the actual owner in relative.frame. */
typedef struct { uint64_t *direct; Ref relative; } WordSlot;
static inline uint64_t load_word(WordSlot slot) {
    return slot.direct ? *slot.direct : read64(slot.relative, 0);
}
static inline void store_word(WordSlot slot, uint64_t value) {
    if (slot.direct) *slot.direct = value;
    else write64(slot.relative, 0, value);
}

typedef struct { bool *direct; Ref relative; } BoolSlot;
static inline bool load_boolean(BoolSlot slot) {
    return slot.direct ? *slot.direct : read8(slot.relative, 0) != 0;
}
static inline void store_boolean(BoolSlot slot, bool value) {
    if (slot.direct) *slot.direct = value;
    else write8(slot.relative, 0, value);
}

typedef struct { uint8_t *direct; Ref relative; } TagSlot;
static inline uint8_t load_tag(TagSlot slot) {
    return slot.direct ? *slot.direct : read8(slot.relative, 0);
}
static inline void store_tag(TagSlot slot, uint8_t value) {
    if (slot.direct) *slot.direct = value;
    else write8(slot.relative, 0, value);
}

"#

private def observerTypes (definitions : List Definition) : String :=
  -- Include forwarding contracts even when the definition supplies no
  -- body. Unrelated product sizes must not widen callback arguments.
  let types := definitions.flatMap fun fn =>
    let offered := fn.signature.params.flatMap fun
      | .observer contract => contract.inputs
      | _ => []
    (offered ++ fn.observers.toList.flatMap (·.inputs)).filterMap fun
      | .bits kind => some (cType kind)
      | .loan .. => none
  let fields := types.eraseDups.map fun ty => s!"{ty} as_{ty}; "
  "typedef union { Ref loan; " ++ String.join fields ++ "} HereInput;\n" ++ r#"
typedef union { WordSlot word; BoolSlot boolean; uint32_t *rune; int32_t *i32; TagSlot tag; } Slot;
typedef struct { Ref receiver; uint64_t tag; } Action;
typedef union { bool *flag; Ref *loan; } HereOutput;
typedef struct Observer Observer;
struct Observer {
    Departure (*call)(const Observer *, const HereInput *, Bindings *, HereOutput);
    const Slot *slots;
    const Ref *refs;
    const Observer *callbacks;
    const Saved *values;
    const Action *actions;
    Frame *const *allocators;
    Frame *supplier;
};
"#

private def productType (shape : Link × List ProductField) : String :=
  let fields := shape.2.zipIdx.map fun (field, i) => s!"{cType field.kind} f{i}; "
  "typedef struct { " ++ String.join fields ++ s!"} product{shape.1.index};\n"

-- Keep ordinary captures one word wide. Neither a direct-only result nor
-- the largest presented product sets the size of any other receipt.
private def productAddress (p : Link) := s!"product{p.index} *p{p.index}; "

private def savedType (products : List Link) (records : List LexicalRecord) : String :=
  -- Borrow the automatic slots at their actual access. The fixed
  -- fields inside still hold owner-relative references.
  let views := records.map fun record =>
    let key := record.link
    s!"struct view{key.index} *{viewMember key true}; const struct view{key.index} *{viewMember key false}; "
  let saved := products.map fun p => "const " ++ productAddress p
  "typedef union { uint64_t word; Ref *pointer; const Ref *fixed; " ++
    String.join saved ++ String.join views ++ "} Saved;\n"

-- Only action products need the outward delivery slot.
private def deliveryType (deliveries : List Link) : String :=
  "typedef struct { enum { NO_RESULT, VOID_RESULT, BOOL_RESULT, WORD_RESULT, PRODUCT_RESULT } kind;\n" ++
  "    union { bool *flag; uint64_t *word; " ++ String.join (deliveries.map productAddress) ++ "}; } Delivery;\n"

private def specialize (entry : ActionEntry) : Specialization :=
  match entry.result, entry.product with
  | .variable binder, some product => some ⟨binder, product⟩
  | _, _ => none

private def actionPrototype (product : Option Link) : String :=
  let (name, output) := match product with
    | none => ("run_action", "uint64_t")
    | some id => (s!"run_p{id.index}", s!"product{id.index}")
  s!"static inline Departure {name}(Bindings *active, Action action, uint64_t input, {output} *out)"

-- Inside this method, the stored target tag identifies the mapper or
-- bound procedure. Its specialization fixes the typed loads and calls.
private def receiverCases (calls : List ReceiverCall) (product : Option Link) : String :=
  let bodies := calls.filter fun m => productOf none m.result == product
  let methods := bodies.map fun m => (m.method, m.targetOffset)
  String.join (methods.eraseDups.map fun (method, position) =>
    let offset := measure "action.receiver.frame" position
    let cases := bodies.filterMap fun m =>
      if m.method != method then none else
      some (s!"case {m.target.index}: \{\n" ++
        indent ("Frame frame = {0};\nRef p0 = action.receiver;\n" ++ steps none m.steps) ++ "}\n")
    s!"    case {method.index}:\n" ++ indent (indent (
      s!"switch (read64(action.receiver, {offset})) \{\n" ++
      indent (String.join cases ++ "default: return (Departure){.failed = true};\n") ++ "}\n")))

-- Invoke the bound action by tag. Keep its result through the body's
-- drains. An abnormal exit never updates the caller.
private def emitActionEntry (actions : ActionEntries) (product : Option Link) : String :=
  let cases := actions.targets.filterMap fun (target, shape) =>
    if shape.product != product then none else
    let spec := specialize shape
    let receiver := if shape.receiver then ", action.receiver" else ""
    let input := if shape.input then ", input" else ""
    some (s!"    case {target.index}: \{\n        {concrete spec shape.result} result = \{0};\n" ++
      s!"        Departure d = call{target.index}{suffix spec}(active{receiver}{input}, &result);\n" ++
      "        if (!d.failed && !d.target) *out = result;\n        return d;\n    }\n")
  actionPrototype product ++ " {\n" ++
  "    (void)active; (void)input; (void)out;\n    switch (action.tag) {\n" ++
  String.join cases ++ receiverCases actions.receivers product ++ "    default: return (Departure){.failed = true};\n    }\n}\n\n"

def program (p : Program) : String :=
  -- Supply has checked every use and coalesced equal (target, product)
  -- pairs. Emit from the same definition, including its own here bodies.
  let targets := p.actions.targets
  let products := (targets.filterMap (·.2.product)).eraseDups
  -- A generic call gets its result type at presentation. A concrete
  -- invocation also needs an entry point when there are no targets.
  let entryProducts := (products ++ p.actions.invoked).eraseDups
  let extra := p.definitions.flatMap fun fn =>
    targets.filterMap fun (target, shape) =>
      if target != fn.signature.link then none else
      (specialize shape).map fun result => (some result, fn)
  let types := String.join (p.products.map productType) ++ deliveryType products
  runtime types ++ savedType (p.products.map Prod.fst) p.records ++
  slotTypes ++ bindingType p.usesArguments p.writers p.slots p.handlers ++ observerTypes p.definitions ++
  String.join (p.records.map viewType) ++
  String.join (p.sums.map sumType) ++
  String.join (p.definitions.map (prototype ·.signature)) ++ "\n" ++
  String.join (p.handlers.filterMap fun (id, plan) => plan.map (handlerCode id)) ++
  String.join (extra.map fun (spec, fn) => header spec fn.signature ++ ";\n") ++
  (if p.actions.receivers.isEmpty then "" else
    String.join ((none :: entryProducts.map some).map fun result => actionPrototype result ++ ";\n")) ++
  emitActionEntry p.actions none ++ String.join (entryProducts.map fun id => emitActionEntry p.actions (some id)) ++
  String.join (p.definitions.map (definition none)) ++
  String.join (extra.map fun (spec, fn) => definition spec fn) ++
  "static Departure start(" ++ (if p.usesArguments then "Ref arguments" else "void") ++
  ") {\n    Frame frame = {0};\n    Bindings actor = " ++
  (if p.usesArguments then "{.arguments = arguments}" else "{0}") ++
  ";\n    Bindings *const active = &actor;\n    (void)active;\n" ++ indent (steps none p.entry) ++
  indent success ++ "}\n\n" ++
  (if p.usesArguments then launchMain else "int main(void) {\n    Departure d = start();\n") ++
  "    return d.failed || d.target || fflush(stdout) != 0 ? EXIT_FAILURE : EXIT_SUCCESS;\n}\n"

end Seed.Emit
