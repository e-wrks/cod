import Seed.Read
import Seed.Form
import Seed.Emit

open Seed

private structure Source where
  root : System.FilePath
  logical : String
  deriving BEq

private def Source.file (s : Source) := s.root / s.logical

-- Qualify locations before scanning. Relative selection still uses the
-- original logical filename, even for a project containing bundled/.
private def Source.displayName (s : Source) (project : System.FilePath) : String :=
  if s.root != project then "bundled/" ++ s.logical
  else if s.logical.startsWith "bundled/" || s.logical.startsWith "project/" then
    "project/" ++ s.logical
  else s.logical

-- Only the loose compilation root has an adhoc identity. Neither a
-- bundled source nor a staged package acquires it by path qualification.
private def Source.looseName (s : Source) (project : System.FilePath) : Option String :=
  if s.root == project && !s.logical.startsWith ".cod/packages/" then some s.logical else none

private structure Plan where
  catalog : Option Vocabulary := none
  fixities : Array Fixities := #[]
  completed : List (Source × Nat) := []
  libraries : Array Form.Library := #[]

private abbrev Load := Read.Load Plan

private def input (work : IO α) : Load α := do
  ofExcept ((← work.toBaseIO).mapError toString)

private def bytes (src : Source) : Load ByteArray :=
  input (IO.FS.readBinFile src.file)

private def sourceName (file : String) : Bool :=
  file.endsWith ".cod" && (file.splitOn "/").all fun part =>
    !part.isEmpty && part != "." && part != ".."

-- A missing directory entry permits another candidate. A final link
-- occupies that entry, so a failure following it must propagate.
private def present (file : System.FilePath) : IO Bool := do
  let entry ← try file.symlinkMetadata catch e =>
    if let .noFileOrDirectory .. := e then return false
    throw e
  let info ← if entry.type == .symlink then file.metadata else pure entry
  unless info.type == .file do throw (IO.userError s!"not a regular source file: {file}")
  return true

private def operatorEntry := "cod/operators/__modu__.cod"

-- Reserve individual builtin modules, including the definition of Eq.
-- A project may provide unrelated files in the same namespaces.
private def builtinModule (file : String) : Bool :=
  file == operatorEntry || file == "cod/operators/Vocabulary.cod" ||
  file == "cod/lang/__modu__.cod" || file == "ordering/Scalar.cod" ||
  file == "os/__modu__.cod" || file == "runtime/__modu__.cod"

private def resolve (root : System.FilePath) (caller : Source) (path : Token) : Load Source := do
  let relative := path.text.startsWith "./"
  let (baseDir, name) ← if relative then do
    let dir := (caller.logical.splitOn "/").dropLast
    let (up, rest) := ((path.text.drop 2).toString.splitOn "/").span (· == "..")
    if up.length > dir.length || rest.isEmpty then
      throw (path.error "expected a library file or namespace")
    pure (dir.take (dir.length - up.length), String.intercalate "/" rest)
  else pure ([], path.text)
  let logical := if name.endsWith ".cod" then name else name ++ "/__modu__.cod"
  unless sourceName logical && (logical.splitOn "/").getLast? != some "__main__.cod" do
    throw (path.error "expected a library file or namespace")
  let file := String.intercalate "/" (baseDir ++ [logical])
  let project : Source := ⟨root, file⟩
  let distributed : Source := ⟨root / "bundled", file⟩
  -- A relative selection stays in its source root. It cannot settle a
  -- later ordinary request, even if this read has already completed.
  if relative && caller.root != root then
    if builtinModule caller.logical != builtinModule file then
      throw s!"{path.site.describe}: relative request crosses the builtin package boundary: {file}"
    return distributed
  let localFile ← input (present project.file)
  if builtinModule file then
    if localFile then
      throw s!"{path.site.describe}: project/{file} conflicts with builtin {file}"
    unless relative do return distributed
  if relative then return project
  if ← input (present distributed.file) then
    if localFile then
      throw s!"{path.site.describe}: conflicting providers of {file}: project/{file} and bundled/{file}"
    return distributed
  return project

private def operators (root : System.FilePath) (src : Source) : Load Vocabulary := do
  if let some ops := (← get).catalog then return ops
  let ops ← ofExcept (Read.catalog (src.displayName root) (← bytes src))
  modify fun s => { s with catalog := some ops }
  return ops

