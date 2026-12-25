import Seed.Syntax

namespace Seed

private def wordStart (c : Char) : Bool := c.isAlpha || c == '_'
private def wordPart (c : Char) : Bool := wordStart c || c.isDigit

private def Token.isName (t : Token) : Bool :=
  t.text.front?.any wordStart

private def symbolic (c : Char) : Bool := "!$%&*+-./:<=>\\|".contains c

/-- Scan original bytes. Only LF advances the line in a CRLF pair. -/
private def scan (file : String) (bytes : ByteArray) : Except String (Array Token) := do
  let mut tokens := #[]
  let mut pos : Site := { file }
  let mut beginAt := pos
  let mut buf := ""
  let mut comment := false
  let mut quoted := false
  let mut doclet := false
  while pos.offset < bytes.size do
    let some c := bytes.utf8DecodeChar? pos.offset
      | throw s!"{pos.describe}: malformed UTF-8"
    let here := pos
    pos := { pos with offset := pos.offset + c.utf8Size }
    if c == '\n' then
      pos := { pos with line := pos.line + 1, start := pos.offset }
    if comment then
      comment := c != '\n'
      continue
    if c == '"' && !quoted && buf.isEmpty && tokens.isEmpty &&
        bytes[pos.offset]? == some 34 && bytes[pos.offset + 1]? == some 34 then
      pos := { pos with offset := pos.offset + 2 }
      if doclet then tokens := tokens.push ⟨beginAt, "\"\"\""⟩
      else beginAt := here
      doclet := !doclet
      continue
    if doclet then continue
    if quoted then
      if c == '\n' || c == '\r' || c == '\\' then
        throw s!"{here.describe}: unsupported character in module path"
      buf := buf.push c
      if c == '"' then
        tokens := tokens.push ⟨beginAt, buf⟩
        buf := ""
        quoted := false
      continue
    if !buf.isEmpty then
      if (wordPart buf.front && wordPart c) || (symbolic buf.front && symbolic c) then
        buf := buf.push c
        continue
      tokens := tokens.push ⟨beginAt, buf⟩
      buf := ""
    if c.isWhitespace then continue
    if c == '#' then
      comment := true
    else if wordPart c || symbolic c || c == '"' then
      beginAt := here
      quoted := c == '"'
      buf := String.singleton c
    else
      tokens := tokens.push ⟨here, String.singleton c⟩
  if doclet then throw s!"{beginAt.describe}: unterminated module doclet"
  if quoted then throw s!"{beginAt.describe}: unterminated module path"
  if !buf.isEmpty then tokens := tokens.push ⟨beginAt, buf⟩
  return tokens.push ⟨pos, ""⟩

private structure Cursor where
  tokens : Array Token
  next : Nat := 0
  deriving Inhabited

namespace Read

private def start (file : String) (bytes : ByteArray) : Except String Cursor := do
  return { tokens := ← scan file bytes }

private abbrev Parser := StateT Cursor (Except String)

private def peek : Parser Token := do
  let s ← get
  return s.tokens[s.next]!

private def pop : Parser Token := do
  let t ← peek
  if t.text.isEmpty then throw (t.error "unexpected end of input")
  modify fun s => { s with next := s.next + 1 }
  return t

private def accept (s : String) : Parser Bool := do
  if (← peek).text != s then return false
  discard pop
  return true

private def expect (s : String) : Parser Unit := do
  unless ← accept s do throw ((← peek).error s!"expected '{s}'")

private def name : Parser Token := do
  let t ← pop
  unless t.isName do throw (t.error "expected an ASCII name")
  return t

private def commaList (left right : String) (item : Parser α) : Parser (List α) := do
  expect left
  let mut xs := []
  while !(← accept right) do
    xs := (← item) :: xs
    unless ← accept "," do
      expect right
      break
  return xs.reverse

private def path : Parser Token := do
  let t ← pop
  unless t.text.startsWith "\"" do throw (t.error "expected a quoted module path")
  return { t with text := ((t.text.drop 1).dropEnd 1).toString }

private def operatorName : Parser Token := do
  expect "("
  let t ← pop
  expect ")"
  return t

