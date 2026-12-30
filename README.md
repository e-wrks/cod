# CoD production compiler

## Needs human decision

Which [callback does `retry_once() {{{ behave @send(); }}}` supply](compiler/Inventory.md#a-group-starting-with-a-full-scope)?

How should a [word after an omitted stop](https://github.com/e-wrks/cod-lang/issues/32#issuecomment-8209356392) group when both readings fit?

## Current work

### Dev

- **First priority** `prod-compiler` — [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes). Have the seed-built compiler build its successor and run that successor on a separate program.
- **In progress** `prod-compiler` — The first milestone is to [complete the production lexer and parser](design/Parsing.md#complete-the-production-parser) with bundled pcl. Exercise the `cfe` entry and every selected compiler dependency.
- **Delivered** `prod-compiler` — [Calls retain their own generic arguments](workloads/projects/README.md#a-clause-before-the-next-call) before a second invocation or transfer.

### Proof

- **Next** `lean-seed` — [Review proof opportunities](design/LeanProofs.md#assess-a-proof-opportunity) at the next seed or syntax family handoff.

## Milestones

### Production compiler

| Stage | Demonstrated | Still to show |
| --- | --- | --- |
| [Shared frontend](compiler/Inventory.md#a-clause-before-the-next-call) | At `e80baae3` all 288 outlines were clean. All 288 project reads reached EOF. 284 were clean and four bundled files failed as project copies. | Cover nested openings and check [package selection](design/Packages.md#select-the-production-schema-beside-an-experiment). |
| [Checking and CoD IR](design/CoDIR.md) | The reader connects source locations and requests to module formation. | Carry checked operations, ownership and departures through the production graph to execution. |
| [Two commands](design/Building.md#one-compiler-two-entries) | [Launch](workloads/launch/Read.cod) reads two billing projects. [Diagnostic delivery](workloads/delivery/README.md) returns 74 after cleanup on a failed write or flush. | For a rate of 42, `cod` prints 42 once. `cfe` builds silently and the saved program prints 42 on launch. Failure prevents launch or replacement. |
| [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes) | Planned after the first milestone. | The production compiler checks and builds its successor without a seed. |

### CoD IR Core pilot

Further work is deferred during direct bootstrap. See the [comparisons](workloads/booter/README.md#cod-ir-core-pilot), [independent Lean reference](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md) and [remaining cold build](design/CorePilot.md#compare-cold-builds).

### Lean seed acceptance

**0/2 production commands built from Lean** (`cod`, `cfe`). The [remaining estimate](design/Bootstrap.md#remaining-lean-seed-work)
is **roughly 60–120 verified seed changes** for the first serial build.
Confidence is low. [Later rebuild costs](design/BooterAssessment.md#compare-the-remaining-effort)
remain open.

| Check | Verified result |
| --- | --- |
| [Clean bootstrap](design/Bootstrap.md#lean-seed-acceptance-evidence) · [f670317b](https://github.com/e-wrks/cod/tree/f670317b49cc11a355e77c4976b4b3919cbcc15d) | **2/2** Lean builds. **55/55** generated C comparisons matched. **48** direct entries ran. **7** separate LLVM checks passed. |
| [Frontend](workloads/README.md#verify-a-committed-frontend-change) · [e80baae3](https://github.com/e-wrks/cod/tree/e80baae30b5b78612d811489b5bea3efae16cc66) | **7/7** groups passed, including **220/220** direct project reads. |
| [Sources reached during translation](design/Bootstrap.md#lean-seed-acceptance-evidence) · [f670317b](https://github.com/e-wrks/cod/tree/f670317b49cc11a355e77c4976b4b3919cbcc15d) | **62/62** current compiler files and **38/68** bundled files, including **25/25** pcl. An opened file can contain unused operations. |
| [Idiomatic callers](design/Bootstrap.md#open-caller-checks) | **5 open checks** on public library routes. The grouping overloads and both [retained syntax edits](design/Bootstrap.md#two-more-checks-from-the-retained-syntax) run. |
