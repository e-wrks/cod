# CoD production compiler

## Needs human decision

Which [callback does `retry_once() {{{ behave @send(); }}}` supply](compiler/Inventory.md#a-group-starting-with-a-full-scope)?

How should a [word after an omitted stop](https://github.com/e-wrks/cod-lang/issues/32#issuecomment-8209356392) group when both readings fit?

## Current work

### Dev

- **First priority** `prod-compiler` — [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes). Have the seed-built compiler build its successor and run that successor on a separate program.
- **In progress** `prod-compiler` — First milestone · [Production lexer and parser](design/Parsing.md#complete-the-production-parser) with bundled pcl. Trace the `cfe` entry’s calls from retained syntax into its receiving world.
- **Delivered** `prod-compiler` — [Both production commands](compiler/Inventory.md#the-command-entries-read-themselves) read their own 89 selected sources and stop before preparation.

### Proof

- **Next** `lean-seed` — [Review proof opportunities](design/LeanProofs.md#assess-a-proof-opportunity) at the next seed or syntax family handoff.

## Milestones

### Production compiler

| Stage | Demonstrated | Still to show |
| --- | --- | --- |
| [Shared frontend](compiler/Inventory.md#the-command-entries-read-themselves) | At `f76fcf41` all 291 outlines were clean. All 291 project reads reached EOF. 287 were clean and four bundled files failed as project copies. | Confirm the actual expressions and selections needed to build the compiler. |
| [Checking and CoD IR](design/CoDIR.md) | The reader connects source locations and requests to module formation. | Carry checked operations, ownership and departures through the production graph to execution. |
| [Two commands](design/Building.md#one-compiler-two-entries) | [Both entries](workloads/launch/commands.py) report failed reads and preserve the output. A failed diagnostic write returns 74. | For a rate of 42, `cod` prints 42 once. `cfe` builds silently and the saved program prints 42 on launch. Failure prevents launch or replacement. |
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
| [Frontend](workloads/README.md#verify-a-committed-frontend-change) · [f76fcf41](https://github.com/e-wrks/cod/tree/f76fcf413cc69d78f9a2535502cf3393b41f3676) | **7/7** groups passed, including **223/223** direct project reads. |
| [Sources reached during translation](design/Bootstrap.md#lean-seed-acceptance-evidence) · [f670317b](https://github.com/e-wrks/cod/tree/f670317b49cc11a355e77c4976b4b3919cbcc15d) | **62/62** compiler files at that revision and **38/68** bundled files, including **25/25** pcl. An opened file can contain unused operations. |
| [Idiomatic callers](design/Bootstrap.md#open-caller-checks) | **5 open checks** on public library routes. The grouping overloads and both [retained syntax edits](design/Bootstrap.md#two-more-checks-from-the-retained-syntax) run. |
