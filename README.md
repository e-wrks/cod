# CoD production compiler

## Needs human decision

Which [callback does `retry_once() {{{ behave @send(); }}}` supply](compiler/Inventory.md#a-group-starting-with-a-full-scope)?

## Current work

### Dev

- **First priority** `prod-compiler` — [Complete the lexer and parser](design/Parsing.md#complete-the-production-parser) with [bundled pcl](bundled/pcl/Inventory.md). Preserve located syntax and [recover through the whole input](design/Parsing.md#recovery-before-self-hosting).
- **In progress** `prod-compiler` — Read [unit declarations and selections](compiler/Inventory.md#quantity-type-sites) and distinguish [nested groups and invocations](compiler/Inventory.md#a-group-starting-with-a-full-scope).
- **In progress** `lean-seed` — [Build and exercise the reader and its dependencies](compiler/Inventory.md#what-still-fails-when-building-the-reader).
- **Delivered** `prod-compiler` — [Quantity declarations](workloads/projects/README.md#where-does-the-element-type-end) retain the unit and distinguish a following call. Synonym resolution reports its current limit.

### Proof

- **Next** `lean-seed` — [Review proof opportunities](design/LeanProofs.md#assess-a-proof-opportunity) at the range syntax handoff.

## Milestones

### Production compiler

| Stage | Demonstrated | Still to show |
| --- | --- | --- |
| [Shared frontend](compiler/Inventory.md#quantity-type-sites) | At `e19a3ab9` all 286 outlines were clean. All 286 project reads reached EOF. 282 were clean and four bundled files failed as project copies. | Cover nested openings and check [package selection](design/Packages.md#select-the-production-schema-beside-an-experiment). |
| [Checking and CoD IR](design/CoDIR.md) | The reader connects source locations and requests to module formation. | Carry checked operations, ownership and departures through the production graph to execution. |
| [Two commands](design/Building.md#one-compiler-two-entries) | [Launch](workloads/launch/Read.cod) reads two billing projects. [Diagnostic delivery](workloads/delivery/README.md) returns 74 after cleanup on a failed write or flush. | For a rate of 42, `cod` prints 42 once. `cfe` builds silently and the saved program prints 42 on launch. Failure prevents launch or replacement. |
| [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes) | Planned after the first milestone. | The production compiler checks and builds its successor without a seed. |

### CoD IR Core pilot

Deferred until after the parser. See the [comparisons](workloads/booter/README.md#cod-ir-core-pilot), [independent Lean reference](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md) and [remaining cold build](design/CorePilot.md#compare-cold-builds).

### Lean seed acceptance

**0/2 production commands built from Lean** (`cod`, `cfe`). The [remaining estimate](design/Bootstrap.md#remaining-lean-seed-work)
is **roughly 60–120 verified seed changes** for the first serial build.
Confidence is low. [Later rebuild costs](design/BooterAssessment.md#compare-the-remaining-effort)
remain open.

| Check | Verified result |
| --- | --- |
| [Clean bootstrap](design/Bootstrap.md#lean-seed-acceptance-evidence) · [dd758f6b](https://github.com/e-wrks/cod/tree/dd758f6b977575d243fa411050eecffd686d02c1) | **2/2** Lean builds. **54/54** generated C comparisons matched. **47** direct entries ran. **7** separate LLVM checks passed. |
| [Frontend](workloads/README.md#verify-a-committed-frontend-change) · [87c15ea5](https://github.com/e-wrks/cod/tree/87c15ea539b4e2adfb7fc7aac1f56fad17df99ca) | **7/7** groups passed, including **218/218** direct project reads. |
| [Sources reached during translation](design/Bootstrap.md#lean-seed-acceptance-evidence) · [dd758f6b](https://github.com/e-wrks/cod/tree/dd758f6b977575d243fa411050eecffd686d02c1) | **62/62** current compiler files and **38/68** bundled files, including **25/25** pcl. An opened file can contain unused operations. |
| [Idiomatic callers](design/Bootstrap.md#open-caller-checks) | **5 open checks** on public library routes. The grouping overloads and both [retained syntax edits](design/Bootstrap.md#two-more-checks-from-the-retained-syntax) run. |
