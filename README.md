# CoD production compiler

## Needs human decision

None pending.

## Current work

### Dev

- **In progress** `pcl` — Copy a [diagnostic](bundled/pcl/DiagnosticStorage.cod) into the project read, preserving the order and bytes of its expected items and custom messages.
- **Next** `prod-compiler` — Keep diagnostic details after each file’s parse run ends so a project reader can render them again.
- **Delivered** `lean-seed` — A [loop-local binding](design/LeanSeed.md#keep-the-record-when-a-loop-binding-ends) builds each declaration link in the read owner. Both sites survive the iteration.
- **Delivered** `prod-compiler` — After the second [diagnostic write](workloads/delivery/README.md) fails, the caller sees both findings and writes through its earlier session.
- **Delivered** `lean-seed` — A nested [diagnostic callback](design/LeanSeed.md#write-the-command-status-in-a-synchronous-callback) writes 74 on success. A failed right operand leaves 55 visible during cleanup.
- **Assessed** `lean-seed` — [Billing rates](workloads/booter/README.md) changed from 42 and 22 to 36 and 20 with the discount. The [assessment](design/Bootstrap.md#how-far-can-the-lean-seed-take-a-cod-booter) leaves the booter decision open.
- **Delivered** `prod-compiler` — Follow either request to the same [Math.cod revision](workloads/projects/README.md#follow-a-file-request-after-the-read). An edit gives 10 in the new helper and leaves 14 in the earlier one.

### Proof

- **In progress** `cod-ir` — Extend [ADT coverage](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md) to the indexed read and indexed value transfer in [`copy_bytes`](compiler/Revision.cod). [Semantics and proofs](https://github.com/e-wrks/cod-lang/blob/main/design/CoDIR.md#coverage-and-order-of-work) follow just ahead of each production feature.
- **Delivered** `cod-ir` — The [graph](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#a-short-binding-to-a-lasting-target) distinguishes a loop-local binding from the record and byte arrays that survive the iteration.
- **Verified** `cod-ir` — The [billing reference](https://github.com/e-wrks/cod-lang/blob/main/ir/Quote.lean) distinguishes methods 2, 3 and 2 at the same price of 10.

## Milestones

### Lean seed acceptance

**0/2 production commands built from Lean** (`cod`, `cfe`). The [remaining estimate](design/Bootstrap.md#remaining-lean-seed-work)
is **roughly 60–130 changes** at the scale of recent verified seed work.
Confidence is low until the checker and backend have real callers.

| Check | Verified result |
| --- | --- |
| [Clean bootstrap](design/Bootstrap.md#lean-seed-acceptance-evidence) · [2a9d3e74](https://github.com/e-wrks/cod/tree/2a9d3e742eac09b785b29d9315dd0146b4ca500f) | **2/2** Lean builds. **44/44** generated C comparisons matched. All **44/44** checked-in workload entries ran. |
| [Frontend](workloads/README.md#verify-a-committed-frontend-change) · [2a9d3e74](https://github.com/e-wrks/cod/tree/2a9d3e742eac09b785b29d9315dd0146b4ca500f) | **7/7** groups passed, including **170/170** direct project reads. |
| [Sources reached during translation](design/Bootstrap.md#lean-seed-acceptance-evidence) · [2a9d3e74](https://github.com/e-wrks/cod/tree/2a9d3e742eac09b785b29d9315dd0146b4ca500f) | **54/54** current compiler files and **38/68** bundled files, including **25/25** pcl. An opened file can contain unused operations. |
| [Idiomatic callers](design/Bootstrap.md#open-caller-checks) | **7 open checks** for record overloads, five public library routes and [a selected field in the project visitor](design/Bootstrap.md#two-more-checks-from-the-retained-syntax). |

### Production compiler

| Stage | Demonstrated | Still to show |
| --- | --- | --- |
| [Shared frontend](compiler/Inventory.md#reader-survey-for-cod-v0110) | In the CoD v0.11.0 survey all 225 project reads reached the end and 221 were clean, including all 54 compiler inputs. The [project reader](design/CompilerState.md#keep-full-syntax-for-each-project-read) keeps the grouped syntax of each reached revision through edits. | Keep reporting later errors when syntax is incomplete and make structured findings available after return. The [stable schema and local experiment](design/Packages.md#select-the-production-schema-beside-an-experiment) remain a design case for package selection. |
| [Checking and CoD IR](design/CoDIR.md) | The reader connects source locations and requests to module formation. | Carry checked operations, ownership and departures through the production graph to execution. |
| [Two commands](design/Building.md#one-compiler-two-entries) | The [launch workload](workloads/launch/Read.cod) reads two billing projects using a host argument and returns a status through cleanup. The [diagnostic workload](workloads/delivery/README.md) returns 74 through cleanup on a failed write or final flush. | For a rate of 42, `cod` prints 42 once. `cfe` builds silently and the saved program prints 42 on launch. Failure prevents launch or replacement. |
| [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes) | Planned after the first milestone. | The production compiler checks and builds its successor without a seed. |
