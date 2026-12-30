import Seed.Syntax

namespace Seed

private def wordPart (c : Char) : Bool := wordStart c || c.isDigit

private def symbolic (c : Char) : Bool := "!$%&*+-/:<=>\\|".contains c

-- The seed translates integer literals only. Keep a decimal point or
-- exponent with its leading digits rather than parsing a member or infix.
private def decimalSuffix (bytes : ByteArray) (c : Char) (next : Nat) : Bool :=
  let digit := fun i => bytes[i]?.any fun b => b >= 48 && b <= 57
  if c == '.' then digit next
  else if c == 'e' || c == 'E' then
    let signed := bytes[next]? == some 43 || bytes[next]? == some 45
    digit (if signed then next + 1 else next)
  else false

/-- Scan original bytes. Only LF advances the line in a CRLF pair. -/
private def scan (file : String) (bytes : ByteArray) (loose : Option String) : Except String (Array Token) := do
  let mut tokens := #[]
  let mut pos : Site := { file, loose }
  let mut beginAt := pos
  let mut buf := ""
  let mut comment := false
  let mut quoted := false
  let mut escaped := false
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
    if c == '"' && !quoted && !escaped && buf.isEmpty &&
        bytes[pos.offset]? == some 34 && bytes[pos.offset + 1]? == some 34 then
      pos := { pos with offset := pos.offset + 2 }
      if doclet then tokens := tokens.push ⟨beginAt, "\"\"\""⟩
      else beginAt := here
      doclet := !doclet
      continue
    if doclet then
      escaped := c == '\\' && !escaped
      continue
    if quoted then
      if c == '\n' || c == '\r' then
        throw s!"{here.describe}: newline in quoted token"
      buf := buf.push c
      if c == '"' && !escaped then
        tokens := tokens.push ⟨beginAt, buf⟩
        buf := ""
        quoted := false
      escaped := c == '\\' && !escaped
      continue
    if !buf.isEmpty then
      if buf.front.isDigit && decimalSuffix bytes c pos.offset then
        throw s!"{beginAt.describe}: seed supports only integer numerals"
      if (wordPart buf.front && wordPart c) || (symbolic buf.front && symbolic c) then
        buf := buf.push c
        continue
      tokens := tokens.push ⟨beginAt, buf⟩
      buf := ""
    if c.isWhitespace then continue
    if c == '#' then
      comment := true
    else if c == '.' then
      let tail := if bytes[pos.offset]? != some 46 then ""
        else if bytes[pos.offset + 1]? == some 46 then ".."
        else if bytes[pos.offset + 1]? == some 61 then ".="
        else "."
      tokens := tokens.push ⟨here, "." ++ tail⟩
      pos := { pos with offset := pos.offset + tail.utf8ByteSize }
    else if wordPart c || symbolic c || c == '"' then
      beginAt := here
      quoted := c == '"'
      buf := String.singleton c
    else
      tokens := tokens.push ⟨here, String.singleton c⟩
  if doclet then throw s!"{beginAt.describe}: unterminated doclet"
  if quoted then throw s!"{beginAt.describe}: unterminated quoted token"
  if !buf.isEmpty then tokens := tokens.push ⟨beginAt, buf⟩
  return tokens.push ⟨pos, ""⟩

private structure Cursor where
  tokens : Array Token
  next : Nat := 0
  deriving Inhabited

-- The fixity available through a head is carried for its implementation.
-- Only an explicit operation selection enters the expression vocabulary.
structure Fixities where
  bare : Vocabulary := []
  heads : List (String × String × Infix) := []

namespace Read

private def start (file : String) (bytes : ByteArray) (loose : Option String := none) : Except String Cursor := do
  return { tokens := ← scan file bytes loose }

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

private def typeName : Parser Token := do
  let t ← name
  unless t.isTypeName do throw (t.error "expected a type name")
  return t

private def identifier : Parser Token := do
  let t ← name
  unless t.isIdentifier do throw (t.error "expected an identifier")
  return t

private def commaList (left right : String) (item : Parser α) (nonempty := false) : Parser (List α) := do
  expect left
  if nonempty && (← peek).text == right then throw ((← peek).error "expected a list item")
  let mut xs := []
  while !(← accept right) do
    xs := (← item) :: xs
    unless ← accept "," do
      expect right
      break
  return xs.reverse

private def quotedPath (t : Token) : Bool :=
  t.text.startsWith "\"" && t.text != "\"\"\""

private def path : Parser Token := do
  let t ← pop
  unless quotedPath t do throw (t.error "expected a quoted module path")
  if t.text.contains '\\' then throw (t.error "unsupported character in module path")
  return { t with text := ((t.text.drop 1).dropEnd 1).toString }

private def decodeText (t : Token) : Parser String := do
  let mut result := ""
  let mut chars := ((t.text.drop 1).dropEnd 1).toString.toList
  while let c :: tail := chars do
    chars := tail
    if c != '\\' then
      result := result.push c
      continue
    let esc :: rest := chars | throw (t.error "incomplete escape")
    chars := rest
    if esc == 'u' then
      let '{' :: digits := chars | throw (t.error "expected '{' after Unicode escape")
      let mut n := 0
      let mut count := 0
      chars := digits
      while let d :: more := chars do
        if d == '}' then break
        let some digit := "0123456789abcdef".toList.idxOf? d.toLower
          | throw (t.error "expected hexadecimal digits")
        n := n * 16 + digit
        if n > 0x10ffff then throw (t.error "Unicode scalar out of range")
        chars := more
        count := count + 1
      let '}' :: more := chars | throw (t.error "unterminated Unicode escape")
      if count == 0 || (n >= 0xd800 && n <= 0xdfff) then throw (t.error "invalid Unicode scalar")
      result := result.push (Char.ofNat n)
      chars := more
    else
      let some decoded := [('0', '\x00'), ('n', '\n'), ('r', '\r'), ('t', '\t'),
                           ('\\', '\\'), ('"', '"')].lookup esc | throw (t.error "unknown escape")
      result := result.push decoded
  return result

private def operatorName : Parser Token := do
  expect "("
  let t ← pop
  if t.isName || t.text.startsWith "." then throw (t.error "expected a symbolic operator")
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
      | "*" => pure Operator.mul
      | "/" => pure Operator.div
      | "%" => pure Operator.rem
      | ">" => pure Operator.gt
      | ">=" => pure Operator.ge
      | "<" => pure Operator.lt
      | "<=" => pure Operator.le
      | "==" => pure Operator.eq
      | _ => throw (op.error "unsupported intrinsic operator")
    if ops.lookup op.text |>.isSome then throw (op.error "duplicate fixity")
    ops := (op.text, Infix.mk op (some family) n false) :: ops
  return ops

private def symbolAfter (site : Token) : Parser Token := do
  let label ← name
  unless label.site.offset == site.site.offset + 1 do throw (site.error "expected an adjacent symbol name")
  return { site with text := "@" ++ label.text }

private def symbolName : Parser Token := do
  let site ← peek
  expect "@"
  symbolAfter site

private def symbolSelector (kind : Option SymbolKind) : Parser Selector := do
  let n ← symbolName
  let rename ← if ← accept "as" then pure (some (← symbolName)) else pure none
  return { name := n, rename, kind }

-- Either marker may itself be an ordinary name.
private def symbolMarker : Parser (Option SymbolKind) := do
  let c ← get
  unless c.tokens[c.next+1]?.any (·.text == "@") do return none
  if ← accept "var" then return some .variable
  if ← accept "proc" then return some .procedure
  return none

