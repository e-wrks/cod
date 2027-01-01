# Which definition does this module world provide?

[Decision index](README.md) · [CoD v0.8.4 receiving module world](https://github.com/e-wrks/cod-lang/blob/v0.8.4/spec/Modules.md#a-type-in-the-receiving-module-world) · [Parcel declarations](https://github.com/e-wrks/cod-lang/blob/main/design/ModuleWorlds.md#combining-the-same-type-through-two-selections)

## One world, two aliases

Two adapters publish the same `Parcel`. One adds `Handling` with a minimum of 130 cents. The other adds `Peak` with a minimum of 200 cents. A client selects both.

```cod
using "./Handling.cod" Parcel as Packed
using "./Peak.cod" Parcel as Timed
symbol from "std:io" @print;

behave @print(Packed::minimum());  # 130
behave @print(Timed::minimum());   # 130
```

**Reject cross-module semantics.** “Each use gets its own interpretation. `Timed` came from Peak, so follow that path to find its implementation.” This reasoning predicts **130, 200**. The alias names the type. It cannot choose a supplier's method.

Both names resolve to the same `Parcel` UUID. The client forms **one effective definition per type identity**. The independent parents merge in written order into `[Handling, Peak]`. [C3](https://github.com/e-wrks/cod-lang/blob/v0.8.4/spec/Calls.md#c3-for-type-qualified-calls) gives `Parcel, Handling, Peak, BaseRate` for both calls. Reverse just the two selections and **both calls give 200**. Replacing either or both `using` selections with `import` preserves the result for that order.

Respect subtype constraints and each contribution's internal order. Report contradictory orders at composition. Choosing a supplier at the call would conceal the conflict.

## Reject global registration

In a [separate example](https://github.com/e-wrks/cod-lang/blob/main/design/ModuleWorlds.md#global-registration-anti-pattern), Shipment publishes `Parcel` with a base minimum of **100**. An adapter adds a private `Handling` conformance and exports only `policy`. Inside `policy`, `Parcel::minimum()` gives **130**. The client selects `policy` and Shipment's `Parcel`. Its own call gives **100**. Selecting `policy` leaves the private conformance in the adapter's world.

An ordinary call to `policy` uses its established interpretation. Dynamic invocation of an installed handler through [`perform` or `behave`](ControlFlow.md#prove-supply-at-the-use) follows the typed TLS binding. Installation gives no access to the installing world's semantic graph.

Caching one answer globally under the type UUID makes the first body checked decide both prices. [Inspect the reasoning even when prices agree](https://github.com/e-wrks/cod-lang/blob/main/design/README.md#when-tests-cannot-settle-a-design-question).

| Question | Evidence to follow |
| --- | --- |
| Which entity? | The [defining key](https://github.com/e-wrks/cod-lang/blob/v0.8.4/spec/Modules.md#stable-uuid-derivation) and opaque declaration UUID. Distinguish method families and their individual definitions. |
| Who sees it? | Establish bindings and permissions during world formation from scope, shadowing and published views. Knowing a UUID grants no binding. |
| Which meaning? | Each body retains its module world's interpretation through reuse, including in the fused world. |

**Never assign identity to a module.** This holds even during world formation. A visit can schedule work. Neither it nor a filename is a module identifier.

- A top-level nominal type uses the defining package UUID, the `type` tag, the original package-relative filename and the declared name. A new named declaration nested under another declaration uses that enclosing declaration's UUID with the applicable kind and name.
- Recreating a defining key restores the UUID. Renaming or re-exporting one definition preserves it. Independent top-level declarations with identical text in different files stay distinct.

Preserve the separate [member type rules](https://github.com/e-wrks/cod-lang/blob/v0.8.4/spec/Storage.md#values-and-member-types) after substitution. Verify [layout compatibility](Graphs.md#opening-and-publishing) independently.

## Check an imported helper before fusion

Use the [two calls to direct](https://github.com/e-wrks/cod-lang/blob/main/design/ModuleWorlds.md#importing-a-helper-can-change-its-calls).
The written verb matters during formation under CoD v0.13.1
[Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Modules.md#public-selectors).

1. Base's `direct(s)` calls `price(s, s)`. Base has only the independent
   owner pattern, returning 11. Preserve that call for `using`.
2. Adapter imports the family as `quote`, adds an overload requiring one
   owner, and imports `direct`. Establish its receiving interpretation.
   The same loan satisfies the [stronger pattern](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#specificity-of-input-owner-equalities),
   so this `direct` must call the operation returning 29.
3. Reconnect callable dependencies by the selected identity. Preserve
   private references and fixed source calls. Follow changes through
   intermediate helpers and publication. A local homonym supplies no
   evidence. A new `Elaborated` tag with the old target still returns 11.
4. In the fused world, connect callers to their established targets.
   Access to several worlds for this purpose must be explicit. A direct
   link can use a path and local code position once the interpretation
   is known. A source site alone cannot distinguish these two uses.

Review the original and imported paths in one executable. Change just
the helper to `using` and expect 11 twice. A separate call to `quote`
checks the overload in isolation and cannot detect a stale helper body.

For [editor display](CompilerState.md#display-the-source-modules-answer),
inspect the `price` occurrence **inside Base's written `direct`** in both
runs. Its declaration link must still lead to Base's independent-owner
method returning 11. In the import case, the call returning 29 belongs in
Adapter's CoD IR. Check Adapter both before and after Base publishes its
display. While Base's answer is pending, leave the display pending. Once
it arrives, both orders must show the same link. Never fill a gap with
Adapter's answer.

Retain incomplete records where needed during formation. An unavailable
header, result or body cannot establish a checked target. Refuse the
unsupported demand before emitting usable output.

## End the distinction at world formation

Only world formation may distinguish local and imported declarations. The production compiler uses [one region per world](CompilerState.md#one-region-per-module-world). The Haskell translator must confine references **starting at formation**. The [earlier Lean seed](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#interleave-work-on-isolated-module-worlds) used a separate local reference type.

Carry the [defining identity](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Modules.md#declaration-identities) through an authorized publication. Rebuild the type, family, member and signature references in the receiver, including nested fields whose types have no local spelling. Preserve required layout facts without introducing names, extension rights or private methods. Merge ordered parent lists under the [receiving rules](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Modules.md#a-type-in-the-receiving-module-world). A set can discard the difference between Handling first and Peak first.

For each type and family record one explicit [definition](https://github.com/e-wrks/cod-lang/blob/main/design/CoDIR.md#one-identity-one-effective-definition).

* **Elaborated** holds the complete effective contents linked in this world. Use it when a contribution or dependency changes the required meaning. Never dispatch against a base plus local patches.
* **Verbatim** names one checked direct interpretation with exactly the required meaning. Keep the [access route](https://github.com/e-wrks/cod-lang/blob/main/design/CoDIR.md#two-paths-to-keep) separately. If B extends A and C forwards B, the direct target can be B. Withdrawal at C still removes that route. If the target is ambiguous, elaborate.

Both forms supply uniform local facts to selection. Preserve each body's required interpretation, including the meaning of private calls. Keep a symbol's own identity and contract separate from the family it may name. The symbol has no definition choice of this kind.

Both `using` and `import` contribute published parents. Adding a new conformance to a foreign type requires `import` permission on the name used. All aliases see the addition in this world. The supplying world stays unchanged.

For [knowhow implementations](https://github.com/e-wrks/cod-lang/blob/v0.8.4/spec/Modules.md#selecting-knowhow-implementations), `import` can supply an implementation grant. `using` alone cannot. Check the head and required operations before adding a client selector. For `Bounds[T]` declaring `low` and `high`, supplying only `low` still fails.

Use only the facts, identities and permissions of this world for
[checking](Checking.md). Keep provenance for diagnostics and explicit
linkage. Never branch on a route or local table position to choose a
method. Apply the same rule to generic instantiation and delayed work.

**Review the producer as well as the consumer.**

- Where did the contributions merge? Handing the checker a method chosen by import path hides the error even if the path itself is gone. Borrowing or copying that result cannot fix the choice.
- Does the [array initializer](Construction.md#an-inline-fill) skip the ordinary constructor check because of where `Entry` was declared? Give it the concrete element type and apply the same check in both cases.

## What must be known before layout?

For `data Entry { n:UInt64, flag:Tag }`, resolve the [transparent synonym](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#values-and-member-types) `type Tag = Flag` in time to lay out the enum field. Declaring the synonym here or selecting it from a child must give the same field and [inline array fill](Construction.md#an-inline-fill). Preserve the effective members and conformances of the type. Keep extension permission on the authorized spelling.

With `type Next = Node` and `data Node { n:UInt64, ptr next:const Next }`, a stored edge needs the target identity, access, nullability and the backing's link width. Requiring the complete target layout here would make a legal recursive declaration wait for itself. Resolve the head and its arguments first. Demand a finite inline extent where a value actually occupies space. Do not branch on the spelling `Node` or restart the pass.

## Explaining a selection

Preserve provenance for [diagnostics](Diagnostics.md#which-source-location). Report a resolved alias with the written spelling and canonical fully qualified name. When identifying a [method](https://github.com/e-wrks/cod-lang/blob/v0.8.4/spec/Modules.md#method-identities-in-error-reports), give both namespaces and spellings and the full UUID of the family or definition being reported. This includes runtime errors tied to a named source use.

## Startup

[Visibility and readiness](https://github.com/e-wrks/cod-lang/blob/v0.8.4/spec/Modules.md#entry-and-lifetime) differ. Establish namespaces, then host facilities and eligible entry installations on fresh TLS. Order dependency prefixes and explicit `postpon` blocks by readiness, respecting each source's order. Run the entry body only after successful initialization. Drain module defers in reverse registration order across modules on normal shutdown.
