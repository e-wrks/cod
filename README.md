# CoD production compiler

## Needs human decision

No decision is needed now. Revisit [booter adoption](design/BooterAssessment.md#should-we-add-a-cod-booter) after the pilot.

## Current work

### Dev

- **In progress** `core-pilot` — Trace the [cold rebuild](design/CorePilot.md#compare-cold-builds) with the edited pcl and the remaining shared LLVM target work.
- **Delivered** `core-pilot` — Both [on-demand entries](workloads/booter/labels/README.md#run-the-prepared-call) feed their plans to the existing C comparison. The three-cycle and reversed receipt preserve line and column.
- **Delivered** `prod-compiler` — The [binder setup](compiler/core/Requests.cod) reads with positional owner clauses before the next binding and the final return.
- **Delivered** `core-pilot` — [MCJIT](workloads/booter/jit/README.md) and the [interpreter](workloads/booter/labels/README.md) run the same hand-wired binder. A fourth input or a positional input after a displacement rejects the call.
- **Delivered** `core-pilot` — [Hand-wired word and named](workloads/booter/word/README.md) emit in one CoD process with no saved DBMR. Redirecting one operand loses two nonempty matches in the linked program.
- **Delivered** `lean-seed` — [Two emission counters](workloads/booter/core/__main__.cod) advance independently through writable call operators, including a discarded result.
- **Delivered** `core-pilot` — [Project either offset through LLVM](workloads/booter/projection/README.md). Invalid fields stop before publication. A failed write returns 74 after release.

### Proof

- **Delivered** `cod-ir` — [A returned reader](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#when-does-the-reader-supply-h) can open an owner once on selection or separately on each read.
- **Delivered** `cod-ir` — [Bounded results](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#which-owner-did-the-producer-select) have separate openings even when the caller leaves an owner unnamed.
- **Delivered** `cod-ir` — The [owner guard](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#when-can-the-targets-be-compared) precedes target comparison. Equal offsets in distinct regions do not establish identity.
- **Delivered** `cod-ir` — [Two diagnostics](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#two-diagnostics-with-one-span) retain distinct snapshots even at identical byte offsets.
- **Delivered** `cod-ir` — [Result fields](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#which-value-reaches-the-column) remain distinct before the caller reorders or omits either one.
- **Verified** `cod-ir` — In the [independent Lean graph](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#which-argument-supplies-the-line-start), arguments target slots 1/2/0 in written order. The callee reads the saved values in order 2/0/1. Swapping the two offsets can still bind legally and fail the origin check.
- **Delivered** `cod-ir` — [Result ownership](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#which-region-did-this-call-return) is recorded.
- **Delivered** `cod-ir` — [The owning relay](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#who-forwards-the-upload-failure) and [the retry](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#which-cause-does-the-retry-keep) retain distinct causes. The [receiving overlap](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#what-still-reads-the-payload) records which borrowed payload is still read. An overlap checker remains open.
- **Delivered** `cod-ir` — The [deferred factory](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#which-receiver-did-the-factory-return) keeps the saved action and uses the live supplies. A [transparent catch](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#which-object-does-the-holder-take) distinguishes two wrapper selections.
- **Delivered** `cod-ir` — [Argument order and defaults](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#which-offset-starts-the-line) distinguish preparing 1, 9, 7 from binding 1, 7, 9 at entry.
- **Verified** `cod-ir` — [Four Lean proofs](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md) cover a native Lean graph in memory. Redirecting the past operand to the first projection is rejected even when both offsets are equal.
- **Verified** `cod-ir` — The [Lean-only named loop](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md) stops after 0, 1 or 11 byte pairs on a length, first-byte or last-byte mismatch. Resuming on a mismatch accepts both misspellings.
- **Verified** `cod-ir` — [Byte origins in Lean](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#which-bytes-reached-the-comparison) distinguish the source at `first + i` from the name at `i`.

## Milestones

### CoD IR Core pilot

At byte 9 both entries [prepare the three-cycle](workloads/booter/labels/README.md#run-the-prepared-call) as 7, 9, 1. The C target uses saved positions 2/0/1 to pass 1, 7, 9. The two entries still require the original pcl to build. The [cold rebuild and shared LLVM target](design/CorePilot.md#compare-cold-builds) remain open. [Independent Lean graphs](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md) do not inspect the running CoD graph.

### Lean seed acceptance

**0/2 production commands built from Lean** (`cod`, `cfe`). The [remaining estimate](design/Bootstrap.md#remaining-lean-seed-work)
is **roughly 60–120 verified seed changes** for the first serial build.
Confidence is low. [Later rebuild costs](design/BooterAssessment.md#compare-the-remaining-effort)
remain open.

| Check | Verified result |
| --- | --- |
| [Clean bootstrap](design/Bootstrap.md#lean-seed-acceptance-evidence) · [937f7b80](https://github.com/e-wrks/cod/tree/937f7b8039e0961256e5440059e96b20dc5c7451) | **2/2** Lean builds. **50/50** generated C comparisons matched. **47** direct entries ran. Separate LLVM runs linked and exercised [projection](workloads/booter/projection/README.md), [word](workloads/booter/word/README.md) and [native labels](workloads/booter/jit/README.md). |
| [Frontend](workloads/README.md#verify-a-committed-frontend-change) · [937f7b80](https://github.com/e-wrks/cod/tree/937f7b8039e0961256e5440059e96b20dc5c7451) | **7/7** groups passed, including **198/198** direct project reads. |
| [Sources reached during translation](design/Bootstrap.md#lean-seed-acceptance-evidence) · [937f7b80](https://github.com/e-wrks/cod/tree/937f7b8039e0961256e5440059e96b20dc5c7451) | **61/61** current compiler files and **38/68** bundled files, including **25/25** pcl. An opened file can contain unused operations. |
| [Idiomatic callers](design/Bootstrap.md#open-caller-checks) | **5 open checks** on public library routes. The grouping overloads and both [retained syntax edits](design/Bootstrap.md#two-more-checks-from-the-retained-syntax) run. |

### Production compiler

| Stage | Demonstrated | Still to show |
| --- | --- | --- |
| [Shared frontend](compiler/Inventory.md#reader-survey-for-cod-v0110) | In the CoD v0.11.0 survey all 225 project reads reached the end and 221 were clean, including all 54 compiler inputs. The [project reader](design/CompilerState.md#keep-full-syntax-for-each-project-read) keeps each reached revision’s grouped syntax and [selected findings](compiler/Inventory.md#keeping-the-selected-issues-after-parsing) after return. | Keep reporting later errors when syntax is incomplete. The [stable schema and local experiment](design/Packages.md#select-the-production-schema-beside-an-experiment) remain a design case for package selection. |
| [Checking and CoD IR](design/CoDIR.md) | The reader connects source locations and requests to module formation. | Carry checked operations, ownership and departures through the production graph to execution. |
| [Two commands](design/Building.md#one-compiler-two-entries) | The [launch workload](workloads/launch/Read.cod) reads two billing projects using a host argument and returns a status through cleanup. The [diagnostic workload](workloads/delivery/README.md) delivers live or retained findings and returns 74 through cleanup on a failed write or final flush. | For a rate of 42, `cod` prints 42 once. `cfe` builds silently and the saved program prints 42 on launch. Failure prevents launch or replacement. |
| [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes) | Planned after the first milestone. | The production compiler checks and builds its successor without a seed. |
