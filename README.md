# CoD production compiler

## Needs human decision

None.

## Current work

### Dev

- **In progress** `ffe` — [Format a file](workloads/README.md#format-a-file) from its parsed revision. Next preserve the boundary between two methods and a single method with a trailing callback.
- **First priority** `prod-compiler` — [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes). Have the seed-built compiler build its successor and run that successor on a separate program.
- **In progress** `prod-compiler` — Check the [quiet wildcard expectation](compiler/grammar/Selections.cod#L74-L104) and retain the [choice checkpoints](design/GrammarRules.md#choosing-a-result-and-recovering-a-committed-item) before combining both member alternatives.
- **Delivered** `prod-compiler` — [Carry alias permission into the explicit member list](compiler/Inventory.md#carry-alias-permission-into-the-member-list). The bounded reader keeps the original name and alias separate or leaves `as` current.
- **Delivered** `prod-compiler` — [Append each transfer field](compiler/Inventory.md#append-one-transfer-field) under the list’s grant. A rejected second policy leaves the published first policy intact.

### Proof

- **Next** `CoD IR` — [Develop the CoD IR reference](design/CoDIR.md) against production callers.

## Milestones

### Production compiler

[Build both readers](design/Building.md#run-the-seed-built-readers) with the [CoD seed translator](design/HaskellSeed.md) and [shared Clang++ toolchain](tools/README.md). For seed changes, [minimize surprise in the generated C++](design/Bootstrap.md#keep-both-bootstrap-stages-practical) while preserving the behavior of both readers.

| Stage | Demonstrated | Still to show |
| --- | --- | --- |
| [Production readers built from Haskell](translator/README.md#build-both-production-readers) | At [6c8cfbdd](compiler/Inventory.md#carry-alias-permission-into-the-member-list) each read 137 sources including 24 pcl files. The [earlier build](design/Building.md#return-through-tree-release) remains pinned. | Complete checking and preparation, build a successor with production and run it on an independent input. |
| [Shared frontend](compiler/Inventory.md#reserved-words-and-body-openings) | At `26367085` all 299 outlines were clean. All project reads reached EOF. Four bundled files still failed as project copies. | Check the selected bodies in their declaring interpretations. |
| [Format For Ever](design/Parsing.md#format-one-revision) | [At 04d23457](workloads/README.md#format-a-file) a changed path left the original two arguments, comment and revision intact. 176 of 186 sources formatted twice identically. | Read result-bearing method groups and typed callbacks. Ten sources contain overlong spellings. |
| [Checking and CoD IR](design/CoDIR.md) | The reader connects source locations and requests to module formation. | Carry checked operations, ownership and departures through the production graph to execution. |
| [Two commands](design/Building.md#one-compiler-two-entries) | [Both entries](workloads/launch/commands.py) compile [guarded exits](design/Building.md#keep-the-launch-count-at-execution), the [root and entry checks](design/Building.md#run-the-entry-name-check) and the checked [usage branch](design/Building.md#run-the-protected-usage-branch) through LLVM. | For a rate of 42, `cod` prints 42 once. `cfe` builds silently and the saved program prints 42 on launch. Failure prevents launch or replacement. |
| [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes) | Production can build both entries through the [entry name check](design/Building.md#run-the-entry-name-check) with a bounded continuation. | Build the successor with production alone and run it on an independent input. |

### Earlier bootstrap comparisons

The [archived seed results](design/LeanSeed.md) and [Core pilot](design/CorePilot.md)
record the earlier routes. The [independent IR reference](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md)
remains in cod-lang.