/-- Stop at the first declaration. Its expressions need the selected vocabulary. -/
private def header : Parser (Vocabulary × List Selection) := do
  let mut uses := []
  let documented ← accept "\"\"\""
  if documented || (← peek).text == "default" then
    expect "default"
    expect "{"
    expect "}"
    discard (accept ";")
  let mut declared := []
  while ← accept "infix" do
    let right ← accept "right"
    unless right do expect "left"
    let rank ← pop
    let some n := rank.text.toNat? | throw (rank.error "expected a decimal rank")
    let op ← operatorName
    if (declared.lookup op.text).isSome then throw (op.error "duplicate fixity")
    declared := (op.text, Infix.mk op none n right) :: declared
  repeat
    let cursor ← get
    let published := (← peek).text == "export" &&
      cursor.tokens[cursor.next+1]?.any (fun t => ["using", "import", "from"].contains t.text) &&
      cursor.tokens[cursor.next+2]?.any quotedPath
    unless published || ["using", "import", "symbol"].contains (← peek).text do break
    if published then discard pop
    -- Leave a bare symbol declaration to the declaration reader.
    if (← peek).text == "symbol" && !cursor.tokens[cursor.next + 1]?.any (·.text == "from") then break
    let verb ← pop
    let mode ← match verb.text, published with
      | "from", true => pure SelectionMode.exportFrom
      | "import", true => pure SelectionMode.exportImport
      | "import", false => pure SelectionMode.extend
      | _, false => pure SelectionMode.use
      | _, true => throw (verb.error "expected import after export")
    if verb.text == "symbol" then expect "from"
    let p ← path
    if verb.text == "symbol" then
      uses := ⟨p, .use, [← symbolSelector none]⟩ :: uses
      discard (accept ";")
      continue
    if p.text == "std:io" then throw (p.error "select @print with symbol from")
    if mode == .exportFrom && (p.text.startsWith "std:" || p.text == "cod/operators") then
      throw (p.error "seed requires a source file for export from")
    let item : Parser Selector := do
      if let some kind ← symbolMarker then return ← symbolSelector (some kind)
      if mode == .exportFrom then
        let n ← name
        let rename ← if ← accept "as" then pure (some (← name)) else pure none
        if ["{", "@"].contains (← peek).text then
          throw ((← peek).error "seed expects a simple name in export from")
        return { name := n, rename }
      let t ← if (← peek).text == "(" then operatorName else name
      if (!t.isName || p.text == "cod/operators") && (← peek).text == "as" then
        throw ((← peek).error "seed does not yet support operator aliases")
      let rename ← if ← accept "as" then pure (some (← name)) else pure none
      let brace ← peek
      if brace.text != "{" then return { name := t, rename }
      let members ← commaList "{" "}" name
      if members.isEmpty then throw (brace.error "expected a nonempty member selection")
      if p.text == "cod/operators" then throw (t.error "unsupported operator member selection")
      if (← peek).text == "as" then throw ((← peek).error "expected the alias before the member list")
      return { name := t, members, rename }
    let names ← if (← peek).text == "{" then commaList "{" "}" item else do
      if !(← peek).isName && (← peek).text != "(" then
        throw (p.error "seed requires an explicit selection")
      pure [← item]
    if names.isEmpty then throw (p.error "expected a named selection")
    uses := ⟨p, mode, names⟩ :: uses
    discard (accept ";")
  return (declared.reverse, uses.reverse)

private def initializerFields (read : Parser α) : Parser (List (Token × α)) := do
  expect "{"
  let mut fields := []
  while !(← accept "}") do
    let label ← name
    fields := (label, ← read) :: fields
    -- Executable field writes use ordinary statement boundaries.
    let next ← peek
    if next.text == "," then throw (next.error "use a statement boundary between field writes")
    discard (accept ";")
  return fields.reverse

private def optionalArguments (item : Parser Token) (expected : String) : Parser (List Token) := do
  let start ← peek
  if start.text != "[" then return []
  let args ← commaList "[" "]" item
  if args.isEmpty then throw (start.error expected)
  return args

private def typeArguments : Parser (List Token) :=
  optionalArguments name "expected a type argument"

private def pointerPattern : Parser Pattern := do
  let n ← name
  expect ":"
  let readonly ← accept "const"
  let ty ← name
  let args ← typeArguments
  expect "in"
  return ⟨n, ty, ← name, !readonly, args⟩

private inductive Scope where
  | ordinary | group | loop | observer | deferred

private def checkDeclaration (scope : Scope) (t : Token) : Parser Unit := do
  match scope with
  | .ordinary | .group => pure ()
  | .loop => throw (t.error "declaration in an ordinary loop body")
  | .observer => throw (t.error "unsupported declaration in a here body")
  | .deferred => throw (t.error "unsupported declaration in a deferred body")

private def binding (scope : Scope) : Parser (Token × Token) := do
  let t ← peek
  if t.text == "{" then throw (t.error "seed does not yet support explicit full scopes")
  expect "val"
  checkDeclaration scope t
  let localName ← name
  expect "<-"
  if (← peek).isName then return (localName, ← name)
  return (localName, localName)

private def payloadBinding : Parser PayloadBinding := do
  if ← accept "const" then
    expect "ref"
    let dest ← name
    expect "="
    let label ← if (← peek).isName then name else pure dest
    return .loan dest label
  let (dest, label) ← binding .ordinary
  return .value dest label

private def actionParameter? : Parser (Option (Token × ParamType)) := do
  let cursor ← get
  unless (← peek).text == "action" && cursor.tokens[cursor.next + 1]?.any (·.isName) do return none
  discard pop
  let n ← name
  expect ":"
  expect "["
  let arg ← if (← peek).text == "->" then pure none else pure (some (← name))
  expect "->"
  let result ← name
  expect "]"
  expect "with"
  let cap ← name
  expect "in"
  return some (n, .action arg result cap (← name))

private def parameter : Parser (Token × ParamType) := do
  let cursor ← get
  -- In both lists of a constructor, ref: and here: introduce ordinary
  -- parameters. A marker needs a following name.
  let marked := cursor.tokens[cursor.next+1]?.any (·.isName)
  if (← peek).text == "handle" && marked then
    discard pop
    let n ← identifier
    expect ":"
    let ty ← name
    expect "in"
    return (n, .handle ty (← name))
  if (← peek).text == "view" && marked then
    discard pop
    let n ← identifier
    expect ":"
    let readonly ← accept "const"
    let ty ← name
    return (n, .lexical ty (← typeArguments) (!readonly))
  if let some p ← actionParameter? then return p
  if (← peek).text == "here" && marked then
    discard pop
    let n ← identifier
    let inputs ← commaList "(" ")" do
      if ← accept "ref" then return Sum.inr (← pointerPattern)
      let input ← name
      expect ":"
      return Sum.inl (input, ← name)
    expect "->"
    let result ← if ← accept "ref" then do
        let readonly ← accept "const"
        let target ← typeName
        expect "in"
        pure (HereResult.borrow target (← name) (!readonly))
      else if ← accept "bool" then pure .boolean
      else do expect "void"; pure .void
    let raises ← if ← accept "throws" then do pure (some (← name)) else pure none
    return (n, .observer inputs result raises)
  let fixed := (← peek).text == "const" && cursor.tokens[cursor.next+1]?.any (·.text == "ptr")
  if fixed then discard pop
  if fixed || ((← peek).text == "ptr" && marked) then
    discard pop
    let p ← pointerPattern
    return (p.name, .pointer p fixed)
  let byRef ← if marked then accept "ref" else pure false
  let n ← identifier
  expect ":"
  if !byRef then
    if ← accept "func" then
      expect "("
      let input ← name
      expect ")"
      expect "->"
      expect "bool"
      return (n, .predicate input)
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
  let args ← typeArguments
  if !byRef && !readonly && args.isEmpty && (← peek).text != "in" then return (n, .named ty)
  expect "in"
  let owner ← name
  if readonly && !byRef && args.isEmpty && owner.text == "static" && (← accept "{") then
    let caller ← accept "{"
    if caller then expect "return"
    let intrinsic ← name
    expect "("
    expect ")"
    if caller then
      discard (accept ";")
      expect "}"
    expect "}"
    return (n, .locationDefault ty intrinsic (if caller then .caller else .definition))
  return (n, .borrow ty owner (!readonly) args byRef)

private def callbackAhead : Parser Bool := do
  let s ← get
  if (← peek).text != "(" then return false
  let mut i := s.next + 1
  while s.tokens[i]?.any (·.isName) do
    i := i + 1
    if !s.tokens[i]?.any (·.text == ",") then break
    i := i + 1
  return s.tokens[i]?.any (·.text == ")") && s.tokens[i+1]?.any (·.text == "=>")

private def receiptAhead : Parser Bool := do
  let s ← get
  if (← peek).text != "{" then return false
  let mut i := s.next + 1
  while s.tokens[i]?.any (·.text == "val") do
    if !s.tokens[i+1]?.any (·.isName) || !s.tokens[i+2]?.any (·.text == "<-") then return false
    i := i + 3
    if s.tokens[i]?.any (·.isName) then i := i + 1
    if !s.tokens[i]?.any (·.text == ",") then break
    i := i + 1
  return s.tokens[i]?.any (·.text == "}") && s.tokens[i+1]?.any (·.text == ":=")

-- Only a named owner supplies a construction backing here. The default
-- placement of a full callback scope needs that scope's own owner.
private def placedRecord : Command → Bool
  | .makeRecord _ _ _ _ (some _) _ => true
  | _ => false

-- An explicit loop scope can build a node in the list owner and update
-- links through present pointers. It has no supplier-directed exits.
private partial def restrictedStatement (scope : Scope) : Command → Bool
  | .localVal .. | .store .. | .check .. | .invoke .. | .handler .. | .qualifiedCall .. | .discardCall .. => true
  | .branch _ yes no => yes.all (restrictedStatement scope) && no.all (restrictedStatement scope)
  | .presence _ _ absent present =>
    (scope matches .observer | .loop) &&
      absent.all (restrictedStatement scope) && present.all (restrictedStatement scope)
  | .pointer .. => (scope matches .observer)
  | .rebind .. => (scope matches .observer | .loop)
  | .exit .. | .finish .. | .deliver .. | .receiveRef .. | .receiveView ..
  | .bindView _ (.invocation ..) => (scope matches .observer)
  | cmd => (scope matches .observer | .loop) && placedRecord cmd

