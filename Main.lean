import Seed.Read
import Seed.Form
import Seed.Emit

open Seed

private abbrev Load := ExceptT String IO

private def readSource (file : System.FilePath) (logical : String) : Load Cursor := do
  let bytes ← IO.FS.readBinFile file
  ofExcept (Read.start logical bytes)

private def parse (cursor : Cursor) (p : Read.Parser α) : Load α := do
  return (← ofExcept (p.run cursor)).1

private def selectOperators (catalog : Vocabulary) (uses : List Selection) :
    Except String Vocabulary := do
  let mut selected := []
  for s in uses do
    if s.path.text != "cod/operators" then
      throw (s.path.error "seed libraries can currently select only cod/operators")
    for name in s.names do
      let some op := catalog.lookup name.text | throw (name.error "no defining fixity")
      selected := (name.text, op) :: selected
  return selected

private def sourceName (file : String) : Bool :=
  file.endsWith ".cod" && (file.splitOn "/").all fun part =>
    !part.isEmpty && part != "." && part != ".."

private def translate (root entry : String) : Load Program := do
  unless sourceName entry && (entry.splitOn "/").getLast? == some "__main__.cod" do
    throw "expected a logical __main__.cod path under the source root"
  let file := fun (logical : String) => System.FilePath.mk root / logical
  let source ← readSource (file entry) entry
  let (uses, body) ← ofExcept (Read.header.run source)
  let needsOps := fun (s : Selection) => s.path.text == "cod/operators"
  let (operators, selections) := uses.partition needsOps
  let mut leaves := []
  let mut reached := []
  for s in selections do
    let path := s.path.text
    if reached.contains path then continue
    unless sourceName path && (path.splitOn "/").getLast? != some "__main__.cod" do
      throw (s.path.error "expected a logical library .cod path")
    let lib ← readSource (file path) path
    let (imports, rest) ← ofExcept (Read.header.run lib)
    let names := (selections.filter (·.path.text == path)).flatMap (·.names)
    leaves := (imports, rest, names) :: leaves
    reached := path :: reached
  -- Read the shared intrinsic declarations once, only when a header requests them.
  let catalog ← if !operators.isEmpty || leaves.any (fun leaf => leaf.1.any needsOps) then do
      let logical := "cod/operators/__modu__.cod"
      if ← (file logical).pathExists then
        throw "seed cannot use a project replacement for cod/operators"
      parse (← readSource (file ("bundled/" ++ logical)) logical) Read.vocabulary
    else pure []
  let libraries ← leaves.reverse.mapM fun (imports, rest, names) => do
    let localOps ← ofExcept (selectOperators catalog imports)
    let fns ← parse rest (Read.functions localOps)
    return Form.Library.mk fns names
  let ops ← ofExcept (selectOperators catalog operators)
  let cmds ← parse body (Read.commands ops)
  ofExcept (Form.translate libraries cmds)

private def prepare (args : List String) : IO (Except String Program) := do
  let [root, entry] := args
    | return .error "usage: cod-lean ROOT path/to/__main__.cod"
  try
    (translate root entry).run
  catch e =>
    return .error e.toString

def main (args : List String) : IO UInt32 := do
  let result ← prepare args
  -- Delivery may fail after a prefix has reached the stream. Never report it again.
  try
    match result with
    | .ok program =>
      let out ← IO.getStdout
      out.putStr (Emit.program program)
      out.flush
      return 0
    | .error msg =>
      let err ← IO.getStderr
      err.putStrLn msg
      err.flush
      return 1
  catch _ =>
    return 74
