# Can a hand-wired production graph bootstrap the compiler?

A maintainer edits [one call in pcl](#why-does-the-reader-need-this-call).
The interpreter and MCJIT trials can translate it as input. Rebuild either host
with the same change in its reader and Lean stops at 37:72. Can we keep
Lean fixed by taking the reader and pcl out of the host's source inputs
while keeping their actual operations in the native booter?

**Further expansion is deferred.** [Complete the production parser](Parsing.md#complete-the-production-parser)
first. The existing [pilot workloads](../workloads/booter/README.md)
remain available for comparison.
The [direct Lean build](Bootstrap.md) remains the baseline. Whether to add
a booter stays [open](BooterAssessment.md#should-we-add-a-cod-booter).

## Start inside the translator

[Methods.word](../workloads/booter/lookup/Methods.cod) recognizes names
such as `SourceLines` while the translator is establishing a formal type.

```cod
return named(text, site.first, site.past, name)
```

For `x SourceLines`, the byte span [2, 13) selects the eleven bytes of
the name. Wire the third argument to `site.first` by mistake. The number
and types of the inputs still agree, but [named](../compiler/Spelling.cod)
gets an empty span and rejects the name. Checking that the two offsets
differ would reject legitimate empty spans elsewhere.

**Source experiment.** On [7bd3c2e7](https://github.com/e-wrks/cod/blob/7bd3c2e76715ec4ca8ef9784a67ab4308a8d3d99/workloads/booter/lookup/Methods.cod#L22-L25)
the verified seed `71526664` built the original and a disposable edit
replacing just `site.past` with `site.first`. With the same caller at
`-O1`, both rejected `SourceLine` and `SourceLineX`. Both matched the
empty name at [2, 2) and rejected `SourceLines` there. Only the original
matched `SourceLines` at [2, 13). This establishes the expected behavior
before either graph experiment.

This [first hand-wired example](../workloads/booter/word/README.md)
uses a lookup workload to test operand order. It establishes no
production reader. The [reader operation](#derive-a-reader-operation)
below starts from the production source itself.

## What belongs in Core?

Take the [fused program](CoDIR.md#carry-the-checked-program-to-both-commands)
at the point where operations have been prepared for execution. Start with
the facts needed to emit the call above. Add a fact when omitting it loses
an observable distinction in a real operation.

| Consumer | Facts it needs |
| --- | --- |
| The booter's own entry | The actual roots, definitions in their selected interpretations, calls to the chosen methods or prepared dispatch alternatives, ordered operands and their formal links, and continuations. |
| An operation on a borrowed value | The selected object or field, type, access, actual owner and lifetime. A new backing must preserve the same selection. |
| A call that can fail | Normal results and their destinations, checked departures, live supplies, and the cleanup and restoration obligations on each exit. |
| The native booter reading trusted compiler sources | Whatever those sources require of reading, world formation, type and method selection, preparation and emission. Starting with a fused booter removes none of the source program's required distinctions. |

Build the booter's own [directed graph admitting cycles](https://github.com/e-wrks/cod-lang/blob/v0.11.0/docs/Glossary.md#dcg)
in memory. Its construction starts after selection. Skip package discovery,
dependency resolution and parsing of the program it directly describes.
No authored DBMR, persistent format or editor is required. Its trusted inputs
still have to translate faithfully or stop at an unsupported form. The
production compiler is responsible for checking applications.

## What should the authored graph look like?

**Pilot decision.** G₀ is the prepared, fused Core graph of the production
compiler operations needed to build the production compiler from trusted
sources. Develop those operations in idiomatic `.cod`. For each one, derive
by hand what production [selection and preparation](CoDIR.md#carry-the-checked-program-to-both-commands)
would leave in Core. Write that result explicitly in the construction
program. This replaces the earlier [separate translator design](https://github.com/e-wrks/cod/blob/cf045f4f4d9cc5daf15f6b3a409bbfcb83991137/design/CorePilot.md#what-should-the-authored-graph-look-like).
There is one production reader and one set of pcl rules to follow.

**The production compiler is the output of this bootstrap.** Start
without a working CoD compiler. A maintainer must be able to build,
inspect, validate, revise and reproduce G₀ and B₀ using the Lean seed
and the permitted host toolchain alone. This includes any required
migration. A tool that needs production to build or run would make
that step circular, even if a previously published graph still boots.
The same rule applies to [any later storage comparison](#when-to-revisit-a-dbmr).

| What runs | Work it must do | Output |
| --- | --- | --- |
| Lean seed and host tools | Build the CoD construction program, reusable Core operations, LLVM emitter and minimal dependencies with **zero production reader files and zero pcl source files**. | Native construction host |
| Construction host | Allocate and wire G₀ in memory. Invoke the CoD emitter on G₀ through the LLVM C interface in this same process. | LLVM IR for the booter |
| LLVM and Clang | Compile and link the emitted program with the required runtime and native interfaces. | Standalone native booter B₀ |
| B₀ | Read the production sources and dependencies, including the reader and pcl. Form their worlds, select operations and prepare the production compiler graph G₁. Run the emission operations compiled into B₀ on G₁. | LLVM IR for the production compiler |
| LLVM and Clang, then the resulting compiler | Build the compiler. Exercise the [commands](Building.md#one-compiler-two-entries), their failures and the next self-build. | Evidence about the compiler produced by this route |

The two emissions must share production logic. The construction host executes
the emitter that Lean translated. **G₀ itself must contain the reachable
operations of that emitter** so B₀ can emit G₁ without calling back into
the construction host. For example, follow [emit](../compiler/core/Emission.cod)
through signature declarations, bodies, entry selection and publication.
Account for each external LLVM operation and runtime dependency at both
links. The native boundary must never decide which operation a source
expression means. Each emission has its own handles and cleanup.

The distinction matters even for an optimization such as caching. B₀
can build without using a cache. If the production sources implement a
cache, B₀ still has to translate the operations they use. Likewise G₀
already contains the prepared calls of the reader, but B₀ must discover
dependencies and select methods anew in the sources it reads.

Record the correspondence as each caller is added. Start with its
production source, the actual inputs and a result that distinguishes
two plausible lowerings. Identify the selected methods, operands and
formal links in order, the owners of live operands and the continuation
on each exit. Track the work that the linked probe still supplies.
Neither a second parser nor a call to a Lean-built `read_project` can
stand in for the production operations.

### Derive a reader operation

Delete `line_start` after the arrow in the [mixed call](#why-does-the-reader-need-this-call).
The production [project visit](../compiler/Project.cod) retains a finding
while the parse run is live. Rendering [that finding](../bundled/pcl/Diagnostics.cod)
borrows the client's own source and line table and supplies an offset,
a writable point and a separate writable byte offset. A precomputed line
table or selected plan passed into B₀ would bypass the read we need to test.

The [isolated reader probe](../workloads/booter/line/README.md) follows five production methods. Start at [try_locate_line](../bundled/pcl/IndexedSource.cod).
Follow [locate_source_position and source_position](../bundled/pcl/SourceStorage.cod)
through the search, the argument and result links and both point writes.
Read the line just stored to select the next start. Keep both uses of
[byte_distance](../bundled/bytes/Storage.cod) visible. It measures the
column displacement and checks the distance available to the subtraction
in `next - 1:ByteLength`. The guard `offset < next` establishes that one
byte can be subtracted. Only success writes `past`.

| Supplied to this operation | Expected observation |
| --- | --- |
| Offset 19 in 18 bytes | Early false. Both destinations remain unchanged. |
| Starts 0, 7, 19 in 18 bytes at offset 9 | Late false. The point holds 2:3 and `past` is unchanged. This deliberately inconsistent table probes the guard. |
| Starts 0, 7, 18 at EOF 18 | True. The point holds 3:1 and `past` is 18. |
| [Damaged revision](../workloads/booter/jit/README.md#which-calls-does-the-host-reader-actually-make) at byte 1,381 | Starts 1,285 and 1,383 give 37:97 and `past` 1,382. |

Keep an indexed failure distinct from false. In this caller, failure to
render reaches the assertion in `analyze`. Successfully rendering a bad
input still leaves a failed read. The [existing comparison host](../workloads/booter/jit/Run.cod) returns 1
for damage, 2 for an unknown label after a clean read and 74 for checked
I/O failure. The isolated probe supplies the live inputs. A complete reader must
also acquire the revision, build the index, run the visit, retain and
render findings, and clean up on every exit. The probe leaves that work open.

The [independent Lean check](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#which-writes-survive-a-failed-line-lookup)
uses a native Lean graph in memory. At byte 9, changing the next index
to the current line's zero-based index returns false after the point
writes. Using column 3 instead reaches an indexed failure at count 3.
Dev checks the hand wiring by executing its emitted program. [The two observations](#one-mistake-in-two-independent-graphs)
share a source question and establish separate results.

### Derive the next rendering call

The [position renderer](../workloads/booter/decimal/README.md) takes the
point written above. Its separate linked probe still supplies the point.
The graph selects both fields, recurses on the quotient and passes
counted String loans through the selected append method. The private
storage operation can replace backing while the graph keeps the same
builder owner and offset. At a capacity refusal the caller observes
all completed appends. The [independent Lean check](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#what-survives-a-refused-digit)
uses whole-append outcomes and makes no claim about backing movement.

The [connected component](../workloads/booter/header/README.md)
runs [render_diagnostic](../bundled/pcl/Diagnostics.cod#L212-L239)
through either list visitor. It allocates the actual local point
and scalar, then uses a readonly loan of the point after success.
A failed lookup can leave the point written without appending a position.
A refused header must skip the excerpt index. A later failure at that
index must preserve the header.

The [excerpt loop](../workloads/booter/header/README.md#which-bytes-are-tried)
advances one byte when validation fails. Refusing a valid write stops
immediately, with the previous bytes still visible. The prepared graph
supplies the width, checks, escapes and cursor updates. Two storage
operations validate the selected span and append it on success.
After LF the [continuation](../workloads/booter/header/README.md#which-object-reaches-the-next-call)
tests the saved custom link. Only the direct present arm can refine
it to a required loan. The alternate route passes the whole issue to
the expected list renderer. Either entry receives the original writable
builder. The [custom visitor](../workloads/booter/header/README.md#which-custom-message-comes-next)
counts links and scans for the next distinct spelling. The winning
node supplies both the bytes and their size. It becomes the previous
node only after LF succeeds. The same storage operations accept a live
view of the revision or of a supplied payload.

The [expected visitor](../workloads/booter/header/README.md#which-lf-ends-the-expected-list)
compares kinds first and bytes within each kind. It appends one LF
on early exhaustion of distinct spellings or after a nonempty traversal.
An empty list adds nothing. The linked probe now runs both visitors to
return. It receives populated chains. Reversing a copy can leave every
rendered byte unchanged because the visitor sorts the items. The next
caller, [retaining a diagnostic](../bundled/pcl/DiagnosticStorage.cod#L43-L108),
must preserve traversal order, ownership and bytes independently.

A duplicate result in the prepared graph once replaced the test of
presence with true. [Place assignment](../compiler/core/Places.cod)
now rejects a second producer of the same value, preserving ordinary
reuse and stores. The [measured scan](../workloads/booter/header/README.md#count-the-work)
is quadratic over all insertions. Revisit indexed lookup in session
scratch when a larger caller warrants it.

## Keep construction boring

The agent writing the booter's construction program in `.cod` does the
repetitive work by hand. Allocate each node explicitly. Write each operand,
its position and its target. Wire forward references after allocation,
repeat a reference for sharing and write each back edge for a cycle.
The two field projections above share the site input. Both edges must be
visible in the authored source.

Do not generate that source or hide its wiring behind helpers, combinators,
a DSL, inferred connections or other productivity abstractions. Count the
manual edits and review effort when changing this graph. The restriction
is local to this construction program.

Write reusable operations in idiomatic production CoD. Use
[stateful data receivers with call operators](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#owned-callables)
where operations need state. Ergonomic construction helpers belong to the
production compiler. Lower prepared operations through the LLVM C interface
on the [production emission path](Execution.md#preserve-the-checked-choice).
Keep LLVM handles in the individual emission session and release them on
success and failure. The graph and its operations must [supply the program's
meaning](Execution.md#keep-hlvm-program-meaning-in-the-graph-and-its-operations).

## One mistake in two independent graphs

**Proof** works exclusively on a native Lean DCG in memory in the
[CoD¹ reference](https://github.com/e-wrks/cod-lang/blob/main/ir/README.md).
There is no inspection or import of a DCG from a CoD process or DBMR.
Lean does not authorize emission.

For the selected `word` root, can a Lean check reject the rewired call?
Follow the resolved `named` definition and the formal links in preparation
order. Anchor the expected field identities independently of the edges
under test.

| Input to `named` | Source in `word` |
| --- | --- |
| Source bytes | The original text loan and its owner |
| First byte | `ByteSpan.first` on the site input |
| Past byte | `ByteSpan.past` on that same input |
| Name | The original name loan and its owner |

Prove the relation for accepted Lean graphs and follow the Boolean result
back to `word`. Change only the edge for `past` in a Lean counterexample.
Keep the projection allocated. Renumbering rows while preserving all
links should leave the answer unchanged.

**Dev** independently changes the corresponding edge in a disposable
copy of the manually authored `.cod` program. Run the real operation
on the nonempty spelling above. Observe whether the build rejects the
wiring or the native program reports a mismatch instead of a match.
Keep a valid control with a zero-width span and an empty name.
Record the stage and result alongside the working version.

The two checks share a caller and an expected outcome. A reference proof
establishes no correspondence with production storage or LLVM output.
The existing Lean seed still translates the construction program as
trusted source.

<a id="build-and-invoke-in-one-cod-process"></a>

## Construct and emit in one CoD process

Construction and the first LLVM emission run in one CoD process.
Keep G₀ alive until emission and cleanup finish. The host can then exit.
B₀ starts from its own linked code and builds G₁ in its own memory.
The host supplies LLVM IR to the build tools. No saved DBMR or graph transport
is needed.

The [value numbering workload](../workloads/booter/core/__main__.cod)
uses two [callable counters](LeanSeed.md#number-values-during-one-emission).
Both start at 0. The first returns 0, then 1, which the caller discards.
The second returns 0. Calling each again gives 2 and 1 respectively.
These are positions in one emission. Neither counter wires graph edges.
The workload exercises the counters independently of graph construction.

The [two-operation trial](../workloads/booter/word/README.md) builds
both methods in one CoD process and reaches the same counter through
the actual emitter. Both versions pass LLVM verification. The wrong
edge loses the nonempty matches at execution while retaining the empty
match through EOF. The hand-wired program still has no source reader.

## When to revisit a DBMR

**Reconstruct G₀ in memory on every build for now.** Keep the
[explicit construction source](#keep-construction-boring) under review.
The [line lookup’s Program](https://github.com/e-wrks/cod/blob/2474bea25db3386b2ec1e0d8dcb39c356649890a/compiler/core/Prepared.cod#L61-L64)
held the families, entry and layout. The
[diagnostic header’s Program](https://github.com/e-wrks/cod/blob/84de76273f2dcefb642b2690636d78147cec1dde/compiler/core/Prepared.cod#L69-L73)
also holds literal entries. Today a maintainer revises the allocations
and links alongside the Core definitions. Maintaining a disk image would
also mean handling the old root layout each time it changes. Even a
matching declaration UUID cannot establish
[layout compatibility](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Regions.md#layout-checksums).

Reopen the comparison **only when the Core algebraic data types (ADTs)
are sufficiently stable**. Look for production changes that usually fit
the existing nodes, operand roles and exits without changing the schema.
Stability warrants evaluation only. No persistent representation has
been adopted.

Then compare full reconstruction with maintaining the booter DCG as
immutable versions of a [disk-backed memory region](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Regions.md#dbmr-acquisition-modes).
Can ordinary `.cod` programs built by the Lean seed inspect and summarize
the actual graph, check an edit and construct a private candidate?
For example, show a reviewer which value supplies
[`excerpt_until`](https://github.com/e-wrks/cod/blob/84de76273f2dcefb642b2690636d78147cec1dde/workloads/booter/header/Wire.cod#L1192-L1194).
The line end and the end of the unexpected bytes both have type
`ByteOffset`. Using the second [shortens the excerpt](https://github.com/e-wrks/cod/pull/884)
from [2,21) to [2,14). Keep the installed version readonly and
[publish the checked candidate separately](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Regions.md#publishing-a-private-graph).
Include the cost of [migrating an incompatible schema](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Regions.md#migrating-a-dbmr-between-stable-branches).
A migrator available only in production would disqualify that route.

Use [semantic editing](https://github.com/e-wrks/cod-lang/blob/main/design/SemanticEditing.md)
as context for reviewing changes. The absence of a mature HLVM editor
can raise the estimated editing cost. No required step may depend on a
future editor. Keep production reader and pcl sources out of the
[construction host](#compare-cold-builds) in both cases and
[compare maintenance costs](BooterAssessment.md#compare-the-remaining-effort).
Any seed-built graph tools would run as CoD programs. The
[Lean proofs](#one-mistake-in-two-independent-graphs) remain confined
to independent native Lean graphs in memory.

## Try entries on demand

Use the existing entries to compare individual operations during edits.
The cold experiment requires the linked executable B₀.
Follow the [`cod` edit cycle](Building.md#one-compiler-two-entries).
Build the requested entry when needed, run it immediately on the host
and leave no user executable. A failed edit must never launch a previous
result. A developer trying one entry should not have to build the others.

Start with the [same change in pcl](../workloads/booter/word/README.md#distinguish-reading-the-call-from-binding-its-arguments).
At byte 9 the program prepares the values 1, 9, 7 in written order.
Binding by label gives the callee 1, 7, 9 and returns line 2, byte
column 3. Binding by position would measure a distance backwards.
Each entry must let the prepared program make that decision. A shell,
native adapter or test fixture must not rearrange the arguments for it.

The [first native comparison](../workloads/booter/word/README.md#run-the-same-graph-two-ways)
exercises only the spelling check. For the labelled call, compare an
in-process interpreter written in CoD with native execution through LLVM.
Charge an interpreter to the code Lean must build and maintain. For a
JIT or a temporary link, account for compilation and the lifetime of
each live loan across the call. Keep target emission in the shared
CoD emitter. An interpreted operation alone cannot demonstrate a
bootstrapped native translator.

Keep an entry while it earns its place in actual edits. Compare the
time to a correct answer, the work to diagnose a failed edit and the
extra code and dependencies each route needs. Remove an unhelpful
entry, its private build steps and unused dependencies as soon as its
consumers have moved. Keep the evidence and revision needed to explain
the result. No permanent menu of executors is required.

Bring persistence or a proposal to transport a graph between processes
to human review before depending on it.

## What the two entries still share

At [937f7b80](https://github.com/e-wrks/cod/tree/937f7b8039e0961256e5440059e96b20dc5c7451)
both the interpreter and MCJIT ran the [prepared call](../workloads/booter/labels/README.md#run-the-prepared-call)
with the same verified Lean seed, `aa86d1ce`. The binder is hand-wired.
The source reader and target translator are still built from ordinary
CoD by Lean. LLVM compiles the binder in one entry. Both use the earlier
C emitter for the target.

At byte 9, writing the arguments in the order line start, offset, line
index saves 7, 9, 1. Their destinations are 1, 2, 0. The callee needs
saved positions 2, 0, 1 to receive 1, 7, 9. The generated programs returned
line 2, byte column 3. Reversing both receivers on the mixed call
preserved that result. Each of four target
variants per entry matched all 4,206 spans.

The [build trace](../workloads/booter/labels/README.md#cost-to-a-link-only-caller)
shows why we cannot count a saving in Lean yet. Each host build
opened 104 CoD files, including eight more for the optional C comparison
even when requesting only the links. The target read opened 80. **79
files were shared** with each host, including the edited pcl module.
The [mixed edit](../workloads/booter/labels/README.md#try-an-edit)
works in the target alone. Applying it to the build of either host
stopped translation at `SourceStorage.cod:37:72` after 13 files. No C
was emitted.

At [a0a58e76](https://github.com/e-wrks/cod/tree/a0a58e76ffbbdfd76067061b0256397033db0339)
the native host can also [publish the call after the search](https://github.com/e-wrks/cod/blob/fd211386b7b085440b092f96699b906a7591655f/workloads/booter/jit/README.md#emit-the-call-after-the-search).
It releases the binder engine, keeps the selected plan and bodies in
the read and opens another session of the shared LLVM emitter. The
linked target takes the table, a valid predecessor and the offset.
Giving line start 9 and offset 7 to `byte_distance` takes the prepared
assertion failure before either result reaches the receiver. This is a
handler-free trial. Its [build and run costs](../workloads/booter/jit/README.md#cost-with-the-llvm-target)
include the source lowering that Lean still needs to translate. The
edited supplier still stops both clean rebuilds at 37:72.

The [LLVM search](../workloads/booter/jit/README.md#compute-the-predecessor)
computes the predecessor in the translated body. The
[span caller](../workloads/booter/jit/README.md#write-both-ends-of-a-span)
writes each point through the caller's writable loan. If the second call
fails, the first writes remain visible. Supplying the same point twice
allows the later call to overwrite it. Each of six LLVM targets matched
both ends of 4,206 spans. The C comparison still includes the two
outer calls in [Location.cod](../workloads/booter/lookup/Location.cod).

Keep the interpreter for short edits without LLVM and MCJIT for comparing
[repeated use of a prepared binder](../workloads/booter/labels/README.md#what-does-binding-the-whole-call-cost).
Reconsider the C comparison and its eight dependencies once the shared
emitter can run the same source edits, refusals and span checks. Even
then, a successful clean rebuild with the changed reader is a separate
question.

## Why does the reader need this call?

Delete `line_start` after the last arrow in the [mixed call](../workloads/booter/labels/README.md#try-an-edit).
The reader now needs a position for the syntax error in the very routine
whose call changed. [Project finding delivery](https://github.com/e-wrks/cod/blob/9f091f988197b72d90954f92e71281c3339ace2f/compiler/Project.cod#L314-L320)
uses [pcl diagnostics](https://github.com/e-wrks/cod/blob/9f091f988197b72d90954f92e71281c3339ace2f/bundled/pcl/Diagnostics.cod#L218)
and [the indexed source](https://github.com/e-wrks/cod/blob/9f091f988197b72d90954f92e71281c3339ace2f/bundled/pcl/IndexedSource.cod#L21-L25).
That path calls `locate_source_position` and then `source_position`.

[Two disposable builds](https://github.com/e-wrks/cod/pull/878#pullrequestreview-6547463762)
put `assert false` immediately before the return in the **host's**
`source_position`. Deleting the label in the **target** reached this
assertion in both hosts. The original hosts returned 1 silently.
An unknown label instead gave status 2 in all four builds. Neither
the good edit nor its repair reached the assertion. A successful lookup
alone would miss this dependency.

There is also a build dependency. A file containing only
`using "pcl/SourceStorage.cod" SourceBytes` reached five CoD files.
[The seed](https://github.com/e-wrks/cod/blob/9f091f988197b72d90954f92e71281c3339ace2f/Main.lean#L167)
reads the [library body](https://github.com/e-wrks/cod/blob/9f091f988197b72d90954f92e71281c3339ace2f/Seed/Read.lean#L1926)
even for this one type. The unedited translation emitted 20,773 C bytes.
Applying the mixed edit stopped it at 37:72 before any C.

At [9f091f98](https://github.com/e-wrks/cod/tree/9f091f988197b72d90954f92e71281c3339ace2f)
with Lean 4.37.1 and seed `aa86d1ce`, the same edit split the six
`workloads/booter` entries into two groups. Counts are distinct CoD
files opened successfully during translation, including the entry.

| Entry | Before the edit | After the edit |
| --- | --- | --- |
| Counter, projection, word | 7, 9, 14 respectively, none in pcl | Identical inputs by path and byte-identical C for each |
| Lookup, interpreter, MCJIT | 95, 105, 111 respectively, each including 24 pcl files | Each stopped after 13 files at 37:72 with no C |

**Implication for the pilot.** The mixed edit is inside
`locate_source_position`. Replacing only its callee `source_position`
would leave Lean reading the edited call.
A [private JIT entry](../workloads/booter/jit/Entry.c) for one more
operation would also face a [seed restriction](https://github.com/e-wrks/cod/blob/9f091f988197b72d90954f92e71281c3339ace2f/Seed/Form.lean#L1343-L1345).
The C call requires a private checked procedure. The reader calls a
function. Either adaptation would leave the surrounding reader in
the Lean build.

Extending the seed for the [released argument rules](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults)
would measure the direct cost. [Pinning the host reader separately](BooterAssessment.md#pin-the-translator-dependencies-independently)
would measure the cost of supporting two revisions. Neither shows a
clean build from the same changed sources with Lean held fixed.

## Compare cold builds

1. Build the pinned Lean 4.37.1 seed from clean inputs. Stage only the
   construction source, reusable Core and emitter, their minimal libraries
   and native interfaces. Remove the production reader and pcl entirely,
   including copies, old revisions and indirect imports through syntax,
   diagnostics, spelling, drivers and fixtures. Audit files and trace
   actual opens. Check the [isolated control](../workloads/booter/README.md#isolate-the-construction-inputs)
   separately from the full construction build.
2. Run the host on demand. Emit LLVM IR directly from G₀, verify and link
   it. Require a fresh B₀. On any failure discard partial output and never
   run a stale executable. Record exactly which files each tool opens.
3. Give B₀ the production sources and libraries for the first time.
   Trace its own opens through building G₁ and emitting the compiler.
   No pre-parsed tree, external selector, seed-built reader service or
   residual Lean translation of those inputs is admissible. Check damage,
   repair, refusal, I/O failures, cleanup and publication separately.
4. Repeat from scratch on the [mixed pcl edit](#why-does-the-reader-need-this-call)
   that stops the direct build at 37:72. Hold Lean fixed. Derive and count
   any G₀ changes needed to follow the production operations. The edited
   call must work in B₀'s own reader and in the compiler it builds.
   Inspect the damaged-input diagnostic and compare [4,206 spans](../workloads/booter/README.md#rebuild-with-the-same-line-table-edit)
   through EOF against the independent scan. A same-type edge change can
   pass LLVM verification and still return the wrong column.

Reassess [all 19 released specification areas](BooterAssessment.md#start-from-the-released-language)
for the finished compiler and its dependencies. The lower bound includes
everything Lean must build and maintain on the first side. For an upper
bound, identify which later edits still force changes on that side,
especially to shared Core, emitter and library code. A single cold build
cannot establish stability. No permanent subset is proposed.

Separate production work we would keep anyway from booter-only nodes,
rewiring, seed additions, reference work and verification. Record
clean and edited build times, memory, inputs and outcomes. Compare on the
same revisions with the [direct estimate](BooterAssessment.md#compare-the-remaining-effort)
of roughly 60–120 changes for a first serial build. Total costs and
bounds for a complete Core booter remain open.
