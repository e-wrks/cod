# CoD production compiler

## Needs human decision

None.

## Current work

### Dev

- **In progress** `ffe` — The [shared block walk](design/Parsing.md#keep-damage-on-its-grammatical-owner) formats both calls around an unfinished binding in a callback, catch, case arm or branch. An unverified join still withholds the whole result. Next replace the temporary block lookup with direct containment and retire the [remaining guards](design/Parsing.md#derive-protection-from-committed-syntax) as the grammar retains their evidence.
- **In progress** `pcl` — The [visitor](design/CoDIR.md#follow-a-diagnostic-through-a-visitor) retains and renders each issue. The [shortened reader](compiler/Inventory.md#recognize-the-command-in-a-module-read) can register dependency failures. Keep local and propagated findings distinct as [publication](compiler/Revision.cod#L142-L148) adds diagnostics.
- **First priority** `prod-compiler` — [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes). Have the seed-built compiler build its successor and run that successor on a separate program.
- **In progress** `prod-compiler` — Restore the [publication loops](compiler/Formation.cod#L1872-L1909). Keep the [SlotRole array](compiler/Formation.cod#L42-L43) distinct from raw bytes when describing a binding.
- **In progress** `prod-compiler` — [Share one lossless CST](design/Parsing.md#keep-one-lossless-tree-through-damage) with [highlighting](design/Parsing.md#highlight-a-damaged-revision) and ffe. In `f(x[y[界)` the [two missing closes](design/Parsing.md#retain-each-postfix-bracket-close) keep separate openers. The [unfinished binding](workloads/ffe/Initializer.cod) includes its semicolon. Keep rejected text without [publishing failed selections](design/CompilerState.md#retain-damage-without-publishing-it).
- **Delivered** `prod-compiler` — [Return the public table](compiler/Inventory.md#return-the-table-allocated-beside-its-operator-rows) linked to the selected operator rows in the shortened reader. The table survives retirement of the private world.
- **Delivered** `prod-compiler` — [Recognize the command](compiler/Inventory.md#recognize-the-command-in-a-module-read) in the shortened reader. The guard skips the filename test for a damaged command.

### Proof

- **Next** `CoD IR` — [Develop the CoD IR reference](design/CoDIR.md) against production callers.

## Milestones

### Production compiler

[Build both readers](design/Building.md#run-the-seed-built-readers) with the [CoD seed translator](design/HaskellSeed.md) and [shared Clang++ toolchain](tools/README.md). For seed changes, [minimize surprise in the generated C++](design/Bootstrap.md#keep-both-bootstrap-stages-practical) while preserving the behavior of both readers.

| Stage | Demonstrated | Still to show |
| --- | --- | --- |
| [Production readers built from Haskell](translator/README.md#build-both-production-readers) | At [c6bef037](compiler/Inventory.md#return-the-table-allocated-beside-its-operator-rows) each read 137 sources including 24 pcl files. The [seed replay build](translator/README.md#replay-symbolic-bindings) repeats both reads after #1465. The [earlier build](design/Building.md#return-through-tree-release) remains pinned. | Complete checking and preparation, build a successor with production and run it on an independent input. |
| [Shared frontend](compiler/Inventory.md#reserved-words-and-body-openings) | At `26367085` all 299 outlines were clean. All project reads reached EOF. Four bundled files still failed as project copies. The [scoring example](design/Parsing.md#share-callable-signatures) parses and formats. The [callback reader](design/Parsing.md#keep-the-producer-and-recovery-results-separate) preserves the producer's required reference and the synchronizer's Boolean result. | Check the selected bodies in their declaring interpretations. |
| [Format For Ever](design/Parsing.md#format-one-revision) | [At 20aacabd](workloads/README.md#format-a-file) 184 of 194 sources formatted twice identically. Ten indivisible spellings exceeded 100 columns. [One traversal](design/Parsing.md#format-by-visiting-the-cst) formats healthy siblings around protected statements. The [observer](workloads/ffe/Brackets.cod) distinguishes empty lists from missing arguments. All 448 damaged inputs withheld output with and without the relevant reports. | [Visit committed children](design/Parsing.md#keep-damage-on-its-grammatical-owner) and retire separate damage discovery and report gates. Complete canonical layout. |
| [Checking and CoD IR](design/CoDIR.md) | [Ordinary and callback inputs](design/CoDIR.md#follow-a-diagnostic-through-a-visitor) keep their distinct allocation grants after their original world retires. | Carry [document publication](compiler/Inventory.md#continue-the-read-after-load) through the actual 64-bit command and its 32-bit lexical owner. |
| [Two commands](design/Building.md#one-compiler-two-entries) | [Both entries](workloads/launch/commands.py) compile [guarded exits](design/Building.md#keep-the-launch-count-at-execution), the [root and entry checks](design/Building.md#run-the-entry-name-check) and the checked [usage branch](design/Building.md#run-the-protected-usage-branch) through LLVM. | For a rate of 42, `cod` prints 42 once. `cfe` builds silently and the saved program prints 42 on launch. Failure prevents launch or replacement. |
| [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes) | Production can build both [shortened entries](compiler/Inventory.md#return-the-table-allocated-beside-its-operator-rows) through a 32-bit project read with command recognition and dependency reporting. The real table constructor runs with an empty scope. Nonempty publication and name resolution remain open. | Build the successor with production alone and run it on an independent input. |

### Earlier bootstrap comparisons

The [archived seed results](design/LeanSeed.md) and [Core pilot](design/CorePilot.md)
record the earlier routes. The [independent IR reference](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md)
remains in cod-lang.
