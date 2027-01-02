# Owners, targets and layout

[Decision index](README.md) · [Binding and placement](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Storage.md#binding-access-and-placement) · [Backing movement](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Regions.md#graph-edges-and-backing-movement)

A caller lends an inline row and a separately stored target from the same region. Proving one actual owner permits a shared-owner call. Reusing the first target's access path for the second can read the wrong field. Conversely, two owners can use the same storage controller.

## Keep four facts separate

| Fact | What it decides |
| --- | --- |
| Actual owner | Identity, lifetime and required sharing. Controller equality cannot establish it. |
| Selected position | Which target a loan names. Preserve the managed offset through forwarding, capture and return. |
| Physical layout | How to access this target, including field width, alignment and edge representation. |
| Slot permission | Whether a binding can change. It grants no additional access to the target. |

Enforce the distinctions through the consumer's input types. After substitution, give layout selection only the concrete representation and actual storage conditions. Exclude module information, visibility, the array axis as a storage policy and the slot's rebinding permission. Preserve target-specific access even under one owner. Keep actual owner constraints and the layout required by the declared pointer type through null initialization, assignment and forwarding.

## Check the owner before comparing targets

[CoD v0.8.4](https://github.com/e-wrks/cod-lang/blob/v0.8.4/spec/Source.md#reference-identity) tightens [v0.8.3](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Source.md#symbolic-tokens-and-operations). For reference `a is b` and `a is not b`, require static proof of one actual owner. Reject a mismatch or missing proof in production. No runtime owner comparison or constant result can discharge that obligation. The Lean seed preserves the meaning of admitted uses in its trusted sources.

With independent owners L and R, `L is R && a is b` checks the owners first. The reached right operand can compare the targets. Two distinct targets in one owner give false. For `p is null` the bare null takes p's owner. For `p is null in R` require proof that p belongs to R even when p is empty. [Decision #160](https://github.com/e-wrks/cod-lang/issues/160)

## Prove sharing independently of authority

A callback in a full scope declares `val x`. A nested callback in another full scope declares `val y` and calls `together(x, y)`, whose two `ref` inputs require one owner. Reject this call even if both scopes were numbered zero by separate walks. Preserve the captured slot's owner and distinguish scopes wherever their loans can meet. Two slots in one scope can satisfy the requirement. Independent owner parameters can accept either case.

Suppose `reader.item` borrows an `Item` in A. After `effect Current::@read = reader`, the installed view's `const owner` role permits returning `Current::@read.item` as `ref const Item in A` or as the corresponding component of a fresh view. Both loans must see a later change from 17 to 41 through the caller's writable reference.

Compare actual owners for sharing. Retain the original access, lifetime and [allocation permissions](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#owner-qualified-construction) for their own checks. Reject a write through either readonly loan and allocation relying on the restricted role. A [proof of owner equality](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/ResultsAndCleanup.md#receiving-and-testing-an-owner) grants no extra authority.

## No early managed address

A managed payload address serves the immediate read or write only. Never retain one across another operation, even when movement looks unlikely. **Never recover a managed offset from an address**, even with an unchanged base.

Preserve offsets from the reservation, stored edge or checked relative selection. Carry a live slot when the operation needs to observe its current binding. Restrict consumer input types so an address cannot stand in for an offset.

Apply this rule during [initialization and indexed receipt](Construction.md) and when [joining results](ControlFlow.md#join-only-delivered-results). For admitted identity comparisons preserve each selected position in the proven owner across operand evaluation. Handle absence without dereferencing a target. Discarding a result cannot require an otherwise unused target load.

## Two destinations for `text_bytes`

[`Spelling.text_bytes`](../compiler/Spelling.cod#L73-L78) returns readonly
access to bytes allocated in the supplied owner `W`. The callers
below need different lifetimes.

* [`Command.report`](../compiler/Command.cod#L20-L25) supplies `here -> W`.
  The translator puts the bytes in the lexical backing of this call
  through synchronous [delivery](../translator/README.md#deliver-the-usage-report).
  A fixed local vector sufficed for the [earlier lexical comparison](https://github.com/e-wrks/cod/tree/68db667033454c30a6452b71ef5c68136e4138d4).
* [`Discovery.note_source`](../compiler/Discovery.cod#L68-L91) supplies
  `D -> W`. The [filename](../translator/README.md#copy-a-filename-in-the-source-list-owner)
  belongs with the source list. A second allocation there can move both
  the list and the bytes. Pass a controller reference and an offset in a
  descriptor, keeping the controller itself in its original owner.
* [`Project.keep_text`](../compiler/Project.cod#L164-L173) supplies `N -> W`.
  It copies the spelling into the document owner before allocating
  the `ReachedText` node. That reservation can move the finished bytes,
  the revision and the previous head. Keep their offsets and resolve
  the current backing when linking the node. Publish the head last.
  If either reservation fails, readers still see the previous list.
  The owner keeps any bytes already allocated and the document can
  already have a revision.

In [`Revision.copy_sites`](../compiler/Revision.cod#L95-L109), copying
`path` and then `head` can move the destination twice. Keep both the
new node and the prior tail accessible by offset. When a tail exists,
link its `prior` field to the completed copy using the current backing.
As these callers become available, force movement between selection and
store at both actual owner widths. Read back the path after return and
follow the chain to check both byte sequences and the absent final link.
The [flat tree check](../translator/README.md#acquire-the-syntax-tree)
alone cannot establish these outcomes.

See [seed translator storage](HaskellSeed.md#region-storage-and-access)
and CoD v0.12.1 [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#graph-edges-and-backing-movement).

## Live binding or saved reference?

A callback capturing a live binding observes later rebinding. A saved reference keeps the selected target and can observe later writes to it. Distinguish those cases by type.

For a [lexical record](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Storage.md#lexical-records), project a `val` component from the live record slot. A borrowed component needs its actual target owner. Resolve the view type consistently for annotations, results and forwarding. Bind declared owner positions at the call. Distinct positions may share one owner.

## Growth and replacement

Keep regional edges relative through growth without rewriting them. Respect the actual backing's pointer width. Check the exclusive end without wrapping at 2³² bytes for a 32-bit graph. Pair each allocation with the responsible allocator and release operation.

[Explicit resize](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Regions.md#graph-edges-and-backing-movement) consumes the input at entry. Argument failure before entry leaves an existing named input unconsumed by that call. After entry the callee owns cleanup, even on failure. If cleanup prevents delivery of a selected owning result, release it once. Successful completion delivers one owning result.

[Bounded reuse of lexical spans](https://github.com/e-wrks/cod-lang/blob/main/design/RegionalAndLexicalStorageRefactor.md#reusing-spans-after-lexical-cleanup) starts only after cleanup and owner exit. A new activation gets a fresh owner. Reuse cannot extend a loan or skip initialization.

**Future work.** [Per-site reservation profiling](https://github.com/e-wrks/cod-lang/blob/main/design/RegionalAndLexicalStorageRefactor.md#future-e-wrkscod-reservation-profiling) may inform initial sizes. An initial capacity hint cannot relax a hard backing limit. The profiling mechanism remains open.

## Before CoD 2.0

[Do not develop or enable optimizations that depend on escape analysis](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#deciding-how-much-analysis-to-implement). This includes arrays, other storage, both commands and optimized builds. Retain required proofs of access, lifetime and ownership.