-- A label belongs to a clause. Without one, leave a following
-- where[i] transfer to the statement reader, including through a field.
private def callClause (inList : Bool) : Parser (Option CallClause) := do
  let keyword ← peek
  if keyword.text != "where" then return none
  let s ← get
  unless s.tokens[s.next+1]?.any (·.text == "[") do return none
  let mut i := s.next + 2
  while s.tokens[i]?.any (·.isName) do
    i := i + 1
    unless s.tokens[i]?.any (·.text == ",") do break
    i := i + 1
  unless s.tokens[i]?.any (·.text == "->") do
    unless s.tokens[i]?.any (·.text == "]") do return none
    if !inList && s.tokens[i+1]?.any (fun t => ["=", "<-", "<-:+", ".", "["].contains t.text) then
      return none
  discard pop
  let actuals ← commaList "[" "]" (nonempty := true) do
    let actual ← identifier
    let label ← if ← accept "->" then do pure (some (← identifier)) else pure none
    return (actual, label)
  return some ⟨keyword, actuals⟩

-- These tokens continue a name or destination and cannot start the
-- right operand of a word operator. A newline alone decides neither.
private def nameSuffix (t : Token) : Bool :=
  [".", "::", ":", "[", "=", "<-", "<-:+"].contains t.text

private def handlerMode (verb : Token) (next : Option Token) : Option HandlerCall := do
  guard (next.any (·.text == "@"))
  match verb.text with
  | "perform" => some .perform
  | "behave" => some .behave
  | _ => none

private def handlerTarget : Parser Token := do
  let symbol ← symbolName
  expect "("
  expect ")"
  return symbol

private def acquisition : Parser Token := do
  expect "make"
  expect "own"
  expect "handle"
  let ctor ← name
  expect "("
  expect ")"
  return ctor

mutual
private partial def expression (ops : Vocabulary) (minRank : Nat := 0)
    (adjacent : Option (Nat × Bool) := none) (inList := false) : Parser Expr := do
  let mut prior : Option (Nat × Bool) := none
  let mut lhs ← if (← peek).text == "(" then do
      let opening ← pop
      let inner ← expression ops (inList := true)
      expect ")"
      pure (.group opening inner)
    else do
      let t ← pop
      -- Only a leading minus adjacent to the digits can belong to a
      -- literal. An infix minus has already been consumed by its caller.
      let following ← peek
      if t.text == "-" && following.site.offset == t.site.offset + 1 && following.text.toNat?.isSome then
        discard pop
        pure (.atom { t with text := "-" ++ following.text })
      else if t.text == "!" || (t.text == "not" && !nameSuffix following) then
        pure (Expr.negate t (← expression ops 1800 (inList := inList)))
      else if t.text == "case" then
        let subject ← expression ops 0
        expect "of"
        expect "{"
        if ← accept "null" then
          expect "->"
          let absent ← expression ops 0
          discard (accept ";")
          let binding ← if ← accept "_" then pure none else do
            expect "ref"
            pure (some (← pointerPattern))
          expect "->"
          let present ← expression ops 0
          discard (accept ";")
          expect "}"
          pure (Expr.presence subject binding absent present)
        else
          let mut arms := []
          while !(← accept "}") do
            let label ← name
            expect "->"
            arms := (label, ← expression ops 0) :: arms
            discard (accept ";")
          pure (Expr.enumCase t subject arms.reverse)
      else if t.text == "if" then
        expect "("
        let cond ← expression ops (inList := true)
        expect ")"
        expect "{"
        let yes ← expression ops 0
        expect "}"
        expect "else"
        expect "{"
        let no ← expression ops 0
        expect "}"
        pure (Expr.choice t cond yes no)
      else if t.text == "null" && (← peek).text == "in" then
        discard pop
        pure (Expr.nullAt t (← name))
      else if t.text == "make" then
        let ctor ← name
        if ← accept "in" then
          pure (Expr.placedRecord ctor (← name) (← recordFields ops))
        else
          let fields ← if (← peek).text == "{" then initializerFields (expect "<-" *> expression ops 0) else pure []
          pure (Expr.construct ctor fields)
      else if t.text == "\"\"\"" then
        throw (t.error "seed does not yet support multiline String expressions")
      else if t.text.startsWith "\"" then
        if ← accept ":" then
          expect "Rune"
          let [scalar] := (← decodeText t).toList | throw (t.error "expected one supported Rune scalar")
          pure (Expr.rune t scalar)
        else
          pure (Expr.text t (← decodeText t))
      else if let some mode := handlerMode t (some (← peek)) then
        pure (.handler mode (← handlerTarget))
      else if t.text == "@" then do
        let sym ← symbolAfter t
        if (← peek).text == "(" then invocation ops none sym inList
        else pure (.active none sym)
      else if !t.isName && t.text.toNat?.isNone then
        throw (t.error "expected a name or decimal integer")
      else if ← accept "::" then
        pure (Expr.active (some t) (← symbolName))
      else if (← peek).text == "(" then
        invocation ops none t inList
      else if ← accept "..." then pure (Expr.spread t)
      else if t.text == "UInt8" && (← peek).text == "[" then
        pure (Expr.bytes t (← commaList "[" "]" pop))
      else
        pure (Expr.atom t)
  repeat
    let t ← peek
    if ← accept "[" then
      let index ← expression ops (inList := true)
      expect "]"
      lhs := .index lhs index
      continue
    if ← accept "." then
      let label ← name
      if (← peek).text == "(" then
        lhs ← invocation ops (some lhs) label inList
      else lhs := .field lhs label
      continue
    if ← accept ":" then
      lhs := .cast (← name) lhs
      continue
    let identity := t.text == "is"
    if identity || t.text == "and" || t.text == "or" then
      let cursor ← get
      -- A direct case arm can be followed by another label without a separator.
      if cursor.tokens[cursor.next + 1]?.any (fun next => nameSuffix next || next.text == "->") then break
    let conjunction := t.text == "&&" || t.text == "and"
    let logical := conjunction || t.text == "||" || t.text == "or"
    let family := if t.text == "!=" then "==" else t.text
    let some op := if logical then some (Infix.mk t none (if conjunction then 1100 else 1000) false)
                   else if identity then some (Infix.mk t none 1200 false)
                   else ops.lookup family | break
    if op.rank < minRank then break
    -- Reducing a tighter operator here leaves the caller's operator
    -- pending. Either can still meet an equal rank in this group.
    let opposite := fun (n,r) => n == op.rank && r != op.right
    if adjacent.any opposite || prior.any opposite then
      throw (t.error "opposite associativity at equal precedence needs parentheses")
    prior := some (op.rank, op.right)
    discard pop
    -- In a qualified operand like not::@reject, not is the cap name.
    let mut negate := t.text == "!="
    if identity && (← peek).text == "not" then
      let cursor ← get
      unless cursor.tokens[cursor.next + 1]?.any nameSuffix do
        discard pop
        negate := true
    let rhs ← expression ops (if op.right then op.rank else op.rank + 1) prior inList
    lhs := if identity then .identity t lhs rhs
           else if logical then .logical t conjunction lhs rhs
           else match op.family with
             | some builtin => .binary t builtin lhs rhs
             | none => .call t [lhs, rhs]
    if negate then lhs := .negate t lhs
  return lhs

private partial def recordFields (ops : Vocabulary) : Parser (List (Token × Initializer)) :=
  initializerFields do
    if ← accept "=" then return Initializer.bind (← expression ops)
    expect "<-"
    return Initializer.transfer (← expression ops)

private partial def suppliedInput (ops : Vocabulary) : Parser (Expr × Option Token) := do
  let arg ← expression ops (inList := true)
  let label ← if ← accept "->" then pure (some (← identifier)) else pure none
  return (arg, label)

private partial def ctorInputs (ops : Vocabulary) : Parser (List (Expr × Option Token)) :=
  commaList "(" ")" (suppliedInput ops)

private partial def construct (ops : Vocabulary) (fixed : Bool) : Parser Command := do
  expect "ref"
  let n ← name
  expect "="
  unless ← accept "make" do return .receiveRef fixed n (← expression ops)
  let ty ← name
  if (← peek).text == "(" then
    let args ← ctorInputs ops
    let owner ← if ← accept "in" then pure (some (← name)) else pure none
    return .makeByCtor fixed n ty args owner
  let args ← typeArguments
  let owner ← if ← accept "in" then pure (some (← name)) else pure none
  -- A field block is empty or starts with a named initialization.
  -- A single expression in braces still needs its target checked.
  if args.isEmpty && owner.isNone && (← peek).text == "{" then
    let s ← get
    let first := s.tokens[s.next+1]!
    let field := first.isName && s.tokens[s.next+2]?.any (fun t => t.text == "<-" || t.text == "=")
    if first.text != "}" && !field then
      expect "{"
      let value ← expression ops
      expect "}"
      return .makeScalar n ty value
  let fields ← recordFields ops
  return .makeRecord fixed n ty args owner fields

private partial def callbackArgument (block : Scope → Parser (List Command)) : Parser Actual := do
  let inputs ← commaList "(" ")" name
  expect "=>"
  return .callback inputs (← block .observer)

private partial def inlineArguments (ops : Vocabulary) (block : Scope → Parser (List Command)) :
    Parser (List Actual) :=
  commaList "(" ")" do
    if ← accept "->" then return .request (← name)
    if ← callbackAhead then return ← callbackArgument block
    let (arg, label) ← suppliedInput ops
    return match label with
      | none => .expression arg
      | some n => .labelled arg n

