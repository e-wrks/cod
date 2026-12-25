import Seed.Code

namespace Seed.Emit

private def scalar : U64 → String
  | .literal n => s!"UINT64_C({n})"
  | .parameter i => s!"p{i}"
  | .temporary i => s!"v{i}"
  | .field call i => s!"v{call}.f{i}"

private def arithmetic (site : Site) (i : Nat) (a b : U64) (add : Bool) : String :=
  let x := scalar a
  let y := scalar b
  let op := if add then "+" else "-"
  let fails := if add then s!"{x} > UINT64_MAX - {y}" else s!"{x} < {y}"
  -- C11 replaces trigraphs before it recognizes string literals.
  let location := ((site.describe.replace "\\" "\\\\").replace "\"" "\\\"").replace "?" "\\?"
  s!"    if ({fails}) \{\n" ++
  s!"        fputs(\"{location}: UInt64 {op} out of range\\n\", stderr);\n" ++
   "        exit(EXIT_FAILURE);\n    }\n" ++
  s!"    uint64_t v{i} = {x} {op} {y};\n"

private def steps (ops : Array Step) : String := Id.run do
  let mut code := ""
  for op in ops, i in [:ops.size] do
    code := code ++ match op with
      | .add s a b => arithmetic s i a b true
      | .subtract s a b => arithmetic s i a b false
      | .invoke fn args =>
        let actuals := String.intercalate ", " (args.map scalar)
        s!"    result{fn.index} v{i} = call{fn.index}({actuals});\n"
      | .print v => s!"    if (printf(\"%\" PRIu64 \"\\n\", {scalar v}) < 0) return EXIT_FAILURE;\n"
  return code

private def definition (fn : Definition) : String :=
  let n := fn.signature.link.index
  let params := (List.range fn.signature.arity).map fun i => s!"uint64_t p{i}"
  let args := if params.isEmpty then "void" else String.intercalate ", " params
  let fields := fn.outputs.zipIdx.map fun (_, i) => s!"    uint64_t f{i};\n"
  let outputs := String.intercalate ", " (fn.outputs.map scalar)
  "typedef struct {\n" ++ String.join fields ++ s!"} result{n};\n\n" ++
  s!"static result{n} call{n}({args}) \{\n" ++ steps fn.steps ++
  s!"    return (result{n})\{ {outputs} };\n" ++ "}\n\n"

def program (p : Program) : String :=
  "#include <inttypes.h>\n#include <stdio.h>\n#include <stdlib.h>\n\n" ++
  String.join (p.definitions.map definition) ++
  "int main(void) {\n" ++ steps p.entry ++
  "    return fflush(stdout) == 0 ? EXIT_SUCCESS : EXIT_FAILURE;\n}\n"

end Seed.Emit
