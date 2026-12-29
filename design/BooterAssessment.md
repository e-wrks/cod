# How much CoD does Lean need to translate?

[Direct bootstrap](Bootstrap.md#what-each-build-establishes) · [Workloads](../workloads/booter/README.md) · [Both commands](Building.md#one-compiler-two-entries)

A maintainer changes the source lookup used by both commands. A diagnostic
must still point at the right bytes in the right revision. Can we build
that **changed compiler**, including the library code it calls, from source
without changing Lean? How often would a CoD booter itself need a new
operation in Lean?

**Deferred while the [production parser](Parsing.md#complete-the-production-parser) takes priority.**
The [CoD IR Core pilot](CorePilot.md) derives the
[prepared graph G₀](CorePilot.md#what-should-the-authored-graph-look-like)
from production sources by hand. Its construction host must build
without the production reader or pcl sources. The [existing entries](CorePilot.md#what-the-two-entries-still-share)
can handle the mixed call as input. Both still depend on the reader
that stops their own builds on that edit.

**[Recommendation for discussion](#should-we-add-a-cod-booter)** — Keep
the direct build for now. The standalone translator handled two caller
edits beyond the seed's coverage. [Changing a shared library](#change-a-library-on-both-sides)
blocked a clean rebuild until the seed could distinguish a line table
from an index. Billing remains a smoke test.

[Released scope](#start-from-the-released-language) · [Lookup results](#a-saved-translator-and-a-clean-rebuild) · [Bounds](#where-lean-might-stabilize) · [Costs](#compare-the-remaining-effort)

## Compare the same sources

| Step | Direct | Core pilot |
| --- | --- | --- |
| Starting with Lean 4.37.1 and no working CoD | Build the Lean seed from source. | Same. Build the isolated construction host. Emit LLVM IR for G₀ and link B₀. |
| Build the trusted sources of the finished compiler | The seed translates both entries, shared sources, bundled dependencies and their native interfaces. | The resulting booter translates exactly those inputs. A pass that still feeds changed compiler CoD back to Lean would leave that dependency in place. |
| Run application clients | Production checks the full application contract. | The same checks, outputs and failure behavior are required. |
| Maintain the build | Rebuild from clean sources, edit a compiler operation and a dependency, then repeat. | Also rebuild the intermediate translator, check what it emitted and repeat with the same Lean sources. Count rework inside the booter too. |

For both routes run an immediate edit with `cod` and save a program
with `cfe`. A changed managed rate should give 43 while the old executable
still gives 42. An unpublished manual edit must give 44. A failed build
must leave the old executable alone and skip launch. Compare rejected
inputs, diagnostics and cleanup as well as successful answers.
[Package policy](Packages.md) · [Production callers](Building.md#what-establishes-readiness)

A trusted translator may assume well-formed input. It still has to
select the right method, preserve owners and departures, and refuse
unsupported forms before producing a misleading result. Full soundness and
diagnostics for arbitrary user programs belong to production. Building
the next compiler with production is a further, independent check.

## Start from the released language

[CoD v0.11.0](https://github.com/e-wrks/cod-lang/tree/v0.11.0/spec)
at [1779f2f9](https://github.com/e-wrks/cod-lang/commit/1779f2f9db030da59a2ac8aba7feccfa7eb69cb2)
has eleven core chapters and eight library chapters plus the release
index. The working [spec at e0340ebb](https://github.com/e-wrks/cod-lang/tree/e0340ebbe2ed837d15ae50f45f65cedce2fa040f/spec)
has the identical Git tree `24c199f6`. Revisit later changes when
released. The engineering examples below assume no new language rules.

For each row, ask who must **execute** the operation and who must
**translate its source**. In the direct build Lean translates what the
compiler and its dependencies use. In the pilot B₀ inherits that task.
Trace each production operation needed to perform it into G₀. Lean
translates the explicit construction program and all source dependencies
of that host, including the reusable emitter. A feature used only by an
application may need production checking without ever appearing in the
compiler's own source. These are demand estimates. The trials below
identify the behavior actually observed.

### Compiler sources and application obligations

| Released area | Idiomatic demand in the finished toolchain | Consequence for the two builders |
| --- | --- | --- |
| [Source](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md) | The [grammar](../compiler/Parser.cod) consumes Unicode, doclets, operators, caps, patterns and type-level syntax. Its authors use alternatives, typed literals and nested cases. | G₀ must contain the production reader operations. B₀ has to read the rules themselves. Even a type-level block configuring a library bounds guard needs evaluation by the builder of that library. |
| [Modules](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md) | Resolve replacements before loading, preserve aliases and declaration keys, combine contributions in isolated worlds, order startup. An aggregate and a direct route to the same dictionary must agree. | Both trusted routes need the selected definitions used by their sources. A prepared source tree can avoid running a package manager during bootstrap. It cannot erase a receiving world's interpretation. |
| [Calls](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md) | Overload a visitor on two readonly record types. Use method requirements on keys, supplied callbacks for reporting, scoped symbols for logging and checked I/O. | The builder of each caller needs real applicability, owner arguments, argument order, access and restoration. Packs, owner sets, dynamic dispatch and callable captures also enter when used by a shared formatter or traversal. |
| [Storage](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md) | Keep method IDs distinct, lend a revision through a fixed field, grow a working table, preserve the target of a previous selection across movement. | Both need nominal distinctions and correct borrows. Units and opaque application types require production checking even when neither translator uses them for its own quantities. |
| [Iteration](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Iteration.md) | Copy byte ranges and link diagnostic records in an explicit loop scope. Traverse generic tables with early exit. | A reused reader needs the [lifetime of a loop-local binding](LeanSeed.md#keep-the-record-when-a-loop-binding-ends). Iterables, zipped traversal and generator feedback add demands as their actual libraries enter a build. |
| [Results and cleanup](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md) | Receive two span endpoints. Prepare a signed status before cleanup. Stop delivery on a failed write and restore an enclosing handler. | Both need the actual result, failure and cleanup paths. Tail transfers, existential owners and pending-return inspection would add translation work wherever their authors use them. |
| [Builtin facilities](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md) | The driver reads arguments, identifies source sites and routes checked failures. Allocation uses region alignment, storage reuse and intrinsic vocabulary. | A serial tool still needs initialization and process status. Supplying argv cannot replace application-side validation of a missing operand. Preserve builtin identities under library replacement. |
| [Native interoperation](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/NativeInterop.md) | Borrow files and tool handles. Submit verified LLVM bitcode and invoke matching Clang. Preserve native error details and dispose exactly once. | The host emits G₀ and B₀ emits G₁ through LLVM. Account for each provider, handle lifetime, allocation, failure and link at both stages. |
| [Regions](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Regions.md) | World-private bindings expire before the retained read. Managed package images require compatible layouts, validation and immutable publication. | A serial reader already needs distinct owners. When the compiler uses DBMRs its builder must preserve mapping and post-install sync failure. Application schema migration alone does not put a migrator into the compiler. |
| [Transfer](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Transfer.md) | A copied diagnostic retains order and independent bytes. Copying a shared cyclic checked graph to another owner would require one correspondence, initialization and rollback. | Explicit list copies exercise bits transfer and reference binding. They give no evidence for graph transfer. Count session machinery when the compiler or a dependency actually uses it. |
| [Concurrency](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Concurrency.md) | A parallel builder can distribute module work and collect results. Launch needs a target swarm and fresh TLS. A send alone cannot acknowledge a result. | The [initial build](Building.md#execution-order) is serial. If production introduces parallel workers, its builder needs their launch, ownership, completion and failure paths. B₀ can translate worker code while running serially. |

### Dependencies of the compiler and of the booter

| Library contract | A caller and an observable mistake | What follows the source into its builder |
| --- | --- | --- |
| [Bytes](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Bytes.md) | In `a界!`, the span [1, 4) has length 3. Treating the length as the end loses a byte. | Follow branded offsets through the reader and its shared file and parser aliases. The isolated spelling build still imports the bytes module. |
| [Parser](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Parser.md) | [Look up a position](../compiler/SourcePosition.cod) in an edited revision. An old line table corrupts the diagnostic. On retry, a committed failure must survive. | Callbacks, rollback, progress, allocation and retained diagnostics belong in G₀ where reached. Even an import of syntax that brings pcl into the host fails isolation. |
| [String](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/String.md) | Render both original and renamed names. Preserve embedded NUL in text and reject it in a CString argument. | A byte sink still needs host paths and checked output. A renderer using `str`, ASCII names or collectors brings comparison, composition and method contracts with it. |
| [Collections](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Collections.md) | Grow a symbol dictionary. Observe hit, miss, duplicate and collisions. Keep deterministic presentation independent of bucket order. | B₀ must translate the table implementation. Generic modes, iterables, reuse and loans reach Lean when the construction host or emitter uses the same library. |
| [Ordering](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Ordering.md) | Sort findings at the same offset without swapping registration order. Preserve distinct keys that merely compare alike for display. | Builtin numeric comparisons alone do not exercise same-type and directional cross-type evidence or library selection. Charge each where used. |
| [Monad](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Monad.md) | Sequence grammar actions and retry an alternative only on ordinary rejection. A stored receiver must survive a holder rebind. | Calling a selected parser combinator can use a smaller contract than storing and composing general function and procedure receivers. Inspect the selected implementation. |
| [Paths](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Paths.md) | Resolve a dependency relative to the selected root. Reducing `link/../out` lexically can change the target. | Typed component construction, lexical returns, joins and checked lookup follow the library. Supplying a prepared root removes no such use in an imported body. |
| [UUID](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/UUID.md) | Preserve the family ID through a renamed publication and print the right method ID in an error. | The builtin two-word product is sufficient for some storage. Public parsing, hashing and display add ordinary implementations. A derived key needs no random generator. |

## What the installed sources reveal

The survey used one selection for each of the [19 bundled package keys](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#bundled-package-identities)
at [2a9d3e74](https://github.com/e-wrks/cod/tree/2a9d3e742eac09b785b29d9315dd0146b4ca500f)
with the clean Lean 4.37.1 pair (seed SHA-256 prefix `a8cb9331`).
The path column refers to that checkout. For `os/file` and
`containers/storage` the survey used concrete files, including the existing
`containers/Store.cod` helper for the latter. This measures those sources,
without testing package discovery or replacement. In the checkout, after
`lake build`, put **only** `using "path" name` and a newline in
`probe/__main__.cod`. Run `.lake/build/bin/cod-lean "$PWD" probe/__main__.cod`
separately for each pair. Tracing successful opens confirmed that
each intended source was read.

| Path and selected name, paired in order | Observed result |
| --- | --- |
| `bytes Bytes`, `monad Monad`, `pcl Diagnostic`, `os/file/Input.cod read_if_present` | Emitted C. No call in these entries. |
| `ASCII ASCII` | Enum value at 2:9. |
| `uuid UUID`, `ordering Ordering` | Default selection at 2:11 in each entry. |
| `string str`, `containers/interfaces Hashable`, `containers/dict dict`, `containers/hash_set hash_set`, `containers zip` | Same requirement in `containers/interfaces/__modu__.cod` at 12:19. |
| `containers/vector vector`, `containers/deque deque` | Element modes in `containers/Backing.cod` at 1:26. |
| `containers/tree_map tree_map`, `containers/tree_set tree_set` | The `using` after an export in each entry at 4:1. |
| `containers/maybe Maybe` | Mode alternatives at 1:30. |
| `containers/Store.cod KeyedStore` | Stored `Reuse` target at 3:32. |
| `os/path FullPath` | `init val var` in `PathComponents.cod` at 19:16. |

**Four emitted C and fifteen stopped without C.** A first refusal can
hide later work. One repair may unblock several callers. A successful
selection does not exercise a method. These probes neither add fifteen
tickets to the [open caller checks](Bootstrap.md#open-caller-checks)
nor imply that a compiler must use every container.

## A saved translator and a clean rebuild

The [lookup experiment](../workloads/booter/README.md#compare-the-same-caller)
at [21a4e9ac](https://github.com/e-wrks/cod/tree/21a4e9ace4f6570659d1a9042f3f273f64911e77)
starts with a real compiler operation. A diagnostic needs both endpoints
of a spelling in the revision reached by a request. Lean built a CoD
translator **before** we edited the inputs. That translator emitted C
from the caller, `locate_span` and the actual pcl and bytes bodies.
The standalone path never sent the edited target back to Lean.

| Edit | Direct seed `a8cb9331` | Already built CoD translator |
| --- | --- | --- |
| Name both routines `locate`, on readonly `Revision` and `ReachedText` | Stops at 7:6 | Correct endpoints, including when the combined edit reverses declaration order. |
| Give `provider.revision` its own fixed reference | Stops at 16:31 | Correct alone and with the overload. |
| Extract the line search in pcl | Passes on its own | Passes alone and with both caller edits. Increasing the column by one in pcl moves both reported columns by one. |
| Add an overload inside pcl as described below | Stops at 9:13 | Passes alone and with both caller edits. **Rebuilding this translator with that pcl fails at the same 9:13.** |

Each successful generated lookup matched a separate byte walk over
**4,206 spans** in five inputs, including EOF. The standard run exercised
eight variants and refused four damaged or unsupported ones before
producing C. The last row adds two separately replayed variants.
The harness fixes imports and layouts and obtains the line index
from the CoD reader.
The target code searches that index. It does not build the reader,
check an application or implement a general managed representation.
[Boundary and costs](../workloads/booter/README.md#measured-work)

### Change a library on both sides

In a disposable copy of [SourceStorage.cod](https://github.com/e-wrks/cod/blob/21a4e9ace4f6570659d1a9042f3f273f64911e77/bundled/pcl/SourceStorage.cod),
put this overload before the comment starting `# Find the last`.

```cod
func source_position(lines:const SourceLines in S, line_index:UInt64, offset:ByteOffset)
    -> { line:UInt64, byte_column:UInt64 } ∀[const owner S] {
    { val line <-, val byte_column <- } := source_position(line_index, lines[line_index], offset)
    return { line -> line, byte_column -> byte_column }
}
```

In `locate_source_position` replace `source_position(low, lines[low], offset)`
with `source_position(lines, low, offset)`. Both overloads take three arguments.
The first input type distinguishes the table from its numeric index.

1. Keep the translator’s CoD sources unchanged. Use the edited file's text as
   `supplier` in [variants](https://github.com/e-wrks/cod/blob/21a4e9ace4f6570659d1a9042f3f273f64911e77/workloads/booter/lookup/check.py#L59-L82).
   Add `yield "library", base, supplier` and
   `yield "library-both", both, supplier` alongside the other cases.
   The [driver](../workloads/booter/README.md) accepted both results.
2. For the direct control, run the seed on `__main__.cod` in the staging
   directory after `admitted` succeeds for `library`. Separately put
   that supplier in the translator checkout and run the seed there on
   `workloads/booter/lookup/__main__.cod`. Both rejected overlapping
   inputs in `SourceStorage.cod` without emitting C. The reader itself
   depends on pcl.

The old 9:13 result applies to `a8cb9331`. Even after both caller edits
built directly, `e1fcb497` still refused the library at 9:13 on both
direct entries and on the clean translator build. At [16c7bbb3](https://github.com/e-wrks/cod/tree/16c7bbb3124038d3b980c08ebdddfa31edd137c9),
[repeat the same upgrade](../workloads/booter/README.md#rebuild-with-the-same-line-table-edit)
with `1267795a`. Both direct entries printed 3. The saved translator
and a clean rebuild with the changed pcl each matched all 4,206 spans
for each entry. This time a change to Lean enabled both routes.

### Change the translator itself

Two checks show how seed work returns even when the compiler operation
can move to CoD.

* **A maintainer's edit.** In [Inputs.cod](https://github.com/e-wrks/cod/blob/21a4e9ace4f6570659d1a9042f3f273f64911e77/workloads/booter/lookup/Inputs.cod),
  insert this helper just before `inputs` and replace
  `describe(text, reached.revision)` with `describe_file(text, reached)`.

  ```cod
  proc describe_file(out:StringBuilder in D, file:const ReachedText in N)
      -> void ∀[owner D, const owner N] {
      describe(out, file.revision)
  }
  ```

  Lean emitted C. Rename that helper and its call to `describe` and Lean
  stops at 18:6. Independently, keep the distinct name and bind
  `const ref body = file.revision` before `describe(out, body)`.
  Lean stops at 35:27. These are the same two idioms as in the caller.
* **An actual reader update.** Keep the lookup entry at 21a4e9ac and
  use `compiler/Revision.cod` and `bundled/pcl/DiagnosticStorage.cod`
  from [#846](https://github.com/e-wrks/cod/tree/734120b7cb98e90083b4522844974f02a6255354).
  The seeds [6f15ed01](https://github.com/e-wrks/cod/tree/334596980f11e20fa31f0805488138d924447cca)
  and [a8cb9331](https://github.com/e-wrks/cod/tree/2a9d3e742eac09b785b29d9315dd0146b4ca500f)
  (executable digest prefixes) emitted identical C (3,122,124 bytes).
  Replace only `Revision.cod` with the [loop scope change](LeanSeed.md#keep-the-record-when-a-loop-binding-ends)
  at 2a9d3e74. The earlier seed stopped at 88:17 without C. The newer
  one emitted 3,122,194 bytes. This isolates translation of the shared
  reader from subsequent changes to diagnostic storage.

### Pin the translator dependencies independently

This alternative worked for one upgrade. Start with a clean #846
checkout, copy in `workloads/booter/` from 21a4e9ac and build the lookup
entry using seed `6f15ed01` and the [driver's `build` function](https://github.com/e-wrks/cod/blob/21a4e9ace4f6570659d1a9042f3f273f64911e77/workloads/booter/lookup/check.py#L100-L110).
Pass `sink=True` and the older checkout as `project`. Keep the
**target** compiler and bundled tree at 21a4e9ac. Run both
library variants above using that freshly built executable. Each matched
all 4,206 spans, even with both caller edits. The older seed never had
to translate the newer reader.

Using the 21a4e9ac dependencies to build the translator instead stopped
the same seed at [DiagnosticStorage.cod:60:17](https://github.com/e-wrks/cod/blob/21a4e9ace4f6570659d1a9042f3f273f64911e77/bundled/pcl/DiagnosticStorage.cod#L56-L66)
before any target edit. The older reader could parse the new source,
including that loop. The workload only emitted the lookup routines.
A complete booter would have to translate the loop as well. This trial
measures how a version pin isolates one change. It leaves the cost of
the next reader upgrade unknown.

## Where Lean might stabilize

**Construction host.** For the [prepared production graph](CorePilot.md#what-should-the-authored-graph-look-like),
Lean must handle the explicit CoD wiring, Core representation, working
storage, owned callables, LLVM emission, cleanup and everything those
sources import. Count whole files even for one declaration. The
[isolated spelling probe](../workloads/booter/README.md#isolate-the-construction-inputs)
still reaches the bytes module. It gives a measured starting point for
one operation, with no numerical bound on a complete build.

**Native booter.** The reader and pcl are outside those Lean inputs.
Their reachable operations still cost production implementation, manual
derivation into G₀ and verification. B₀ has to read and translate the
sources that implement them. A new grammar rule can change G₀ without
changing Lean. A new representation needed by construction or emission
can reach both. Check both changes over repeated clean builds before
estimating how much work moves.

**Earlier source translator.** Building the [lookup entry](../workloads/booter/README.md#measured-work)
opened 53 compiler and 33 bundled files. Lean had to handle recursive
reads, world formation, pattern matching, owner parameters, symbol
installations, supplied bodies and checked native I/O. This measures the
cost of compiling the reader as part of that host. The common-library
estimate below is conditional on that older dependency choice.

A serial translator can omit running a swarm or using a package cache
and still need to emit both operations in production. In the Core pilot
LLVM emission itself is required on both sides. The
[pinned reader](#pin-the-translator-dependencies-independently)
separated two revisions. It gives no upper bound on future source forms.

| Change to carry beyond direct coverage | Independent observation that could refute the proposed separation |
| --- | --- |
| Readonly overloads and a selected revision field in [source lookup](../compiler/SourcePosition.cod) | The [edited caller](#a-saved-translator-and-a-clean-rebuild) passed through EOF. The later [table input change](LeanSeed.md#distinguish-a-line-table-from-an-index) enabled a rebuild with the shared overload. A future test with two live revisions could also detect a lookup in the wrong one. |
| Change a checker from a linear list to a generic name table | Rehash while two aliases refer to one declaration. Distinct local definitions still conflict. Losing a missing-key result or choosing by spelling fails the change. Check whether the booter uses the same table. |
| Add a checked exit while preparing an operation for native lowering | Force a second write to fail. Preserve both diagnostics, restore the previous installation, and block publication. The [live delivery caller](../workloads/delivery/README.md) supplies the expected behavior. Its direct success alone establishes no intermediate build. |
| Evolve package storage and parallel processing | Reopen an old image after a refresh fails. Run two world interpretations concurrently without exchanging methods. A compiled but unreadable cache or a lost worker result fails the route. |

## Compare the remaining effort

The [direct estimate](Bootstrap.md#basis-of-the-estimate) measures
**additional verified seed work**. Production implementation and
application acceptance are common costs. Compare the same revisions
and the same commands on both sides.

* **First serial build.** The [updated six rows](Bootstrap.md#basis-of-the-estimate)
  give 60–124 verified seed changes, roughly **60–120**. The earlier
  60–130 included work now running in the reader and command callers.
  Confidence remains low. The upper estimate is no cap.
* **Finished compiler and later rebuilds.** Count additional features
  when the toolchain uses them itself. The [package cache](Packages.md)
  can put persistence and publication in the trusted inputs. Parallel
  builds can add channels and fresh TLS. Shared graph copying may add
  transfer sessions. These are separate sources of work outside the
  initial estimate. For sensitivity, if each of these three added as
  much seed work as one eight-change reference group, the revised
  interval would move to 84–148. No observed build calibrates those
  increments. Cross-target execution and optimization add seed work only
  for new forms in the compiler or its dependencies.
* **With the earlier shared reader.** The first four rows of the direct estimate
  total 4½–9½ reference groups (36–76 changes). If the booter needs the
  same reader, identity, collections, text and file operations in full,
  this much projected seed work is shared. At most the remaining 3–6
  groups (24–48 changes **within that model**) could then move entirely
  out of Lean. A booter's own typed graph and emitter may need some of
  them. A smaller dependency set changes both numbers. Neither interval
  is a quote for building the booter.
* **With G₀.** Neither interval applies. Count actual seed extensions
  for construction and emission, then separately count authored nodes
  and links, their rework across source edits, and independent checks.
  A shared emitter is reusable production work. Reproducing its prepared
  operations in G₀ is additional work.
* **Maintaining G₀.** Measure full reconstruction from explicit source now.
  [Once the Core ADTs are sufficiently stable](CorePilot.md#when-to-revisit-a-dbmr),
  compare the same edit and an incompatible layout change against a
  versioned DBMR. Count authoring, inspection, review, validation, migration,
  publication and recovery work. List the cold inputs, tools, dependencies
  and extra seed support needed to reproduce each version and its B₀.
  Exclude any route requiring a working production compiler along the way.
  Graph size and save or load timings alone cannot settle that comparison.
* **Cost to recover.** Weigh the verified Lean changes actually avoided
  against the cost of maintaining the hand-wired graph, building any
  additional libraries and native interfaces, repeating clean builds
  and testing generated artifacts. Recheck both stages on every shared dependency
  change. Count time to locate, correct and verify a mismatch as well as
  elapsed build time. Two compilers can agree because they share a bug.
  Keep an independent expected result for each edit.

## Should we add a CoD booter?

**Recommendation for human review — keep the direct Lean build for now.**
The [field binding](Bootstrap.md#two-more-checks-from-the-retained-syntax)
and [readonly overload](Bootstrap.md#open-caller-checks) now build directly.
Both occur in a small translator's own maintenance path. The [shared
array overload](#change-a-library-on-both-sides) needed another change
in Lean to rebuild from the edited library. That change also enabled
the direct build with the same edit.
Pinning dependencies let the older seed build this translator. We have
no evidence yet that maintaining it saves work over repeated upgrades.

| Option | Benefit | Cost or unresolved risk |
| --- | --- | --- |
| Keep the direct build | One trusted translation path. A shared improvement benefits the reader, checker and driver. | Changes to idiomatic compiler and library sources can continue to reach Lean. |
| Emit G₀ and link B₀ | Keep production reader and pcl source changes out of Lean. | Hand-wire their reachable operations and the emitter. Show that B₀ can build the changed compiler from source. |
| Add a booter sharing current libraries | Production-only changes can move into CoD, as both caller edits did. | Maintain another translator. The shared pcl overload required extending Lean even with a working saved translator. |
| Version the booter and its dependencies separately | Rebuild the translator with known inputs even as production moves ahead. | Keep an older reader and libraries usable, teach the booter the newer forms, and verify compatibility at upgrades. The [older dependency build](#pin-the-translator-dependencies-independently) exercised one revision gap. |

For scale, the [lookup workload](../workloads/booter/README.md#measured-work)
added 803 CoD lines for translation and input, besides the sink, target
caller and verification. In the original experiment one local rebuild took about
6.4 seconds after Lean was built. Running the entire comparison took
about 32 seconds. The later library comparison added a separate 6.79 s
rebuild plus direct and generated runs. The direct client also acquires the sample. These
timings cannot predict a speedup or price a complete extra translator.

Evidence that would change the recommendation is a sustained saving
on both sides of the build. For example, carry a generic name table
through a real checker and a checked failure through native preparation.
Change the compiler and a shared library, rebuild the booter from source
on unchanged Lean, then rerun the commands and their failure cases.
Compare the seed changes avoided with the cost of maintaining and
verifying the extra translator across those edits. Neither finished
command exists yet. How often an upgrade would reach Lean is unknown.

The [pilot comparison](CorePilot.md#compare-cold-builds) must demonstrate
a rebuild after a change beyond the fixed seed. Count the production
work that survives either decision separately from the cost of keeping
the hand wiring faithful. The two existing entries still rely on Lean
to translate their reader. No full G₀ build has established a saving.

The decision remains open. No additional build stage or permanent
language subset has been adopted. The historical C++ bootstrap is
outside both routes.
