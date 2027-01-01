# Look up two spans around an edit

[Example expectations](../README.md#retained-cod-examples) · [Entry](__main__.cod) · [Interleaved calls](Compare.cod) · [Public pcl entry](../../bundled/pcl/__modu__.cod)

Two source revisions have the same byte count and number of lines. Their LF
bytes are at different offsets. A diagnostic for the original must still locate
its second span after a lookup in the edited revision.

| Call | Bytes | Span | First | Past |
| --- | --- | --- | --- | --- |
| Original | `a界!\n界🚀!` | [4, 13) | (1, 5) | (2, 8) |
| Edited | `\n界!a界🚀!` | [4, 13) | (2, 4) | (2, 13) |
| Original again | `a界!\n界🚀!` | [6, 14) | (2, 1) | (2, 9) |

In the original, line two begins at offset 6. The last span starts there
and ends at EOF. In the edited revision it begins at offset 1.
[The observer](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh) changes just the edited LF to a space.
Only the middle pair changes, to (1, 5) and (1, 14).

[The compiler](../../compiler/SourcePosition.cod) copies each input and builds
its line index in CoD. The outer call receives a
[lexical record](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Storage.md#lexical-records)
with fixed references to both arrays under the same owner. The
[return](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/ResultsAndCleanup.md#lexical-record-results)
prepares the index first and the bytes second. The labels select the
components in the declared `Revision` order. Both calls to the private
`locate` helper borrow the same record through
`view revision:const Revision[S]`. Only the helper projects the two
inputs to `locate_span`. That keeps the original bytes and their index
together across the lookup in the edited revision. Between calls,
`diagnostic_span` acquires and releases the edited arrays and returns
two pairs of coordinates. The entry owns the four original position
records. It reads them only after both acquisitions have
ended. No result holds a reference into retired source storage.

The [span reader](../../compiler/SourcePosition.cod) gives each line a
`LineNumber` and each byte column a `ByteColumn`. The seed resolves each
[structural result](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/ResultsAndCleanup.md#structural-results-and-receiving-lists)
by label and preserves the declared brand through reception and forwarding.
Swapping the values sent to `first_line` and `first_column` used to print
(4, 2) for the edited revision. The observer now requires rejection at
`first_column` before C emission. Both lines have the same brand, so
the printed positions still check which endpoint each line came from.

The [field writes](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#comma-separated-lists)
in each `make SourcePosition { ... }` use executable statement boundaries.
Omitting the semicolon between `line` and `byte_column` still gives the
same positions. The observer replaces it with a comma and requires the
seed to stop at line 5, byte column 50 before emitting C. The two
positional arguments of `make SourceBytes(input.size:ByteOffset, 0)` retain their
comma.

The seed gives each fresh reception its own automatic storage.
Two producers of the same nominal view use the same generated type.
A named view input borrows the original slots for the duration of the
call. Forwarding preserves the original owner of each target. The
[checker](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/Seed/Select.lean) restricts loans derived through a
readonly path before permitting a write.

The [observer](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh) varies the bytes component.
With `const ref bytes:SourceBytes in Storage` the selection stays fixed
but its target permits writing. A write through a readonly revision
still fails. Removing only the record path's `const` lets the helper
update the original byte. Neither form requests allocation. See
CoD v0.8.6 [Lexical records](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Storage.md#lexical-records)
and [Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Storage.md#owner-qualified-construction).

This example uses nonallocating roles. [The grammar caller](../projects/README.md#borrow-the-current-token-and-diagnostic-state)
also exercises allocation through a view formal. The seed handles fixed
references targeting records, named arrays or readonly strings.
These records can also contain mutable `val` slots of type `bool`,
`UInt64` or a flat product of UInt64 and enum fields.
A write through one writable borrow reaches the original slot.
Another borrow reads the new value even if the second path is readonly.
An earlier read keeps its value even if another argument in the
same call updates the slot. Product reads preserve field order,
nominal identity and enum tags. Initializers run in written order.
A view holding only values needs no owner argument. The seed resolves
a view result against the declaration even when the factory appears
first. Writing empty brackets is rejected at the bracket. Omitting
the owner of `Revision` would lose the shared source and index role
and is refused.

The seed rejects such mutable slots in a view symbol. Its current
installation copies the fixed references and could lose a slot update.
Nested product values, allocating view inputs, capturing a whole view in
a supplier and forwarding an entire result remain open. The seed can
[pass a borrowed view to a constrained helper](../../compiler/Inventory.md#borrow-a-lexical-record-through-a-knowhow-constraint).

### Lend a product slot

An ordinary synchronous call can borrow a lexical record’s product slot
directly. A readonly borrow sees changes to the same slot. Its backing
supplies no evidence about sharing with fixed references or other slots.
For a shared role the seed can establish repeated use of the same slot.
It refuses an unproved owner match, a demand for allocation or a result
that could carry that role past the call.

The generated C lends the automatic reception for this call. A
writable borrow uses a temporary descriptor. A readonly borrow uses
the constant byte access path. Neither copies the product or acquires
storage. The actual field offsets have to agree with the seed's layout
on the C target. A leading byte when a product comes first keeps the
slot offset nonzero, so weakening the loan to a pointer still gives a
present target.

## Which definitions does the caller see?

The [CoD v0.8.5 module rules](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#selecting-a-module)
resolve `./Compare.cod` relative to the entry and `pcl` through ordinary lookup.
The [namespace](../../bundled/pcl/__modu__.cod) selects
`./SourceStorage.cod` relative to its own file. The compiler also selects
`source_position` directly from `pcl/SourceStorage.cod` for the original caller.
The child defines it once. Selecting that helper from `pcl` fails because
the namespace does not publish it.

[Source loading](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/Main.lean) schedules each selected source once per
invocation. After reading `./Compare.cod`, selecting
`workloads/revisions/Compare.cod` by logical path still requires a unique
provider. With a second file under the distributed root, the seed rejects
that request at 3:7 before interpreting the second file. Remove it and
the two selections reach the same source. See the
[scope of these checks](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#resolve-a-request-before-reusing-a-read). [Formation](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/Seed/Form.lean) merges the requested public facts
before resolving local signatures. A re-export keeps the defining declaration
link. The schedule ends at formation. The checker sees the resulting bindings
through its own abstract reference type.

The seed currently handles explicit names and groups, constructor selections, empty default groups,
module doclets, and acyclic `using` and standalone publications. Cycles,
aliases, nonempty defaults, extension grants, parent access to private
definitions and dependency packages remain outside this slice.
