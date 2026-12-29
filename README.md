# CoD production compiler

## Needs human decision

**Should we add a CoD booter?** [Review the evidence and alternatives](design/BooterAssessment.md#should-we-add-a-cod-booter). The recommendation is to keep the direct Lean build for now.

## Current work

### Dev

- **Assessed** `lean-seed` — [All 19 specification chapters](design/BooterAssessment.md#start-from-the-released-language) reviewed. Rebuilding against the edited pcl required extending Lean. A translator built with [earlier dependencies](design/BooterAssessment.md#pin-the-translator-dependencies-independently) could process the edited target.
- **In progress** `lean-seed` — Keep the written receiver start separate from the [method name](design/LeanSeed.md#supply-the-requested-logging-site).
- **Delivered** `lean-seed` — The [delivery observer](workloads/delivery/README.md#two-owners-of-the-same-findings) distinguishes the caller, the intrinsic in the declaration and an explicitly supplied site.
- **Delivered** `prod-compiler` — Read the [source location helper](workloads/projects/types/ReportSite.cod) with both builtin names selected in its own file. Callers can request the default through a rename.
- **Delivered** `prod-compiler` — [Write both client reports and the declaration](workloads/delivery/README.md#two-requesting-sites-and-one-declaration). Partial delivery of the third leaves the same read available for replay.

### Proof

- **In progress** `cod-ir` — Represent the [nominal Iterable contract](https://github.com/e-wrks/cod-lang/blob/main/spec/Iteration.md#direct-iteration-over-an-iterable) for Jo and Lin.
- **Delivered** `cod-ir` — The [IR graph](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md) records [ownership across handoffs](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#who-still-owns-a) and [separate traversals of one saved slice](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#one-slice-several-uses).
- **Verified** `cod-ir` — The [billing reference](https://github.com/e-wrks/cod-lang/blob/main/ir/Quote.lean) distinguishes methods 2, 3 and 2 at the same price of 10.

## Milestones

### Lean seed acceptance

**0/2 production commands built from Lean** (`cod`, `cfe`). The [remaining estimate](design/Bootstrap.md#remaining-lean-seed-work)
is **roughly 60–130 changes** for the first serial build.
Confidence is low. [Later rebuild costs](design/BooterAssessment.md#compare-the-remaining-effort)
remain open.

| Check | Verified result |
| --- | --- |
| [Clean bootstrap](design/Bootstrap.md#lean-seed-acceptance-evidence) · [9c8ae93d](https://github.com/e-wrks/cod/tree/9c8ae93d9903fc815a6a7a18a2d2a9b1c311645e) | **2/2** Lean builds. **45/45** generated C comparisons matched. All **45/45** checked-in workload entries ran. |
| [Frontend](workloads/README.md#verify-a-committed-frontend-change) · [9c8ae93d](https://github.com/e-wrks/cod/tree/9c8ae93d9903fc815a6a7a18a2d2a9b1c311645e) | **7/7** groups passed, including **179/179** direct project reads. |
| [Sources reached during translation](design/Bootstrap.md#lean-seed-acceptance-evidence) · [9c8ae93d](https://github.com/e-wrks/cod/tree/9c8ae93d9903fc815a6a7a18a2d2a9b1c311645e) | **54/54** current compiler files and **38/68** bundled files, including **25/25** pcl. An opened file can contain unused operations. |
| [Idiomatic callers](design/Bootstrap.md#open-caller-checks) | **5 open checks** on public library routes. The grouping overloads and both [retained syntax edits](design/Bootstrap.md#two-more-checks-from-the-retained-syntax) run. |

### Production compiler

| Stage | Demonstrated | Still to show |
| --- | --- | --- |
| [Shared frontend](compiler/Inventory.md#reader-survey-for-cod-v0110) | In the CoD v0.11.0 survey all 225 project reads reached the end and 221 were clean, including all 54 compiler inputs. The [project reader](design/CompilerState.md#keep-full-syntax-for-each-project-read) keeps each reached revision’s grouped syntax and [selected findings](compiler/Inventory.md#keeping-the-selected-issues-after-parsing) after return. | Keep reporting later errors when syntax is incomplete. The [stable schema and local experiment](design/Packages.md#select-the-production-schema-beside-an-experiment) remain a design case for package selection. |
| [Checking and CoD IR](design/CoDIR.md) | The reader connects source locations and requests to module formation. | Carry checked operations, ownership and departures through the production graph to execution. |
| [Two commands](design/Building.md#one-compiler-two-entries) | The [launch workload](workloads/launch/Read.cod) reads two billing projects using a host argument and returns a status through cleanup. The [diagnostic workload](workloads/delivery/README.md) delivers live or retained findings and returns 74 through cleanup on a failed write or final flush. | For a rate of 42, `cod` prints 42 once. `cfe` builds silently and the saved program prints 42 on launch. Failure prevents launch or replacement. |
| [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes) | Planned after the first milestone. | The production compiler checks and builds its successor without a seed. |