-- A clause belongs to this argument list, before any trailing callback.
private partial def invocation (ops : Vocabulary) (receiver : Option Expr) (callee : Token) (inList : Bool) :
    Parser Expr := do
  let (args, clause) ← arguments ops (block ops) false inList
  if receiver.isNone && clause.isNone then
    let ordinary := args.filterMap fun
      | .expression e => some e
      | .callback .. | .request _ | .labelled .. => none
    if ordinary.length == args.length then return .call callee ordinary
  return .invocation receiver callee args clause

private partial def arguments (ops : Vocabulary) (block : Scope → Parser (List Command))
    (statementCall : Bool) (inList := false) : Parser (List Actual × Option CallClause) := do
  let inlineArgs ← inlineArguments ops block
  let clause ← callClause inList
  return (← trailingArguments block inlineArgs statementCall, clause)

private partial def trailingArguments (block : Scope → Parser (List Command))
    (args : List Actual) (statementCall : Bool) : Parser (List Actual) := do
  if ← callbackAhead then return (← callbackArgument block) :: args
  if ← receiptAhead then return args
  let cursor ← get
  if (← peek).text == "{" && (statementCall || cursor.tokens[cursor.next + 1]?.any (·.text == "{")) then
    return .callback [] (← block .observer) :: args
  return args

private partial def deliveries (ops : Vocabulary) : Parser (List (Expr × Token)) :=
  commaList "{" "}" do
    let e ← expression ops
    expect "->"
    return (e, ← name)

private partial def returned (ops : Vocabulary) (site : Token) : Parser Command := do
  if [";", "}"].contains (← peek).text then return .finish site
  if (← peek).text == "{" then return .returnView site (← deliveries ops)
  if ← accept "null" then
    expect "in"
    return .returnNull site (← name)
  return .deliver site (← expression ops)

private partial def methodStatement (ops : Vocabulary) (block : Scope → Parser (List Command))
    (receiver : Expr) : Parser Command := do
  expect "."
  let method ← name
  let (args, clause) ← arguments ops block true
  if ← accept ":" then expect "void"
  return .invoke (some receiver) method args clause

private partial def statement (ops : Vocabulary) (block : Scope → Parser (List Command))
    (scope : Scope := .ordinary) : Parser Command := do
  let t ← peek
  let start ← get
  if t.isName && start.tokens[start.next+1]?.any (·.text == "::") &&
      start.tokens[start.next+2]?.any Token.isName && start.tokens[start.next+3]?.any (·.text == "(") then
    let head ← name
    expect "::"
    return .qualifiedCall head (← name) (← trailingArguments block (← inlineArguments ops block) false)
  if t.isName && start.tokens[start.next+1]?.any (·.text == "::") &&
      start.tokens[start.next+2]?.any (·.text == "action") &&
      start.tokens[start.next+3]?.any (·.isName) && start.tokens[start.next+4]?.any (·.text == "=") then
    checkDeclaration scope t
    let cap ← name
    expect "::"
    expect "action"
    let n ← name
    expect "="
    expect "make"
    let ty ← name
    let owner ← if ← accept "in" then pure (some (← name)) else pure none
    return .makeAction cap n ty owner (← recordFields ops)
  if t.text == "action" && start.tokens[start.next+1]?.any (·.isName) then
    checkDeclaration scope t
    discard pop
    let n ← name
    let owner ← if ← accept "in" then pure (some (← name)) else pure none
    expect "="
    return .bindAction n owner (← expression ops)
  if ← accept "var" then
    checkDeclaration scope t
    let n ← name
    expect "->"
    return .alias n (← expression ops)
  if let some mode := handlerMode t start.tokens[start.next + 1]? then
    discard pop
    let sym ← symbolName
    let args ← commaList "(" ")" (expression ops)
    if ← accept ":" then expect "void"
    return .handler mode sym args
  if ← accept "behave" then
    let cap ← name
    expect "::"
    let member ← symbolName
    expect "("
    expect ")"
    return .exit cap member
  if ← accept "effect" then
    if (← peek).isName then
      let cap ← name
      if cap.text == "proc" && (← peek).text == "@" then
        return .activate (← symbolName)
      -- In effect init::@s the first word names the cap.
      if cap.text == "init" && (← peek).text != "::" then
        let target ← if (← peek).text == "@" then pure none else do
          let qualifier ← identifier
          expect "::"
          pure (some qualifier)
        let sym ← symbolName
        if (← peek).text == "(" then return .installBits target sym (.ctor (← ctorInputs ops))
        return .installBits target sym (.fields (← recordFields ops))
      expect "::"
      let member ← symbolName
      if ← accept "<-" then return .installBits (some cap) member (.transfer (← expression ops))
      expect "="
      -- Only the empty parameter list starts the supported here exit.
      -- Keep a nonempty group for the typed reader, including scalar projection.
      let source ← get
      if (← peek).text == "(" && source.tokens[source.next + 1]?.any (·.text == ")") then
        discard pop
        expect ")"
        expect "=>"
        expect "{"
        expect "return"
        let v ← pop
        unless ["true", "false"].contains v.text do throw (v.error "expected a Boolean literal")
        discard (accept ";")
        expect "}"
        return .installExit cap member v
      return .bindMember cap member (← expression ops)
    let symbol ← symbolName
    if ← accept "<-" then
      let c ← get
      if (← peek).text == "make" && c.tokens[c.next+1]?.any (·.text == "own") &&
          c.tokens[c.next+2]?.any (·.text == "handle") then
        return .installHandle symbol (← acquisition)
      return .installBits none symbol (.transfer (← expression ops))
    expect "="
    return .install symbol (← expression ops)
  let next := (← get).tokens[(← get).next + 1]?
  if t.text == "(" && next.any (·.text == "@") &&
      start.tokens[start.next+3]?.any (·.text == ")") &&
      start.tokens[start.next+4]?.any (·.text == ".") &&
      start.tokens[start.next+6]?.any (·.text == "(") then
    expect "("
    let symbol ← symbolName
    expect ")"
    expect "."
    let method ← name
    expect "("
    let piece ← expression ops
    expect ")"
    return .send symbol method piece
  if t.text == "{" && next.any (·.text == "{") then
    let [cmd@(.scope _)] ← block scope | throw (t.error "expected an explicit full scope")
    return cmd
  if t.text == "{" then
    let bindings ← commaList "{" "}" (binding scope)
    expect ":="
    let fn ← name
    return .receive bindings fn (← inlineArguments ops block)
  if ← accept "defer" then
    unless scope matches .ordinary | .group do throw (t.error "unsupported defer scope")
    return .onExit t (← block .deferred)
  if ← accept "view" then
    checkDeclaration scope t
    let n ← name
    expect ":="
    let source ← expression ops
    if let .call fn args := source then return .receiveView n fn args
    return .bindView n source
  if t.text == "try" && start.tokens[start.next+1]?.any (·.text == "{") then
    discard pop
    let body ← block .group
    expect "catch"
    expect "("
    let ex ← name
    expect ":"
    expect "const"
    let ty ← name
    expect ")"
    return .protectedCall ex ty body (← block .group)
  if ← accept "own" then
    if ← accept "handle" then
      unless scope matches .ordinary do throw (t.error "seed needs an owning binding at function scope")
      let n ← name
      expect ":"
      let ty ← name
      expect "<-"
      return .ownHandle n ty (← acquisition)
    checkDeclaration scope t
    expect "region"
    let n ← name
    expect ":"
    let schema ← name
    expect "<-"
    let callee ← name
    return .ownRegion n schema callee (← commaList "(" ")" (expression ops (inList := true)))
  if ← accept "ptr" then
    checkDeclaration scope t
    let binding ← pointerPattern
    expect "="
    return .pointer binding (← expression ops)
  let constant ← accept "const"
  if constant && (← peek).text == "val" then
    unless scope matches .observer do checkDeclaration scope t
    discard pop
    let n ← name
    expect "<-"
    return .constant n (← expression ops)
  if constant || t.text == "ref" then
    unless scope matches .observer do checkDeclaration scope t
    let cmd ← construct ops constant
    if scope matches .observer then
      unless placedRecord cmd || (cmd matches .receiveRef ..) do
        throw (t.error "expected a call or explicitly placed record in a here body")
    return cmd
  if t.text == "val" && !start.tokens[start.next+1]?.any (·.text == "(") then
    discard pop
    checkDeclaration scope t
    let n ← name
    expect "<-"
    let e ← expression ops
    return .localVal n e
  if ← accept "return" then
    let cursor ← get
    if (← peek).text == "{" && cursor.tokens[cursor.next + 1]?.any (·.text == "{") then
      expect "{"
      expect "{"
      let mut setup := []
      repeat
        let here ← get
        if (← peek).isName && here.tokens[here.next + 1]?.any (·.text == "}") then break
        let atSite ← peek
        let cmd ← statement ops block .group
        unless cmd matches .localVal .. | .bindView .. | .store .. | .check .. do
          throw (atSite.error "unsupported result block statement")
        setup := cmd :: setup
        discard (accept ";")
      let result ← name
      expect "}"
      expect "}"
      return .returnBlock t setup.reverse (.atom result)
    if (← peek).text == "make" && cursor.tokens[cursor.next + 1]?.any (·.text == "region") then
      expect "make"
      expect "region"
      expect "("
      let width ← expression ops
      expect "->"
      expect "ptr_bits"
      expect ")"
      let roots ← initializerFields do
        expect "="
        expect "make"
        return (← name, ← recordFields ops)
      return .returnRegion t width (roots.map fun (label, ty, fields) => ⟨label, ty, fields⟩)
    return ← returned ops t
  if ← accept "case" then
    let subject ← expression ops
    expect "of"
    expect "{"
    if ← accept "null" then
      expect "->"
      let absent ← block scope
      discard (accept ";")
      let binding ← if ← accept "_" then pure none else do
        expect "ref"
        pure (some (← pointerPattern))
      expect "->"
      let present ← block scope
      discard (accept ";")
      expect "}"
      return .presence subject binding absent present
    let mut arms := []
    while !(← accept "}") do
      let ctor ← name
      let fields ← if (← peek).text == "{" then commaList "{" "}" payloadBinding else pure []
      let test ← if (← accept "|") && (← peek).text != "->" then
          pure (some (← expression ops))
        else pure none
      expect "->"
      arms := (ctor, fields, test, ← block scope) :: arms
      discard (accept ";")
    return .cases t subject arms.reverse
  if ← accept "assert" then return .check t (← expression ops)
  if ← accept "for" then
    expect "("
    let index ← name
    expect "in"
    let start ← expression ops
    expect ".."
    let stop ← expression ops
    expect ")"
    return .range index start stop (← block .loop)
  if ← accept "while" then
    expect "("
    let test ← expression ops (inList := true)
    expect ")"
    return .loop test (← block .loop)
  if ← accept "if" then
    expect "("
    let test ← expression ops (inList := true)
    expect ")"
    let yes ← if (← peek).text == "return" then do
        let site ← pop
        pure [← returned ops site]
      else block scope
    let no ← if ← accept "else" then block scope else pure []
    return .branch test yes no
  let cursor ← get
  let symbolCall := t.text == "@" && cursor.tokens[cursor.next+2]?.any (·.text == "(")
  if symbolCall || (t.isName && cursor.tokens[cursor.next+1]?.any (·.text == "(")) then
    let fn ← if symbolCall then symbolName else name
    let (args, clause) ← arguments ops block true
    if ← accept ":" then
      expect "void"
      return .discardCall fn args clause
    return .invoke none fn args clause
  if t.isName && cursor.tokens[cursor.next+1]?.any (·.text == ".") &&
      cursor.tokens[cursor.next+3]?.any (·.text == "(") then
    return ← methodStatement ops block (.atom (← name))
  let grouped ← accept "("
  let dest ← expression ops
  if ← accept "=" then
    let rhs ← expression ops
    if grouped then
      expect ")"
      expect ":"
      expect "void"
    return .rebind dest rhs
  if grouped && (← peek).text == "<-" then
    discard pop
    let rhs ← expression ops
    expect ")"
    expect ":"
    expect "void"
    return .store dest rhs
  if let .atom _ := dest then
    if (← peek).text == "<-:+" then
      let op ← pop
      let some add := ops.lookup "+" | throw (op.error "addition is unavailable")
      let rhs ← expression ops
      if grouped then
        expect ")"
        expect ":"
        expect "void"
      let some family := add.family | throw (op.error "expected builtin addition")
      return .store dest (.binary op family dest rhs)
  if grouped then
    expect ")"
    if (← peek).text == "." then return ← methodStatement ops block (.group t dest)
    -- The transfer is outside the group. Only (place <- value):void
    -- above has parentheses around the whole operation.
    if ← accept "<-" then return .store (.group t dest) (← expression ops)
  if let .call n args := dest then return .invoke none n (args.map .expression) none
  if let .invocation (some receiver) method args clause := dest then
    if grouped && (← accept ":") then expect "void"
    return .invoke (some receiver) method args clause
  if let .cast ty (.invocation (some receiver) method args clause) := dest then
    if ty.text == "void" then return .invoke (some receiver) method args clause
  expect "<-"
  return .store dest (← expression ops)

