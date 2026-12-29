# How much CoD does Lean need to translate?

[Direct bootstrap](Bootstrap.md#what-each-build-establishes) · [Workloads](../workloads/booter/README.md) · [Both commands](Building.md#one-compiler-two-entries)

A maintainer changes the source lookup used by both commands. A diagnostic
must still point at the right bytes in the right revision. Can we build
that **changed compiler**, including the library code it calls, from source
without changing Lean? How often would a CoD booter itself need a new
operation in Lean?

**Under assessment.** The direct build remains in effect. Billing is a
smoke test. Teaching a translator about an application operator says
little about building a checker written with generic tables, borrowed
records and nested cleanup.

## Compare the same sources

| Step | Direct | With a possible CoD booter |
| --- | --- | --- |
| Starting with Lean 4.37.1 and no working CoD | Build the Lean seed from source. | Same. Use it to build the CoD booter including all its own dependencies. |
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

Read each row twice. In the direct build, Lean must translate whatever
the compiler and its dependencies **use**. With a booter, the booter
inherits that whole task. Lean still has to translate every such use in
the booter and in its dependencies, even when a file is shared with
production. A compiler can implement a feature for applications without
using it in its own source. The last column gives a way to tell the
difference. These are demand estimates, with executable results linked
separately.

### Compiler sources and application obligations

| Released area | Idiomatic demand in the finished toolchain | Consequence for the two builders |
| --- | --- | --- |
| [Source](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md) | The [grammar](../compiler/Parser.cod) consumes Unicode, doclets, operators, caps, patterns and type-level syntax. Its authors use alternatives, typed literals and nested cases. | Sharing the reader puts its rules and pcl in Lean's input. Recognizing a client's type-level block differs from using one to configure a library bounds guard. Such a library puts evaluation of the guard in its builder. |
| [Modules](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md) | Resolve replacements before loading, preserve aliases and declaration keys, combine contributions in isolated worlds, order startup. An aggregate and a direct route to the same dictionary must agree. | Both trusted routes need the selected definitions used by their sources. A prepared source tree can avoid running a package manager during bootstrap. It cannot erase a receiving world's interpretation. |
| [Calls](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md) | Overload a visitor on two readonly record types. Use method requirements on keys, supplied callbacks for reporting, scoped symbols for logging and checked I/O. | The builder of each caller needs real applicability, owner arguments, argument order, access and restoration. Packs, owner sets, dynamic dispatch and callable captures also enter when used by a shared formatter or traversal. |
| [Storage](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md) | Keep method IDs distinct, lend a revision through a fixed field, grow a working table, preserve the target of a previous selection across movement. | Both need nominal distinctions and correct borrows. Units and opaque application types require production checking even when neither translator uses them for its own quantities. |
| [Iteration](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Iteration.md) | Copy byte ranges and link diagnostic records in an explicit loop scope. Traverse generic tables with early exit. | A reused reader needs the [lifetime of a loop-local binding](LeanSeed.md#keep-the-record-when-a-loop-binding-ends). Iterables, zipped traversal and generator feedback add demands as their actual libraries enter a build. |
| [Results and cleanup](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md) | Receive two span endpoints. Prepare a signed status before cleanup. Stop delivery on a failed write and restore an enclosing handler. | Both need the actual result, failure and cleanup paths. Tail transfers, existential owners and pending-return inspection would add translation work wherever their authors use them. |
| [Builtin facilities](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md) | The driver reads arguments, identifies source sites and routes checked failures. Allocation uses region alignment, storage reuse and intrinsic vocabulary. | A serial tool still needs initialization and process status. Supplying argv cannot replace application-side validation of a missing operand. Preserve builtin identities under library replacement. |
| [Native interoperation](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/NativeInterop.md) | Borrow files and tool handles. Submit verified LLVM bitcode and invoke matching Clang. Preserve native error details and dispose exactly once. | A C-emitting booter can avoid calling LLVM itself. It must still translate production's interfaces, borrowed locations, native-backed objects and any manual allocation used in those wrappers. Include provider builds and linking. |
| [Regions](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Regions.md) | World-private bindings expire before the retained read. Managed package images require compatible layouts, validation and immutable publication. | A serial reader already needs distinct owners. When the compiler uses DBMRs its builder must preserve mapping and post-install sync failure. Application schema migration alone does not put a migrator into the compiler. |
| [Transfer](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Transfer.md) | A copied diagnostic retains order and independent bytes. Copying a shared cyclic checked graph to another owner would require one correspondence, initialization and rollback. | Explicit list copies exercise bits transfer and reference binding. They give no evidence for graph transfer. Count session machinery when the compiler or a dependency actually uses it. |
| [Concurrency](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Concurrency.md) | A parallel builder can distribute module work and collect results. Launch needs a target swarm and fresh TLS. A send alone cannot acknowledge a result. | The [initial build](Building.md#execution-order) is serial. If production introduces parallel workers, its builder needs their launch, ownership, completion and failure paths. A serial booter could keep them out of its own sources. |

### Dependencies of the compiler and of the booter

| Library contract | A caller and an observable mistake | What follows the source into its builder |
| --- | --- | --- |
| [Bytes](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Bytes.md) | In `a界!`, the span [1, 4) has length 3. Treating the length as the end loses a byte. | Both readers need branded offsets, distances, arrays and shared aliases between file and parser modules. |
| [Parser](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Parser.md) | [Look up a position](../compiler/SourcePosition.cod) in an edited revision. An old line table corrupts the diagnostic. On retry, a committed failure must survive. | Sharing pcl brings callbacks, rollback, progress, allocation and retained diagnostics into Lean. The booter must also translate later production grammar rules. |
| [String](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/String.md) | Render both original and renamed names. Preserve embedded NUL in text and reject it in a CString argument. | A byte sink still needs host paths and checked output. A renderer using `str`, ASCII names or collectors brings comparison, composition and method contracts with it. |
| [Collections](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Collections.md) | Grow a symbol dictionary. Observe hit, miss, duplicate and collisions. Keep deterministic presentation independent of bucket order. | Budget generic modes, indexed operations, iterables, reuse and loans. A simpler booter table may spare Lean a dependency. Count maintaining both tables. |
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
tickets to the [seven open caller checks](Bootstrap.md#open-caller-checks)
nor imply that a compiler must use every container.

## Where Lean might stabilize

**Lower bound for the route under study.** Follow the construction
of the booter itself, including its transitive library bodies. With
the production reader this already reaches recursive module reads,
isolated formation, pattern matching, owner parameters, borrowing,
lexical allocation, symbol installations, supplied bodies and checked
native I/O. The [billing smoke test](Bootstrap.md#lower-bound-for-a-translator-sharing-this-reader)
shows that those mechanisms run. A useful translator must additionally
implement symbol lookup, specialization, control flow, lifetime-aware
preparation, representation and code emission in maintainable CoD.
Lean needs the forms **used to implement** those operations. For example,
a booter written with `dict` needs support for the actual dictionary bodies
even if its first input never uses a dictionary. No minimal set is known.

**Candidate stopping point.** Keep a serial trusted translator able to
maintain its own reader, tables, typed operations, layouts, native
boundary and emitter in idiomatic CoD. A production-only extension then
changes the booter's accepted inputs or generated code, possibly neither.
Test this by rebuilding the translator on a fixed Lean seed after editing
its own tables and by rebuilding the changed compiler and dependencies
through it. If a shared generic table, diagnostic callback or new layout
forces another seed feature, the proposed stopping point failed. Freezing
a fork of pcl would add the cost of keeping two grammars and recovery
paths consistent. No restricted dialect is assumed.

| Change to carry beyond direct coverage | Independent observation that could refute the proposed separation |
| --- | --- |
| Readonly overloads and a selected revision field in [source lookup](../compiler/SourcePosition.cod) | Check each endpoint of edited UTF-8, including LF and EOF. A hardwired choice could give the correct line on the wrong revision. Rebuild after changing the library search. |
| Change a checker from a linear list to a generic name table | Rehash while two aliases refer to one declaration. Distinct local definitions still conflict. Losing a missing-key result or choosing by spelling fails the change. Check whether the booter uses the same table. |
| Add a checked exit while preparing an operation for native lowering | Force a second write to fail. Preserve both diagnostics, restore the previous installation, and block publication. The [live delivery caller](../workloads/delivery/README.md) supplies the expected behavior. Its direct success alone establishes no intermediate build. |
| Evolve package storage and parallel processing | Reopen an old image after a refresh fails. Run two world interpretations concurrently without exchanging methods. A compiled but unreadable cache or a lost worker result fails the route. |

## Compare the remaining effort

The [direct estimate](Bootstrap.md#basis-of-the-estimate) measures
**additional verified seed work**. Production implementation and
application acceptance are common costs. Compare the same revisions
and the same commands on both sides.

* **First serial build.** The six original areas still span the reader,
  drivers, libraries, checker representation and native calls. The two
  recent deliveries [#844](https://github.com/e-wrks/cod/pull/844) and
  [#847](https://github.com/e-wrks/cod/pull/847) fall within the first area.
  Even crediting each as a full reference change gives 62–126 instead of
  64–128. Both round to roughly **60–130**. New first refusals in shared
  interfaces, backing and selection belong inside those ranges. The range has
  low confidence. Its upper end places no limit on actual work.
* **Finished compiler and later rebuilds.** Count additional features
  when the toolchain uses them itself. The [package cache](Packages.md)
  can put persistence and publication in the trusted inputs. Parallel
  builds can add channels and fresh TLS. Shared graph copying may add
  transfer sessions. These are separate sources of work outside the
  initial estimate. For sensitivity, if each of these three added as
  much seed work as one eight-change reference group, the original
  interval would move to 88–152. No observed build calibrates those
  increments. Cross-target execution and optimization add seed work only
  for new forms in the compiler or its dependencies.
* **With a booter.** The first four rows of the direct estimate
  total 5–10 reference groups (40–80 changes). If the booter needs the
  same reader, identity, collections, text and file operations in full,
  this much projected seed work is shared. At most the remaining 3–6
  groups (24–48 changes **within that model**) could then move entirely
  out of Lean. A booter's own typed graph and emitter may need some of
  them. A smaller dependency set changes both numbers. Neither interval
  is a quote for building the booter.
* **Cost to recover.** Weigh the verified Lean changes actually avoided
  against implementing and maintaining another translator, any private
  libraries and native interface, extra clean rebuild time and testing
  generated artifacts. Recheck both stages on every shared dependency
  change. Count time to locate, correct and verify a mismatch as well as
  elapsed build time. Two compilers can agree because they share a bug.
  Keep an independent expected result for each edit.

**Decision pending.** Evidence of one displaced operation is useful.
It cannot establish a stable upper bound or a net saving. Compare the
[standalone experiments](../workloads/booter/README.md), remaining
assumptions and costs with the human maintainer before selecting a
different build. The historical C++ bootstrap is outside either route.
