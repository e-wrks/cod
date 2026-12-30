import Std
import Seed.CharacterData

namespace Seed

/-- Use the stable display spelling for diagnostics. Resolution keeps its own root-relative name. -/
structure Site where
  file : String
  offset : Nat := 0
  line : Nat := 1
  start : Nat := 0
  /-- Root-relative spelling of a loose source. The display name may be qualified. -/
  loose : Option String := none
  deriving Inhabited

def Site.describe (s : Site) : String :=
  s!"{s.file}:{s.line}:{s.offset - s.start + 1}"

structure Token where
  site : Site
  text : String
  deriving Inhabited

def wordStart (c : Char) : Bool := characterClass c == 2

def Token.isName (t : Token) : Bool :=
  t.text.front?.any wordStart

def Token.isIdentifier (t : Token) : Bool :=
  t.isName && ![
    "while", "knowhow", "make", "init", "and", "or", "not",
    "is", "in", "isa", "if", "else", "for", "case",
    "of", "return", "assert", "try", "catch", "finally", "throw",
    "rethrow", "defer", "where", "forall", "true", "false", "null",
    "val", "ref", "ptr", "const", "owner", "view", "action",
    "func", "proc", "cap", "by", "as", "from"
  ].contains t.text

def Token.error (t : Token) (msg : String) : String :=
  let found := if t.text.isEmpty then "end of file" else s!"'{t.text}'"
  s!"{t.site.describe}: {msg}, found {found}"

inductive CallableKind where
  | function | procedure
  deriving BEq, Inhabited

inductive Operator where
  | add | sub | mul | div | rem | lt | le | gt | ge | eq
  deriving Inhabited, BEq

end Seed