-- A group can start with a labelled receipt, as in { { val n <- } := f() }.
private partial def block (ops : Vocabulary) (scope : Scope) : Parser (List Command) := do
  expect "{"
  let full ← if ← receiptAhead then pure false else accept "{"
  let loopScope := scope matches .loop
  let restricted := scope matches .observer | .deferred
  let bodyScope := if (full && (loopScope || restricted)) || (scope matches .ordinary) then Scope.group else scope
  let mut body := []
  while !(← accept "}") do
    let site ← peek
    let cmd ← statement ops (block ops) bodyScope
    if full then
      let simple := cmd matches .localVal .. | .store .. | .check ..
      let borrowed := cmd matches .installBits .. | .bindMember .. | .installExit .. | .exit .. | .receiveRef ..
        | .activate .. | .handler ..
        | .invoke .. | .discardCall .. | .qualifiedCall .. | .rebind .. | .install .. | .send .. | .scope ..
      unless (!restricted && (cmd matches .ownRegion ..)) || (if loopScope then restrictedStatement scope cmd else
          simple || borrowed || (restricted && restrictedStatement scope cmd)) do
        throw (site.error "unsupported statement in an explicit full scope")
    body := cmd :: body
    discard (accept ";")
  if full then
    expect "}"
    return [.scope body.reverse]
  return body.reverse

end

private def binders : Parser (List Binder) := do
  unless ← accept "∀" do
    unless ← accept "forall" do return []
  commaList "[" "]" (nonempty := true) do
    let n ← identifier
    if (← peek).text == "[" then
      let [arg] ← typeArguments | throw (n.error "expected a unary knowhow demand")
      return .demand n arg
    if n.text == "const" then
      expect "owner"
      return .owner (← identifier) false
    if n.text == "owner" && (← peek).isIdentifier then
      return .owner (← identifier) true
    unless n.isTypeName do throw (n.error "expected a type name")
    return .parameter n

private def function (ops : Vocabulary) (kind : CallableKind) (shortReadonly : Option Bool := none)
    (inHead := false) (symbolic := false) (product := false) : Parser Function := do
  let native ← accept "\"C\""
  let short ← if let some readonly := shortReadonly then do
      let ty ← typeName
      let args ← typeArguments
      expect "."
      pure (some (ty, args, readonly))
    else pure none
  let receiver ← if short.isNone && !symbolic && (← peek).text == "(" then do
      expect "("
      let readonly ← accept "const"
      let ty ← name
      expect "in"
      let owner ← name
      expect ")"
      expect "."
      pure (some (ty, owner, readonly))
    else pure none
  let accessor := short.isSome && kind == .function && (← peek).text == "@"
  let fn ← if symbolic then operatorName
    else if kind == .procedure && receiver.isNone && short.isNone && (← peek).text == "@" then
      symbolName
    else if accessor then do
      let mark ← pop
      let label ← name
      unless label.site.offset == mark.site.offset + 1 do throw (mark.error "expected an accessor name")
      unless label.isIdentifier do throw (label.error "expected an identifier")
      pure { mark with text := "@" ++ label.text }
    else if (short.isSome || receiver.isSome) && (← peek).text == "(" then do
      let op ← pop
      expect "("
      expect ")"
      expect ")"
      pure { op with text := "()" }
    else name
  let mut params ← commaList "(" ")" parameter
  if let some (ty, owner, readonly) := receiver then
    params := (⟨ty.site, "self"⟩, .borrow ty owner (!readonly) [] false) :: params
  let subject := short.map (·.1) <|> receiver.map (·.1)
  if product && !native && subject.isNone && (← peek).text == "of" then
    expect "of"
    expect "{"
    let arm ← commaList "(" ")" parameter
    expect "=>"
    let body ← block ops .ordinary
    expect "}"
    return ⟨kind, fn, arm, none, [], [], none, body, [], false, false, none, none, some params⟩
  expect "->"
  let single ← if ← accept "⊥" then pure (some ResultType.bottom)
    else if ← accept "own" then do
      expect "region"
      expect ":"
      pure (some (ResultType.region (← name)))
    else if ["ref", "ptr"].contains (← peek).text then do
      let nullable ← accept "ptr"
      unless nullable do expect "ref"
      let readonly ← accept "const"
      let ty ← name
      expect "in"
      let owner ← name
      pure (some (if nullable then .pointer ty owner (!readonly) else .borrow ty owner (!readonly)))
    else if (← peek).isName && (← peek).text != "void" then
      let byValue ← accept "val"
      let ty ← name
      if byValue then pure (some (.byValue ty))
      else pure (some (.named ty (← typeArguments)))
    else pure none
  let fields ← if single.isSome || (← accept "void") then pure [] else do
    let fields ← commaList "{" "}" do
      let label ← name
      expect ":"
      return (label, ← name)
    if fields.isEmpty then throw (fn.error "expected a nonempty structural result")
    pure fields
  let raises ← if ← accept "throws" then do pure (some (← name)) else pure none
  let mut clause ← binders
  if accessor && !(params.isEmpty && clause.isEmpty) then
    throw (fn.error "seed expects an accessor without inputs or binders")
  if native && (← peek).text != ";" then throw (fn.error "expected a bodyless C declaration")
  if (← peek).text == ";" || (inHead && (← peek).text == "}") then
    -- The bodyless renderer signature has no self input. Only the plain
    -- readonly form can use it without losing receiver access or arguments.
    if let some (ty, args, readonly) := short then
      unless readonly && args.isEmpty && kind == .procedure && fn.text != "()" && params.isEmpty do
        throw (ty.error "seed expects a plain const proc renderer requirement")
    return ⟨kind, fn, params, subject, clause, fields, single, [], [], !native, native, raises, none, none⟩
  if let some (ty, args, readonly) := short then
    let stored := fn.text == "()" || accessor
    if stored || (readonly && args.isEmpty) then
      let role : Token := ⟨ty.site, "(self)"⟩
      clause := .receiverOwner role :: clause
      let input := if stored then ParamType.borrow ty role (!readonly && !accessor) [] false
        else .readonlySelf ty role
      params := (⟨ty.site, "self"⟩, input) :: params
    else
      params := (⟨ty.site, "self"⟩, .lexical ty args (!readonly)) :: params
  expect "{"
  let mut body := []
  while (← peek).text != "}" && (fields.isEmpty || (← peek).text != "return") do
    body := (← statement ops (block ops)) :: body
    discard (accept ";")
  let mut results := []
  unless fields.isEmpty do
    expect "return"
    results ← deliveries ops
    discard (accept ";")
  expect "}"
  return ⟨kind, fn, params, subject, clause, fields, single, body.reverse, results, false, false, raises, none, none⟩

