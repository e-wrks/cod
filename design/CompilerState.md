# State held by the compiler

[Decision index](README.md) · [Grammar sessions](Parsing.md) · [Compiler workload](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#what-the-first-compiler-must-demonstrate)

A parser produces trees for two source revisions. The client releases one owner while the other tree still needs its spans. The same byte interval can designate different names in the two revisions. A diagnostic must still show the correct original name.

## Enforce invariants at the use

A [receiving list](ControlFlow.md#receiving-one-field-twice) can request the same result field twice. Both reads are valid. Treating the field itself as both new variables gives a later write two names for one slot. Remove that writable representation from fresh value reception. Keep [live component slots](Ownership.md#live-binding-or-saved-reference) for the operations that borrow them.

Apply this reasoning to the seed translator and the CoD compiler. Identify the first operation that needs a fact and the producer that can establish it. Preserve earlier legal states. In order of preference, remove an unnecessary way to express the error, narrow the interface, then separate identities or roles by type. Use the simplest combination that preserves the caller's contract. A seed limitation must leave a path to the full semantics. A temporary key can distinguish roles within one analysis. Never use that numbering to establish persistent declaration identity or runtime owner sharing.

A local proof can cover a remaining obligation in the implementation. Check its assumptions against the real caller. Distinct destinations alone still allow both receivers to read field zero when one requested field one. A proof of lookup after inserting an alias cannot show that formation inserted it in time. Reject a second model maintained only for proof, a wrapper that leaves the invalid operation available, or a premise that assumes the result under review. Formal verification remains optional in CoD¹.

For each counterexample, keep the valid use and the observable failure with the owning rule as candidates for CoD² proof work. Use [independent observations](../AGENTS.md#before-handing-off) to check delivered behavior. For the seed, [review the property and the cost of retaining a proof](LeanProofs.md) separately.

## One region per module world

**The production compiler written in CoD gives each module world its own independent region.** Keep that world's semantic objects and their local connections there. This governs compiler storage. It gives no identity to a module and imposes no region layout on the compiled program.

Consider the [two aliases of `Parcel`](ModuleWorlds.md#one-world-two-aliases). The client incorporates the published contributions into its own region. Both names reach the same local definition. A supplier's graph might have a declaration at exactly the same offset. That coincidence must never let a client follow or compare the supplier's reference.

- [Stored `ref` and `ptr` fields](https://github.com/e-wrks/cod-lang/blob/v0.8.4/spec/Storage.md#stored-fields) connect objects in one actual owner. A reference into a supplying region cannot populate a client edge.
- [Reference identity](https://github.com/e-wrks/cod-lang/blob/v0.8.4/spec/Source.md#reference-identity) requires static proof of that shared owner. For example, give a helper that compares local targets two inputs `in W`. Declaration UUIDs can agree across publications without making local references interchangeable.
- Keep the region live through its last dependent use, including suspended checks. Releasing it invalidates its local references. Review what later consumers still need before release.

In the Haskell seed translator, use scoped heads and methods to keep
[ordinary lookups](../translator/README.md#correct-the-shared-tables-before-extending-translation)
local from formation onward. Keep those protections for nested references
and candidate sets. Make deliberate access to several worlds explicit
and inspect its purpose. For example, fusion can read a checked target
under each owning scope. Asking whether an inspector can identify its
source is insufficient. Trace whether that information changes selection.
Avoid building additional type machinery just to rule out every deliberate
access. See [the imported helper](ModuleWorlds.md#check-an-imported-helper-before-fusion).

Within one world compare its local objects and resolve aliases in its own tables. Across worlds never compare, order, share or dereference type-level objects or use one world's local indices in another world's tables. This includes intermediate work and candidate sets. On receipt, reconcile copies of defining keys and declaration UUIDs in the local table. A matching UUID can identify a declaration for admission. It grants no ability to inspect another world or assume identical contents. A checked [verbatim target](ModuleWorlds.md#end-the-distinction-at-world-formation) must be read under its own scope and supply detached facts to the receiver.

## What has to stay live?

These are review questions about a CoD program that happens to be a compiler. Apply the same [ownership](Ownership.md) and [publication](Graphs.md) rules as for its clients.

| At this boundary | Inspect |
| --- | --- |
| A token becomes a diagnostic | Does its byte span still refer to the acquired revision? Can the reporter recover the written and canonical names for that use? |
| A reader grows storage during a callback | Does a suspended operation still reach its selected target? Trace the reachable rows and their spans. A count alone can survive lost links. |
| A second visit begins | Can it overwrite a live position needed by the first? Are consulted fields initialized before a reader uses them? |
| Two worlds reuse a definition | Does the result still have the right interpretation and permissions? A local table position cannot stand in for a declaration UUID. |

Keep the physical table layout open. The decisions below establish which revisions a consumer can visit and for how long.

## Keep a request connected to the revision it read

A client may request a private member under an alias. The reporter needs
the spelling and span in the client and the canonical declaration and
span in the provider. The provider may already have finished parsing.
A failed provider can have useful syntax even when it supplies **no**
usable publication. Rereading the filename after an edit can identify
an entirely different declaration.

**Decision.** A compilation session keeps the reached revisions and
their dependency references through the last downstream use. Preserve
the source bytes, line index, located syntax and the interpretation used
by that read, including partial results. A completed request connects
its written site to the revision actually selected by routing. Preserve
separate sites for aliases and repeated requests even when they reach
one revision. Record absence separately. A file that could not be opened
has no definition site to visit.

- A parse run owns token scratch, checkpoints and its diagnostic bundle.
  Finish or retain the needed findings before releasing it. A later
  location comes from [the retained revision](Parsing.md#locate-a-span-in-the-read-revision).
- A session can share a reached revision across requests. An edit can
  change the interpretation of unchanged client bytes by changing a
  dependency. Keep the earlier reading stable for any remaining users.
  A path or a revision reference grants no visibility or extension right.
- Preserve [world isolation](#one-region-per-module-world). Incorporate a
  complete selected group into its receiving world or admit none of it.
  The [retained rank after a rejected group](CoDIR.md#commit-the-selected-group-together)
  tests this even when the whole file fails.
  A failed request still has a place in the session's diagnostic history.
  Its reference to a revision must never serve as a local semantic edge.
- Keep links between findings, dependent paths and reporting decisions
  in the session. Compatible [managed package images](Packages.md#decide-whether-a-result-still-applies)
  can eventually retain immutable facts across sessions. Session work
  must neither change an image nor keep a reference into released storage.

### Retain damage without publishing it

**Target.** Give every acquired revision [one lossless CST](Parsing.md#keep-one-lossless-tree-through-damage)
in its own region. Keep the immutable snapshot, line index, written
occurrences, syntax and error sites reachable for the lifetime of that
revision. An empty file and a failed parse each have a tree. Failure to
open a file supplies no revision. Keep the revision alive through replay, layout,
diagnostic rendering and the last editor read. Releasing parse scratch
must leave no borrowed tokens or diagnostic payloads behind.

A syntax node records what the author wrote or where a role is missing.
Only the selected production can install a request or definition. Consider
a `using` list with two commas between selections. Keep the malformed
selection and both commas available for display. Recovery can then reach
a later valid request. It must never turn the failed group's alias into a
binding. Check the [damaged selection example](../workloads/worlds/Read.cod),
[retained results](../workloads/worlds/Score.cod) and
[request publication](../compiler/grammar/Selections.cod). Restoring
a pcl checkpoint cannot undo an ordinary link already added to the unit.
Keep tentative links private until selection succeeds. Even a committed
request needs its own routing and formation result before a use can
resolve through it.

[Containment and typed access](Parsing.md#read-one-tree-in-source-order-and-by-grammatical-role)
refer to the same syntax. Keep each occurrence in one position in
source order regardless of how many roles refer to it. Distinct missing
children can have identical offsets. Preserve identity within a revision
and check the revision before using any derived index.

[Attach committed damage](Parsing.md#keep-damage-on-its-grammatical-owner)
to the selected construct. A callback's block owns its statements.
The binding owns the missing initializer even after the list takes
the semicolon. Keep those identities when linking to the written
occurrences. An abandoned alternative cannot contribute the child
of a different statement at the same byte position. Recovery can
keep the rejected bytes on the surviving parent.

Keep the source occurrences when building [CoD IR](CoDIR.md#resolve-each-relationship-in-its-world).
Group source operators under the defining vocabulary before overload
selection. Imports retain that grouping. A rejected node can explain
a diagnostic without supplying an operation for checking or emission.
A [formatter replacement](Parsing.md#format-safe-parts-of-a-damaged-revision)
can coexist with a failed read. Applying it creates a new revision and
cannot retroactively validate either the old syntax or its semantic facts.

In the [recursive layout design](Parsing.md#format-by-visiting-the-cst),
a parent can have reliable boundaries while a child is unfinished.
Keep every missing role, rejected occurrence and diagnostic on the
revision even when one protected span covers several of them. The
number of copies made for layout says nothing about the number of
errors or the validity of the enclosing construct.

[Layout eligibility and bytes](Parsing.md#derive-protection-from-committed-syntax)
must follow from the revision and committed CST alone. Diagnostics
may be suppressed, relabeled, regrouped, reordered or rendered differently
for each client. None may select a span, authorize a join or substitute
for missing syntax. The [reader](../compiler/Concrete.cod) checks ordinary and protected
layouts through the same [block traversal](Parsing.md#keep-damage-on-its-grammatical-owner).
Each copy keeps the syntax that owns it. A separate list retains the
input messages after the session retires. During migration, an
unmatched report, placement registration and parse completion can
still affect eligibility. An unmatched committed payload also vetoes
publication, even when its report is absent.
An index for looking up an occurrence must never become an
independent authority on which children are missing.

### Display the source module's answer

**Editor design.** Start with [syntax for the entire revision](Parsing.md#highlight-a-damaged-revision),
including damaged input. Refine a written occurrence only while a current
semantic fact is available. Each occurrence has one source module. Only that
module's analysis may supply its semantic highlighting or declaration link.
An importer can establish a different checked call in its own
[CoD IR](CoDIR.md#resolve-each-relationship-in-its-world). It cannot write,
replace or add an alternative to the source display. Never consult display
data for grouping, visibility, overload selection or emission.

Use the [Base and Adapter helper](ModuleWorlds.md#check-an-imported-helper-before-fusion)
to review both directions. Base's `price(s, s)` reaches the method returning
11. Showing Adapter's 29 at that occurrence would let an importer overwrite
Base. Using Base's link to check Adapter would suppress its stronger overload.
Keep both checked calls and one answer for the occurrence in Base.

When a display consumer needs it, prefer a direct `ptr` or `ref` from the
[occurrence](../compiler/Concrete.cod) to a record in the same CST region.
Store detached facts or a declaration location tied to its source revision.
Follow CoD v0.13.1 [stored fields](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#stored-fields).
Never store a pointer into a world's local IR or a table of answers indexed
by importer. Reusing storage establishes no semantic validity.

### Update an editor session

1. Parse an edited file in full into its own new CST region. Retain unchanged
   files' trees. Recompute affected analyses separately, initially by whole
   module world where needed. The [rank edit](#keep-full-syntax-for-each-project-read)
   changes the helper's grouping even though its file revision stays fixed.
2. Identify the document and revision on every result. For semantic work
   include the relevant analysis version. Reject stale writes at publication
   and recheck these versions when applying an edit. A change in Base's
   dependencies can invalidate Base's display.
   Checking Adapter's import alone gives no new answer for Base. A late
   result from an older analysis of unchanged text must also be discarded.
3. Keep old readers' syntax and display records live and stable through
   their last use. When replacing a display link, retain the prior record
   for readers still using it. Reclaim storage only after those reads end.

The [formatter](Parsing.md#format-one-revision) already returns a replacement
for the supplied text revision. It needs no analysis version. Offer
whole-document formatting only. An adapter may compute minimal text
edits against that revision. Apply them only if the document and revision
still match and the edits reproduce the complete result byte for byte.
In the [missing initializer example](Parsing.md#format-safe-parts-of-a-damaged-revision)
edits to both routines can leave the middle statement untouched.
A selection inside one routine cannot restrict the operation to that routine.

The editor session, semantic display fields and their update protocol
are planned.
At the first semantic display writer, check the source module's authority
as well as both versions. A current revision alone cannot authorize an
importer to write.

### Keep full syntax for each project read

[Main.cod](../workloads/projects/graph/Main.cod) selects `⊗` from
[Math.cod](../workloads/projects/graph/low/Math.cod) directly and through
[the helper module](../workloads/projects/graph/low/__modu__.cod).
The helper uses the alias `⊙` and Main selects it back as `⊗`. Edit
only the rank in the same `Math.cod`. Neither caller changes its bytes,
but clicking through to the helper must show the grouping of the
selected project read.

| Selected read | Rank of `⊗` with `+` at 1500 | Tree for the helper at 2, 3, 4 |
| --- | ---: | --- |
| Earlier | 1450 | `2 ⊙ (3 + 4)` gives 14 |
| After the edit | 1550 | `(2 ⊙ 3) + 4` gives 10 |

Evaluate the two known operations on the located trees as in the
[worlds example](../workloads/worlds/README.md). Multiplication gives
the same two answers in Main under the spelling `⊗`. Reopening the
path could show 10 in the older read. Reusing grouping keyed only by
helper bytes could show 14 in the new one. See CoD v0.11.0 [infix fixity](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#user-defined-infix-fixity)
and [operator selection](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#selecting-user-defined-infix-operators).

**[Decision #829](https://github.com/e-wrks/cod/issues/829#issuecomment-8179792480).**
On every CLI project read, parse all reachable modules of the active
project and its manual dependencies afresh. Within that read,
requests for the same selected revision may share the completed work.
Keep one full, read-only syntax snapshot per reached file through the
last use of that read. Keep the bytes, line index, written syntax and
request sites together, including the available syntax of a damaged
file. The current reader retains grouped syntax in this snapshot.
Move [grouped operations](Parsing.md#group-with-the-selected-vocabulary)
to CoD IR as the shared tree takes over. A failed request can lead to
a location without admitting a binding.
A missing file has no snapshot.

The current project reader owns these snapshots together. Each module
world owns its semantic objects. [Group each written body](Parsing.md#group-with-the-selected-vocabulary)
under its defining vocabulary.
Keep enough of the result for later navigation without storing a regional
edge into another owner. For example, a denial needs a site in the
client and a site in the provider even after formation finishes. A
navigation link cannot serve as a grant.

Full reads keep the first implementation simple. They avoid tracking
which interpretations survive an edit and copying finished trees into
a second layout. They cost parsing time on each read and keep more
storage live across concurrent reads. The editor can retain unchanged
trees without incremental parsing inside a file. Defer that finer parsing
and syntax-tree compaction until a real application workload
demonstrates a need for either. Revisit the affected operation with
its measured time and memory costs. The [managed package cache policy](Packages.md#select-before-looking-in-the-cache)
and its [delivery order](Packages.md#decide-whether-a-result-still-applies)
are unchanged.

### Current reader and acceptance

[Project.request](../compiler/Project.cod) builds every reached
revision in the caller's read owner. `Document.texts` begins at the
entry and its first `revision` is the same object as `Document.revision`.
Each `FileUse` carries its own site and outcome. Its optional provider
leads to the exact bytes, line starts and syntax used during that read.
The recursive call can finish, release its world and parse run, and
leave the grouped result available. Errors can leave a partial unit.
The caller still owns a separate message buffer. On a completed read
with an entry, `Document.findings` keeps the selected file diagnostics.
Each includes its own [retained payloads](../bundled/pcl/DiagnosticStorage.cod)
and points to the reached text for its offsets. The caller can release
the original builder and [render again](../workloads/projects/README.md#replay-a-completed-read).

[Discovery](../compiler/Discovery.cod) records a file in progress
before reading its dependencies. A repeated request for a completed
file uses the existing answer. Once the entry is complete, link the
routes to the reached revisions, including back edges. A probe or
absence supplies no revision. Each new project read starts with a
fresh acquisition set.

For [Private.cod](../workloads/projects/writers/Private.cod), follow
`declared_in` from each denial to the matching package and resolved path.
Both arguments belong to the same read. Location uses that revision’s
line starts even after a second read moves the member. The link grants
no access.

The document's `conflicts` are session errors. Each names one reached
provider and a span in it. Its requests link to the client texts and
denials from this read. Both sides stay in the caller's tree. Two files
may request access at the same byte, and two packages may define a
private member at the same path and byte. In each direction follow the
actual reached text. Attaching requests to a provider's publication
would let an unrelated client inherit the conflict. See the
[two-client edit](../workloads/projects/README.md#keep-the-current-parse-session-private).

Each [module read](../compiler/Revision.cod) now opens a fresh
`ModuleWorld` for [formation](../compiler/Formation.cod). Its operator
rows live through grouping. The bindings, contracts and pending
resolution state that refer to one another stay in that world. A
callback can inspect the written request in the syntax owner and
incorporate publication facts into this world. It cannot store a link
between those owners under CoD v0.11.0
[Stored fields](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#stored-fields).

Before returning, copy the denial chain into the revision including
registration positions, both spans, package, path and original name.
This lets the client print the provider's declaration and link back to
the exact requesting site even when an intervening selection renamed
the cap. The world retires on return or failure. The project visitor
uses the revision's own chain directly.

For a [command entry](../compiler/Entry.cod), finish defaults and
dependency diagnostics before resolving names. A clean entry keeps
each use site and its defining key in the revision owner. The key
records the defining package, filename and original name, qualified
by the role at this use. Neither the provider route nor any permission
enters this record. An unhandled binder stops this walk before a local
use can acquire a free binding with the same spelling. A retained gap
blocks preparation while preserving the syntax result.

For example, [a forward synonym](../workloads/projects/types/Forward.cod)
can refer to a later declaration. Store its name and base spans and
publication marks with the world's resolution state. For a unary
application retain the site that matters after resolving the family.
A missing first argument rules out an application immediately. With a
first argument and a gap after a comma, the head still needs its shape
check. The parser has already reported the gap.

A symbol contract needs the original declaration after selection and
publication. Queue the syntax only when declaring that symbol introduced
a new binding. A failed duplicate cannot complete an earlier unsupported
declaration. For example, declare an owning handle symbol and then a
plain value symbol named `@score`. Including it in a cap must still
report the unsupported contract. In the other order the first
declaration supplies the value contract and its exact name span.
A selection can extend an existing binding or fail with a conflict.
It cannot replace that binding, so a queued declaration finds its
original head in the same scope by its written name.

In [Monitor.cod](../workloads/projects/writers/Monitor.cod), `Service`
extends `Clock` and `Logging`. Keep those two name spans in written
order with the world's own head. A repeated parent must still be
diagnosed at its second use. For `using Clock::@now`, keep the qualifier
and member spans with the receiving layer. For `using @requestId`, there
is no qualifier. Both checks need the selected bindings after all
requests finish. Neither needs a stored edge to the cap declaration.
Likewise the [shared equality operation](../bundled/cod/operators/Vocabulary.cod)
needs its name and publication marks after selection. Its full signature
stays in the syntax tree.

The [project visitor](../workloads/projects/Read.cod) checks the
grouping of both helper and entry, the damaged provider's final
return, the two ungrouped uses and the repair. It also visits the
compiler’s TokenReader bodies in the three saved Project graphs.
See the [same-path edit and three live results](../compiler/Inventory.md#full-revisions-through-the-last-project-visit)
for independent release and the cost of retaining full syntax.

## Never restart a pass from entry

While checking a caller, one branch calls a method whose incoming effects are still being established. A change to that callee must never send the caller back through its prefix, unaffected sibling and suffix. The [project rule for production](https://github.com/complyue/cod-project/blob/c58a5efd025d03b26c21a077c28f0a9cabdac35a/AGENTS.md#passes-and-dependency-changes) applies to the interfaces themselves.

1. Separate collection from use for each kind of fact. Record facts and [dependencies](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#bootstrap-output-and-production-parallelism) for the revision. Propagate new requirements over the recorded relationships. A later decision reads completed evidence without modifying it.
2. Make a restart unreachable from consumers, callbacks, fallbacks, notifications and scheduled work, including indirect calls. One run that happened to visit each body once cannot prove this.
3. Share graph storage across traversals within the same module world. Keep each traversal's navigation private and the edges it traverses stable. Give independent checks separate walks unless start sites, order, branches and stopping conditions coincide by construction. An identity lookup and an overload search can stop at different points.
4. Introduce rescheduling only for a concrete outcome that direct traversal or ordered passes cannot meet. Restrict each work item to the required operation. The scheduling algorithm and data representation remain open.

A [reader](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#read-the-expression-in-its-callers-world) can wait for operator fixities. In a [declaration cycle](https://github.com/e-wrks/cod-lang/blob/v0.8.5/design/ModuleWorlds.md#declaration-only-cycles), make established declarations available while bodies are still pending. Requiring both dependencies to finish first would block `even` and `odd` forever. Within a parse, [pcl choice and recovery](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#backtracking-at-choice) can restore their own checkpoints. Preserve that grammar behavior while keeping pass entry private.

Across edits, use recorded dependencies to refresh affected facts where reuse is permitted. Follow the [package policy](Packages.md). A new invocation still reads, parses and checks current project and manual dependency sources afresh.

## What justifies more work?

For each traversal, proof or snapshot, identify the decision, diagnostic or emitted behavior that depends on it. Keep proofs needed solely for an optional optimization with that optimization. Apply the [analysis guideline](https://github.com/e-wrks/cod-lang/blob/main/design/README.md#when-to-defer-stronger-analysis). Preserve promised inference, rejection, cleanup and diagnostics. Apply the [first-use decision](Bootstrap.md#what-the-seed-needs) to settled features. Temporary deferral is limited to complex diagnostic analysis.
