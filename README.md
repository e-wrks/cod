# CoD production compiler

## Needs human decision

None.

## Current work

### Dev

- **In progress** `ffe` — [Format argument contracts](design/Parsing.md#format-an-argument-contract) on callbacks in `init` arguments and [projected calls](design/Parsing.md#format-one-revision). Next check an extra pair of parentheses around an argument.
- **First priority** `prod-compiler` — [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes). Have the seed-built compiler build its successor and run that successor on a separate program.
- **In progress** `prod-compiler` — Keep the [selected failure and recovery cursor](bundled/pcl/Choice.cod#L321-L356) together when both alternatives fail. The supplied assignments remain open.
- **Planned** `prod-compiler` — [Highlight damaged revisions](design/Parsing.md#highlight-a-damaged-revision). First retain written occurrences through damage, then refine them with [source-module facts](design/CompilerState.md#display-the-source-modules-answer).
- **Delivered** `prod-compiler` — [Keep the choice snapshot through cleanup](compiler/Inventory.md#keep-the-choice-snapshot-through-cleanup). A delayed report can read the earlier diagnostic after the right parser grows its storage.
- **Delivered** `prod-compiler` — [Restore the choice checkpoint](compiler/Inventory.md#restore-the-choice-checkpoint). A retry sees the saved history and continuation after a diagnostic allocation moves storage.

### Proof

- **Next** `CoD IR` — [Develop the CoD IR reference](design/CoDIR.md) against production callers.

## Milestones

### Production compiler

[Build both readers](design/Building.md#run-the-seed-built-readers) with the [CoD seed translator](design/HaskellSeed.md) and [shared Clang++ toolchain](tools/README.md). For seed changes, [minimize surprise in the generated C++](design/Bootstrap.md#keep-both-bootstrap-stages-practical) while preserving the behavior of both readers.

| Stage | Demonstrated | Still to show |
| --- | --- | --- |
| [Production readers built from Haskell](translator/README.md#build-both-production-readers) | At [e8e8bbd8](compiler/Inventory.md#keep-the-choice-snapshot-through-cleanup) each read 137 sources including 24 pcl files. The [earlier build](design/Building.md#return-through-tree-release) remains pinned. | Complete checking and preparation, build a successor with production and run it on an independent input. |
| [Shared frontend](compiler/Inventory.md#reserved-words-and-body-openings) | At `26367085` all 299 outlines were clean. All project reads reached EOF. Four bundled files still failed as project copies. | Check the selected bodies in their declaring interpretations. |
| [Format For Ever](design/Parsing.md#format-one-revision) | [At b301f546](workloads/README.md#format-a-file) an initialization supplied as an argument kept its callbacks separate from the outer call. 181 of 191 sources formatted twice identically. | Complete canonical layout. Ten sources contain overlong spellings. |
| [Checking and CoD IR](design/CoDIR.md) | The reader connects source locations and requests to module formation. | Carry checked operations, ownership and departures through the production graph to execution. |
| [Two commands](design/Building.md#one-compiler-two-entries) | [Both entries](workloads/launch/commands.py) compile [guarded exits](design/Building.md#keep-the-launch-count-at-execution), the [root and entry checks](design/Building.md#run-the-entry-name-check) and the checked [usage branch](design/Building.md#run-the-protected-usage-branch) through LLVM. | For a rate of 42, `cod` prints 42 once. `cfe` builds silently and the saved program prints 42 on launch. Failure prevents launch or replacement. |
| [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes) | Production can build both entries through the [entry name check](design/Building.md#run-the-entry-name-check) with a bounded continuation. | Build the successor with production alone and run it on an independent input. |

### Earlier bootstrap comparisons

The [archived seed results](design/LeanSeed.md) and [Core pilot](design/CorePilot.md)
record the earlier routes. The [independent IR reference](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md)
remains in cod-lang.
