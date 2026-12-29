# Can we build the translator from its prepared graph?

The [lookup translator](../workloads/booter/lookup/Translate.cod) recognized
an edited library. Rebuilding that translator from source with the same
edit stopped in pcl at 9:13. Its own reader needed the new overload too.
[Extending Lean](BooterAssessment.md#change-a-library-on-both-sides)
enabled both builds. Can we keep Lean fixed across the next such change?

Run the **CoD IR Core pilot** in [workloads/booter](../workloads/booter/README.md).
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

The first trial puts `word` **in the booter**. The [compiler's lookup](../compiler/SourcePosition.cod)
is code **translated by the booter**. Emitting a hand-wired version of the
latter could exercise a backend without translating a single line of CoD.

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

**Pilot decision.** The authored graph represents a **separate booter**
that translates trusted CoD sources. Write the graph exactly as the
production compiler would lower that booter to Core after
[selection and preparation](CoDIR.md#carry-the-checked-program-to-both-commands).
A cold build has no production compiler available. Follow its lowering
rules by hand in the construction program.

| Stage | What it builds |
| --- | --- |
| Lean seed | The explicit CoD construction program, reusable Core operations, emitter and their dependencies. |
| Construction program | The booter's own prepared graph in memory. The agent writes every allocation and edge by hand. |
| Booter | A different graph derived from the actual sources of the production compiler and its dependencies. The same Core operations must mean the same thing in both graphs. |
| Production compiler | Checked applications, including the compiler's own subsequent builds. |

For each booter operation, start with its ordinary CoD caller.
Which interpretation and method did preparation select? Which values
were saved, in which order, and where do they go? Which owner keeps a
borrow alive on each exit? For a field read, retain the selected base
and member. A special instruction for a particular file's line table
would bypass the field selection the production compiler has to express.

Consider the booter's own [project read](../workloads/booter/jit/Run.cod).
In the proposed graph the call to `read_project` has a selected method.
The files reached, their revisions and the methods selected **in the
input program** depend on that read. Only a clean read can reach the
argument selection and target emission in this caller.

Delete a label in the [mixed call](#why-does-the-reader-need-this-call).
The visit in [analyze](../compiler/Project.cod) retains a finding in
the read owner while the parse run is live. Follow its rendering to
[`try_locate_line`](../bundled/pcl/IndexedSource.cod) and
[`locate_source_position`](../bundled/pcl/SourceStorage.cod).
Carry the two readonly loans from the same revision, the offset and
the writable point. On success, `try_locate_line` reads the line
from that point, validates the next start if present and writes the
end offset through a separate loan. Preserve the paths that reject a
bad position or fail an indexed read. Keep the parse run's cleanup
distinct from the lifetime of the read owner. In the current host a
damaged read returns 1 after reporting. An I/O exception reaches 74.
The booter must be able to run this path before any code from the
damaged project can run. A host callback that computes the
location would hide the operation we want to measure.

[The five hand-wired methods](../workloads/booter/word/Wire.cod)
exercise spelling and argument selection. The [LLVM span trial](../workloads/booter/jit/README.md#write-both-ends-of-a-span)
shows how the same Core emitter handles a search and two writes in
a program translated **by** the host. The reader, surrounding control
flow and target construction still come from CoD translated by Lean.
The [Core representation at this stage](https://github.com/e-wrks/cod/blob/9f091f988197b72d90954f92e71281c3339ace2f/compiler/core/Prepared.cod)
has one prepared method per family and one projectable pair layout.
These limits describe the experiment.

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

## Build and invoke in one CoD process

Build the construction program and the reusable Core operations into one
native CoD program. In the same process, allocate the graph, finish the
wiring and invoke the owned callables through the prepared entry. Keep
the graph owner alive through the last operation and its cleanup. Drop
the graph after use. No DBMR is saved or reopened. There is no graph
transfer to a separate emitter process.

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

This choice puts construction and invocation together. Separately,
trace what the resulting native code can do. If the graph emits just
`word` and a seed-built caller does the rest, the result exercises
one operation. A full trial must identify which executable reads and
translates the changed sources, where it uses the same emitter, and
every dependency still built by Lean.

## Try entries on demand

**Decision.** Try several ways to run the booter's prepared operations.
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

Bring persistence or a change to the one-process design to human review
before depending on it. If construction starts to dominate the edit
cycle, compare its measured cost with the work of restoring identities,
bindings and lifetimes.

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

At the next review, trace which reader operations the booter graph
performs and which still run as seed-built support. Count both the
hand wiring and the support code. Check the damaged read and repair
alongside the span results before crediting any saving in the
[bootstrap estimate](BooterAssessment.md#compare-the-remaining-effort).

## Compare cold builds

1. Start from the pinned Lean 4.37.1 toolchain and sources, without a
   prebuilt CoD compiler or saved booter. Build the seed, then the construction
   program, Core and CoD emitter with their actual dependencies. Record what
   Lean reads, including native interfaces.
2. Construct and invoke in one process. Follow the prepared operations
   through LLVM emission and the resulting native code. Account for the
   runtime, layout and linking assumptions at each use of the emitter.
   Keep native handles local even if the graph is reused.
3. Change a real compiler or library operation that the fixed seed cannot
   translate. Show the direct refusal. Have the native booter translate the
   changed trusted sources and their dependencies without passing the target
   back to Lean. List each dependency also needed to build the translator.
   Rebuild with the edit on both sides. Identify any separately pinned copy.
4. Run the resulting caller. For lookup, keep the independent
   [4,206-span comparison](../workloads/booter/README.md#rebuild-with-the-same-line-table-edit)
   through EOF. A wrong byte-column computation could pass a wiring check.
   Exercise refusal, cleanup and failed publication too. Only the completed
   [two commands](Building.md#one-compiler-two-entries) can establish
   application delivery.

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
