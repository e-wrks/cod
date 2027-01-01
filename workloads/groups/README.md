# Build a group around a completed leaf

[Example expectations](../README.md#retained-cod-examples) · [Typed leaves](../slots/README.md) · [CoD v0.8.8 byte positions](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Parser.md#byte-positions-in-a-revision)

[Group.cod](Group.cod) reads [`( 界 )` followed by two spaces and LF](__main__.cod).
The identifier occupies [2, 5). The group includes both parentheses
and ends at byte 7, before the trailing spaces. The client prints `7`
after the parse run closes.

The caller uses the group constructor contract of
[parenthesized_expression](../../bundled/pcl/Expressions.cod). The
generic reduction clears the typed slot and forwards four inputs to
[the constructor](Nodes.cod) in order. The readonly child and writable
slot retain their owner and relative positions. The start and end are
`ByteOffset` values. The end stays just after the closing delimiter
even when trailing trivia advances the cursor. The constructor checks that the slot is empty, reserves
a parent, links the original child and publishes the completed node.

The [argument contract](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#argument-binding-and-defaults)
determines the input at each position through forwarding. The seed
admits synchronous callbacks with branded words and reference inputs. A
[null pointer](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#binding-access-and-placement)
written with an owner must match the receiving pointer's role.

The [recursive expression client](../expressions/README.md) uses the
shared expression algorithms for grouping and argument lists.