/-- The intrinsic families are supplied by the catalog. Read their defining fixities. -/
private def vocabulary : Parser Vocabulary := do
  let mut ops := []
  while !(← peek).text.isEmpty do
    expect "infix"
    expect "left"
    let rank ← pop
    let some n := rank.text.toNat? | throw (rank.error "expected a decimal rank")
    let op ← operatorName
    let family ← match op.text with
      | "+" => pure Operator.add
      | "-" => pure Operator.sub
      | "/" => pure Operator.div
      | "<" => pure Operator.lt
      | "<=" => pure Operator.le
      | "==" => pure Operator.eq
      | _ => throw (op.error "unsupported intrinsic operator")
    if ops.lookup op.text |>.isSome then throw (op.error "duplicate fixity")
    ops := (op.text, Infix.mk family n) :: ops
  return ops

/-- Stop at the first declaration. Its expressions need the selected vocabulary. -/
private def header : Parser (List Selection) := do
  let mut uses := []
  let documented ← accept "\"\"\""
  if documented || (← peek).text == "default" then
    expect "default"
    expect "{"
    expect "}"
    discard (accept ";")
  while ← accept "using" do
    let p ← path
    if (← peek).text != "{" then throw (p.error "seed requires an explicit selection group")
    let item := if p.text == "cod/operators" then operatorName else name
    let names ← commaList "{" "}" do
      let t ← item
      if (← peek).text == "as" then
        throw ((← peek).error "seed does not yet support selection aliases")
      return t
    if names.isEmpty then throw (p.error "expected a named selection")
    uses := ⟨p, names⟩ :: uses
    discard (accept ";")
  return uses.reverse

private partial def expression (ops : Vocabulary) (minRank : Nat := 0) : Parser Expr := do
  let mut lhs ← if ← accept "(" then do
      let inner ← expression ops 0
      expect ")"
      pure inner
    else do
      let t ← pop
      unless t.isName || t.text.toNat?.isSome do
        throw (t.error "expected a name or decimal integer")
      if t.text == "UInt8" && (← peek).text == "[" then
        pure (Expr.bytes t (← commaList "[" "]" pop))
      else if ← accept "[" then
        let index ← expression ops 0
        expect "]"
        pure (Expr.index t index)
      else if ← accept "." then
        pure (Expr.field t (← name))
      else
        pure (Expr.atom t)
  repeat
    let t ← peek
    let some op := ops.lookup t.text | break
    if op.rank < minRank then break
    discard pop
    let rhs ← expression ops (op.rank + 1)
    lhs := .binary t op.family lhs rhs
  return lhs

private def scalar : Parser Token := do
  let t ← name
  expect ":"
  unless ← accept "UInt64" do
    throw ((← peek).error "seed supports only UInt64 here")
  return t

private def checkDeclaration (inLoop : Bool) (t : Token) : Parser Unit := do
  if inLoop then throw (t.error "declaration in an ordinary loop body")

private def binding (inLoop : Bool) : Parser (Token × Token) := do
  let t ← peek
  if t.text == "{" then throw (t.error "seed does not yet support explicit full scopes")
  expect "val"
  checkDeclaration inLoop t
  let localName ← name
  expect "<-"
  if (← peek).isName then return (localName, ← name)
  return (localName, localName)

private def printSymbol : Parser Token := do
  expect "@"
  let t ← pop
  unless t.text == "print" do throw (t.error "expected @print")
  return t

private def parameter : Parser (Token × ParamType) := do
  let n ← name
  expect ":"
  if ← accept "UInt64" then return (n, .number)
  let readonly ← accept "const"
  if ← accept "array" then
    unless readonly do throw (n.error "seed needs readonly input bytes")
    expect "["
    expect "UInt8"
    expect ","
    expect "UInt64"
    expect "]"
    expect "in"
    return (n, .bytes (← name))
  let ty ← name
  expect "in"
  return (n, .borrow ty (← name) (!readonly))

private def construct (ops : Vocabulary) : Parser Command := do
  expect "ref"
  let n ← name
  expect "="
  expect "make"
  let ty ← name
  if ← accept "(" then
    let size ← expression ops
    expect ","
    let fill ← expression ops
    expect ")"
    return .makeArray n ty size fill
  let fields ← commaList "{" "}" do
    let field ← name
    expect "<-"
    return (field, ← expression ops)
  return .makeRecord n ty fields

