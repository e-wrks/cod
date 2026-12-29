# CoD production compiler

## Needs human decision

For the [labelled source_position call](workloads/booter/word/README.md#next-translation-decision), should the native CoD process interpret the prepared operations, execute them through a JIT, or link emitted code? Interpretation adds an executor to maintain. The JIT and linked options need an interface for live loans and either runtime compilation or another build step. [Booter adoption](design/BooterAssessment.md#should-we-add-a-cod-booter) stays open until the pilot results are available.

## Current work

### Dev

- **In progress** `core-pilot` — [Trace the cold build](design/CorePilot.md#compare-cold-builds) from the two operations to a translator that can rebuild changed sources on fixed Lean.
- **Delivered** `core-pilot` — [Hand-wired word and named](workloads/booter/word/README.md) emit in one CoD process with no saved DBMR. Redirecting one operand loses two nonempty matches in the linked program.
- **Delivered** `lean-seed` — [Two emission counters](workloads/booter/core/__main__.cod) advance independently through writable call operators, including a discarded result.
- **Delivered** `core-pilot` — [Project either offset through LLVM](workloads/booter/projection/README.md). Invalid fields stop before publication. A failed write returns 74 after release.
- **Delivered** `prod-compiler` — [Write both client reports and the declaration](workloads/delivery/README.md#two-requesting-sites-and-one-declaration). Partial delivery leaves the same read available for replay.

### Proof

- **Verified** `cod-ir` — [Four Lean proofs](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md) cover a native Lean graph in memory. Redirecting the past operand to the first projection is rejected even when both offsets are equal.
- **Verified** `cod-ir` — The [Lean-only named loop](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md) stops after 0, 1 or 11 byte pairs on a length, first-byte or last-byte mismatch. Resuming on a mismatch accepts both misspellings.
- **Verified** `cod-ir` — [Byte origins in Lean](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#which-bytes-reached-the-comparison) distinguish the source at `first + i` from the name at `i`.

## Milestones

### CoD IR Core pilot

In the [source experiment](design/CorePilot.md#start-inside-the-translator), changing one operand lost the match for `SourceLines` and preserved the empty-name result. The [earlier lookup trial](design/BooterAssessment.md#change-a-library-on-both-sides) matched 4,206 spans after a shared library edit. Rebuilding the translator with that edit required extending Lean. The [independent Lean checks](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md) cover the miswired call and the loop’s mismatch edge. The [CoD graph](workloads/booter/word/README.md) and its mutation both emitted verified bitcode. The [cold build on fixed Lean](design/CorePilot.md#compare-cold-builds) remains open.

### Lean seed acceptance

**0/2 production commands built from Lean** (`cod`, `cfe`). The [remaining estimate](design/Bootstrap.md#remaining-lean-seed-work)
is **roughly 60–130 changes** for the first serial build.
Confidence is low. [Later rebuild costs](design/BooterAssessment.md#compare-the-remaining-effort)
remain open.

| Check | Verified result |
| --- | --- |
| [Clean bootstrap](design/Bootstrap.md#lean-seed-acceptance-evidence) · [3bd7115f](https://github.com/e-wrks/cod/tree/3bd7115f0b6fb568b9c662be1594e19e24803a47) | **2/2** Lean builds. **48/48** generated C comparisons matched. **46** direct entries ran. Separate LLVM runs linked and exercised [projection](workloads/booter/projection/README.md) and [word](workloads/booter/word/README.md). |
| [Frontend](workloads/README.md#verify-a-committed-frontend-change) · [3bd7115f](https://github.com/e-wrks/cod/tree/3bd7115f0b6fb568b9c662be1594e19e24803a47) | **7/7** groups passed, including **189/189** direct project reads. |
| [Sources reached during translation](design/Bootstrap.md#lean-seed-acceptance-evidence) · [3bd7115f](https://github.com/e-wrks/cod/tree/3bd7115f0b6fb568b9c662be1594e19e24803a47) | **59/59** current compiler files and **38/68** bundled files, including **25/25** pcl. An opened file can contain unused operations. |
| [Idiomatic callers](design/Bootstrap.md#open-caller-checks) | **5 open checks** on public library routes. The grouping overloads and both [retained syntax edits](design/Bootstrap.md#two-more-checks-from-the-retained-syntax) run. |

### Production compiler

| Stage | Demonstrated | Still to show |
| --- | --- | --- |
| [Shared frontend](compiler/Inventory.md#reader-survey-for-cod-v0110) | In the CoD v0.11.0 survey all 225 project reads reached the end and 221 were clean, including all 54 compiler inputs. The [project reader](design/CompilerState.md#keep-full-syntax-for-each-project-read) keeps each reached revision’s grouped syntax and [selected findings](compiler/Inventory.md#keeping-the-selected-issues-after-parsing) after return. | Keep reporting later errors when syntax is incomplete. The [stable schema and local experiment](design/Packages.md#select-the-production-schema-beside-an-experiment) remain a design case for package selection. |
| [Checking and CoD IR](design/CoDIR.md) | The reader connects source locations and requests to module formation. | Carry checked operations, ownership and departures through the production graph to execution. |
| [Two commands](design/Building.md#one-compiler-two-entries) | The [launch workload](workloads/launch/Read.cod) reads two billing projects using a host argument and returns a status through cleanup. The [diagnostic workload](workloads/delivery/README.md) delivers live or retained findings and returns 74 through cleanup on a failed write or final flush. | For a rate of 42, `cod` prints 42 once. `cfe` builds silently and the saved program prints 42 on launch. Failure prevents launch or replacement. |
| [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes) | Planned after the first milestone. | The production compiler checks and builds its successor without a seed. |
