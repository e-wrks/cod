# CoD production compiler

## Needs human decision

None.

## Current work

### Dev

- **In progress** `ffe` — [Format whole documents](design/Parsing.md#format-one-revision). [Replay every revision](design/Parsing.md#retain-the-written-bytes-first), including lexable text skipped by recovery. Only an unscanned tail falls back to `Unclassified`. The [in-memory formatter](design/Parsing.md#format-safe-parts-of-a-damaged-revision) formats both sides of one missing initializer and preserves the original finding. Next check a missing assignment source independently.
- **First priority** `prod-compiler` — [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes). Have the seed-built compiler build its successor and run that successor on a separate program.
- **In progress** `prod-compiler` — Preserve the writable [selection level](compiler/grammar/Selections.cod#L167-L178) through the producer and selector. The [synchronizer](compiler/grammar/Selections.cod#L308-L335) must read the level left by the failed parse.
- **In progress** `prod-compiler` — [Share one lossless CST](design/Parsing.md#keep-one-lossless-tree-through-damage) with [highlighting](design/Parsing.md#highlight-a-damaged-revision) and ffe. In `f(x[y[界)` the [two missing closes](design/Parsing.md#retain-each-postfix-bracket-close) keep separate openers. The [unfinished binding](workloads/ffe/Initializer.cod) includes its semicolon. Keep rejected text without [publishing failed selections](design/CompilerState.md#retain-damage-without-publishing-it).
- **Delivered** `prod-compiler` — [Follow the request producer](compiler/Inventory.md#follow-the-request-producer). The checker resolves the result owner where the producer was supplied. Direct and locally bound returns keep the unit’s grant.
- **Delivered** `prod-compiler` — [Restore the parser checkpoint](compiler/Inventory.md#restore-the-parser-checkpoint). The checker follows the failed request clear and both saved diagnostic slots in the supplied parser.

### Proof

- **Next** `CoD IR` — [Develop the CoD IR reference](design/CoDIR.md) against production callers.

## Milestones

### Production compiler

[Build both readers](design/Building.md#run-the-seed-built-readers) with the [CoD seed translator](design/HaskellSeed.md) and [shared Clang++ toolchain](tools/README.md). For seed changes, [minimize surprise in the generated C++](design/Bootstrap.md#keep-both-bootstrap-stages-practical) while preserving the behavior of both readers.

| Stage | Demonstrated | Still to show |
| --- | --- | --- |
| [Production readers built from Haskell](translator/README.md#build-both-production-readers) | At [033a6be7](compiler/Inventory.md#follow-the-request-producer) each read 137 sources including 24 pcl files. The [earlier build](design/Building.md#return-through-tree-release) remains pinned. | Complete checking and preparation, build a successor with production and run it on an independent input. |
| [Shared frontend](compiler/Inventory.md#reserved-words-and-body-openings) | At `26367085` all 299 outlines were clean. All project reads reached EOF. Four bundled files still failed as project copies. | Check the selected bodies in their declaring interpretations. |
| [Format For Ever](design/Parsing.md#format-one-revision) | [At 9fc89962](workloads/README.md#format-a-file) 183 of 193 sources formatted twice identically. Ten overlong spellings prevented layout. The [observer](workloads/ffe/Initializer.cod) reparses both formatted routines around an unchanged broken binding. The CLI still withholds output on syntax damage. | Extend [local preservation](design/Parsing.md#format-safe-parts-of-a-damaged-revision) to other damaged syntax. Complete canonical layout. |
| [Checking and CoD IR](design/CoDIR.md) | The reader connects source locations and requests to module formation. | Carry checked operations, ownership and departures through the production graph to execution. |
| [Two commands](design/Building.md#one-compiler-two-entries) | [Both entries](workloads/launch/commands.py) compile [guarded exits](design/Building.md#keep-the-launch-count-at-execution), the [root and entry checks](design/Building.md#run-the-entry-name-check) and the checked [usage branch](design/Building.md#run-the-protected-usage-branch) through LLVM. | For a rate of 42, `cod` prints 42 once. `cfe` builds silently and the saved program prints 42 on launch. Failure prevents launch or replacement. |
| [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes) | Production can build both entries through the [entry name check](design/Building.md#run-the-entry-name-check) with a bounded continuation. | Build the successor with production alone and run it on an independent input. |

### Earlier bootstrap comparisons

The [archived seed results](design/LeanSeed.md) and [Core pilot](design/CorePilot.md)
record the earlier routes. The [independent IR reference](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md)
remains in cod-lang.
