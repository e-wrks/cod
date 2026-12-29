# CoD production compiler

## Needs human decision

**Should we add a CoD booter?** [Review the evidence and alternatives](design/BooterAssessment.md#should-we-add-a-cod-booter). The recommendation is to keep the direct Lean build for now.

## Current work

### Dev

- **Assessed** `lean-seed` — [All 19 specification chapters](design/BooterAssessment.md#start-from-the-released-language) reviewed. A fixed CoD translator handled two compiler edits across 4,206 spans each. A [shared pcl edit](design/BooterAssessment.md#change-a-library-on-both-sides) blocked its rebuild. [Pinning older dependencies](design/BooterAssessment.md#pin-the-translator-dependencies-independently) worked for one upgrade.
- **In progress** `lean-seed` — Distinguish the [pcl line table and its numeric index](design/BooterAssessment.md#change-a-library-on-both-sides) in the same family.
- **Delivered** `lean-seed` — [One name for both record inputs](design/LeanSeed.md#select-a-readonly-record-input). The grouping visitor keeps 14 and 10. The direct lookup prints 3 in both declaration orders.
- **Delivered** `prod-compiler` — [Send two retained reports](workloads/delivery/README.md) through one checked session. A failed second write leaves the first visible once and both findings readable.

### Proof

- **In progress** `cod-ir` — Represent [typed messages](https://github.com/e-wrks/cod-lang/blob/main/spec/Concurrency.md#typed-messages) where the receiver validates an ordinary packet before making it available.
- **Delivered** `cod-ir` — The [IR graph](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md) represents [one placement for both owners in `build_index`](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#one-placement-for-two-owners), [DBMR publication](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#two-writers-one-filename), [one correspondence for two roots](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#two-roots-one-correspondence) and [embedded selections](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#two-children-and-one-shared-selection).
- **Verified** `cod-ir` — The [billing reference](https://github.com/e-wrks/cod-lang/blob/main/ir/Quote.lean) distinguishes methods 2, 3 and 2 at the same price of 10.

## Milestones

### Lean seed acceptance

**0/2 production commands built from Lean** (`cod`, `cfe`). The [remaining estimate](design/Bootstrap.md#remaining-lean-seed-work)
is **roughly 60–130 changes** for the first serial build.
Confidence is low. [Later rebuild costs](design/BooterAssessment.md#compare-the-remaining-effort)
remain open.

| Check | Verified result |
| --- | --- |
| [Clean bootstrap](design/Bootstrap.md#lean-seed-acceptance-evidence) · [62dba408](https://github.com/e-wrks/cod/tree/62dba4085b50481c5cda7033c7a874d31cf09519) | **2/2** Lean builds. **45/45** generated C comparisons matched. All **45/45** checked-in workload entries ran. |
| [Frontend](workloads/README.md#verify-a-committed-frontend-change) · [62dba408](https://github.com/e-wrks/cod/tree/62dba4085b50481c5cda7033c7a874d31cf09519) | **7/7** groups passed, including **179/179** direct project reads. |
| [Sources reached during translation](design/Bootstrap.md#lean-seed-acceptance-evidence) · [62dba408](https://github.com/e-wrks/cod/tree/62dba4085b50481c5cda7033c7a874d31cf09519) | **54/54** current compiler files and **38/68** bundled files, including **25/25** pcl. An opened file can contain unused operations. |
| [Idiomatic callers](design/Bootstrap.md#open-caller-checks) | **5 open checks** on public library routes. The grouping overloads and both [retained syntax edits](design/Bootstrap.md#two-more-checks-from-the-retained-syntax) run. |

### Production compiler

| Stage | Demonstrated | Still to show |
| --- | --- | --- |
| [Shared frontend](compiler/Inventory.md#reader-survey-for-cod-v0110) | In the CoD v0.11.0 survey all 225 project reads reached the end and 221 were clean, including all 54 compiler inputs. The [project reader](design/CompilerState.md#keep-full-syntax-for-each-project-read) keeps each reached revision’s grouped syntax and [selected findings](compiler/Inventory.md#keeping-the-selected-issues-after-parsing) after return. | Keep reporting later errors when syntax is incomplete. The [stable schema and local experiment](design/Packages.md#select-the-production-schema-beside-an-experiment) remain a design case for package selection. |
| [Checking and CoD IR](design/CoDIR.md) | The reader connects source locations and requests to module formation. | Carry checked operations, ownership and departures through the production graph to execution. |
| [Two commands](design/Building.md#one-compiler-two-entries) | The [launch workload](workloads/launch/Read.cod) reads two billing projects using a host argument and returns a status through cleanup. The [diagnostic workload](workloads/delivery/README.md) delivers live or retained findings and returns 74 through cleanup on a failed write or final flush. | For a rate of 42, `cod` prints 42 once. `cfe` builds silently and the saved program prints 42 on launch. Failure prevents launch or replacement. |
| [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes) | Planned after the first milestone. | The production compiler checks and builds its successor without a seed. |
