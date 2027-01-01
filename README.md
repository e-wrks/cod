# CoD production compiler

## Needs human decision

None.

## Current work

### Dev

- **In progress** `ffe` — [Normalize written declarations](design/Parsing.md#format-a-written-generic-declaration) to `∀[…]` and retain call clauses. Next check [argument contract prefixes](https://github.com/e-wrks/cod-lang/blob/ee18d3ea607fcd45dab97030d303745f59c813bc/docs/IdiomaticsGuideline.md#formatting-an-argument-contract). [Editor display](design/CompilerState.md#display-the-source-modules-answer) remains planned.
- **First priority** `prod-compiler` — [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes). Have the seed-built compiler build its successor and run that successor on a separate program.
- **In progress** `prod-compiler` — Preserve the [outward continuation](bundled/pcl/Choice.cod#L58-L81) and its earlier hints before preparing [both alternatives](compiler/grammar/Selections.cod#L88-L104).
- **Delivered** `prod-compiler` — [Drain registered work on an early void return](compiler/Inventory.md#drain-registered-work-on-an-early-void-return). The bounded reader reports a pending operand gap only after registration.
- **Delivered** `seed-translator` — [Read Boolean slots at cleanup](translator/README.md#read-boolean-slots-at-cleanup). The delayed call sees the updated flag and its saved copy at both exits.

### Proof

- **Next** `CoD IR` — [Develop the CoD IR reference](design/CoDIR.md) against production callers.

## Milestones

### Production compiler

[Build both readers](design/Building.md#run-the-seed-built-readers) with the [CoD seed translator](design/HaskellSeed.md) and [shared Clang++ toolchain](tools/README.md). For seed changes, [minimize surprise in the generated C++](design/Bootstrap.md#keep-both-bootstrap-stages-practical) while preserving the behavior of both readers.

| Stage | Demonstrated | Still to show |
| --- | --- | --- |
| [Production readers built from Haskell](translator/README.md#build-both-production-readers) | At [49a6555f](compiler/Inventory.md#drain-registered-work-on-an-early-void-return) each read 137 sources including 24 pcl files. The [earlier build](design/Building.md#return-through-tree-release) remains pinned. | Complete checking and preparation, build a successor with production and run it on an independent input. |
| [Shared frontend](compiler/Inventory.md#reserved-words-and-body-openings) | At `26367085` all 299 outlines were clean. All project reads reached EOF. Four bundled files still failed as project copies. | Check the selected bodies in their declaring interpretations. |
| [Format For Ever](design/Parsing.md#format-one-revision) | [At 4348d38b](workloads/README.md#format-a-file) both declaration spellings retained nested callable types, binders and named call arguments. 179 of 189 sources formatted twice identically. | Complete canonical layout. Ten sources contain overlong spellings. |
| [Checking and CoD IR](design/CoDIR.md) | The reader connects source locations and requests to module formation. | Carry checked operations, ownership and departures through the production graph to execution. |
| [Two commands](design/Building.md#one-compiler-two-entries) | [Both entries](workloads/launch/commands.py) compile [guarded exits](design/Building.md#keep-the-launch-count-at-execution), the [root and entry checks](design/Building.md#run-the-entry-name-check) and the checked [usage branch](design/Building.md#run-the-protected-usage-branch) through LLVM. | For a rate of 42, `cod` prints 42 once. `cfe` builds silently and the saved program prints 42 on launch. Failure prevents launch or replacement. |
| [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes) | Production can build both entries through the [entry name check](design/Building.md#run-the-entry-name-check) with a bounded continuation. | Build the successor with production alone and run it on an independent input. |

### Earlier bootstrap comparisons

The [archived seed results](design/LeanSeed.md) and [Core pilot](design/CorePilot.md)
record the earlier routes. The [independent IR reference](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md)
remains in cod-lang.
