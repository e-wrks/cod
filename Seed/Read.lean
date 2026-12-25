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
      | "+" => pure Arithmetic.add
      | "-" => pure Arithmetic.sub
      | _ => throw (op.error "unsupported intrinsic operator")
    if ops.lookup op.text |>.isSome then throw (op.error "duplicate fixity")
    ops := (op.text, Infix.mk family n) :: ops
  return ops

/-- Stop at the first declaration. Its expressions need the selected vocabulary. -/
private def header : Parser (List Selection) := do
  let mut uses := []
  while ← accept "using" do
    let p ← path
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

private def functions (ops : Vocabulary) : Parser (List Function) := do
  let mut fs := []
  while !(← peek).text.isEmpty do
    expect "export"
    unless ← accept "func" do
      throw ((← peek).error "seed supports only exported functions here")
    let fn ← name
    let params ← commaList "(" ")" scalar
    expect "->"
    let fields ← commaList "{" "}" scalar
    if fields.isEmpty then throw (fn.error "expected a structural result")
    expect "{"
    expect "return"
    let results ← commaList "{" "}" do
      let e ← expression ops
      expect "->"
      return (e, ← name)
    discard (accept ";")
    expect "}"
    fs := ⟨fn, params, fields, results⟩ :: fs
  return fs.reverse

private def binding : Parser (Token × Token) := do
  expect "val"
  let localName ← name
  expect "<-"
  if (← peek).isName then return (localName, ← name)
  return (localName, localName)

private def printSymbol : Parser Token := do
  expect "@"
  let t ← pop
  unless t.text == "print" do throw (t.error "expected @print")
  return t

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
      let bindings ← commaList "{" "}" binding
      expect ":="
      let fn ← name
      let args ← commaList "(" ")" (expression ops)
      cmds := Command.receive bindings fn args :: cmds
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

def library := afterHeader functions

def catalog (file : String) (bytes : ByteArray) : Except String Vocabulary := do
  vocabulary.run' (← start file bytes)

end Read
end Seed
