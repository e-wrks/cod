# CoD production compiler

## Needs human decision

None.

## Current work

### Dev

- **In progress** `ffe` — The [shared block walk](design/Parsing.md#keep-damage-on-its-grammatical-owner) formats both calls around an unfinished binding in a callback, catch, case arm or branch. An unverified join still withholds the whole result. Next replace the temporary block lookup with direct containment and retire the [remaining guards](design/Parsing.md#derive-protection-from-committed-syntax) as the grammar retains their evidence.
- **In progress** `pcl` — The [shared parameter and result rules](design/Parsing.md#share-callable-signatures) read both `Hit[G]` occurrences in `scoreAndScale` and retain the positional `view const`. Next migrate the separate function type and callback result readers. Track the [two Rune predicate selections](design/CoDIR.md#share-semantic-callable-signatures) separately through checking and preparation.
- **First priority** `prod-compiler` — [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes). Have the seed-built compiler build its successor and run that successor on a separate program.
- **In progress** `prod-compiler` — Distinguish [the registered diagnostic](compiler/Project.cod#L237-L258) from another at the same position, then [find the provider and construct the note](compiler/Project.cod#L270-L293).
- **In progress** `prod-compiler` — [Share one lossless CST](design/Parsing.md#keep-one-lossless-tree-through-damage) with [highlighting](design/Parsing.md#highlight-a-damaged-revision) and ffe. In `f(x[y[界)` the [two missing closes](design/Parsing.md#retain-each-postfix-bracket-close) keep separate openers. The [unfinished binding](workloads/ffe/Initializer.cod) includes its semicolon. Keep rejected text without [publishing failed selections](design/CompilerState.md#retain-damage-without-publishing-it).
- **Delivered** `prod-compiler` — [Store a borrowed declaration note](compiler/Inventory.md#store-a-borrowed-declaration-note). The shortened reader kept the selected note through storage moves and preserved prior findings on interruption.
- **Delivered** `prod-compiler` — [Retain both diagnostic lists](compiler/Inventory.md#retain-both-diagnostic-lists). The shortened reader kept the ordered nodes and bytes after the parse owner retired. A failed second list left prior findings intact.

### Proof

- **Next** `CoD IR` — [Develop the CoD IR reference](design/CoDIR.md) against production callers.

## Milestones

### Production compiler

[Build both readers](design/Building.md#run-the-seed-built-readers) with the [CoD seed translator](design/HaskellSeed.md) and [shared Clang++ toolchain](tools/README.md). For seed changes, [minimize surprise in the generated C++](design/Bootstrap.md#keep-both-bootstrap-stages-practical) while preserving the behavior of both readers.

| Stage | Demonstrated | Still to show |
| --- | --- | --- |
| [Production readers built from Haskell](translator/README.md#build-both-production-readers) | At [c59f58ca](compiler/Inventory.md#store-a-borrowed-declaration-note) each read 137 sources including 24 pcl files. The [earlier build](design/Building.md#return-through-tree-release) remains pinned. | Complete checking and preparation, build a successor with production and run it on an independent input. |
| [Shared frontend](compiler/Inventory.md#reserved-words-and-body-openings) | At `26367085` all 299 outlines were clean. All project reads reached EOF. Four bundled files still failed as project copies. The [scoring example](design/Parsing.md#share-callable-signatures) now parses and formats. | Check the selected bodies in their declaring interpretations. |
| [Format For Ever](design/Parsing.md#format-one-revision) | [At 20aacabd](workloads/README.md#format-a-file) 184 of 194 sources formatted twice identically. Ten indivisible spellings exceeded 100 columns. [One traversal](design/Parsing.md#format-by-visiting-the-cst) formats healthy siblings around protected statements. The [observer](workloads/ffe/Brackets.cod) distinguishes empty lists from missing arguments. All 448 damaged inputs withheld output with and without the relevant reports. | [Visit committed children](design/Parsing.md#keep-damage-on-its-grammatical-owner) and retire separate damage discovery and report gates. Complete canonical layout. |
| [Checking and CoD IR](design/CoDIR.md) | The reader connects source locations and requests to module formation. | Carry checked operations, [callable signatures](design/CoDIR.md#share-semantic-callable-signatures), ownership and departures through the production graph to execution. |
| [Two commands](design/Building.md#one-compiler-two-entries) | [Both entries](workloads/launch/commands.py) compile [guarded exits](design/Building.md#keep-the-launch-count-at-execution), the [root and entry checks](design/Building.md#run-the-entry-name-check) and the checked [usage branch](design/Building.md#run-the-protected-usage-branch) through LLVM. | For a rate of 42, `cod` prints 42 once. `cfe` builds silently and the saved program prints 42 on launch. Failure prevents launch or replacement. |
| [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes) | Production can build both entries through the [entry name check](design/Building.md#run-the-entry-name-check) with a bounded continuation. | Build the successor with production alone and run it on an independent input. |

### Earlier bootstrap comparisons

The [archived seed results](design/LeanSeed.md) and [Core pilot](design/CorePilot.md)
record the earlier routes. The [independent IR reference](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md)
remains in cod-lang.