private def genericParameter : Parser (Token × GenericMode) := do
  if ← accept "view" then return (← name, .view)
  if ← accept "owner" then return (← name, .owner)
  let t ← name
  return (t, if ← accept "..." then .pack else .plain)

private def effects : Parser (List Token) := do
  expect "throwing"
  let mut xs := [← name]
  while ← accept "|" do xs := (← name) :: xs
  return xs.reverse

private def actionSpec : Parser ActionSpec := do
  expect "["
  let input ← if (← peek).text == "->" then pure none else pure (some (← name))
  let spread ← accept "..."
  expect "->"
  let result ← name
  expect "]"
  expect "with"
  let cap ← name
  let errors ← effects
  expect "in"
  return ⟨input, spread, result, cap, errors, ← name⟩

private def actionField : Parser (Token × ActionSpec) := do
  expect "action"
  let n ← name
  expect ":"
  return (n, ← actionSpec)

private def knowhow (ops : Vocabulary) : Parser Item := do
  let head ← identifier
  expect "["
  let abstractCap ← accept "cap"
  let arg ← name
  let roles ← if abstractCap then pure [] else typeArguments
  discard (accept ",")
  expect "]"
  let borrowed ← if roles.isEmpty then pure none else do
    let [role] := roles | throw (arg.error "seed supports one view owner in this pattern")
    let [.owner binder false] ← binders
      | throw (role.error "expected a single const owner binder on the implementation")
    unless role.text == binder.text do throw (role.error "expected the implementation owner")
    pure (some binder)
  expect "{"
  let visible ← accept "export"
  if !abstractCap && (← peek).text == "func" then
    discard pop
    let fn ← function ops .function (inHead := true)
    discard (accept ";")
    expect "}"
    if borrowed.isSome && fn.requirement then throw (fn.name.error "expected an implementation body")
    return .viewOperation head arg borrowed visible fn
  if borrowed.isSome then throw ((← peek).error "expected a view operation")
  unless visible do throw ((← peek).error "expected an exported operation")
  expect "proc"
  let op ← operatorName
  expect "("
  let x ← actionField
  expect ","
  let pass ← if ← accept "∃" then do
      expect "["
      expect "arg"
      let p ← name
      expect ","
      let a ← name
      expect "->"
      let dest ← name
      expect "]"
      pure (some (p, a, dest))
    else pure none
  let y ← actionField
  expect ")"
  expect "->"
  expect "action"
  let output ← actionSpec
  expect "∀"
  let params ← commaList "[" "]" genericParameter
  let operation := Operation.mk op [x, y] pass output params
  if abstractCap then
    expect "}"
    return .requirement head arg operation
  expect "{"
  expect "return"
  expect "make"
  let ty ← name
  let args ← commaList "(" ")" name
  expect "in"
  let owner ← name
  discard (accept ";")
  expect "}"
  expect "}"
  return .implementation head arg operation ty args owner

private def factory : Parser Item := do
  let ty ← name
  let inputs ← commaList "(" ")" actionField
  expect "->"
  expect "ref"
  expect ty.text
  let args ← commaList "[" "]" name
  expect "in"
  let owner ← name
  expect "∀"
  let params ← commaList "[" "]" genericParameter
  expect "{"
  let mut fields := []
  while !(← accept "}") do
    let label ← name
    expect "="
    fields := (label, ← name) :: fields
    discard (accept ";")
  return .factory ⟨ty, inputs, args, owner, params, fields.reverse⟩

private def application (ops : Vocabulary) : Parser Item := do
  let receiver ← name
  let args ← commaList "[" "]" name
  expect "."
  expect "("
  expect "("
  expect ")"
  expect ")"
  expect "("
  expect ")"
  expect "->"
  let result ← name
  let errors ← effects
  expect "{"
  let mut body := []
  while !(← accept "}") do
    body := (← statement ops (block ops)) :: body
    discard (accept ";")
  return .application ⟨receiver, args, result, errors, body.reverse⟩

private def familyName : Parser Token := do
  if (← peek).text == "(" then operatorName else name

private def typePattern : Parser TypePattern := do
  unless (← peek).text == "[" do return []
  commaList "[" "]" do
    if ← accept "(" then
      let a ← name
      expect "|"
      let b ← name
      expect ")"
      return (← name, .choice [a,b])
    if ← accept "bits" then return (← name, .bits)
    if ← accept "owner" then return (← name, .owner false)
    if ← accept "const" then
      expect "owner"
      return (← name, .owner true)
    let t ← name
    if ["ref", "val"].contains t.text then return (← name, .selected t)
    return (t, if ← accept "..." then .pack else .plain)

private def unionNames (keyword : String) : Parser (List Token) := do
  unless ← accept keyword do return []
  let mut names := [← name]
  while ← accept "|" do names := (← name) :: names
  return names.reverse

mutual
private partial def templateType : Parser TemplateType := do
  if ← accept "action" then return ← templateCallable .procedure
  if ← accept "func" then return ← templateCallable .function
  if ← accept "ref" then
    let readonly ← accept "const"
    let ty ← familyName
    let args ← typePattern
    expect "in"
    return .reference ty args false readonly (some (← name))
  return .value (← name) (← accept "...")

private partial def templateCallable (kind : CallableKind) : Parser TemplateType := do
  let args ← if kind == .function then commaList "(" ")" templateType else do
    expect "["
    let mut args := []
    if (← peek).text != "->" then
      args := [← templateType]
      while ← accept "," do args := (← templateType) :: args
    pure args.reverse
  expect "->"
  let result ← templateType
  if kind == .procedure then expect "]"
  let errors ← unionNames "throwing"
  let symbols ← unionNames "from"
  expect "in"
  return .callable kind args result errors symbols (← name)
end

private def templateInput : Parser (Token × TemplateType) := do
  if ← accept "action" then
    let n ← name
    expect ":"
    return (n, ← templateCallable .procedure)
  let fixed ← accept "const"
  let ref ← accept "ref"
  if fixed && !ref then throw ((← peek).error "expected a reference")
  let n ← name
  expect ":"
  if ref then
    let readonly ← accept "const"
    let ty ← name
    let owner ← if ← accept "in" then pure (some (← name)) else pure none
    return (n, .reference ty [] fixed readonly owner)
  return (n, ← templateType)

private def templateMethod (ops : Vocabulary) (kind : CallableKind) (short := false) : Parser Item := do
  let c ← get
  let explicit := (← peek).text == "(" && c.tokens[c.next+1]?.any (·.isName)
  if explicit then expect "("
  let readonly ← if explicit then accept "const" else pure short
  let n ← familyName
  let args ← typePattern
  let owner ← if explicit then do
      expect "in"
      let role ← name
      expect ")"
      pure (some role)
    else pure none
  if short || explicit then
    expect "."
    expect "("
    expect "("
    expect ")"
    expect ")"
  let inputs ← commaList "(" ")" templateInput
  expect "->"
  let result ← templateType
  let errors ← unionNames "throwing"
  let symbols ← unionNames "from"
  let params ← if ← accept "∀" then typePattern else pure []
  let sig := TemplateMethod.mk kind inputs result errors symbols params
  let head := if short || explicit then TemplateHead.method args readonly owner sig else .function sig
  expect "{"
  let start ← get
  let body ← if (← peek).text == "return" && start.tokens[start.next+1]?.any (·.text == "make") then do
      expect "return"
      expect "make"
      let ty ← familyName
      let applied ← typePattern
      let actuals ← if (← peek).text == "(" then do
          pure (some (← commaList "(" ")" (expression ops (inList := true))))
        else pure none
      expect "in"
      let role ← name
      let fields ← if actuals.isNone then recordFields ops else pure []
      pure (TemplateBody.construct ty applied actuals role fields)
    else if (← peek).text == "(" || start.tokens[start.next+1]?.any (·.text == "=") then do
      let mut writes := []
      while (← peek).text != "}" do
        let grouped ← accept "("
        let field ← name
        let rhs ← if ← accept "=" then do pure (Initializer.bind (← expression ops)) else do
          expect "<-"
          pure (Initializer.transfer (← expression ops))
        if grouped then
          expect ")"
          expect ":"
          expect "void"
        writes := (field, rhs) :: writes
        discard (accept ";")
      pure (.initialize writes.reverse)
    else do
      let mut stmts := []
      while (← peek).text != "}" do
        stmts := (← statement ops (block ops)) :: stmts
        discard (accept ";")
      pure (.commands stmts.reverse)
  expect "}"
  return .template n head body

