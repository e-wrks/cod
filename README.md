# CoD production compiler

## Needs human decision

None.

## Current work

### Dev

- **First priority** `prod-compiler` — [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes). Have the seed-built compiler build its successor and run that successor on a separate program.
- **In progress** `prod-compiler` — Resolve and check `StringBuilder.append` in `usage` with the receiver's effective methods.
- **Delivered** `prod-compiler` — [Direct status calls](compiler/Inventory.md#check-a-direct-status-body) retain a checked `Int32` literal or locate the next unsupported statement.
- **Delivered** `lean-seed` — [Generated C](design/LeanSeed.md#share-dynamic-context) shares one binding table across synchronous calls. The [forwarded callback](workloads/output/Relay.cod) writes `b` to the writer that `during` installs.

### Proof

- **Next** `lean-seed` — [Review proof opportunities](design/LeanProofs.md#assess-a-proof-opportunity) at the next seed or syntax family handoff.

## Milestones

### Production compiler

| Stage | Demonstrated | Still to show |
| --- | --- | --- |
| [Production reader built by the Lean seed](compiler/Inventory.md#reserved-words-and-body-openings) | Each entry opened the same 97 sources as its seed translation, including 24 pcl files. The [earlier comparison](https://github.com/e-wrks/cod/pull/979#pullrequestreview-6558538930) included two more signature files. | Fix grammar gaps that affect the compiler build now and track the rest for [full coverage](design/Parsing.md#complete-the-production-parser). |
| [Shared frontend](compiler/Inventory.md#reserved-words-and-body-openings) | At `26367085` all 299 outlines were clean. All project reads reached EOF. Four bundled files still failed as project copies. | Check the selected bodies in their declaring interpretations. |
| [Checking and CoD IR](design/CoDIR.md) | The reader connects source locations and requests to module formation. | Carry checked operations, ownership and departures through the production graph to execution. |
| [Two commands](design/Building.md#one-compiler-two-entries) | [Both entries](workloads/launch/commands.py) report failed reads and preserve the output. A failed diagnostic write returns 74. | For a rate of 42, `cod` prints 42 once. `cfe` builds silently and the saved program prints 42 on launch. Failure prevents launch or replacement. |
| [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes) | Both entries reach the first `message.append` in `usage`. | Build the successor with production alone and run it on an independent input. |

### CoD IR Core pilot

Further work is deferred during direct bootstrap. See the [comparisons](workloads/booter/README.md#cod-ir-core-pilot), [independent Lean reference](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md) and [remaining cold build](design/CorePilot.md#compare-cold-builds).

### Lean seed acceptance

**2/2 seed-built entries read source, 0/2 working compiler commands** (`cod`, `cfe`).
[Direct bootstrap](https://github.com/e-wrks/cod-lang/blob/v0.12.1/design/ProductionCompilerRoadmap.md#building-from-lean-4)
still needs evidence that the seed translates the production code for diagnostic analysis and emission.
The [remaining estimate](design/Bootstrap.md#remaining-lean-seed-work)
is **roughly 60–120 verified seed changes** for the first serial build.
Confidence is low. [Later rebuild costs](design/BooterAssessment.md#compare-the-remaining-effort)
remain open.

| Check | Verified result |
| --- | --- |
| [Clean bootstrap](design/Bootstrap.md#lean-seed-acceptance-evidence) · [f67c5303](https://github.com/e-wrks/cod/tree/f67c5303f49e3cf65eebb2a7baa04ecbd0173a58) | **2/2** Lean builds. **55/55** generated C comparisons matched. **48** direct entries ran. **7** LLVM 23.1.7 checks passed. |
| [Frontend](workloads/README.md#verify-a-committed-frontend-change) · [ac4545c9](https://github.com/e-wrks/cod/tree/ac4545c972f5522fc0c464d58a5a50a9ac4c1b87) | **7/7** groups passed, including **233/233** direct project reads. |
| [Sources reached during translation](design/Bootstrap.md#lean-seed-acceptance-evidence) · [f670317b](https://github.com/e-wrks/cod/tree/f670317b49cc11a355e77c4976b4b3919cbcc15d) | **62/62** compiler files at that revision and **38/68** bundled files, including **25/25** pcl. An opened file can contain unused operations. |
| [Idiomatic callers](design/Bootstrap.md#open-caller-checks) | **5 open checks** on public library routes. The grouping overloads and both [retained syntax edits](design/Bootstrap.md#two-more-checks-from-the-retained-syntax) run. |