private def statement (ops : Vocabulary) (block : Bool → Parser (List Command))
    (inLoop : Bool := false) : Parser Command := do
  let t ← peek
  if t.text == "{" then
    let bindings ← commaList "{" "}" (binding inLoop)
    expect ":="
    let fn ← name
    return .receive bindings fn (← commaList "(" ")" (expression ops))
  if ← accept "const" then
    checkDeclaration inLoop t
    return ← construct ops
  if ← accept "val" then
    checkDeclaration inLoop t
    let n ← name
    expect "<-"
    let e ← expression ops
    if let some lit := e.bareNumeral? then
      expect ":"
      expect "UInt64"
      return .localVal n (.word lit)
    return .localVal n e
  if ← accept "assert" then return .check t (← expression ops)
  if ← accept "while" then
    expect "("
    let test ← expression ops
    expect ")"
    return .loop test (← block true)
  if ← accept "if" then
    expect "("
    let test ← expression ops
    expect ")"
    let yes ← block inLoop
    let no ← if ← accept "else" then block inLoop else pure []
    return .branch test yes no
  let dest ← expression ops
  if let .atom n := dest then
    if (← peek).text == "(" then
      return .invoke n (← commaList "(" ")" (expression ops))
    if (← peek).text == "<-:+" then
      let op ← pop
      let some add := ops.lookup "+" | throw (op.error "addition is unavailable")
      return .store dest (.binary op add.family dest (← expression ops))
  expect "<-"
  return .store dest (← expression ops)

private partial def block (ops : Vocabulary) (inLoop : Bool) : Parser (List Command) := do
  expect "{"
  let mut body := []
  while !(← accept "}") do
    body := (← statement ops (block ops) inLoop) :: body
    discard (accept ";")
  return body.reverse

private def function (ops : Vocabulary) : Parser Function := do
  let fn ← name
  let params ← commaList "(" ")" parameter
  expect "->"
  let fields ← if ← accept "void" then pure [] else do
    let fields ← commaList "{" "}" scalar
    if fields.isEmpty then throw (fn.error "expected a nonempty structural result")
    pure fields
  let mut owners := []
  if ← accept "∀" then
    owners ← commaList "[" "]" do
      expect "const"
      expect "owner"
      name
  expect "{"
  let mut body := []
  while (← peek).text != "}" && (← peek).text != "return" do
    body := (← statement ops (block ops)) :: body
    discard (accept ";")
  let mut results := []
  unless fields.isEmpty do
    expect "return"
    results ← commaList "{" "}" do
      let e ← expression ops
      expect "->"
      return (e, ← name)
    discard (accept ";")
  expect "}"
  return ⟨fn, params, owners, fields, body.reverse, results⟩

private def declaration (ops : Vocabulary) (published : Bool) : Parser Item := do
  if ← accept "func" then return .function (← function ops)
  if ← accept "array" then
    let n ← name
    expect "["
    expect "UInt64"
    expect "]"
    expect ":"
    return .array n (← name)
  if ← accept "type" then
    let n ← name
    expect "="
    return .synonym n (← name)
  if ← accept "data" then
    let n ← name
    return .record n (← commaList "{" "}" scalar)
  if published then return .publication (← name)
  throw ((← peek).error "unsupported seed declaration")

private def declarations (ops : Vocabulary) : Parser (List Declaration) := do
  let mut items := []
  while !(← peek).text.isEmpty do
    let published ← accept "export"
    items := ⟨published, ← declaration ops published⟩ :: items
    discard (accept ";")
  return items.reverse

private def commands (ops : Vocabulary) : Parser (List Command) := do
  let mut hasPrint := false
  if ← accept "symbol" then
    expect "from"
    expect "\"std:io\""
    discard printSymbol
    hasPrint := true
    discard (accept ";")
  let mut cmds := []
  while !(← peek).text.isEmpty do
    if ← accept "behave" then
      let t ← printSymbol
      unless hasPrint do throw (t.error "select @print from std:io before use")
      expect "("
      let arg ← expression ops
      expect ")"
      cmds := Command.print t arg :: cmds
    else
      cmds := (← statement ops (block ops)) :: cmds
    discard (accept ";")
  return cmds.reverse

/-- Only the selected vocabulary is missing. The token array and the position
    after the header stay together inside the continuation. -/
structure Pending (α : Type) where
  selections : List Selection
  finish : Vocabulary → Except String (List α)

private def afterHeader (body : Vocabulary → Parser (List α)) (file : String)
    (bytes : ByteArray) : Except String (Pending α) := do
  let (selections, rest) ← header.run (← start file bytes)
  return ⟨selections, fun ops => (body ops).run' rest⟩

def entry := afterHeader commands

def library := afterHeader declarations

def catalog (file : String) (bytes : ByteArray) : Except String Vocabulary := do
  vocabulary.run' (← start file bytes)

end Read
end Seed
