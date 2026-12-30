# CoD production compiler

## Needs human decision

None.

## Current work

### Dev

- **First priority** `prod-compiler` — [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes). Have the seed-built compiler build its successor and run that successor on a separate program.
- **In progress** `seed-translator` — [Prepare values in written order](design/HaskellSeed.md#prepare-the-value-or-the-loan). At `f77a56de` a later UTF-8 decode changed an earlier Rune argument from 65 to 66.
- **Next** `seed-translator` — Run the original [ordered choice](bundled/pcl/Choice.cod#L293-L309) and [label](bundled/pcl/Choice.cod#L53-L88) with delayed hint updates, including a successful transfer out of the second arm. Both complete commands still stop at [the null arm after check_calls](compiler/Command.cod#L122-L124) before C++ emission.
- **Delivered** `seed-translator` — [Choosing members](translator/README.md#keep-the-target-of-the-successful-supplier) read both wildcard and explicit lists with a bounded retry routine. A write through the result of `choose` reached only the successful supplier’s target.
- **Delivered** `seed-translator` — [Default groups and standalone exports](translator/README.md#keep-the-consumed-span-while-the-reader-advances) kept their written bounds. A later group left the initial module doclet intact.

### Proof

- **Next** `CoD IR` — [Develop the CoD IR reference](design/CoDIR.md) against production callers.

## Milestones

### Production compiler

The [CoD seed translator](design/HaskellSeed.md) in `translator/` produces [separate C++ units](translator/README.md#translate-and-run-a-launch) for the [shared Clang++ toolchain](tools/README.md). The [usage client](translator/README.md#check-imported-helpers) linked across 101 sources. The milestone still requires rebuilding both production entries and comparing the sources selected for each. The [earlier reader results](design/Bootstrap.md#historical-comparisons) below used the Lean seed.

| Stage | Demonstrated | Still to show |
| --- | --- | --- |
| [Production reader built by the Lean seed](compiler/Inventory.md#reserved-words-and-body-openings) | Each entry opened the same 97 sources as its seed translation, including 24 pcl files. The [earlier comparison](https://github.com/e-wrks/cod/pull/979#pullrequestreview-6558538930) included two more signature files. | Fix grammar gaps that affect the compiler build now and track the rest for [full coverage](design/Parsing.md#complete-the-production-parser). |
| [Shared frontend](compiler/Inventory.md#reserved-words-and-body-openings) | At `26367085` all 299 outlines were clean. All project reads reached EOF. Four bundled files still failed as project copies. | Check the selected bodies in their declaring interpretations. |
| [Checking and CoD IR](design/CoDIR.md) | The reader connects source locations and requests to module formation. | Carry checked operations, ownership and departures through the production graph to execution. |
| [Two commands](design/Building.md#one-compiler-two-entries) | [Both entries](workloads/launch/commands.py) report failed reads and preserve the output. A failed diagnostic write returns 74. | For a rate of 42, `cod` prints 42 once. `cfe` builds silently and the saved program prints 42 on launch. Failure prevents launch or replacement. |
| [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes) | Both entries reach the protected diagnostic write. | Build the successor with production alone and run it on an independent input. |

### CoD IR Core pilot

Further work is deferred during direct bootstrap. See the [comparisons](workloads/booter/README.md#cod-ir-core-pilot), [independent Lean reference](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md) and [remaining cold build](design/CorePilot.md#compare-cold-builds).

### Lean seed acceptance

Historical result at [the transition](https://github.com/e-wrks/cod/tree/360ba09dcacc3d4c5a25a15f8ed6fb5a17af0ccb) — **2/2 entries read source, 0/2 working compiler commands**. Both refuse program preparation. The [old effort estimate](design/Bootstrap.md#remaining-lean-seed-work) applies only to that route.

| Check | Verified result |
| --- | --- |
| [Clean bootstrap](design/Bootstrap.md#lean-seed-acceptance-evidence) · [f67c5303](https://github.com/e-wrks/cod/tree/f67c5303f49e3cf65eebb2a7baa04ecbd0173a58) | **2/2** Lean builds. **55/55** generated C comparisons matched. **48** direct entries ran. **7** LLVM 23.1.7 checks passed. |
| [Frontend](workloads/README.md#verify-a-committed-frontend-change) · [ac4545c9](https://github.com/e-wrks/cod/tree/ac4545c972f5522fc0c464d58a5a50a9ac4c1b87) | **7/7** groups passed, including **233/233** direct project reads. |
| [Sources reached during translation](design/Bootstrap.md#lean-seed-acceptance-evidence) · [f670317b](https://github.com/e-wrks/cod/tree/f670317b49cc11a355e77c4976b4b3919cbcc15d) | **62/62** compiler files at that revision and **38/68** bundled files, including **25/25** pcl. An opened file can contain unused operations. |
| [Idiomatic callers](design/Bootstrap.md#open-caller-checks) | **5 open checks** on public library routes. The grouping overloads and both [retained syntax edits](design/Bootstrap.md#two-more-checks-from-the-retained-syntax) run. |
