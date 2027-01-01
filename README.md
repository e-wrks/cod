# CoD production compiler

## Needs human decision

None.

## Current work

### Dev

- **In progress** `ffe` — [One recursive CST traversal](design/Parsing.md#format-by-visiting-the-cst) formats healthy siblings around protected statements in separate procedures, nested groups and module code. The [command](design/Parsing.md#deliver-a-formatted-document) accepts files and stdin and reports input findings on stderr. Changing a label leaves output stable. Suppressing registration in a private build still changes protected bytes. Next derive [layout eligibility from syntax](design/Parsing.md#derive-protection-from-committed-syntax) independently of reports.
- **First priority** `prod-compiler` — [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes). Have the seed-built compiler build its successor and run that successor on a separate program.
- **In progress** `prod-compiler` — Pass the [saved failure](bundled/pcl/Choice.cod#L442-L449) to the recovery callback. Preserve the snapshot when the live issue changes.
- **In progress** `prod-compiler` — [Share one lossless CST](design/Parsing.md#keep-one-lossless-tree-through-damage) with [highlighting](design/Parsing.md#highlight-a-damaged-revision) and ffe. In `f(x[y[界)` the [two missing closes](design/Parsing.md#retain-each-postfix-bracket-close) keep separate openers. The [unfinished binding](workloads/ffe/Initializer.cod) includes its semicolon. Keep rejected text without [publishing failed selections](design/CompilerState.md#retain-damage-without-publishing-it).
- **Delivered** `prod-compiler` — [Forward the draft through a supplied group](compiler/Inventory.md#forward-the-draft-through-a-supplied-group). A bounded declaration driver runs factory lookahead with nested constructors and indexed operands. The selected draft keeps its own argument chains after growth.
- **Delivered** `prod-compiler` — [Discard the factory result after receiving the view](compiler/Inventory.md#discard-the-factory-result-after-receiving-the-view). The bounded probe keeps the original start through token advance. A failed discarded call still releases scratch and stops the caller.

### Proof

- **Next** `CoD IR` — [Develop the CoD IR reference](design/CoDIR.md) against production callers.

## Milestones

### Production compiler

[Build both readers](design/Building.md#run-the-seed-built-readers) with the [CoD seed translator](design/HaskellSeed.md) and [shared Clang++ toolchain](tools/README.md). For seed changes, [minimize surprise in the generated C++](design/Bootstrap.md#keep-both-bootstrap-stages-practical) while preserving the behavior of both readers.

| Stage | Demonstrated | Still to show |
| --- | --- | --- |
| [Production readers built from Haskell](translator/README.md#build-both-production-readers) | At [d06c7ee8](compiler/Inventory.md#forward-the-draft-through-a-supplied-group) each read 137 sources including 24 pcl files. The [earlier build](design/Building.md#return-through-tree-release) remains pinned. | Complete checking and preparation, build a successor with production and run it on an independent input. |
| [Shared frontend](compiler/Inventory.md#reserved-words-and-body-openings) | At `26367085` all 299 outlines were clean. All project reads reached EOF. Four bundled files still failed as project copies. | Check the selected bodies in their declaring interpretations. |
| [Format For Ever](design/Parsing.md#format-one-revision) | [At 0d14924b](workloads/README.md#format-a-file) 184 of 194 sources formatted twice identically. Ten overlong spellings prevented layout. The [module observer](workloads/ffe/Multiple.cod) checks three shifted findings and a shared gap. For a procedure, [one missing source](workloads/ffe/Initializer.cod) survives reformatting. The [routine observer](workloads/ffe/Blocks.cod) checks a clean binding or callback between copies, shifted findings and a width failure in the callback. Across procedures the [protected sections](design/Parsing.md#observe-a-missing-initializer-inside-a-routine) retain their own statements and findings through stable reformatting. The [CLI](workloads/README.md#format-a-file) gives the same results for files and pipes, sends input findings to stderr and returns 74 for failed input or delivery. | [Replace report-based layout gates](design/Parsing.md#derive-protection-from-committed-syntax) with committed syntax and local coverage checks. Complete canonical layout. |
| [Checking and CoD IR](design/CoDIR.md) | The reader connects source locations and requests to module formation. | Carry checked operations, ownership and departures through the production graph to execution. |
| [Two commands](design/Building.md#one-compiler-two-entries) | [Both entries](workloads/launch/commands.py) compile [guarded exits](design/Building.md#keep-the-launch-count-at-execution), the [root and entry checks](design/Building.md#run-the-entry-name-check) and the checked [usage branch](design/Building.md#run-the-protected-usage-branch) through LLVM. | For a rate of 42, `cod` prints 42 once. `cfe` builds silently and the saved program prints 42 on launch. Failure prevents launch or replacement. |
| [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes) | Production can build both entries through the [entry name check](design/Building.md#run-the-entry-name-check) with a bounded continuation. | Build the successor with production alone and run it on an independent input. |

### Earlier bootstrap comparisons

The [archived seed results](design/LeanSeed.md) and [Core pilot](design/CorePilot.md)
record the earlier routes. The [independent IR reference](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md)
remains in cod-lang.
