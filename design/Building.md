# Building and running a program

[Decision index](README.md) · [First production milestone](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#first-production-milestone)

A developer edits a billing program and wants the new rate immediately. A colleague needs an executable they can run tomorrow. Both start with the [same selected sources](Packages.md).

```cod
using "billing" { rate }
symbol from "std:io" @print
behave @print(rate())
```

## One compiler, two entries

| Command | With `rate()` returning 42 | If compilation fails |
| --- | --- | --- |
| `cod` | Compile for this host and run immediately. Print 42 once. Leave installed executables alone. | Never launch a previous build. |
| `cfe` | Save the executable. Print nothing from the program during the build. A later launch prints 42 once. | Preserve the previous executable. |

Both commands finish [diagnostic delivery](Diagnostics.md#delivery) before launch or publication. A failed write or final flush stops the command with status 74 even when compilation succeeded.

Build both entries from the start. Keep inputs, diagnostics and outputs explicit for later interactive use. Only `cfe` will offer cross-builds as targets become available. There is no `cfe --run`.

The [production plan](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#two-commands-from-the-first-milestone) targets experimental `cfe` availability in the first release and formal support in 2.0.

Plan for the [production distribution](https://github.com/e-wrks/cod-lang/blob/main/README.md#toolchain-distribution-and-editor-integrations) with [LLVM components managed by `codup`](https://github.com/complyue/cod-project/blob/c58a5efd025d03b26c21a077c28f0a9cabdac35a/AGENTS.md#compiler-design-target). User-selectable performance tuning belongs to `cfe`. Let actual package and formatting needs drive `codp` and `ffe`.

Start both entries with [verified LLVM bitcode and matching Clang at `-O1`](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#two-commands-from-the-first-milestone). Distinguish the [charter's targets](https://github.com/e-wrks/cod-lang/blob/main/design/Manifesto.md#核心原则). Measure host edit-to-entry time for `cod`. For `cfe` weigh build cost, executable size and repeated execution time. Compare cold and cached production runs on the actual application before tuning either path.

## LLVM version policy

For this repository, normally target the latest stable LLVM release
with binary packages on conda-forge. **Every version upgrade requires
explicit human confirmation.** A newer package becoming available
leaves the current toolchain in place until that confirmation.

The current approved pair is **LLVM and Clang 23.1.7**. Use the
[seven provider checks](../workloads/README.md#run-all-seven-llvm-providers)
to exercise it on x86-64 Linux. The [earlier milestone results](Bootstrap.md#lean-seed-acceptance-evidence)
through `d1727629` used 19.1.7. Keep that version with those measurements.

## Run the seed-built readers

For the new route see the [Haskell bootstrap](HaskellSeed.md). The following commands reproduce the earlier Lean reader result at [360ba09d](https://github.com/e-wrks/cod/tree/360ba09dcacc3d4c5a25a15f8ed6fb5a17af0ccb).

From a clean checkout, use the [verified Lean seed](../workloads/README.md#verify-a-committed-frontend-change)
for that checkout. In Bash, use the seed key printed by the successful
run. For the [v0.12.1 reader comparison](../compiler/Inventory.md#reserved-words-and-body-openings)
it started with `b4d4df8e`. A different checkout or toolchain can change it.

```bash
log=$(mktemp) || exit 1
(set -o pipefail; workloads/verify.sh HEAD frontend | tee "$log") || exit 1
key=$(awk '$1 == "seed" && $2 == "key" {print $3}' "$log")
rm "$log"
seed=".lake/verified/$key/cod-lean"
test -x "$seed" || exit 1
python3 -EB workloads/launch/commands.py "$seed"
```

The [command check](../workloads/launch/commands.py) builds both entries
in temporary directories. Keep executables outside the input tree.
A file `./cod` in the project root blocks discovery of
`cod/operators/__modu__.cod` with `ENOTDIR`. Treating that failure
as absence would silently select another provider.

To inspect a single read, build and run from the same checkout.

```sh
out=$(mktemp -d)
for cmd in cfe cod
do
    "$seed" . "compiler/$cmd/__main__.cod" > "$out/$cmd.c" || exit 1
    cc -std=c11 -D_POSIX_C_SOURCE=200809L -Wall -Wextra -Werror -O0 \
        -include "$out/$cmd.c" -include bundled/os/file/InputPosix.c \
        bundled/os/file/StandardErrorPosix.c -o "$out/$cmd" || exit 1
done
"$out/cfe" . compiler/cfe/__main__.cod bundled "$out/successor"
"$out/cod" . compiler/cod/__main__.cod bundled
```

These internal arguments give the project root, logical entry, bundled root
and, for `cfe` alone, a required destination. See CoD v0.12.1
[Entry and lifetime](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Modules.md#entry-and-lifetime)
and [Host modules](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/BuiltinModules.md#host-modules).
Both launches reach the final caller returns in `compile`. The separate
[status demand](../compiler/Inventory.md#check-the-protected-diagnostic-delivery)
follows `usage` into `report`, including the checked handler and the
ordinary return. The [provider check](../compiler/Inventory.md#check-the-native-delivery)
follows `deliver()` into `send` and checks the native write and flush.
Both commands return 1 with
`error: program preparation is not implemented`. The selected definitions
still include unchecked bodies, and neither command can emit a successor.
A failed project read delivers the original findings instead. An input
exception reports `error: cannot read project`. A failed diagnostic
delivery returns 74. Each [entry](../compiler/cfe/__main__.cod) calls
`exit` only after the [shared driver](../compiler/Command.cod) releases
the read and its diagnostic borrow. Remove the temporary directory after
the last run.

## What establishes readiness

- Build both entries with the [Haskell seed and packaged Clang++](HaskellSeed.md). Record missing language or library support at the actual production caller. Successful translation alone cannot establish that production checks its clients correctly.
- Parse production's own sources with [pcl](Parsing.md). Meet the [parser architecture acceptance criteria](Parsing.md#accept-an-architecture-change) for grammar authoring, module dependencies and industrial use. Compare clean and damaged edits, independent tree ownership, throughput and peak memory. Measure grammar construction separately from parsing.
- Resolve, check, lower and run representative multi-module clients through production. Compare immediate and saved behavior after a local edit and a dependency revision change. Preserve [different interpretations](ModuleWorlds.md) and operator groupings. Diagnose unsupported forms at their uses. Never silently delegate to a seed or the old booter.
- Report [independent self-hosting](Bootstrap.md#what-each-build-establishes) separately. The first milestone requires neither parity with `cod-seed` nor a parallel self-build.

Use the planned [graded workloads](https://github.com/e-wrks/cod-lang/blob/main/README.md#planned-production-tools) to connect positive results, rejection and resource lifetimes. The [scientific data explorer](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#basic-juliacod) and the compiler itself drive further coverage.

## Execution order

Start serially. Allow for multiple LLVM modules and independent analysis and checking from the outset. Make dependencies explicit. A source module world determines interpretation. Code generation can partition work independently. Preserve both selection and diagnostic order across partitions. [Parallel self-compilation](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#bootstrap-output-and-production-parallelism) waits for the [swarm runtime](Graphs.md#launch-and-transfer).
