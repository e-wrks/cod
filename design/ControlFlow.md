# Results, departures and cleanup

[Decision index](README.md) · [CoD v0.8.3 results](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/ResultsAndCleanup.md) · [Iteration](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Iteration.md)

## Which invocation receives the result?

A single-braced `here` body returning 7 can return from its supplier. A double-braced body with a local return can deliver 7 to its caller, which then adds 1 and returns 8. Trace [the destination](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Calls.md#direct-lexical-access) through the callback and any cleanup. A local loop transfer inside a callback or deferred block keeps its own destination.

Separate a reached transfer, the destination after cleanup and proof of normal completion. Preserve `continue`, `break`, [feedback and empty paths](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Iteration.md#completion-and-feedback) for the loop that owns them. A bottom path has no normal successor. A return intercepted by cleanup cannot establish a delivery that never happens.

## Join only delivered results

An [established result](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/ResultsAndCleanup.md#establishing-a-callable-result) gives every arm of `if`, `case` and `try` the same context. Otherwise infer from independent normal completions and check remaining paths against the result. Unresolved recursion supplies no evidence. Distinguish pending, proven `void` and a delivered payload. Diagnose a missing required result.

Use the unique least common admissible result. Widen independent numbers only by whole-type lossless compatibility. Every present borrow needs a live compatible target and owner. Preserve access and layout on every delivery.

- For a [managed target](Ownership.md#no-early-managed-address), carry its owner-relative offset through the join.
- For a [native loan](Native.md#what-crossed-the-c-boundary), retain the lender or allocation and its permitted lifetime.
- A null pointer retains its declared owner and access constraints. Do not resolve a target.

Keep [lexical record results](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/ResultsAndCleanup.md#lexical-record-results) fresh through labelled returns and forwarding.

Make discard and reception exclusive. In a [void context](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context), evaluate once and preserve effects, failures and cleanup. An unused rebind must perform the binding without reading back the target. Discard grants no conversion or overload preference.

## Receiving one field twice

The [position calculation](../bundled/pcl/SourceStorage.cod) returns line 1 and byte column 5.

```cod
{ val a <- line, val b <- line } := source_position(0, 0, 4)
a <- 9:UInt64
```

Now `a` is 9 and `b` is 1. Selecting `byte_column` for `b` instead gives 9 and 5. Evaluate the producer once. After successful delivery use ordinary value initialization for each fresh `val`. A result component supplies the value. Giving either new variable the component itself as writable storage can make both reads yield 9.

Keep the [rules for existing destinations, through-writes and overlap](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/ResultsAndCleanup.md#receiving-destinations-and-overlap). Two references can bind the same target. Preserve [live view components](Ownership.md#live-binding-or-saved-reference) when borrowing a lexical record.

## Prove supply at the use

Track each canonical symbol and kind separately through scopes and actual control flow. Keep proof of availability distinct by type from the active binding or activation. Two branches may both supply a symbol with different handlers. A missing supply on one reaching path cannot be repaired by the other.

At compile time determine the [typed symbol bindings](https://github.com/e-wrks/cod-lang/blob/main/design/ModuleWorlds.md#architecture-implementation-boundaries). A runtime installation changes the active binding and restores its predecessor on exit. It cannot edit method sets. A normal call or `behave` uses current supplies. For `perform`, follow the installed handler's captured supplies. The [physical TLS representation](https://github.com/e-wrks/cod-lang/blob/main/design/AheadOfTimeExecutionPreparation.md#selected-worlds-and-required-dynamic-context) remains open.

Before 2.0, [check incoming requirements family-wide](https://github.com/e-wrks/cod-lang/blob/main/design/SymbolicDynamicScope.md#family-wide-effect-requirements-before-20). Discharge supplies at each use on its own path. Union outstanding reads, touches and called-family requirements across the visible methods in that interpretation. Even a known dictionary call can require `@audit` if an inventory method in its family needs it. Check compiled entries including module initialization against the completed requirements. A [single-braced `here` callback](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Calls.md#effect-installations-in-here-callbacks) cannot install effects directly.

### Borrow the actor's live bindings

An installation of `@y` must leave an edit to `@x` visible, including
on departure. Passing all bindings by value to each helper loses a
write to a slot. Saving the whole table on entry to the installing
scope loses the same write on restoration. A test editing only a
writer's borrowed target would miss both errors.

Under [CoD v0.12.1, Installing a declared symbol](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#installing-a-declared-symbol),
use one live table per actor. Borrow it across ordinary calls, actions,
writers and synchronous callback invocations that carry dynamic context.
Keep this choice separate from the incoming requirements above. Save
only the affected bindings at installation or handler capture and
replay. Prepare under the preceding installation, publish on success,
run each scope's cleanup with its own supplies, then restore in reverse
order before releasing storage. Determine an outward return destination
before restoring its binding.

**The receiver invokes the supplied body.** Track the
[supplying activation](https://github.com/e-wrks/cod-lang/blob/413e4179803fea45fa2e73b30af448b2f9cdd3ff/design/CallableStorageAndHereAccess.md#an-effect-in-a-here-callback)
for lexical slots and the applicable control destinations. The call
leaves the intervening activations live. Resolve symbols under the
[bindings active at invocation](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#effect-installations-in-here-callbacks).
On normal completion the invoker continues after the call. An outward
return follows its lexical destination through intervening cleanup.

In [Relay.cod](../workloads/output/Relay.cod), `forwarded` supplies
`emit("b")` with no writer installed. Only `during` supplies `@sout`.
Switching to the supplier's bindings would lose the only writer.
Calling the body again after `during` finishes would require a new
supply. The [seed's entry pointer](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#share-dynamic-context)
stays unchanged throughout both forwarding and invocation. Production
scheduling and the physical location of the live table remain open.

## Tail transfer

For [explicit tail transfer](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/ResultsAndCleanup.md#explicit-tail-transfer), prepare the call once. Run the departing scope's cleanup and restore bindings. Enter the prepared call only if the transfer survives. Its receiver and loans must remain valid.

## Drain the owning scope

| Form | At registration | At the owning drain |
| --- | --- | --- |
| `defer f(args)` | Save the callable and prepare arguments once. Prove supplies for that work. | Invoke with the saved inputs. Check execution supplies and receive every allowed outcome, including callback departures. |
| `defer { … }` | Register the block. | Evaluate its body with valid live slots and supplies. |

Track pending registrations through branches, loops, transfers and `finally`. Repetition changes how many actions run. The full scope that owns them determines when to drain. Drain in reverse registration order while resources remain live. Preserve the body exception separately from deferred failures in arrival order. Apply the [residual failure rules](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/ResultsAndCleanup.md#deferred-failures-and-return-state) before delivering a retained result or entering an explicit tail transfer.
