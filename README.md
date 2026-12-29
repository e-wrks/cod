# CoD production compiler

## Needs human decision

**[Editor navigation after a dependency edit · #829](https://github.com/e-wrks/cod/issues/829)**

After an operator precedence change in `Math.cod`, the editor must still show
`2 ⊗ (3 + 4)` (14) in the earlier read and `(2 ⊗ 3) + 4` (10) in the new one.
Should we keep each dependency’s full syntax tree and measure the cost first,
or compact each tree before retaining it? [Recommendation and trade-offs](https://github.com/e-wrks/cod/issues/829#issuecomment-8179252150).

## Milestones

| Stage | Demonstrated | Still to show |
| --- | --- | --- |
| [Bootstrap](design/Bootstrap.md#what-each-build-establishes) | [Two clean Lean 4.37.1 builds](examples/README.md) run the reader. The seed compiles [all 25 pcl sources](bundled/pcl/Inventory.md). | Build both commands and their libraries without a prior CoD compiler. |
| [Shared frontend](compiler/Inventory.md#reader-survey-for-cod-v0110) | In the CoD v0.11.0 survey all 225 project reads reached the end and 221 were clean, including all 54 compiler inputs. | Keep reporting later errors when syntax is incomplete and keep dependency trees and findings available to tools. |
| [Checking and CoD IR](design/CoDIR.md) | The reader connects source locations and requests to module formation. | Carry checked operations, ownership and departures through the production graph to execution. |
| [Two commands](design/Building.md#one-compiler-two-entries) | The [launch example](examples/launch/Read.cod) reads two billing projects using a host argument and returns a status through cleanup. A [private session](design/LeanSeed.md#borrow-one-installed-handle-across-diagnostic-writes) can span two writes and a flush. | For a rate of 42, `cod` prints 42 once. `cfe` builds silently and the saved program prints 42 on launch. Failure prevents launch or replacement. |
| [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes) | Planned after the first milestone. | The production compiler checks and builds its successor without a seed. |

## Current work

- **Delivered** — The seed [restores a borrowed session](design/LeanSeed.md#borrow-one-installed-handle-across-diagnostic-writes) after a nested call succeeds or fails. In a private trial the host could still write to stderr afterward.
- **In progress** — Choose the file provider for [diagnostic delivery](design/Diagnostics.md#delivery). A partial write or failed final flush must stop delivery without a retry and return status 74 through cleanup.
- **Next** — Connect both commands to the same reader and delivery path. Keep both findings available to tools if writing the second fails.
