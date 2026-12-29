# CoD production compiler

## Needs human decision

None pending.

## Milestones

| Stage | Demonstrated | Still to show |
| --- | --- | --- |
| [Bootstrap](design/Bootstrap.md#what-each-build-establishes) | [Two clean Lean 4.37.1 builds](examples/README.md) run the reader. The seed compiles [all 25 pcl sources](bundled/pcl/Inventory.md). | Build both commands and their libraries without a prior CoD compiler. |
| [Shared frontend](compiler/Inventory.md#reader-survey-for-cod-v0110) | In the CoD v0.11.0 survey all 225 project reads reached the end and 221 were clean, including all 54 compiler inputs. | Keep reporting later errors when syntax is incomplete and keep dependency trees and findings available to tools. The [stable schema and local experiment](design/Packages.md#select-the-production-schema-beside-an-experiment) remain a design case for package selection. |
| [Checking and CoD IR](design/CoDIR.md) | The reader connects source locations and requests to module formation. | Carry checked operations, ownership and departures through the production graph to execution. |
| [Two commands](design/Building.md#one-compiler-two-entries) | The [launch example](examples/launch/Read.cod) reads two billing projects using a host argument and returns a status through cleanup. A [private session](design/LeanSeed.md#borrow-one-installed-handle-across-diagnostic-writes) can span two writes and a flush. | For a rate of 42, `cod` prints 42 once. `cfe` builds silently and the saved program prints 42 on launch. Failure prevents launch or replacement. |
| [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes) | Planned after the first milestone. | The production compiler checks and builds its successor without a seed. |

## Current work

- **Delivered** `prod-compiler` — Each [module world](design/CompilerState.md#one-region-per-module-world) owns its bindings. A client can still locate a denied access through a renamed cap after that world retires.
- **In progress** `prod-compiler` — Keep full syntax for [every reached revision](design/CompilerState.md#keep-full-syntax-for-each-project-read). Child trees still expire when their requests return.
- **Next** `prod-compiler` — Follow both routes to `Math.cod` after an edit. Verify 14 in the earlier read and 10 in the new one, then check failure, repair and release of either read.
