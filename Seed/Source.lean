import Std

namespace Seed

/-- In a loose invocation all paths are logical names under the same source root. -/
structure Site where
  file : String
  offset : Nat := 0
  line : Nat := 1
  start : Nat := 0
  deriving Inhabited

def Site.describe (s : Site) : String :=
  s!"{s.file}:{s.line}:{s.offset - s.start + 1}"

structure Token where
  site : Site
  text : String
  deriving Inhabited

def Token.error (t : Token) (msg : String) : String :=
  let found := if t.text.isEmpty then "end of file" else s!"'{t.text}'"
  s!"{t.site.describe}: {msg}, found {found}"

inductive Operator where
  | add | sub | div | lt | le | eq
  deriving Inhabited, BEq

end Seed
