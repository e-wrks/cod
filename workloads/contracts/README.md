# Borrow the active contract

The [member client](Member.cod) puts a required reference to a completed
contract on a list element. Two elements in one world can share the same
contract with different successors. The six alternatives correspond to
the [formation caller](../../compiler/Formation.cod). The payload records
here keep only fields needed by the observer.

The [archived driver](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh) expects `3` twice. It also rejects giving
the receiver an edge into the provider, writing through an arm, choosing
a wrong target, using the empty exit as bits, omitting an alternative and
falling through the fallback of a guarded return.

* `classify` matches both named arrays and records. All six arms return.
  The fieldless exit belongs to the same non-bits type.
* `copy` checks the selected function case at a required field. It grows
  the provider after binding the payload. The later byte and length reads
  must continue to use that owner's current storage.
* `publish` disposes of the provider before `result` observes the new
  contract. The provider and client use opposite region widths on each
  run. This example copies the selected function case. The production
  copy needs an explicit arm for every alternative.

[CoD v0.8.8 Storage, Bits payloads](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#bits-payloads)
excludes a sum containing a stored reference from bits transfer.
[Stored fields](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#stored-fields)
and [case heads](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#case-heads-and-control)
govern the loans. Each nonempty `Contract` alternative has one labeled,
fixed reference to a readonly record or named array. The seed places the
tag in byte zero and its offset at byte 4 or 8 in the actual owner.
An empty arm reads only the tag. A binding uses `const ref local = label`.

The [mixed stored alternative](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#stored-conditions)
comparison uses `Names` in both owner widths. A spelling contains text
and a branded byte length. A join holds two references to the same sum
type. Writing the right child first, then receiving the left one first,
must preserve lengths 1 and 3 respectively for the left and right
children after an 8192-byte allocation. See CoD v0.11.1
[Stored fields](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Storage.md#stored-fields).

A wildcard alone still evaluates the subject once. The [Rune reader](../runes/Probe.cod) continues
to receive a bits sum by value.
