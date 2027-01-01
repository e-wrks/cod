# CoD production compiler

## Needs human decision

None.

## Current work

### Dev

- **In progress** `ffe` — [Format whole documents](design/Parsing.md#format-one-revision). [Replay every revision](design/Parsing.md#retain-the-written-bytes-first), including lexable text skipped by recovery. Only an unscanned tail falls back to `Unclassified`. The [in-memory formatter](design/Parsing.md#format-safe-parts-of-a-damaged-revision) preserves multiple unfinished module statements and formats clean statements between them. It can also [resume inside a procedure](design/Parsing.md#observe-a-missing-initializer-inside-a-routine) and format clean statements between unfinished declarations, assignments or transfers in one group. The [CLI contract](design/Parsing.md#deliver-a-formatted-document) permits success with input diagnostics. Next deliver safe file replacements, then read standard input through EOF.
- **First priority** `prod-compiler` — [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes). Have the seed-built compiler build its successor and run that successor on a separate program.
- **In progress** `prod-compiler` — Check the [member choice](compiler/grammar/Selections.cod#L84-L105) inside a [grouped request](compiler/grammar/Selections.cod#L210-L226). Both use the same pcl wrappers. Keep the selected members separate from the request that receives them.
- **In progress** `prod-compiler` — [Share one lossless CST](design/Parsing.md#keep-one-lossless-tree-through-damage) with [highlighting](design/Parsing.md#highlight-a-damaged-revision) and ffe. In `f(x[y[界)` the [two missing closes](design/Parsing.md#retain-each-postfix-bracket-close) keep separate openers. The [unfinished binding](workloads/ffe/Initializer.cod) includes its semicolon. Keep rejected text without [publishing failed selections](design/CompilerState.md#retain-damage-without-publishing-it).
- **Delivered** `prod-compiler` — [Keep the start of an operation list](compiler/Inventory.md#keep-the-start-of-an-operation-list). Alias lookahead can retry from just after the opening brace after a failed receipt probe.
- **Delivered** `prod-compiler` — [Append to the request from the comma body](compiler/Inventory.md#append-to-the-request-from-the-comma-body). A shortened selector appends each name to the chosen list across storage growth.

### Proof

- **Next** `CoD IR` — [Develop the CoD IR reference](design/CoDIR.md) against production callers.

## Milestones

### Production compiler

[Build both readers](design/Building.md#run-the-seed-built-readers) with the [CoD seed translator](design/HaskellSeed.md) and [shared Clang++ toolchain](tools/README.md). For seed changes, [minimize surprise in the generated C++](design/Bootstrap.md#keep-both-bootstrap-stages-practical) while preserving the behavior of both readers.

| Stage | Demonstrated | Still to show |
| --- | --- | --- |
| [Production readers built from Haskell](translator/README.md#build-both-production-readers) | At [bce159cb](compiler/Inventory.md#keep-the-start-of-an-operation-list) each read 137 sources including 24 pcl files. The [earlier build](design/Building.md#return-through-tree-release) remains pinned. | Complete checking and preparation, build a successor with production and run it on an independent input. |
| [Shared frontend](compiler/Inventory.md#reserved-words-and-body-openings) | At `26367085` all 299 outlines were clean. All project reads reached EOF. Four bundled files still failed as project copies. | Check the selected bodies in their declaring interpretations. |
| [Format For Ever](design/Parsing.md#format-one-revision) | [At 39e5aca2](workloads/README.md#format-a-file) 183 of 193 sources formatted twice identically. Ten overlong spellings prevented layout. The [module observer](workloads/ffe/Multiple.cod) checks three shifted findings and a shared gap. For a procedure, [one missing source](workloads/ffe/Initializer.cod) survives reformatting. The [routine observer](workloads/ffe/Blocks.cod) checks a clean binding or callback between copies, shifted findings and a width failure in the callback. Findings in separate procedures still withhold layout. The [current CLI](workloads/README.md#format-a-file) accepts a file path and still withholds output on syntax damage. | Extend [local preservation](design/Parsing.md#format-safe-parts-of-a-damaged-revision) to other damaged syntax. Complete canonical layout. |
| [Checking and CoD IR](design/CoDIR.md) | The reader connects source locations and requests to module formation. | Carry checked operations, ownership and departures through the production graph to execution. |
| [Two commands](design/Building.md#one-compiler-two-entries) | [Both entries](workloads/launch/commands.py) compile [guarded exits](design/Building.md#keep-the-launch-count-at-execution), the [root and entry checks](design/Building.md#run-the-entry-name-check) and the checked [usage branch](design/Building.md#run-the-protected-usage-branch) through LLVM. | For a rate of 42, `cod` prints 42 once. `cfe` builds silently and the saved program prints 42 on launch. Failure prevents launch or replacement. |
| [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes) | Production can build both entries through the [entry name check](design/Building.md#run-the-entry-name-check) with a bounded continuation. | Build the successor with production alone and run it on an independent input. |

### Earlier bootstrap comparisons

The [archived seed results](design/LeanSeed.md) and [Core pilot](design/CorePilot.md)
record the earlier routes. The [independent IR reference](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md)
remains in cod-lang.
