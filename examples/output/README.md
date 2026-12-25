# Write a highlighted field

[Build and run](../../README.md#run-the-first-caller) · [Writer](../../bundled/string/Output.cod) · [CoD v0.8.5 building and rendering](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/String.md#building-and-rendering)

[Message.cod](Message.cod) writes `name: ` to the enclosing writer, then
installs a separate builder for one field. [Field.cod](Field.cod) emits
`界` through an ordinary helper. Its deferred body emits one mark for
each byte of the spelling. The three-byte scalar and three marks leave six
bytes in the field. Back in the outer scope, emitting the field and a final
LF completes the 13-byte line. The client compares the bytes and prints
`13` and `6`.

A [function receiving a synchronous body](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Iteration.md#effects-failures-and-cleanup)
can run the procedure's supplied body. The function cannot call `emit`
directly. The active writer reaches each invocation, including those
during cleanup. Both the symbol selected from Field and the one used
by `emit` refer to the declaration in Output.

The seed [checks supplies at each use](../../design/ControlFlow.md#prove-supply-at-the-use).
Each outgoing call records its visible family and the symbols already
supplied. One missing binding in a sibling can therefore reach a caller
that selects a different head. Once selection is complete, new requirements
propagate to uncovered callers, including recursive ones. Execution passes
the selected targets and owner-relative loans by value. Leaving the nested
scope restores the prior writer even on a departure.

[Relay.cod](Relay.cod) supplies an inline body without an outer writer.
A procedure forwards it to `during`, which installs the field writer
and passes the body to a function. The function invokes it and the
client verifies the single byte `b`, then prints `1`. A second invocation
after `during` returns would need a writer from the caller. The
[edit check](../positions/check.sh) verifies this failure before C emission.

Each [synchronous body](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#effect-installations-in-here-callbacks)
is checked where it is written. For each symbol the seed tracks which
formal callbacks can run without an intervening supply. A forwarded
formal follows the selected argument position. An inline body's reads
reach its supplier only through such an invocation. The same rule
applies to captured callbacks used by that body.

This step exercises synchronous writer installations and the existing
deferred block subset. The [grammar installer](../../bundled/pcl/Parsing.cod)
still needs its view and cap. General handlers, `perform` and asynchronous
execution remain outside this scope.
