# CoD production compiler

## Needs human decision

No decision is needed now. [Booter adoption](design/BooterAssessment.md#should-we-add-a-cod-booter) stays open until the pilot results are available.

## Current work

### Dev

- **In progress** `core-pilot` — [Build and invoke the translator’s graph in one CoD process](design/CorePilot.md#build-and-invoke-in-one-cod-process). Wire the call that recognizes `SourceLines` by hand. No saved DBMR.
- **Delivered** `lean-seed` — [Two emission counters](workloads/booter/core/__main__.cod) advance independently through writable call operators, including a discarded result.
- **Delivered** `lean-seed` — A [location default](design/LeanSeed.md#supply-the-requested-logging-site) selects the receiver or the declaring intrinsic. Explicit supply preserves the original site.
- **Delivered** `prod-compiler` — [Write both client reports and the declaration](workloads/delivery/README.md#two-requesting-sites-and-one-declaration). Partial delivery leaves the same read available for replay.

### Proof

- **Verified** `cod-ir` — [Four Lean proofs](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md) cover a native Lean graph in memory. Redirecting the past operand to the first projection is rejected even when both offsets are equal.
- **Delivered** `cod-ir` — [Direct iteration](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#one-cursor-for-two-names) keeps one cursor per opening. [Zip](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#one-complete-pair) keeps both prepared inputs even when the body receives only one.

## Milestones

### CoD IR Core pilot

In the [source experiment](design/CorePilot.md#start-inside-the-translator), changing one operand lost the match for `SourceLines` and preserved the empty-name result. The [earlier lookup trial](design/BooterAssessment.md#change-a-library-on-both-sides) matched 4,206 spans after a shared library edit. Rebuilding the translator with that edit required extending Lean. The [independent Lean check](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md) rejected the miswire. Running the actual CoD graph and its mutation and completing the [cold build on fixed Lean](design/CorePilot.md#compare-cold-builds) remain open.

### Lean seed acceptance

**0/2 production commands built from Lean** (`cod`, `cfe`). The [remaining estimate](design/Bootstrap.md#remaining-lean-seed-work)
is **roughly 60–130 changes** for the first serial build.
Confidence is low. [Later rebuild costs](design/BooterAssessment.md#compare-the-remaining-effort)
remain open.

| Check | Verified result |
| --- | --- |
| [Clean bootstrap](design/Bootstrap.md#lean-seed-acceptance-evidence) · [2513559c](https://github.com/e-wrks/cod/tree/2513559ce1f4faa4eb9b46800d86672e717d9b81) | **2/2** Lean builds. **46/46** generated C comparisons matched. All **46/46** checked-in workload entries ran. |
| [Frontend](workloads/README.md#verify-a-committed-frontend-change) · [2513559c](https://github.com/e-wrks/cod/tree/2513559ce1f4faa4eb9b46800d86672e717d9b81) | **7/7** groups passed, including **182/182** direct project reads. |
| [Sources reached during translation](design/Bootstrap.md#lean-seed-acceptance-evidence) · [2513559c](https://github.com/e-wrks/cod/tree/2513559ce1f4faa4eb9b46800d86672e717d9b81) | **56/56** current compiler files and **38/68** bundled files, including **25/25** pcl. An opened file can contain unused operations. |
| [Idiomatic callers](design/Bootstrap.md#open-caller-checks) | **5 open checks** on public library routes. The grouping overloads and both [retained syntax edits](design/Bootstrap.md#two-more-checks-from-the-retained-syntax) run. |

### Production compiler

| Stage | Demonstrated | Still to show |
| --- | --- | --- |
| [Shared frontend](compiler/Inventory.md#reader-survey-for-cod-v0110) | In the CoD v0.11.0 survey all 225 project reads reached the end and 221 were clean, including all 54 compiler inputs. The [project reader](design/CompilerState.md#keep-full-syntax-for-each-project-read) keeps each reached revision’s grouped syntax and [selected findings](compiler/Inventory.md#keeping-the-selected-issues-after-parsing) after return. | Keep reporting later errors when syntax is incomplete. The [stable schema and local experiment](design/Packages.md#select-the-production-schema-beside-an-experiment) remain a design case for package selection. |
| [Checking and CoD IR](design/CoDIR.md) | The reader connects source locations and requests to module formation. | Carry checked operations, ownership and departures through the production graph to execution. |
| [Two commands](design/Building.md#one-compiler-two-entries) | The [launch workload](workloads/launch/Read.cod) reads two billing projects using a host argument and returns a status through cleanup. The [diagnostic workload](workloads/delivery/README.md) delivers live or retained findings and returns 74 through cleanup on a failed write or final flush. | For a rate of 42, `cod` prints 42 once. `cfe` builds silently and the saved program prints 42 on launch. Failure prevents launch or replacement. |
| [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes) | Planned after the first milestone. | The production compiler checks and builds its successor without a seed. |
