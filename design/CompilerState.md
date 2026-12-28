# State held by the compiler

[Decision index](README.md) · [Grammar sessions](Parsing.md) · [Compiler workload](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#what-the-first-compiler-must-demonstrate)

A parser produces trees for two source revisions. The client releases one owner while the other tree still needs its spans. The same byte interval can designate different names in the two revisions. A diagnostic must still show the correct original name.

## Enforce invariants at the use

A [receiving list](ControlFlow.md#receiving-one-field-twice) can request the same result field twice. Both reads are valid. Treating the field itself as both new variables gives a later write two names for one slot. Remove that writable representation from fresh value reception. Keep [live component slots](Ownership.md#live-binding-or-saved-reference) for the operations that borrow them.

Apply this reasoning to the Lean seed and the CoD compiler. Identify the first operation that needs a fact and the producer that can establish it. Preserve earlier legal states. In order of preference, remove an unnecessary way to express the error, narrow the interface, then separate identities or roles by type. Use the simplest combination that preserves the caller's contract. A seed limitation must leave a path to the full semantics. A temporary key can distinguish roles within one analysis. Never use that numbering to establish persistent declaration identity or runtime owner sharing.

A local proof can cover a remaining obligation in the implementation. Check its assumptions against the real caller. Distinct destinations alone still allow both receivers to read field zero when one requested field one. A proof of lookup after inserting an alias cannot show that formation inserted it in time. Reject a second model maintained only for proof, a wrapper that leaves the invalid operation available, or a premise that assumes the result under review. Formal verification remains optional in CoD¹.

For each counterexample, keep the valid use and the observable failure with the owning rule as candidates for CoD² proof work. Use [independent observations](../AGENTS.md#before-handing-off) to check delivered behavior. For the seed, [review the property and the cost of retaining a proof](LeanProofs.md) separately.

## One region per module world

**The production compiler written in CoD gives each module world its own independent region.** Keep that world's semantic objects and their local connections there. This governs compiler storage. It gives no identity to a module and imposes no region layout on the compiled program.

Consider the [two aliases of `Parcel`](ModuleWorlds.md#one-world-two-aliases). The client incorporates the published contributions into its own region. Both names reach the same local definition. A supplier's graph might have a declaration at exactly the same offset. That coincidence must never let a client follow or compare the supplier's reference.

- [Stored `ref` and `ptr` fields](https://github.com/e-wrks/cod-lang/blob/v0.8.4/spec/Storage.md#stored-fields) connect objects in one actual owner. A reference into a supplying region cannot populate a client edge.
- [Reference identity](https://github.com/e-wrks/cod-lang/blob/v0.8.4/spec/Source.md#reference-identity) requires static proof of that shared owner. For example, give a helper that compares local targets two inputs `in W`. Declaration UUIDs can agree across publications without making local references interchangeable.
- Keep the region live through its last dependent use, including suspended checks. Releasing it invalidates its local references. Review what later consumers still need before release.

The [Lean seed](LeanSeed.md#interleave-work-on-isolated-module-worlds) isolates each world's local references with a separate abstract type. Interdependent worlds can take turns inside one `runST`.

## What has to stay live?

These are review questions about a CoD program that happens to be a compiler. Apply the same [ownership](Ownership.md) and [publication](Graphs.md) rules as for its clients.

| At this boundary | Inspect |
| --- | --- |
| A token becomes a diagnostic | Does its byte span still refer to the acquired revision? Can the reporter recover the written and canonical names for that use? |
| A reader grows storage during a callback | Does a suspended operation still reach its selected target? Trace the reachable rows and their spans. A count alone can survive lost links. |
| A second visit begins | Can it overwrite a live position needed by the first? Are consulted fields initialized before a reader uses them? |
| Two worlds reuse a definition | Does the result still have the right interpretation and permissions? A local table position cannot stand in for a declaration UUID. |

Keep the table layout and navigation mechanism open. The next decision fixes which revisions a consumer must still be able to visit.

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

**Current boundary.** In the [worlds client](../examples/worlds/Score.cod),
`compare` owns the tree for `low/__modu__.cod`. After [load](../examples/worlds/Read.cod)
releases its run, A selects through that file. The caller reads B and
damaged clients before scoring the helper's own grouped expression.
Both supply orders give 14. In a separate visit at the same point on
[ca25c34](https://github.com/e-wrks/cod/tree/ca25c343e275622d88b18e66e188331fae94ff0c),
the re-export path `./Math.cod` occupied bytes [15,25), and `helper`
occupied [77,83), starting at line 3, byte column 6. The lookup used
copied publication facts. The visitor used the caller's retained tree.

In [Project.request](../compiler/Project.cod) the child tree instead dies
on return from the request. `analyze` renders the bundle while the run
is live. [Discovery](../compiler/Discovery.cod) keeps availability and
copied publication facts. The caller’s fresh `Document` also keeps
[the texts reached in that read](../compiler/Project.cod). Its entry
shares the bytes and line starts of the retained revision. Each actual
child read supplies a copy before disposal, including the denied-access
sites in a failed child. A probe or absence supplies no text. A second
request for a completed file uses the existing record.

For [Private.cod](../examples/projects/writers/Private.cod), follow
`declared_in` from each denial to the matching package and resolved path.
Both arguments belong to the same read. Location uses that copy’s line
starts even after a second read moves the member. The diagnostic copy
grants no access.

The document's `conflicts` are session errors. Each names one reached
provider and a span in it. Its requests link to the client texts and
denials from this read. Both sides stay in the caller's tree. Two files
may request access at the same byte, and two packages may define a
private member at the same path and byte. In each direction follow the
actual reached text. Attaching requests to a provider's publication
would let an unrelated client inherit the conflict. See the
[two-client edit](../examples/projects/README.md#keep-the-current-parse-session-private).

This interim choice leaves the child syntax and its
interpretation unavailable after request return. Moving all worlds into
the entry region would break isolation. In particular, [formation](../compiler/Formation.cod)
currently stores links to syntax beside local bindings in pending symbol,
cap and operation checks. Review those lifetimes before changing owners.
The physical representation remains open.

**Next acceptance.** After a real recursive request returns and both
runs have ended, follow the request from the entry to the child's own
syntax, bytes and line index. Repeat with a failed child and no admitted
entries. Check a shared dependency reached twice, a later independent
finding, an edited provider and a fresh repair. Visit both readings
after the repair, release one and revisit the other. No second open or
parse may supply the missing source.

## Never restart a pass from entry

While checking a caller, one branch calls a method whose incoming effects are still being established. A change to that callee must never send the caller back through its prefix, unaffected sibling and suffix. The [project rule for production](https://github.com/complyue/cod-project/blob/c58a5efd025d03b26c21a077c28f0a9cabdac35a/AGENTS.md#passes-and-dependency-changes) applies to the interfaces themselves.

1. Separate collection from use for each kind of fact. Record facts and [dependencies](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#bootstrap-output-and-production-parallelism) for the revision. Propagate new requirements over the recorded relationships. A later decision reads completed evidence without modifying it.
2. Make a restart unreachable from consumers, callbacks, fallbacks, notifications and scheduled work, including indirect calls. One run that happened to visit each body once cannot prove this.
3. Share graph storage across traversals within the same module world. Keep each traversal's navigation private and the edges it traverses stable. Give independent checks separate walks unless start sites, order, branches and stopping conditions coincide by construction. An identity lookup and an overload search can stop at different points.
4. Introduce rescheduling only for a concrete outcome that direct traversal or ordered passes cannot meet. Restrict each work item to the required operation. The scheduling algorithm and data representation remain open.

A [reader](LeanSeed.md#read-the-expression-in-its-callers-world) can wait for operator fixities. In a [declaration cycle](https://github.com/e-wrks/cod-lang/blob/v0.8.5/design/ModuleWorlds.md#declaration-only-cycles), make established declarations available while bodies are still pending. Requiring both dependencies to finish first would block `even` and `odd` forever. Within a parse, [pcl choice and recovery](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#backtracking-at-choice) can restore their own checkpoints. Preserve that grammar behavior while keeping pass entry private.

Across edits, use recorded dependencies to refresh affected facts where reuse is permitted. Follow the [package policy](Packages.md). A new invocation still reads, parses and checks current project and manual dependency sources afresh.

## What justifies more work?

For each traversal, proof or snapshot, identify the decision, diagnostic or emitted behavior that depends on it. Keep proofs needed solely for an optional optimization with that optimization. Apply the [analysis guideline](https://github.com/e-wrks/cod-lang/blob/main/design/README.md#when-to-defer-stronger-analysis). Preserve promised inference, rejection, cleanup and diagnostics. Apply the [first-use decision](Bootstrap.md#what-the-seed-needs) to settled features. Temporary deferral is limited to complex diagnostic analysis.
