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

## What establishes readiness

- Build both entries with the [Lean seed](Bootstrap.md). Record missing language or library support at the actual production caller. Successful translation alone cannot establish that production checks its clients correctly.
- Parse production's own sources with [pcl](Parsing.md). Meet the [parser architecture acceptance criteria](Parsing.md#accept-an-architecture-change) for grammar authoring, module dependencies and industrial use. Compare clean and damaged edits, independent tree ownership, throughput and peak memory. Measure grammar construction separately from parsing.
- Resolve, check, lower and run representative multi-module clients through production. Compare immediate and saved behavior after a local edit and a dependency revision change. Preserve [different interpretations](ModuleWorlds.md) and operator groupings. Diagnose unsupported forms at their uses. Never silently delegate to a seed or the old booter.
- Report [independent self-hosting](Bootstrap.md#what-each-build-establishes) separately. The first milestone requires neither parity with `cod-seed` nor a parallel self-build.

Use the planned [graded workloads](https://github.com/e-wrks/cod-lang/blob/main/README.md#planned-production-tools) to connect positive results, rejection and resource lifetimes. The [scientific data explorer](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#basic-juliacod) and the compiler itself drive further coverage.

## Execution order

Start serially. Allow for multiple LLVM modules and independent analysis and checking from the outset. Make dependencies explicit. A source module world determines interpretation. Code generation can partition work independently. Preserve both selection and diagnostic order across partitions. [Parallel self-compilation](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#bootstrap-output-and-production-parallelism) waits for the [swarm runtime](Graphs.md#launch-and-transfer).