-- Inspect the current declaration head only. The cursor still belongs to
-- the single body reader and no parsed declaration is retried.
private def ahead (stop : List String) (offset := 0) : Parser (List String) := do
  let c ← get
  let mut i := c.next + offset
  let mut result := []
  while let some t := c.tokens[i]? do
    if t.text.isEmpty || stop.contains t.text then break
    result := t.text :: result
    i := i + 1
  return result.reverse

private def templateData (ty : Token) : Parser Item := do
  let args ← typePattern
  let fields ← commaList "{" "}" templateInput
  return .template ty (.data args fields) .fields

-- The name between functor and ( distinguishes a declaration both here
-- and immediately after a standalone publication such as "export func".
private def functorHead? (tokens : Array Token) (start : Nat) : Option (FunctorHead Token) := do
  let first ← tokens[start]?
  let qualified := first.isName && tokens[start+1]?.any (·.text == "::")
  let keyword := start + (if qualified then 2 else 0)
  guard (tokens[keyword]?.any (·.text == "functor") &&
         tokens[keyword+1]?.any Token.isName &&
         tokens[keyword+2]?.any (·.text == "("))
  return if qualified then .qualified first else .plain

-- Keep an applied call operator on the template path. A plain
-- receiver can introduce either a named method or the call operator.
private def namedReceiver (c : Cursor) : Bool := Id.run do
  let start := c.next + if c.tokens[c.next]?.any (·.text == "const") then 1 else 0
  unless c.tokens[start]?.any (fun t => t.text == "func" || t.text == "proc") &&
      c.tokens[start+1]?.any Token.isName do return false
  let mut i := start + 2
  if c.tokens[i]?.any (·.text == "[") then
    i := i + 1
    while c.tokens[i]?.any (fun t => t.isName || t.text == ",") do
      i := i + 1
    unless c.tokens[i]?.any (·.text == "]") do return false
    i := i + 1
  unless c.tokens[i]?.any (·.text == ".") do return false
  if i == start + 2 && c.tokens[i+1]?.any (·.text == "(") then return true
  return c.tokens[i+1]?.any Token.isName && c.tokens[i+2]?.any (·.text == "(")

-- Before a colon, even ref, ptr and const are field names.
private def storedField : Parser (Token × FieldMode) := do
  let first ← identifier
  let fixed := first.text == "const" && (← peek).text != ":"
  let marker ← if fixed then identifier else pure first
  if marker.text == "val" || (← peek).text == ":" then
    let label ← if (← peek).text == ":" then pure marker else identifier
    expect ":"
    let readonly ← accept "const"
    -- An inline field has only one payload. Either qualifier restricts it.
    return (label, .bits (!fixed && !readonly))
  unless marker.text == "ref" || marker.text == "ptr" do
    throw (marker.error "expected ref or ptr")
  let label ← identifier
  expect ":"
  let readonly ← accept "const"
  return (label, .edge { fixed, nullable := marker.text == "ptr", writable := !readonly })

private def referenceContract : Parser ReferenceContract := do
  expect ":"
  let readonly ← accept "const"
  let ty ← typeName
  expect "in"
  let role ← identifier
  let [.owner binder allocates] ← binders | throw (role.error "expected one owner binder")
  unless role.text == binder.text do throw (role.error "unbound reference owner")
  return ⟨ty, !readonly, allocates⟩

private def procedureSymbol (sym : Token) : Parser Item := do
  let params ← commaList "(" ")" parameter
  expect "->"
  let result ← typeName
  return .procSymbol sym params result (← binders)

private def declaration (ops : Vocabulary) (published : Bool) : Parser Item := do
  let cursor ← get
  if let some head := functorHead? cursor.tokens cursor.next then
    let kind ← match head with
      | .plain => pure CallableKind.function
      | .qualified cap => do
        expect cap.text
        expect "::"
        pure .procedure
    expect "functor"
    let ty ← peek
    unless ty.isTypeName do
      throw (ty.error "expected a type name")
    let fn ← function ops kind
    if fn.requirement then throw (fn.name.error "seed expects a stateless rule with a body")
    return .function { fn with rule := some head }
  if published && (← peek).text == "(" then
    let op ← operatorName
    unless (ops.lookup op.text).any (·.family.isSome) do
      throw (op.error "expected a selected catalog operator")
    return .publication op
  if published && (← peek).isName then
    let next := cursor.next + 1
    if cursor.tokens[next]?.any (fun t => t.text.isEmpty || t.text == ";") ||
        (functorHead? cursor.tokens next).isSome then
      return .publication (← name)
  if (← peek).text == "handle" && cursor.tokens[cursor.next+1]?.any (·.text == "type") then
    discard pop
    expect "type"
    return .handleType (← name)
  if ← accept "knowhow" then return ← knowhow ops
  if ← accept "cap" then
    let n ← identifier
    if (← peek).text == ";" then return .cap n none []
    let parent ← if ← accept "extends" then do
      let p ← identifier
      if (← accept ",") && (← peek).text != "{" then
        throw ((← peek).error "seed supports one super-cap")
      pure (some p)
    else pure none
    let members ← commaList "{" "}" do
      let visible ← accept "export"
      if ← accept "val" then
        let sym ← symbolName
        expect ":"
        return (sym, visible, CapContract.bits (← typeName))
      if ← accept "ref" then
        let sym ← symbolName
        return (sym, visible, CapContract.reference (← referenceContract))
      if ← accept "view" then
        let sym ← symbolName
        expect ":"
        let ty ← name
        let roles ← typeArguments
        let owners ← (← binders).mapM fun
          | .owner n alloc => pure (n, alloc)
          | _ => throw (ty.error "expected owner roles")
        return (sym, visible, CapContract.lexical ty roles owners)
      expect "here"
      let sym ← symbolName
      expect "("
      expect ")"
      expect "->"
      expect "⊥"
      return (sym, visible, CapContract.exit)
    return .cap n parent members
  let bodyHead := (← peek).text == "proc" && cursor.tokens[cursor.next+3]?.any (·.text == "(")
  if published && !bodyHead then
    if let some kind ← symbolMarker then return .symbolMark (← symbolName) kind
  -- Parsing.cod publishes an ordinary name with "export symbol".
  let explicitBits := (← peek).text == "val"
  let marker := cursor.next + if explicitBits then 1 else 0
  if cursor.tokens[marker]?.any (·.text == "symbol") &&
      cursor.tokens[marker+1]?.any (·.text == "@") then
    if explicitBits then discard pop
    expect "symbol"
    let symbol ← symbolName
    expect ":"
    let tail ← get
    if !explicitBits && (← peek).text == "own" && tail.tokens[tail.next+1]?.any (·.text == "handle") then
      discard pop
      discard pop
      return .handleSymbol symbol (← typeName)
    if !explicitBits && (← peek).text == "proc" && tail.tokens[tail.next+1]?.any (·.text == "(") then
      discard pop
      return ← procedureSymbol symbol
    return .bitsSymbol symbol (← typeName)
  if ← accept "ref" then
    expect "symbol"
    let symbol ← symbolName
    return .refSymbol symbol (← referenceContract)
  if namedReceiver cursor then
    let readonly ← accept "const"
    let kind := if (← pop).text == "func" then CallableKind.function else .procedure
    return .function (← function ops kind (some readonly))
  if ← accept "const" then
    if ← accept "func" then
      let c ← get
      if c.tokens[c.next+1]?.any (·.text == ".") && c.tokens[c.next+2]?.any (·.text == "@") then
        return .function (← function ops .function (some true))
      return ← templateMethod ops .function true
    expect "proc"
    let c ← get
    if (← peek).text == "(" then return ← templateMethod ops .procedure true
    if c.tokens[c.next+1]?.any (·.text == "[") then
      if (← ahead ["{"]).contains "from" then return ← templateMethod ops .procedure true
      return ← application ops
    return .function (← function ops .procedure (some true))
  if ← accept "func" then
    if ← accept "\"C\"" then
      let ty ← name
      expect "("
      expect ")"
      let failure ← if ← accept "throws" then do pure (some (← name)) else pure none
      unless (← peek).text == ";" do throw (ty.error "expected a native handle constructor")
      return .acquire ty failure
    let c ← get
    if (← peek).text == "(" then
      if let some op := c.tokens[c.next+1]? then
        if ["+", "-"].contains op.text then
          let some fixity := ops.lookup op.text | throw (op.error "expected a selected or declared fixity")
          if fixity.family.isSome then return .function (← function ops .function (symbolic := true))
      if c.tokens[c.next+1]?.any (fun t => !t.isName) ||
          (← ahead [")"]).contains "[" then return ← templateMethod ops .function
    else
      let result := (← ahead ["{", ";", "∀"]).dropWhile (· != "->")
      if result.take 2 == ["->", "ref"] && result[3]? == some "[" then
        return ← templateMethod ops .function
    return .function (← function ops .function (product := true))
  if ← accept "proc" then
    let c ← get
    if (← peek).text == "symbol" && c.tokens[c.next+1]?.any (·.text == "@") then
      discard pop
      return ← procedureSymbol (← symbolName)
    if (← peek).text == "(" && c.tokens[c.next+1]?.any (fun t => !t.isName) then
      return ← templateMethod ops .procedure
    if c.tokens[c.next+2]?.any (·.text == "action") &&
        c.tokens[c.next+3]?.any (·.isName) && c.tokens[c.next+4]?.any (·.text == ":") then
      let header ← ahead ["{", ";", "∀"]
      if header.contains "throwing" then
        if header.contains "with" then return ← factory
        return ← templateMethod ops .procedure
    return .function (← function ops .procedure)
  if ← accept "view" then
    let n ← typeName
    let roles ← optionalArguments (expect "owner" *> name) "expected a view owner"
    let components ← commaList "{" "}" do
      if ← accept "val" then
        let slot ← name
        expect ":"
        return ViewField.bits slot (← name)
      expect "const"
      expect "ref"
      return ViewField.fixed (← pointerPattern)
    return .lexical n roles components
  if ← accept "region" then
    let n ← name
    let roots ← commaList "{" "}" do
      let (label, mode) ← storedField
      unless mode matches .edge { nullable := false, .. } do
        throw (label.error "expected a reference root")
      return (label, mode, ← name)
    return .region n roots
  if ← accept "array" then
    let n ← name
    expect "["
    let axis ← name
    expect "]"
    expect ":"
    return .array n axis (← name)
  if ← accept "enum" then
    let n ← typeName
    expect ":"
    expect "UInt8"
    return .enumeration n (← commaList "{" "}" identifier)
  if ← accept "type" then
    let n ← typeName
    if (← peek).text == ";" then return .contract n none
    if (← peek).text == "[" then
      let [parameter] ← commaList "[" "]" typeName
        | throw (n.error "seed expects one abstract type parameter")
      unless (← peek).text == ";" do throw ((← peek).error "expected ';' after abstract type")
      return .contract n (some parameter)
    if ← accept "=:" then
      return .brand n (← typeName)
    expect "="
    return .synonym n (← typeName) (← typeArguments)
  if ← accept "data" then
    let n ← if (← peek).text == "(" then do
        let op ← operatorName
        unless (← peek).text == "[" do throw ((← peek).error "expected a type parameter list")
        pure op
      else typeName
    if (← peek).text == "[" then
      let args ← ahead ["]"]
      if args.any (fun t => ["(","val","ref","proc","func"].contains t) then return ← templateData n
      if args.contains "owner" && args.length > 3 then
        let field ← ahead [",", "}"] (args.length + 1)
        unless field.contains "with" do return ← templateData n
    if ← accept "=" then
      let mut variants := []
      repeat
        let ctor ← name
        let fields ← commaList "{" "}" do
          let cursor ← get
          if (← peek).text == "const" && cursor.tokens[cursor.next + 1]?.any (·.text == "ref") then
            expect "const"
            expect "ref"
            let label ← name
            expect ":"
            expect "const"
            return (label, SumField.loan (← name))
          let label ← name
          expect ":"
          return (label, SumField.value (← name))
        variants := (ctor, fields) :: variants
        unless ← accept "|" do break
      return .sum n variants.reverse
    let mut parameters := []
    let mut role := none
    if (← peek).text == "[" then
      let entries ← commaList "[" "]" do
        let (t, mode) ← genericParameter
        let prior ← if ← accept "=" then pure (some (← name)) else pure none
        return (t, mode, prior)
      if entries.isEmpty then throw (n.error "expected a type parameter")
      if let [(o, .owner, none)] := entries then role := some o
      else if entries.any (·.2.1 != .plain) then
        if entries.any (·.2.2.isSome) then throw (n.error "unsupported receiver defaults")
        return .receiver n (entries.map fun (t,m,_) => (t,m)) (← commaList "{" "}" actionField)
      else parameters := entries.map fun (t,_,prior) => (t,prior)
    let parent ← if ← accept "<:" then pure (some (← name)) else pure none
    if let some contract := parent then
      unless parameters.isEmpty do throw (n.error "unsupported generic conformance")
      if (← peek).text == ";" then return .conformance n contract
    let fields ← commaList "{" "}" do
      if let some (label, .action input result cap owner) ← actionParameter? then
        unless role.any (·.text == owner.text) do throw (owner.error "expected the record owner")
        return (label, FieldMode.action input cap, result, [])
      let (label, mode) ← storedField
      let ty ← name
      let args ← typeArguments
      if parameters.isEmpty && !args.isEmpty then throw (ty.error "unsupported applied field")
      return (label, mode, ty, args)
    if !parameters.isEmpty then return .schema n parameters fields
    return .record n parent role.isSome (fields.map fun (label, mode, ty, _) => (label, mode, ty))
  if published then return .publication (← name)
  throw ((← peek).error "unsupported seed declaration")

private def libraryBody (ops : Vocabulary) : Parser (List Declaration × List Command) := do
  let mut items := []
  let mut initializers := []
  while !(← peek).text.isEmpty do
    discard (accept "\"\"\"")
    let head ← peek
    let cursor ← get
    -- An ordinary niladic call can have a contextual name such as symbol.
    if head.isIdentifier && cursor.tokens[cursor.next+1]?.any (·.text == "(") &&
        cursor.tokens[cursor.next+2]?.any (·.text == ")") then
      let cmd ← statement ops (block ops)
      unless cmd matches .invoke none _ [] none | .discardCall _ [] none do
        throw (head.error "seed expects a niladic call in a module initializer")
      initializers := cmd :: initializers
    else if head.text == "val" && cursor.tokens[cursor.next+1]?.any (·.isIdentifier) &&
        cursor.tokens[cursor.next+2]?.any (·.text == "<-") then
      initializers := (← statement ops (block ops)) :: initializers
    else
      let published ← accept "export"
      items := ⟨published, ← declaration ops published⟩ :: items
    discard (accept ";")
  return (items.reverse, initializers.reverse)

private def commands (ops : Vocabulary) : Parser (List Command) := do
  let mut cmds := []
  while !(← peek).text.isEmpty do
    cmds := (← statement ops (block ops)) :: cmds
    discard (accept ";")
  return cmds.reverse

abbrev Load (σ : Type) := ExceptT String (StateT σ BaseIO)

private def readHeader (file : String) (bytes : ByteArray) (loose : Option String) :
    Except String ((Vocabulary × List Selection) × Cursor) := do
  header.run (← start file bytes loose)

-- Retain the public spelling before resolution lowers builtins and file uses
-- differently. The same marks apply to a library and an executable entry.
private def exportImports (selections : List Selection) : List Token :=
  selections.flatMap fun selection =>
    if selection.mode == .exportImport then selection.names.map (·.binding) else []

-- Dependency resolution can see the selections. Only the reader keeps the
-- token position that follows them, and runs the body with the answer.
def library (file : String) (bytes : ByteArray) (loose : Option String)
    (resolve : List Selection → Load σ (Fixities × α)) :
    Load σ (Vocabulary × Fixities × α × List Declaration × List Command) := do
  let ((declared, selections), rest) ← ofExcept (readHeader file bytes loose)
  let (ops, inputs) ← resolve selections
  for (key, op) in declared do
    if (ops.bare.lookup key).isSome then throw (op.token.error "cannot redeclare a selected fixity")
  let (items, initializers) ← ofExcept ((libraryBody (declared ++ ops.bare)).run' rest)
  let marks := (exportImports selections).map fun t => Declaration.mk true (.publication t)
  return (declared, ops, inputs, marks ++ items, initializers)

def entry (file : String) (bytes : ByteArray) (loose : Option String)
    (resolve : List Selection → Load σ (Fixities × α)) : Load σ (α × List Token × List Command) := do
  let ((declared, selections), rest) ← ofExcept (readHeader file bytes loose)
  let (ops, inputs) ← resolve selections
  if let (_, op) :: _ := declared then throw (op.token.error "entry cannot declare fixities")
  return (inputs, exportImports selections, ← ofExcept ((commands ops.bare).run' rest))

def catalog (file : String) (bytes : ByteArray) : Except String Vocabulary := do
  vocabulary.run' (← start file bytes)

end Read
end Seed
