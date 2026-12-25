# Build a group around a completed leaf

[Build and run](../../README.md#run-the-first-caller) · [Typed leaves](../slots/README.md) · [CoD v0.8.5 parser API](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#parser-library-api)

[Group.cod](Group.cod) reads [`( 界 )` followed by two spaces and LF](__main__.cod).
The identifier occupies [2, 5). The group includes both parentheses
and ends at byte 7, before the trailing spaces. The client prints `7`
after the parse run closes.

The caller uses the group constructor contract of
[parenthesized_expression](../../bundled/pcl/Expressions.cod). The
generic reduction clears the typed slot and forwards four inputs to
[the constructor](Nodes.cod) in order. The readonly child and writable
slot retain their owner and relative positions. The start and end are
UInt64 values. The constructor checks that the slot is empty, reserves
a parent, links the original child and publishes the completed node.

The [argument contract](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#argument-binding-and-defaults)
determines the input at each position through forwarding. The seed
admits synchronous callbacks with UInt64 and reference inputs. A
[null pointer](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#binding-access-and-placement)
written with an owner must match the receiving pointer's role.

This client checks one group and its constructor. The shared expression
algorithms, including nested grouping and argument lists, still need
their own native callers.
