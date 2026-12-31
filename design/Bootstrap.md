# Building CoD from source

[Decision index](README.md) · [Bootstrap decision](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#building-from-haskell) · [First production milestone](Building.md#what-establishes-readiness)

A maintainer starts from source without a CoD compiler. Build the
[CoD seed translator](HaskellSeed.md) in `translator/` with Stack and
its pinned Stackage snapshot. The executable is `cod-seed-translator`.
Use Megaparsec to read the trusted, correct CoD sources. Resolve their uses in [isolated module worlds](CompilerState.md#one-region-per-module-world),
[generate a C++ source directory for each module](HaskellSeed.md#generate-a-source-directory-for-each-module)
and build the first production compiler with the
[shared Clang++ toolchain](../tools/README.md).
Lean is now reserved for CoD IR design and proofs.

**Independent self-hosting is the first priority.** The first milestone exercises the [production lexer and parser](Parsing.md#complete-the-production-parser) with bundled pcl on the compiler and its selected dependencies. Keep full grammar as the design scope. Exercise the reader through the saved
[`cfe` build](Building.md#one-compiler-two-entries) and the compiler it
shares with `cod`. Build the real entry and its selected dependencies
with the seed translator. Use that executable to read, resolve, check
and compile the same sources into a runnable successor. Run the successor
on an independent program with a known result. Record the revisions,
commands, selected dependencies and outcomes for both builds. No seed translator
or booter may perform the successor build.

Follow the next missing operation in that path. Fail explicitly where
the operation is unavailable. Record [peripheral gaps](../compiler/Inventory.md)
with their triggering inputs and revisit them after self-hosting.
Preserve the [Core pilot](CorePilot.md) and comparisons for later.

Keep both the seed translator and the first production build single-threaded.
Preserve [current dynamic supplies and lexical captures](HaskellSeed.md#calls-and-cleanup)
through cleanup. Revisit parallel compilation after independent self-hosting.

## Keep both bootstrap stages practical

The scarce resource is engineering time to [independent self-hosting](#what-each-build-establishes).
Accept substantial slowdowns in both the Haskell seed translator and
the first compiler built from its C++ when that simplifies delivery.
Keep the real build correct and practical. Neither stage has a speed
threshold or a benchmark prerequisite. If an actual build becomes
impractical, identify the caller, cost and simplest remedy. Leave
speculative optimization for later.

**Minimize surprise.** Follow the agreed design. To depart from it,
record the specific constraint, why the expected approach falls short,
and how far the exception applies. Review existing deviations on the
same terms. Prefer predictable behavior over speculative machine speed.

For active effect bindings the seed translator should use thread-local
storage (TLS) by default. The [earlier emitter](https://github.com/e-wrks/cod/blob/f451ff30243830962184830c3d581010bd55bc80/translator/src/CoD/Cpp.hs#L244-L246)
passed a context reference through generated calls. The
[shared launch context](../translator/README.md#share-launch-state-on-each-thread)
now uses one thread-local definition for the bindings and the remaining
launch state. This keeps initialization in one place and removes the
implicit input from ordinary procedures and function values.
Keep the active bindings shared across compilation units on the same
thread and restore shadowed bindings on every exit.

Use a copy when the caller needs a value, a direct descriptor when
it needs a loan, or a separate pass when that makes decisions easier
to share. Follow the [translator guidance](HaskellSeed.md#share-operations-across-callers)
and retain the [pass boundaries](CompilerState.md#never-restart-a-pass-from-entry).
The successor retains the ordinary production targets.

## Maintaining the compiler in CoD

**Optimize for the people and agents who read, write and maintain large CoD
projects.** Writing the production compiler in CoD gives us a demanding
project on which to improve the language, libraries and tools throughout
bootstrap and after self-hosting.

Consider a maintainer investigating why a [fixed pointer binding](Parsing.md#use-the-compiler-to-improve-pcl)
became mutable after a module started exporting a name. Starting from the
affected source, can a new reader find the decision, explain the interaction
and change it once? Can a reviewer see which other callers are affected
and verify the repair without the original conversation? Count the work
on both sides of a library interface. A shorter call can still require
every author to reconstruct the same hidden ordering rule.

When an ordinary edit is hard, show the troublesome code and the CoD the
author wanted to write. Locate the obstacle in the compiler's organization,
the [seed translator's coverage](#what-the-seed-needs), a library interface, a tool or
the language itself. Improve the responsible layer and try the edit again
in the compiler. Bring changes to the language contract to
[design review](../AGENTS.md#start-with-the-caller). Track the support needed by the original caller through delivery.

**Ordinary production performance.** The following comparison excludes
[both bootstrap stages](#keep-both-bootstrap-stages-practical). Machine
performance in the same order of magnitude as hand-optimized code is
acceptable. Compare equivalent work on representative inputs,
including the same results, diagnostics and lifetime obligations. Within
that range, prefer the design that makes the change easier to understand,
implement and review. Investigate a larger gap or a cost that obstructs
the real workflow, such as a long wait for feedback after an edit. Keep
the [distinct command targets](Building.md#one-compiler-two-entries).

### Give compiler quantities distinct types

A diagnostic for the [edited revision](../workloads/revisions/__main__.cod)
starts at line 2, byte column 4. The first byte is LF, followed by a
three-byte character. At [764ab34](https://github.com/e-wrks/cod/blob/764ab340fa307d603507e65302fb734d31b3599d/examples/revisions/Compare.cod),
both numbers travel as `UInt64`. Swapping the two values in the last
return preserves all four labels and silently reports line 4, column 2.

Prefer [numeric brands](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Storage.md#numeric-brands)
in compiler CoD. Give the two roles distinct nominal types with the
appropriate integer backing. For example, use the following design for
[diagnostic_span](../compiler/SourcePosition.cod) and its callers.

```cod
type LineNumber =: UInt64
type ByteColumn =: UInt64
```

Both endpoints have a `LineNumber` and a `ByteColumn`. Keep those types
through result delivery, reception and forwarding. A return that supplies
a `ByteColumn` for `first_line` must fail even if the backing types agree.
A synonym would still allow the swap. Endpoint order and the choice of
source revision need their own checks.

Use an existing brand for the same role across modules. For example,
both ends of a byte span measure offsets in the same coordinate system.
Consider a separate type for a length when confusing it with a position
would change the operation. Keep raw integers where the operation really
takes them. Convert when reading the current pcl position fields and
when passing a number to a printer that requires `UInt64`. If a caller
has to erase and reconstruct a brand at each step, revisit the shared
interface and the seed translator's coverage.

## What each build establishes

| Builder | Input and result | What remains to show |
| --- | --- | --- |
| Stack and GHC | Build `cod-seed-translator` from the pinned sources and dependencies. | Can it translate the actual compiler sources? |
| CoD seed translator and packaged Clang++ | Translate the real entries and build production `cod` and `cfe` from C++ and the selected native providers. | Do the commands check clients and preserve immediate and saved execution? |
| Production compiler | Check and build its own sources without a seed translator or booter. | Can the resulting compiler handle the [production callers](Building.md)? |

The first milestone includes parsing the compiler's sources with [pcl](Parsing.md) and running independent clients. Parsing alone cannot establish self-hosting.

Keep the source bootstrap reproducible after self-hosting. A successor
must perform its own build and execution without the translator or the
Haskell runtime. Record [evidence for each stage](HaskellSeed.md#evidence-for-each-stage).

### Historical comparisons

From here through [open caller checks](#open-caller-checks), estimates,
acceptance results and unfinished work describe the former Lean route.
They can inform new comparisons. They do not set prerequisites or predict
the Haskell effort. See [what the seed needs](#what-the-seed-needs) for
current policy.

Follow [the idiomatic workload through acceptance](https://github.com/e-wrks/cod-lang/blob/43cf08bd2a89561d7bafda1bbf17fffe2459d73c/design/ProductionCompilerRoadmap.md#accounting-for-seed-work-and-acceptance).
A newly exposed gap changes the estimate within this build. For the
[progress flags](GrammarRules.md#direct-symbol-initialization), record
four results separately.

| Evidence | What to observe |
| --- | --- |
| Production syntax | [Progress.cod](../workloads/projects/writers/Progress.cod) retains the block and the constructor inputs as distinct installations. |
| Seed execution | Run that caller. The parent sees the helper's writes, the child sees `(true, false)`, and the parent recovers `(true, true)`. |
| Integration | The actual grammar uses those flags through recursive reads and rollback, preserving [the originating findings](Parsing.md#report-a-failed-dependency). |
| Independent builds | Rebuild the seed twice from the pinned toolchain, compare the results and identify which production clients ran. Building both commands from their trusted sources and dependencies remains the bootstrap criterion. |

The [syntax delivery](https://github.com/e-wrks/cod/pull/625) establishes
the first row. [Read.progress](../workloads/projects/Read.cod) runs the
same source through the [seed's live table](LeanSeed.md#install-progress-for-one-read).
The [grammar](Parsing.md#keep-progress-for-one-module) now installs fresh
flags for each module read. The project client checks the originating
findings through failed requests. The independent builds and remaining
command work are recorded below.

## Remaining Lean seed work

**Budget roughly 60–120 more verified seed changes for the first serial build.**
The [full specification assessment](BooterAssessment.md#compare-the-remaining-effort)
revisits that range for the finished compiler and its libraries. The
cost of later rebuilds involving persistence, parallel workers and graph
transfer remains open.

This is a low-confidence estimate for the Lean translator and its
verification through the first build of both commands. Count the CoD
that maintainers would naturally write for the compiler **and its
dependencies**, including features a narrower spelling avoids today.
Exclude writing the production checker, CoD IR, backend and libraries
themselves. Include the seed work their CoD sources expose. Independent
self-hosting is a later milestone.

### Basis of the estimate

For scale, take the eight changes to `Main.lean` or `Seed/` from [#820](https://github.com/e-wrks/cod/pull/820)
through [#833](https://github.com/e-wrks/cod/pull/833). The billing entry
needed a readonly CString, overload selection, host arguments, dependency
initialization, a signed status and host exit. Reporting needed checked
handle construction and a borrowed session. Each change included checking
its caller and failure paths. Count shared work once. For example, the
same `Hashable` declaration blocks both dictionary lookup and formatting.

| CoD the seed must support | Estimated effort relative to those eight changes | What drives the range |
| --- | ---: | --- |
| Reader and command control flow | ½–1½× | Checked callbacks, reordered arguments, the [logger](Diagnostics.md#delivery) and remaining [source location](LeanSeed.md#preserve-real-source-locations) cases. |
| Public UUID and formatted identifiers | 1–2× | [Defining identities](CoDIR.md#start-at-publication) through the library, defaults, derived operations, parsing and formatting. Shared interface work is counted below. |
| Shared container and text dependencies | 2–4× | Method requirements, generic element modes, indexed access and growth. More work if the compiler needs several distinct ownership and reuse policies. |
| Paths and file operations | 1–2× | Component construction, typed failures and host calls beyond today's [file input](Native.md#reading-compiler-source-files). |
| CoD used to check and represent a program | 2–4× | Extend stored alternatives, generic calls, owner relationships and module selection as the [checked graph](CoDIR.md#carry-the-checked-program-to-both-commands) takes shape. |
| CoD calling native tools and building both entries | 1–2× | [Handle and result contracts](Native.md#what-crossed-the-c-boundary), failed preparation, cleanup, linking and clean rebuilds. The actual lowering interface is still uncertain. |

The six rows now add up to 7½–15½ groups, or 60–124 changes before
rounding. The [first estimate](https://github.com/e-wrks/cod/blob/712a3aabf95f8a2027a98973e133b3d88a3f0e82/design/Bootstrap.md#remaining-lean-seed-work)
was 64–128. Only the first row changed.

From that estimate through [#863](https://github.com/e-wrks/cod/pull/863), ten merged changes
to `Main.lean` or `Seed/` delivered the signed callback, placed loop
records, selected field borrowing, two overload distinctions and five
steps from the source location intrinsic to a default on a method call.
These changes vary in size. Subtracting ten from the old low estimate
of eight for this row would leave no allowance for two actual refusals.

On [937f7b80](https://github.com/e-wrks/cod/tree/937f7b8039e0961256e5440059e96b20dc5c7451)
with verified seed `aa86d1ce`, select `with_stderr` from
[StandardError.cod](../bundled/os/file/StandardError.cod) in a fresh
entry. Adding [`throws IOException`](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#incoming-bindings-and-checked-departures)
to just the `here deliver() -> void` input stops translation at 24:48. Separately, selecting
`locate_source_position` after the [mixed argument edit](../workloads/booter/labels/README.md#try-an-edit)
stops at 37:72. Both edits produced zero C. Removing each restored
translation. The [five public library checks](#open-caller-checks)
also still stopped at the listed sites.

For planning, allow one change each for the checked input, propagation
through the callback, labelled call preparation and the remaining
logging caller. Allow another eight if forwarding, cleanup
and packaged source identities need separate work on the scale of the
reference group. The two pilot changes for [writable call operators](https://github.com/e-wrks/cod/pull/865)
and [LLVM inputs](https://github.com/e-wrks/cod/pull/866) reached a
private interface. Those results alone give no basis for reducing the
estimates for a checked program and command linking.

PR sizes vary too much to infer a deadline or percentage complete.
Re-estimate when the public library routes run, when the first checked
operation reaches native lowering, or when a new caller changes a row.
A newly exposed gap belongs in this estimate even if another spelling
already works.

## How far can the Lean seed take a CoD booter?

**Assess the full released language and library contracts.** Start with
[the finished compiler and its dependencies](BooterAssessment.md),
including work ahead of today's translator. Compare Lean building those
sources directly with Lean building the [construction host](CorePilot.md#what-should-the-authored-graph-look-like).
That host must exclude the production reader and pcl sources. It emits
LLVM IR for the prepared production operations in G₀. The linked native
booter must then translate those sources and emit the compiler.
The [direct build](#what-each-build-establishes) remains in effect.

The [production roadmap](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#building-from-lean-4)
starts without an installed CoD compiler. Apply that constraint to
maintenance as well as the first build. Reconstruct G₀ explicitly in
memory today. Even a [future comparison with a DBMR](CorePilot.md#when-to-revisit-a-dbmr)
must let a maintainer revise and reproduce the booter before production exists.

The [workloads](../workloads/booter/README.md) separate compiler edits
from application edits. [Source lookup](BooterAssessment.md#a-saved-translator-and-a-clean-rebuild)
ran through a fixed CoD translator. A shared library edit then broke
the translator’s clean rebuild. See the [recommendation and alternatives](BooterAssessment.md#should-we-add-a-cod-booter).
Billing below remains a smoke test.

### Separate the customer's edit from the compiler edit

The [selected tariff](https://github.com/e-wrks/cod/blob/20ebdeaeb4fc6e606369aba8334c589b4ebe1cf2/workloads/booter/README.md#follow-the-selected-rate)
uses `3 ⊗ 4 + 10` with explicit `UInt64` operands. Changing the rank
of the selected multiplication from 1450 to 1550 changes 42 to 22.
Selecting addition in the method keeps the glyph and gives 17 at
either rank. These edits change the application.

The [compiler edit](https://github.com/e-wrks/cod/compare/9049ba12cfd0eb20bcb3ff851c16e66812482f7c...ccfcddbc30ae5eda2d70a3c5bfab005caffdea74)
teaches the translator to apply a discount. Before the edit, selecting
subtraction and appending `- 2:UInt64` gave status 2 without C. After
the edit, `3 × (4 + 10 − 2)` gives 36 and `(3 × 4) + 10 − 2` gives
20. With a discount of 15 the first grouping would require `14 − 15`.
Preparation refuses it before emission. The second still prints 7.

The Lean 4.37.1 seed (executable digest prefix `f57f599c`) built
both versions. The control was a direct seed build of the billing
**application** with [the entry from #841](https://github.com/e-wrks/cod/blob/4025690c76d541b870ec29535b9320117a75a118/workloads/projects/prepare.sh#L882-L891)
and bundled sources under the project root. The constant 42 and all four
explicit groupings using intrinsic `*`, `+` and `-` ran. With `⊗`,
the seed stopped at
`billing/Math.cod:2:1` on `infix`. Putting the declaration first
reached the use of `⊗` at `billing/__modu__.cod:5:21` with the
[workload source](https://github.com/e-wrks/cod/blob/ccfcddbc30ae5eda2d70a3c5bfab005caffdea74/workloads/booter/check.sh#L18-L30). Both refusals produced no C.

Lean can therefore build a CoD translator for a source form the seed
cannot translate directly. The direct build has the same advantage
whenever production handles a feature it never uses in its own source.

### Lower bound for a translator sharing this reader

Translating each version opened eight workload sources, 53 compiler
sources and 33 bundled sources including 24 pcl files. Lean must translate
the following operations and their dependencies. The counts measure
file access. Individual operations can remain unused.

For example, Lean had to translate owner parameters and readonly
references across recursive calls, pattern matching on pointers and
allocation of results in another region. It also had to translate
[branded local numbers](https://github.com/e-wrks/cod/blob/ccfcddbc30ae5eda2d70a3c5bfab005caffdea74/workloads/booter/Prepare.cod), use of
`argv`, checked I/O, native borrowing and handle disposal. The driver exercises
these operations even for a tariff with only three literals.

| What ran | What a more general translator still has to demonstrate |
| --- | --- |
| [Formation](https://github.com/e-wrks/cod/blob/ccfcddbc30ae5eda2d70a3c5bfab005caffdea74/workloads/booter/Select.cod) used the project reader, separate module worlds and one selected definition. | Combining contributions to [one identity](ModuleWorlds.md#one-world-two-aliases). The workload did not reach `compiler/Identities.cod`. |
| [Checking](https://github.com/e-wrks/cod/blob/ccfcddbc30ae5eda2d70a3c5bfab005caffdea74/workloads/booter/Check.cod) matched two formal bindings by name and type and recursively checked grouped operands. | General symbol tables, generic constraints and recursive types. The [dictionary and vector routes](#open-caller-checks) still fail. |
| [Preparation](https://github.com/e-wrks/cod/blob/ccfcddbc30ae5eda2d70a3c5bfab005caffdea74/workloads/booter/Prepare.cod) checked bounded intermediates and assigned local numbers. [Emission](https://github.com/e-wrks/cod/blob/ccfcddbc30ae5eda2d70a3c5bfab005caffdea74/workloads/booter/Emit.cod) used the scheduled operands. | Calls with ownership and cleanup, runtime departures and the production LLVM interface. |
| [The driver](https://github.com/e-wrks/cod/blob/ccfcddbc30ae5eda2d70a3c5bfab005caffdea74/workloads/booter/Driver.cod) read a project and sent C through a checked handle. A directory in place of `Math.cod` and output to `/dev/full` each gave status 74 on Linux. | Command diagnostics, linking and safe replacement of a previous executable. |

### What would establish an upper bound?

The [discount change](https://github.com/e-wrks/cod/blob/20ebdeaeb4fc6e606369aba8334c589b4ebe1cf2/workloads/booter/README.md#what-changed)
touched five CoD modules and the verification script. At both ranks
we tried discounts of 0, 2, 11, 12, 14, 15, 22 and 23. The old version
rejected all 16. The new one ran 12 and refused four underflows.
The reader, libraries and seed stayed unchanged.

Putting both [readonly visitors](https://github.com/e-wrks/cod/blob/ccfcddbc30ae5eda2d70a3c5bfab005caffdea74/workloads/booter/Check.cod#L23-L56)
under `prints_rate` stopped the seed at 23:6. The second parameter
is a readonly `Argument` in one and a readonly `Statement` in the other.
This was another instance of the [grouping visitor check](#open-caller-checks).

The direct build already supported [full project snapshots](https://github.com/e-wrks/cod/pull/840)
across five production modules without a Lean edit. Earlier, six of
the eight [reference seed changes](#basis-of-the-estimate)
each touched five or six Lean files. These counts show where a
reviewer needs to look. They do not measure the cost of an edit.

See [where Lean might stabilize](BooterAssessment.md#where-lean-might-stabilize)
for the compiler and library edits needed to test the proposed route,
the cost of keeping the extra translator and the remaining uncertainties.

## Lean seed acceptance evidence

The [board](../README.md#lean-seed-acceptance) separates repeatable
builds, exercised callers and the two required outputs. The last count
advances when a clean build starting with Lean and the trusted sources
produces the actual command with its dependencies.

* On [19023e96](https://github.com/e-wrks/cod/tree/19023e968599b95ca78856362bbec4e1e6d50c03),
  `examples/verify.sh 19023e96 milestone` passed with two clean Lean
  4.37.1 builds. The [script](../workloads/positions/check.sh) compared
  generated C for 41 checked-in example entries and the assembled
  `require_operand` entry. It ran those callers and separately checked
  [argument order](../workloads/predicates/order/__main__.cod), covering
  all 42 checked-in entries. Only 41 entries belong to both sets.
* The [frontend checks](../workloads/README.md#verify-a-committed-frontend-change)
  passed on 19023e96 and on [#838](https://github.com/e-wrks/cod/pull/838).
  The latter used the matching pair from [#833](https://github.com/e-wrks/cod/pull/833).
  The seven groups include one visitor that reads 160 project roots.
  Those roots are inputs to the production reader.
* On 19023e96 and the code in 4fbcf3a9 from #838, translating each checked-in `examples/**/__main__.cod`
  succeeded. Trace successful source opens by `cod-lean` during translation
  alone and take the union of relative `.cod` paths across entries.
  The union covered 54 of 54 compiler files and 37 of 67 bundled files,
  including all 25 [pcl files](../bundled/pcl/Inventory.md#from-source-to-native-calls).
  The launch entry alone reached 53 compiler files and 33 bundled files.
  Count no runtime fixture reads here. Unused bodies may remain untranslated,
  and the final command dependency set is still growing.

On [69fe5166](https://github.com/e-wrks/cod/tree/69fe51664c97fdb43bc1c996fabf01147ce017ff)
independent acceptance repeated both clean builds, the same 42 C
comparisons and the separate argument-order check under `workloads/`.
All seven frontend groups passed, including 160 direct reads. Comparing
the 42 checked-in entries individually with [#840](https://github.com/e-wrks/cod/pull/840)
gave the same sets of files opened during translation after changing
the directory prefix. Coverage remained 54 compiler files, 37 bundled
files and all 25 pcl files. Adding a workload can change both the
entry set and the [roots enumerated by the frontend](../workloads/verify.py).

At [ccfcddbc](https://github.com/e-wrks/cod/tree/ccfcddbc30ae5eda2d70a3c5bfab005caffdea74)
adding the [billing driver](https://github.com/e-wrks/cod/blob/ccfcddbc30ae5eda2d70a3c5bfab005caffdea74/workloads/booter/__main__.cod)
brought the paired translations to 43. They include 42 checked-in
entries and the assembled dependency client. The separate argument-order
run brought executed checked-in entries to 43 as well. Two clean builds
agreed and all seven frontend groups passed. The eight new workload
sources brought direct project reads to 168. The compiler, bundled
and pcl source counts above stayed unchanged.

At [33459698](https://github.com/e-wrks/cod/tree/334596980f11e20fa31f0805488138d924447cca)
the signed callback ran in the independent acceptance script. Two
clean builds again agreed on the 43 paired translations. All 43
checked-in entries ran. Tracing successful source opens per entry
reached 54 compiler files and 37 bundled files, including all 25 pcl
files. The seven frontend groups passed, including 168 project reads.

At [51378d36](https://github.com/e-wrks/cod/tree/51378d365a67ce2bd82e7d75f31d2c1be3f03ac8)
the [delivery workload](../workloads/delivery/README.md) brought the
paired translations to 44 and checked-in entries run to 44. Two clean
builds agreed. The seven frontend groups passed with 170 direct reads.
Across all entries, successful source opens reached 54 of 54 compiler
files and 38 of 68 bundled files, including all 25 pcl files. The new
caller used the same trusted translation operations. The private file
provider leaves the broader logger work in the estimate.

At [2a9d3e74](https://github.com/e-wrks/cod/tree/2a9d3e742eac09b785b29d9315dd0146b4ca500f)
the seed built twice from clean sources and agreed on all 44 paired
translations. All 44 checked-in entries ran, including the reader with
the loop-local binding. The seven frontend groups passed with 170 direct
reads. Tracing each entry again reached all 54 compiler files and 38 of
68 bundled files, including all 25 pcl files.

At [736c4fa4](https://github.com/e-wrks/cod/tree/736c4fa41def296cd71fb3847b49fdf7b054de59)
the [standalone lookup](../workloads/booter/README.md) ran alongside
the billing smoke test. Both clean seed builds agreed. [All 45 C comparisons](https://github.com/e-wrks/cod/pull/851#issuecomment-8183324064)
matched, covering 44 checked-in entries and the assembled dependency
client. The separate argument-order check brought the number of
checked-in entries run to 45.
All seven frontend groups passed with 179 direct reads. Tracing all
45 entries reached all 54 compiler files and 38 of 68 bundled files,
including all 25 pcl files. The [direct controls](BooterAssessment.md#a-saved-translator-and-a-clean-rebuild)
still stopped at the overload and selected field. Seven checks
remained open on that revision.

At [62dba408](https://github.com/e-wrks/cod/tree/62dba4085b50481c5cda7033c7a874d31cf09519)
the [independent milestone](https://github.com/e-wrks/cod/pull/854#issuecomment-8183953073) matched 45 generated C units
across two clean builds. All 45 checked-in workload entries ran,
including the separate argument-order check. With the verified seed
`869b5fb5`, all seven frontend groups passed, including 179 direct project
reads. A separate trace of the 45 entries reached all 54 compiler
sources and 38 of 68 bundled files, including all 25 pcl files.

At [d361aa02](https://github.com/e-wrks/cod/tree/d361aa027c56871be0b57388d4383fe4c6ba90ad)
the [independent milestone](https://github.com/e-wrks/cod/pull/855#issuecomment-8184238110) matched 45 generated C units
across two clean builds. All 45 checked-in workload entries ran,
including the separate argument-order check. With the verified seed
`e1fcb497`, all seven frontend groups passed, including 179 direct project
reads. A separate trace of the 45 entries reached all 54 compiler
sources and 38 of 68 bundled files, including all 25 pcl files.

At [24f79dac](https://github.com/e-wrks/cod/tree/24f79dac267a06abe523cb0532368814fe4b7931)
the [independent milestone](https://github.com/e-wrks/cod/pull/856#issuecomment-8184481088) matched 45 generated C units
across two clean builds. All 45 checked-in workload entries ran,
including the separate argument-order check. With the verified seed
`1267795a`, all seven frontend groups passed, including 179 direct project
reads. A separate trace of the 45 entries reached all 54 compiler
sources and 38 of 68 bundled files, including all 25 pcl files.

The [direct logging origin](LeanSeed.md#preserve-real-source-locations)
in the delivery caller needs a real filename and byte position even
for a loose build. At [c89be4d8](https://github.com/e-wrks/cod/tree/c89be4d89536a5d362b03ebb23dd88f9600f0694)
the seed can supply those fields for a direct call. The earlier
`1267795a` stopped at the selection in Answer.cod at 5:20 with no C.
Package identities, caller-context defaults and a command logger
remain separate from this check.

At [a4030e9c](https://github.com/e-wrks/cod/tree/a4030e9c1c987980d3362050869de9aaf3dc497c)
the [independent milestone](https://github.com/e-wrks/cod/pull/859#issuecomment-8185082923) matched 45 generated C units
across two clean builds. All 45 checked-in workload entries ran,
including the separate argument-order check. With the verified seed
`53198199`, all seven frontend groups passed, including 179 direct project
reads. A separate trace of the 45 entries reached all 54 compiler
sources and 38 of 68 bundled files, including all 25 pcl files.

Requiring an explicit static loan in the same observer stopped the
previous seed at Answer.cod 106:48. At [3ef8e629](https://github.com/e-wrks/cod/tree/3ef8e629bc37a4d7805b9efbdf53f2ff9fcb346b)
the observer and its filename helper passed. Through an installed view,
the filename and a literal retained their image owner. An argument from
`argv` with identical bytes still failed before emission.

At [59b11527](https://github.com/e-wrks/cod/tree/59b1152746537d0b7c89c44973d3ba67695d05ee)
the [independent milestone](https://github.com/e-wrks/cod/pull/860#issuecomment-8185265681) matched 45 generated C units
across two clean builds. All 45 checked-in workload entries ran,
including the separate argument-order check. With the verified seed
`fdf5aaf2`, all seven frontend groups passed, including 179 direct project
reads. A separate trace of the 45 entries reached all 54 compiler
sources and 38 of 68 bundled files, including all 25 pcl files.

The [caller-context origin](LeanSeed.md#supply-the-requested-logging-site)
at [3de08f26](https://github.com/e-wrks/cod/tree/3de08f269489338be8920d75cf20cf84639ce1d3)
moved selection to the call of `send_finding`. The previous seed
stopped at the first brace of the default at Answer.cod 114:41.
The new seed matched the requested sites in two separate loose files
and kept a forwarded location intact through an installed helper.

At [84e3153f](https://github.com/e-wrks/cod/tree/84e3153fb3522553e859d0b2ac721b8b6b23a026)
the [independent milestone](https://github.com/e-wrks/cod/pull/861#issuecomment-8185523368) matched 45 generated C units
across two clean builds. All 45 checked-in workload entries ran,
including the separate argument-order check. With the verified seed
`95870b5e`, all seven frontend groups passed, including 179 direct project
reads. A separate trace of the 45 entries reached all 54 compiler
sources and 38 of 68 bundled files, including all 25 pcl files.

At [9c8ae93d](https://github.com/e-wrks/cod/tree/9c8ae93d9903fc815a6a7a18a2d2a9b1c311645e)
the [independent milestone](https://github.com/e-wrks/cod/pull/862#issuecomment-8185656282) matched 45 generated C units
across two clean builds. All 45 checked-in workload entries ran,
including the separate argument-order check. With the verified seed
`244bcacb`, all seven frontend groups passed, including 179 direct project
reads. A separate trace of the 45 entries reached all 54 compiler
sources and 38 of 68 bundled files, including all 25 pcl files.

At [6c082eac](https://github.com/e-wrks/cod/tree/6c082eac55234bdf943ec87f2032dd8b24924015)
the [independent milestone](https://github.com/e-wrks/cod/pull/863#issuecomment-8185823196) matched 45 generated C units
across two clean builds. All 45 checked-in workload entries ran,
including the separate argument-order check. With the verified seed
`71526664`, all seven frontend groups passed, including 179 direct project
reads. A separate trace of the 45 entries reached all 54 compiler
sources and 38 of 68 bundled files, including all 25 pcl files.

At [2513559c](https://github.com/e-wrks/cod/tree/2513559ce1f4faa4eb9b46800d86672e717d9b81)
the [independent milestone](https://github.com/e-wrks/cod/pull/865#issuecomment-8186360390) matched 46 generated C units
across two clean builds. All 46 checked-in workload entries ran,
including the separate argument-order check. With the verified seed
`98571147`, all seven frontend groups passed, including 182 direct project
reads. A separate trace of the 46 entries reached all 56 compiler
sources and 38 of 68 bundled files, including all 25 pcl files.

At [9311e0aa](https://github.com/e-wrks/cod/tree/9311e0aa754ca992b5cbca509626ceb94e92fe5a)
the [independent milestone](https://github.com/e-wrks/cod/pull/866#issuecomment-8186598947) matched 47 generated C units
across two clean builds. All 47 checked-in workload entries ran on this host,
including the separate argument-order check. With the verified seed
`aa86d1ce`, all seven frontend groups passed, including 184 direct project
reads. A separate trace of the 47 entries reached all 56 compiler
sources and 38 of 68 bundled files, including all 25 pcl files.
The 47 include 46 direct entries and one [LLVM projection](../workloads/booter/projection/README.md).
The separate provider check linked and ran the projection with LLVM and
Clang 19.1.7. Without that installation the two builds still compare
its C units and report translation only.

At [3bd7115f](https://github.com/e-wrks/cod/tree/3bd7115f0b6fb568b9c662be1594e19e24803a47)
the [independent milestone](https://github.com/e-wrks/cod/pull/867#issuecomment-8187105708) matched all 48 generated C units
across two clean Lean builds. The 46 direct entries ran. With LLVM and
Clang 19.1.7, separate provider runs linked and exercised the
[projection](../workloads/booter/projection/README.md) and the
[hand-wired call and loop](../workloads/booter/word/README.md).
Without LLVM these two entries participate only in translation and comparison.
The verified seed `aa86d1ce` passed all seven frontend groups including
189 direct reads. A trace across the 48 entries reached all 59 compiler
files and 38 of 68 bundled files including all 25 pcl files.

At [83831e3d](https://github.com/e-wrks/cod/tree/83831e3d2c23f0b1b93b81e30f3181c624a037e0)
the [independent milestone](https://github.com/e-wrks/cod/pull/869#issuecomment-8187812905) matched all 49 generated C units
across two clean Lean builds. The 47 direct entries ran. With LLVM and
Clang 19.1.7, separate provider runs linked and exercised the
[projection](../workloads/booter/projection/README.md) and the
[hand-wired call and loop](../workloads/booter/word/README.md).
Without LLVM these two entries participate only in translation and comparison.
The verified seed `aa86d1ce` passed all seven frontend groups including
193 direct reads. A trace across the 49 entries reached all 60 compiler
files and 38 of 68 bundled files including all 25 pcl files.

At [b8b7df60](https://github.com/e-wrks/cod/tree/b8b7df60982c0db94b2f8aec292d20b11ec5f7a5)
the [independent milestone](https://github.com/e-wrks/cod/pull/870#issuecomment-8188569487) matched all 50 generated C units
across two clean Lean builds. The 47 direct entries ran. With LLVM and
Clang 19.1.7, separate provider runs linked and exercised the
[projection](../workloads/booter/projection/README.md), the
[hand-wired call and loop](../workloads/booter/word/README.md) and
the [compiled lookup](../workloads/booter/jit/README.md).
Without LLVM these three entries participate only in translation and comparison.
The verified seed `aa86d1ce` passed all seven frontend groups including
197 direct reads. A trace across the 50 entries reached all 61 compiler
files and 38 of 68 bundled files including all 25 pcl files.

At [7f4623db](https://github.com/e-wrks/cod/tree/7f4623db92538c0b27637850a8fe3bb2d3858ca3)
the [independent milestone](https://github.com/e-wrks/cod/pull/871#issuecomment-8189025826) matched all 50 generated C units
across two clean Lean builds. The 47 direct entries ran. With LLVM and
Clang 19.1.7, separate provider runs linked and exercised the
[projection](../workloads/booter/projection/README.md), the
[hand-wired call and loop](../workloads/booter/word/README.md) and
the [compiled three-input binder](../workloads/booter/jit/README.md).
Without LLVM these three entries participate only in translation and comparison.
The verified seed `aa86d1ce` passed all seven frontend groups including
197 direct reads. A trace across the 50 entries reached all 61 compiler
files and 38 of 68 bundled files including all 25 pcl files.

At [937f7b80](https://github.com/e-wrks/cod/tree/937f7b8039e0961256e5440059e96b20dc5c7451) the [independent run](https://github.com/e-wrks/cod/pull/873#issuecomment-8189662411) repeated all 50 C
comparisons across two clean Lean builds and ran the 47 direct entries.
The projection, word and native binding providers ran separately with
LLVM and Clang 19.1.7. Each [binding entry](../workloads/booter/labels/README.md#run-the-prepared-call)
checked four C targets over 4,206 spans each. These targets still use
the earlier C emitter. The verified seed `aa86d1ce` passed all seven
frontend groups with 198 direct reads. The translation trace reached
61 compiler and 38 bundled files, including all 25 pcl files.

At [a0a58e76](https://github.com/e-wrks/cod/tree/a0a58e76ffbbdfd76067061b0256397033db0339) the [two clean builds](https://github.com/e-wrks/cod/pull/876#issuecomment-8190526002) matched all 50 C
units. All 47 direct workloads ran. The three providers ran with LLVM
and Clang 19.1.7, including [seven linked lookup targets](https://github.com/e-wrks/cod/blob/fd211386b7b085440b092f96699b906a7591655f/workloads/booter/jit/README.md#emit-the-call-after-the-search)
at both optimization levels with the predecessor supplied. The
verified seed `aa86d1ce` passed 203 direct reads across the seven
frontend groups. The translation trace reached 62 compiler sources and
38 bundled files including all 25 pcl sources.

At [9f091f98](https://github.com/e-wrks/cod/tree/9f091f988197b72d90954f92e71281c3339ace2f)
[independent acceptance](https://github.com/e-wrks/cod/pull/878#issuecomment-8191298978)
matched all 50 C units across two clean Lean 4.37.1 builds. All 47
direct workloads ran. LLVM and Clang 19.1.7 ran the separate projection,
word and native binder checks. Six [span programs](../workloads/booter/jit/README.md#write-both-ends-of-a-span)
matched 4,206 spans each at both optimization levels. Six more exercised
specific edits and failures. The seven frontend groups included 205
direct reads with the verified seed `aa86d1ce`. Translation opened
62 compiler sources and 38 bundled files including all 25 pcl sources.

At [828ca58f](https://github.com/e-wrks/cod/tree/828ca58f778bd9f3c8aa5af3ec33e349cab87de3)
the [verification scripts](https://github.com/e-wrks/cod/pull/880#issuecomment-8191980825)
reported all 50 comparisons, 47 direct runs and three separate LLVM
19.1.7 runs complete after two clean Lean 4.37.1 builds. All seven
frontend groups passed, including 206 direct reads. The open trace
again reached 62 compiler files and 38 bundled files including 25 pcl.
The [outer collector reported 143](https://github.com/e-wrks/cod/pull/880#issuecomment-8191996632)
despite both scripts recording success. The separate native check also
exited successfully. Eleven [provider variants](../workloads/booter/jit/README.md#follow-the-provider)
matched 4,206 spans each at both levels. This exercises the target.
The reader still depends on the original pcl.

At [2474bea2](https://github.com/e-wrks/cod/tree/2474bea25db3386b2ec1e0d8dcb39c356649890a)
[the corrected saved-unit run](https://github.com/e-wrks/cod/pull/882#issuecomment-8192557144)
matched 51 C units from two clean Lean 4.37.1 builds. The 47 direct
entries and four separate LLVM 19.1.7 checks ran. All seven frontend
groups passed, including 209 direct reads. The combined trace reached
62 compiler and 38 bundled files including 25 pcl. The
[isolated line construction](../workloads/booter/line/README.md) alone
used 14 CoD files with the reader and pcl absent.

At [816037b3](https://github.com/e-wrks/cod/tree/816037b3e01e5de3369851fd1343ba5b0df9e1c4)
[both clean builds](https://github.com/e-wrks/cod/pull/883#issuecomment-8193125550)
matched on 52 generated C units with Lean 4.37.1. The 47 direct
workloads and five additional LLVM 19.1.7 checks ran. The seven
frontend groups included 212 direct reads. Translation reached
62 compiler and 38 bundled files including 25 pcl. The separate
[position renderer](../workloads/booter/decimal/README.md#count-the-work)
built in a 14-file tree without the reader or pcl. Its explicit image
bytes leave the direct String field limitation open.

At [84de7627](https://github.com/e-wrks/cod/tree/84de76273f2dcefb642b2690636d78147cec1dde)
[independent acceptance](https://github.com/e-wrks/cod/pull/884) matched 53 C
translations across two clean builds. The 47 direct entries and six separate
LLVM provider checks passed. The frontend passed seven groups with 215/215
project reads. Translating all entries opened 62/62 compiler and 38/68 bundled
files including 25/25 pcl. Building the [connected diagnostic prefix](https://github.com/e-wrks/cod/blob/2c889e1bc28defb9a103053c03ec40611a4ada81/workloads/booter/header/README.md#count-the-work)
alone opened 14 CoD files with the reader and pcl absent.

At [49092cf4](https://github.com/e-wrks/cod/tree/49092cf46517b42850bdcb0a31f8a31737f3c74d)
[independent acceptance](https://github.com/e-wrks/cod/pull/886) again
matched 53 translations in two clean builds. All 47 direct runs, six
LLVM provider checks and seven frontend groups passed, including 215/215
direct reads. The trace again covered 62/62 compiler, 38/68 bundled and
25/25 pcl sources. The isolated [excerpt](https://github.com/e-wrks/cod/blob/9fb5f691b61b8cf7a23c542c4023daf25ce48397/workloads/booter/header/README.md#count-the-work)
still builds with 14 CoD inputs and no reader or pcl. Its linked probe
now completes the visible bytes and newline.

At [7a61a7ab](https://github.com/e-wrks/cod/tree/7a61a7abc30a293cd544acd63008346e457f3033)
[independent acceptance](https://github.com/e-wrks/cod/pull/887) again
matched 53 translations in two clean builds. All 47 direct runs, six
LLVM provider checks and seven frontend groups passed, including 215/215
direct reads. The trace again covered 62/62 compiler, 38/68 bundled and
25/25 pcl sources. The isolated [excerpt](https://github.com/e-wrks/cod/blob/18c10c6eec67966999c8b67dcfcdb9cf7df9c3bf/workloads/booter/header/README.md#count-the-work)
still builds with 14 CoD inputs and no reader or pcl. Its linked probe
now reaches the custom and expected renderer entries.

At [5d23196d](https://github.com/e-wrks/cod/tree/5d23196d4a9a454b6e513dec435b4dca287c814d)
[independent acceptance](https://github.com/e-wrks/cod/pull/888) again
matched 53 translations in two clean builds. All 47 direct runs, six
LLVM provider checks and seven frontend groups passed, including 215/215
direct reads. The trace again covered 62/62 compiler, 38/68 bundled and
25/25 pcl sources. The isolated [renderer](https://github.com/e-wrks/cod/blob/1fd9c7b35966974a83b78637b840f0e90f8a925a/workloads/booter/header/README.md#count-the-work)
still builds with 14 CoD inputs and no reader or pcl. Its linked probe
now finishes the custom visitor and stops at the expected entry.

At [a13d55c6](https://github.com/e-wrks/cod/tree/a13d55c605c4fedb68fe4a37777c4317074c3960)
[independent acceptance](https://github.com/e-wrks/cod/pull/889) again
matched 53 translations in two clean builds. All 47 direct runs, six
LLVM provider checks and seven frontend groups passed, including 215/215
direct reads. The trace again covered 62/62 compiler, 38/68 bundled and
25/25 pcl sources. The isolated [renderer](../workloads/booter/header/README.md#count-the-work)
still builds with 14 CoD inputs and no reader or pcl. Its linked probe
now runs both visitors to return on supplied chains.

At [c0251270](https://github.com/e-wrks/cod/tree/c02512701aa83587d3c5965da9db9e0c430baec3)
[independent acceptance](https://github.com/e-wrks/cod/pull/890)
matched 54 translations in two clean builds. All 47 direct runs, seven
LLVM provider checks and seven frontend groups passed, including 218/218
direct project reads. The trace covered 62/62 compiler, 38/68 bundled and
25/25 pcl sources. The isolated [payload copy](../workloads/booter/payload/README.md#count-the-work)
adds one method with two supplied owners. It exercises storage movement
and indexed transfer. The reader and pcl remain outside its build.

At [53af51d7](https://github.com/e-wrks/cod/tree/53af51d7cca1a87a8cebeb227beedd82e384fe5b)
the [source observer](../workloads/sources/Read.cod#L57-L86) read its
outline after the local parse run retired. Two clean Lean 4.37.1
builds matched at `60e21029`. All seven frontend groups passed,
including 218/218 direct project reads. Independent acceptance matched
54/54 translations and ran 47 direct entries and seven separate LLVM
19.1.7 checks. Tracing the 54 entries opened 62/62 compiler and 38/68
bundled files, including 25/25 pcl. The [reader survey](../compiler/Inventory.md#keep-the-outline-run-in-its-full-scope)
also uses every bundled file as a project entry.

At [dd758f6b](https://github.com/e-wrks/cod/tree/dd758f6b977575d243fa411050eecffd686d02c1)
the [outline caller](LeanSeed.md#compare-the-arrays-kept-by-an-outline)
checked array identity. Review exposed a [static image collision](LeanSeed.md#distinguish-two-images-and-recognize-one-borrowed-slot)
on the earlier `c2367140` despite its passing scripts. After the
correction two clean Lean 4.37.1 builds matched at `2248594a`. The
seven frontend groups passed with 218 direct project reads. All 54
translation pairs matched, 47 direct entries ran and the seven LLVM
19.1.7 comparisons passed separately. Translation opened 62/62 compiler,
38/68 bundled and 25/25 pcl files.

At [f4fea344](https://github.com/e-wrks/cod/tree/f4fea344791f309b0221a4a2efb8f51a77b20149)
the reader passed a [selected span](LeanSeed.md#pass-a-span-to-a-callback-by-value)
through a callback by value. Two clean Lean 4.37.1 builds matched at
`f31393c1`. All seven frontend groups passed, including 218 direct
project reads. Independent acceptance matched 54 translation pairs,
ran 47 direct entries and passed all seven separate LLVM 19.1.7 checks.
Tracing the 54 translations opened 62/62 compiler and 38/68 bundled
files, including 25/25 pcl. The [reader survey](../compiler/Inventory.md#pass-the-selected-span-by-value)
also reads the remaining bundled files as project entries.

At [44906ef0](https://github.com/e-wrks/cod/tree/44906ef08537065b164d76e5ee9092e4b38e2274)
the seed [bound labelled inputs](LeanSeed.md#bind-written-operands-to-a-selected-signature)
for the [two reader edits](../compiler/Inventory.md#build-the-reader-with-labelled-inputs).
Two clean Lean 4.37.1 frontend builds matched at SHA-256 prefix
`be5ab45d`. All seven groups passed, including 218 direct project
reads. Independent acceptance compared 54 matching C pairs, ran
47 direct entries and passed seven separate LLVM 19.1.7 checks.
Tracing successful opens during the 54 translations counted 62/62
compiler and 38/68 bundled sources, including 25/25 pcl. Those
counts describe translation inputs. The edits used disposable trees.

At [ef06e4a4](https://github.com/e-wrks/cod/tree/ef06e4a4d0a47f10a81d3345807d195c70842ba2)
the seed [routed checked callbacks](LeanSeed.md#catch-a-checked-callback-at-its-destination).
Two clean Lean 4.37.1 frontend builds matched at SHA-256 prefix
`a9d27ba6`. All seven groups passed, including 220 direct project reads.
The [retry caller](../workloads/delivery/README.md#which-invocation-retries)
added one pair to independent acceptance. All 55 C pairs matched,
48 direct entries ran and seven separate LLVM 19.1.7 checks passed.
Successful opens across the 55 translations covered 62/62 compiler
files and 38/68 bundled files, including 25/25 pcl.

At [f670317b](https://github.com/e-wrks/cod/tree/f670317b49cc11a355e77c4976b4b3919cbcc15d)
the seed [admitted a pointer local to one full callback](LeanSeed.md#keep-a-pointer-local-to-one-callback).
Both clean Lean 4.37.1 frontend builds had SHA-256
`8cde75c0b4d02fc4e284c5e986177128feeb8a4ed53a1766bc6251f708d7ab4f`.
The seven translation pairs matched and the groups passed, including
220 direct project reads. Independent milestone acceptance matched all
55 generated C pairs and ran 48 direct entries and seven separate
LLVM 19.1.7 checks. Tracing successful opens across the 55 translations
found 62/62 compiler sources and 38/68 bundled sources, including all
25 pcl files. The [outline comparison](../workloads/declarations/README.md#which-payload-has-a-name)
also checked the selected doclets after storage moved.

At [38a96a82](https://github.com/e-wrks/cod/tree/38a96a82f048c32e39a4b7b543f228a48f78d4fd)
the production [first guard](../compiler/Inventory.md#the-first-guard-in-compile)
uses [mixed stored alternatives](LeanSeed.md#stored-conditions).
The two clean Lean 4.37.1 builds at
[a3b8375d](https://github.com/e-wrks/cod/tree/a3b8375d18067508be8053f8e1138660674ab6ec)
had SHA-256 `4f1b6e355d4820d389c07cd773ee656d57478ef243265adf897082173c482e7a`
and matched on syntax. The caller kept those seed inputs. Its full
frontend run included 233 direct project reads. Independent builds
of the caller revision matched all 55 C pairs and exercised 48 direct
entries and seven LLVM 19.1.7 comparisons. The later negative edits
stopped at a stale substitution for `ranks.prefix`. The
[updated check](https://github.com/e-wrks/cod/blob/d17276292006a1be02412e1548ba73990fae352b/workloads/positions/check.sh#L353-L366)
also fails if either substitution leaves the source unchanged. The
remaining checks from the mixed inputs through diagnostic delivery
passed on a separate replay with the verified seed. Both [command checks](Building.md#run-the-seed-built-readers)
stopped in the selected private definition before execution.

The uninterrupted rerun of `workloads/verify.sh d1727629 milestone` at
[d1727629](https://github.com/e-wrks/cod/tree/d17276292006a1be02412e1548ba73990fae352b) passed in 11 minutes 58 seconds. It included both clean builds,
all 55 C comparisons, 48 direct entries, seven LLVM checks and the
corrected negative edits through the final retained-byte controls.

At [f67c5303](https://github.com/e-wrks/cod/tree/f67c5303f49e3cf65eebb2a7baa04ecbd0173a58),
`LLVM_CONFIG="$prefix/bin/llvm-config" workloads/verify.sh f67c5303 milestone`
passed in 12 minutes 15 seconds on x86-64 Linux. Both clean Lean 4.37.1
builds matched across 55 C translations. All 48 direct entries, the
seven [LLVM and Clang 23.1.7 providers](../workloads/README.md#run-all-seven-llvm-providers)
with the compared units and the subsequent refusal and recovery checks
ran through final verification. The separate provider run rebuilt from
source and traced the selected tools and libraries. This updates the
seed milestone. Production still has to build its own successor.

## Open caller checks

At [#838](https://github.com/e-wrks/cod/pull/838) and again at
[69fe5166](https://github.com/e-wrks/cod/tree/69fe51664c97fdb43bc1c996fabf01147ce017ff),
the verified seed
(SHA-256 prefix `f57f599c`) stopped before emitting C on seven cases, including the signed callback. These
targeted checks identify specific gaps. Clear each one by running the
intended operation with its original types and checking the result.
Passing the first failing token alone leaves the caller open.

At [33459698](https://github.com/e-wrks/cod/tree/334596980f11e20fa31f0805488138d924447cca)
the [signed callback](LeanSeed.md#write-the-command-status-in-a-synchronous-callback)
writes 74 through two nested supplied bodies. Failure during preparation
leaves the previous 55 intact. A checked file read through one to three
supplied bodies also left 55 visible to cleanup on failure. This closes
one targeted check within the existing reader and command estimate.
The grouping overload, the five library cases and the two retained
syntax edits still stopped before C on this revision.

At [a0724830](https://github.com/e-wrks/cod/tree/a072483003cc13edea36b177f77d5665d897c9a5),
the [grouping visitor](../workloads/worlds/Score.cod) delegates
`result(Document)` to `result(Revision)`. The earlier seed stopped at
58:13 with overlapping inputs. Two clean builds (`e1fcb497`) translated
both [readonly record inputs](LeanSeed.md#select-a-readonly-record-input).
Worlds printed 14 and 10. Projects printed 10, also with the heads
reversed and the name forwarded and renamed. The [direct lookup](../workloads/booter/README.md#direct-lookup-with-both-heads)
and the combined billing visitor passed as well. The five checks below
still refused the same inputs before C. The estimate still covers the
many other input combinations in compiler dependencies.

At [16c7bbb3](https://github.com/e-wrks/cod/tree/16c7bbb3124038d3b980c08ebdddfa31edd137c9) the
[shared pcl edit](BooterAssessment.md#change-a-library-on-both-sides)
also built with the [table and index inputs](LeanSeed.md#distinguish-a-line-table-from-an-index).
The same seed built both direct callers and a fresh translator using
the edited library. This comparison is separate from the five public
library checks below.

| Caller | Observed boundary | Result needed |
| --- | --- | --- |
| [Compiler IDs](../compiler/Identities.cod) | Replace `using "cod/lang" UUID` with `using "uuid" UUID`. The library default group fails at 2:11. | Keep the two words and all five nominal roles through the public route. |
| [Text](../bundled/string/__modu__.cod) | `using "string" str` reaches the unsupported `Hashable` requirement at 12:19 in the interfaces module. | Format a request ID and recover it through [the public operations](../workloads/projects/types/RequestId.cod). |
| [Dictionary](../bundled/containers/dict/__modu__.cod) | `using "containers/dict" dict` reaches the same requirement. | Find a declaration by name after growth and distinguish a missing key. |
| [Vector](../bundled/containers/vector/__modu__.cod) | `using "containers/vector" vector` stops at the element modes in `Backing.cod` at 1:26. | Replacing an operator row changes only that row, including across growth. |
| [Paths](../bundled/os/path/__modu__.cod) | `using "os/path" FullPath` stops at `init val var` in `PathComponents.cod` at 19:16. | Resolve a component against the selected root and preserve the reason and byte offset on invalid input. |

For the last four rows use the selection alone in a fresh entry to
isolate the first refusal. The examples model likely dependencies.
The set of concrete collections and host operations the finished compiler
will use remains open.

### Two more checks from the retained syntax

The [project visitor](https://github.com/e-wrks/cod/blob/4025690c76d541b870ec29535b9320117a75a118/workloads/projects/Read.cod#L236-L248)
checks a private declaration in two live reads. At
[4025690c](https://github.com/e-wrks/cod/tree/4025690c76d541b870ec29535b9320117a75a118)
both source edits below read cleanly as projects. Seed `f57f599c`
rejected each edit before emitting C. The syntax result alone cannot
establish either execution outcome.

| Edit | First refusal | Acceptance |
| --- | --- | --- |
| In `check_origin`, bind `const ref body = provider.revision` before `val name`. Use `body` for the three following projections. | `Read.cod:241:39`, expected a call returning a reference. | Both sites in each read lead to the right declaration. The original stays at 33:10 after the edit puts the new one at 34:10. |
| In [`copy_sites`](https://github.com/e-wrks/cod/blob/4025690c76d541b870ec29535b9320117a75a118/compiler/Revision.cod#L79-L108), move the allocation and link from `copy_site` into the receiving arm. Use `{{ ... }}` for the arm and set `tail = copy` before updating `sites`. | `Revision.cod:88:17`, unsupported statement in an explicit full scope. | After the binding world retires, both the selection and the use retain their own spans, spelling and original declaration in order. The unrelated authorized client still succeeds. |

The second check passed at [2a9d3e74](https://github.com/e-wrks/cod/tree/2a9d3e742eac09b785b29d9315dd0146b4ca500f).
The [explicit loop scope](LeanSeed.md#keep-the-record-when-a-loop-binding-ends)
keeps the new record in the read owner. The projects client followed
the declarations at 33:10 and 34:10, including both independent sites
and the other authorized client. The first check still stopped
at 241:39 there.

At [4d00c718](https://github.com/e-wrks/cod/tree/4d00c7185ba2b69e9efb532e2be04edd45c6f5f5)
two clean Lean builds agreed (`869b5fb5`). The visitor [binds the
revision once](LeanSeed.md#bind-the-selected-revision-once) and checks
both sites against the old and shifted declarations. Projects printed
10. The preceding seed `a8cb9331` refused the same edit at its current
location, 253:39. The [direct lookup](../workloads/booter/README.md#direct-lookup-after-field-selection)
also passes the field edit on its own. All six earlier cases still
stop at their recorded sites before emission. This left six checks open on that revision. It does not change the rough range for the first serial build.

## What the seed needs

Let the production compiler's own source and library uses determine coverage. For each gap, identify the operation, its expected result and the first caller that needs it. Choose the simplest faithful translation that keeps the build practical. Use C++ facilities where they simplify that caller. For [region storage and access](HaskellSeed.md#region-storage-and-access), consult the former Lean seed's generated C algorithms first and check them against the current contract.

Limit seed type analysis to facts needed to preserve these callers.
[Check valid inputs by their behavior](../translator/README.md#acceptance-for-trusted-inputs).
An unsupported valid operation must stop translation explicitly before
usable output. Invalid-source rejection and diagnostic coverage are
production responsibilities and never conditions for seed delivery.

For requirements beyond reading, use the feature range actually
translated by the earlier trusted C++ seed as a reference. An application
built by its booter gives different evidence. A custom string table
does not establish `dict[String,V]` support. A list of native commands
does not establish support for a recursive typed IR or its live owners.
Adapt useful algorithms independently in Haskell or generated C++ when current CoD callers
require them. Keep historical code out of the build.

The open engineering question is what the seed translator must support for idiomatic diagnostic analysis and emission. Keep LLVM
lowering in production CoD. Bring a concrete engineering obstacle
to the owner early with the caller, expected result, observed failure,
cost and alternatives. No parity survey is required before proceeding.

[The first real need decides implementation](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#building-from-haskell).
Start with the idiomatic CoD the author would write under the settled
contract. Include any required seed translator and pcl work immediately. A workaround
can hide this need even when every existing source translates. Use
ergonomics to choose between faithful implementations. Cost and the
current subset can inform the delivery steps but cannot postpone the
decision.

For example, [copying a formed requirement](LeanSeed.md#represent-a-formed-requirement)
needs alternatives that hold references. Implement construction and
matching in the seed translator and follow through to the receiving world. Keep
[grammar authoring](Parsing.md#borrow-the-state-a-grammar-rule-needs)
and the necessary allocating view support connected in the same way.

In production, only complex diagnostic analysis may be deferred temporarily. Record
the remaining analysis and its next review point while preserving the
required findings. Raise material obstacles early with the actual trusted caller,
required outcome, observed failure, alternatives and cost. A missing translator branch is
ordinary implementation work.

For example, if those sources use the [inline array fill](Construction.md#an-inline-fill), both rows must start at 17. Moving the `Entry` declaration into the caller's file changes the [defining key](ModuleWorlds.md#reject-global-registration). The same constructor check must still apply. The [engineering prohibitions](../AGENTS.md#prohibitions) apply to both implementations. [Review the generated operation](HaskellSeed.md#decide-in-cod-before-generating-c) against an independent expected result. A trusted input still needs the correct selected type, owner and layout.

Production owns full soundness checking, diagnostics, execution preparation and native code generation. Follow the [seed translator decisions](HaskellSeed.md) for trusted translation. Formal verification is optional during CoD¹.

Keep [cod-seed](https://github.com/e-wrks/cod-seed) for [algorithm study](LeanSeed.md#study-the-earlier-compilers), workloads and counterexamples. Neither its C++ seed nor its CoD booter is a build prerequisite. Leave the booter unchanged for the [v0.8.4 reference identity correction](Ownership.md#check-the-owner-before-comparing-targets). Its [earlier behavior](https://github.com/e-wrks/cod-seed/pull/15) cannot establish the new static check.
