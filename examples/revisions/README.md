# Look up two spans around an edit

[Run the examples](../../README.md#run-the-first-caller) · [Entry](__main__.cod) · [Interleaved calls](Compare.cod) · [Public pcl entry](../../bundled/pcl/__modu__.cod)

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
[The observer](../positions/check.sh) changes just the edited LF to a space.
Only the middle pair changes, to (1, 5) and (1, 14).

[The compiler](../../compiler/SourcePosition.cod) copies each input and builds
its line index in CoD. The outer call receives a
[lexical record](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#lexical-records)
with fixed references to both arrays under the same owner. The
[return](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/ResultsAndCleanup.md#lexical-record-results)
prepares the index first and the bytes second. The labels select the
components in the declared `Revision` order. The caller retains both
loans and passes them to `locate_span` twice. Between those calls, `diagnostic_span` acquires and
releases the edited arrays and returns four numbers. The entry owns the four
original position records. It reads them only after both acquisitions have
ended. No result holds a reference into retired source storage.

The [field writes](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#comma-separated-lists)
in each `make SourcePosition { ... }` use executable statement boundaries.
Omitting the semicolon between `line` and `byte_column` still gives the
same positions. The observer replaces it with a comma and requires the
seed to stop at line 5, byte column 50 before emitting C. The two
positional arguments of `make SourceBytes(input.size, 0)` retain their
comma.

The seed admits fresh named reception of fixed reference components
targeting records and named arrays. The record itself takes no space
in the managed backing. Target writability is checked independently of
the fixed binding. Mutable component bindings, general view parameters
and forwarding a complete view result remain outside this step.

## Which definitions does the caller see?

The [CoD v0.8.5 module rules](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#selecting-a-module)
resolve `./Compare.cod` relative to the entry and `pcl` through ordinary lookup.
The [namespace](../../bundled/pcl/__modu__.cod) selects
`./SourceStorage.cod` relative to its own file. The compiler also selects
`source_position` directly from `pcl/SourceStorage.cod` for the original caller.
The child defines it once. Selecting that helper from `pcl` fails because
the namespace does not publish it.

[Source loading](../../Main.lean) schedules each selected source once per
invocation. A relative read cannot suppress the warning at a later logical
lookup that shadows a bundled file. A later read failure preserves that
warning. [Formation](../../Seed/Form.lean) merges the requested public facts
before resolving local signatures. A re-export keeps the defining declaration
link. The schedule ends at formation. The checker sees the resulting bindings
through its own abstract reference type.

The seed currently handles explicit names and groups, constructor selections, empty default groups,
module doclets, and acyclic `using` and standalone publications. Cycles,
aliases, nonempty defaults, extension grants, parent access to private
definitions and dependency packages remain outside this slice.