private def publication (declared : Vocabulary) (selected : Fixities)
    (items : List Declaration) : Except String Fixities := do
  for (key, op) in declared do
    unless items.any (fun d => match d.item with
      | .template name (.function _) _ => name.text == key
      | .requirement _ _ method => method.name.text == key
      | _ => false) do throw (op.token.error "fixity needs a locally defined family")
  let mut surface : Fixities := {}
  for d in items do
    if !d.published then continue
    match d.item with
    | .requirement name _ method =>
      let some op := declared.lookup method.name.text | throw (method.name.error "missing defining fixity")
      surface := ⟨(method.name.text,op) :: surface.bare, (name.text,method.name.text,op) :: surface.heads⟩
    | .implementation name _ method .. =>
      let some (key, op) := selected.heads.lookup name.text | throw (name.error "missing head fixity")
      if key != method.name.text then throw (method.name.error "different operation")
      surface := ⟨(key,op) :: surface.bare, (name.text,key,op) :: surface.heads⟩
    | .template name (.function _) _ =>
      if let some op := declared.lookup name.text then
        surface := {surface with bare := (name.text, op) :: surface.bare}
    | .function fn =>
      if let some op := selected.bare.lookup fn.name.text then
        surface := { surface with bare := (fn.name.text,op) :: surface.bare }
    | .publication name =>
      if let some op := selected.bare.lookup name.text then
        surface := { surface with bare := (name.text,op) :: surface.bare }
      if let some head := selected.heads.lookup name.text then
        surface := { surface with heads := (name.text,head) :: surface.heads }
    | _ => pure ()
  return surface

/-- Schedule each selected source once. Only completed publication steps can be
    dependencies. The source lookup table stays here, outside world formation. -/
private partial def dependencies (root : System.FilePath) (caller : Source)
    (active : List Source) (selections : List Selection) :
    Load (Fixities × List Form.Use) := do
  let mut ops := []
  let mut heads := []
  let mut uses := []
  for s in selections do
    if s.path.text == "std:io" then
      uses := Form.Use.output s.names :: uses
      continue
    if s.path.text == "std:exceptions" then
      uses := Form.Use.exceptions s.names :: uses
      continue
    if s.path.text == "std:text-storage" then
      uses := Form.Use.textStorage s.names :: uses
      continue
    let src ← resolve root caller s.path
    if src.root != root && src.logical == operatorEntry then
      let catalog ← operators root src
      for item in s.names do
        let name := item.name
        let some op := catalog.lookup name.text | throw (name.error "no defining fixity")
        let some family := op.family | throw (name.error "expected a catalog family")
        uses := Form.Use.catalog item family s.mode :: uses
        ops := (name.text, op) :: ops
      continue
    if active.contains src then throw (s.path.error "seed does not yet support declaration cycles")
    let step ← match (← get).completed.lookup src with
      | some i => pure i
      | none => do
        let (declared, vocab, inputs, items, initializers) ← Read.library (src.displayName root) (← bytes src)
          (src.looseName root) (dependencies root src (src :: active))
        let published ← ofExcept (publication declared vocab items)
        let intrinsic : Form.Intrinsics :=
          if src.root == root then .none
          else match src.logical with
            | "os/__modu__.cod" => .host
            | "cod/lang/__modu__.cod" => .language
            | _ => .none
        let lib := Form.Library.mk inputs items initializers intrinsic
        let i := (← get).libraries.size
        modify fun p => { p with
          libraries := p.libraries.push lib, fixities := p.fixities.push published,
          completed := (src, i) :: p.completed }
        pure i
    -- A written relative request can climb into a different namespace.
    -- Authority belongs to this use, even on a previously completed file.
    let parts := caller.logical.splitOn "/"
    let parent := s.path.text.startsWith "./" && caller.root == src.root &&
      parts.getLast? == some "__modu__.cod" &&
      parts.dropLast.isPrefixOf (src.logical.splitOn "/").dropLast
    uses := Form.Use.earlier step s.names s.mode parent :: uses
    -- The dependency still contributes a publication, never a local fixity.
    if s.mode == .exportFrom then continue
    let some exported := (← get).fixities[step]? | throw (s.path.error "missing operator surface")
    for item in s.names do
      if let some op := exported.bare.lookup item.name.text then ops := (item.name.text,op) :: ops
      if let some head := exported.heads.lookup item.name.text then heads := (item.name.text,head) :: heads
  return (⟨ops, heads⟩, uses.reverse)

private def translate (root : System.FilePath) (entry : String) : Load Program := do
  unless sourceName entry && (entry.splitOn "/").getLast? == some "__main__.cod" do
    throw "expected a logical __main__.cod path under the source root"
  let src : Source := ⟨root, entry⟩
  let (uses, marks, commands) ← Read.entry (src.displayName root) (← bytes src)
    (src.looseName root) (dependencies root src [])
  ofExcept (Form.translate (← get).libraries uses marks commands)

private def prepare (args : List String) : IO (Except String Program) := do
  let [root, entry] := args
    | return .error "usage: cod-lean ROOT path/to/__main__.cod"
  return (← (translate root entry).run.run {}).1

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
