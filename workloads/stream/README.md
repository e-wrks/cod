# Read a length-prefixed field

[Example expectations](../README.md#retained-cod-examples) · [Production pcl](../../bundled/pcl/README.md) · [CoD v0.8.8 byte positions](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Parser.md#byte-positions-in-a-revision)

[Lengths.cod](Lengths.cod) reads [five lines](__main__.cod) using
[ByteStream.cod](../../bundled/pcl/ByteStream.cod). The program prints
`5` and `18446744073709551615` on separate lines.

- In `3:界`, the three bytes of the payload occupy [2, 5). Limits of
  one and two produce the exact singular and plural messages. The client
  reads the copies in the diagnostic after the local writer has retired.
- In `3:xy`, the read stops at LF and preserves the previous span.
  In `5:x`, the count already exceeds the limit. The separator never runs.
- The maximum UInt64 reaches the next parser once. One more consumes
  the entire run of digits and skips that parser. A second attempt at
  the exclamation mark fails without consuming input or changing the value.

The [owner role](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#owner-qualified-construction)
for the decimal magnitude is supplied through an automatic slot or a
reserved UInt64. The field reader allocates a span in that same owner.
When passing the parsed number to `line_bytes_after`, it gives the
magnitude its `ByteLength` role. `counted_line_bytes` already takes a
`ByteLength` limit and keeps the conversion internal. The span ends
at `5:ByteOffset`. A reserved target keeps its
owner and offset across growth. An automatic slot keeps its address.
The seed checks the allocation grant separately from access to the slot.

The separate `decimal_then` caller keeps the full UInt64 magnitude,
including its maximum. It prepares that value before invocation. The trailing body receives the count, remembers the cursor
and uses `continue_with` and `optional` to read the exclamation mark.
The innermost body still sees the magnitude and the caller's live
destination. The caller checks the `Present` result and the single
byte of advancement. This is the nesting needed by
[optional_token](../../bundled/pcl/Parsing.cod).

The [recovery client](../choice/README.md) also uses the
child's byte count and tests the continuation hint on a failing delimiter.
