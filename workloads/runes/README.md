# Read one Rune within a byte range

[Example expectations](../README.md#retained-cod-examples) · [Input](__main__.cod) · [Observer](Probe.cod) · [Decoder](../../bundled/pcl/RuneDecode.cod)

A grammar checking a spelling must stop at its exclusive byte limit, even
if more bytes are present. The [CoD v0.8.5 bounded input contract](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#bounded-input)
distinguishes empty input from an invalid prefix and a decoded U+0000.

The example copies six bytes into `SourceBytes`. Byte zero is NUL. Bytes 1
through 4 encode 🚀. Byte 5 is 255, which cannot start a UTF-8 scalar. The
[public entry](../../bundled/pcl/__modu__.cod) supplies `read_rune` and the
three constructors of `RuneRead` through explicit selection. The observer
outputs three numbers on separate lines. Its local status codes are 0 for
`AtEnd`, 1 for `InvalidUtf8` and 2 for `Decoded`. Only the last carries a
[Rune scalar value](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#rune-scalar-values)
and successor. For the other two outcomes the observer prints a zero and the
original offset.

| Byte interval | Outcome | Output |
| --- | --- | --- |
| [1, 6) | The first scalar ends before the malformed byte | `2 128640 5` |
| [1, 4) | The trailing byte lies outside the interval | `1 0 1` |
| [1, 5) | The scalar fits exactly | `2 128640 5` |
| [5, 5) | Empty, even though the next byte is malformed | `0 0 5` |
| [5, 6) | Invalid lead byte | `1 0 5` |
| [0, 1) | NUL | `2 0 1` |

[The archived check](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh) varies only the bounds. Passing
limit 7 violates the CoD precondition and stops at the assertion before the
observer prints a result.

## Translation boundary

The library checks the bounds and constructs the alternatives in CoD.
The [bootstrap text storage operation](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/BuiltinModules.md#builtin-modules-and-intrinsic-identities)
`std:text-storage.try_decode_utf8` takes a Rune destination, two offsets and
a byte array. The seed emits a bounded read that returns width zero on a miss
and writes the destination only after validating a complete scalar. No other
operation needs to inspect the encoded bytes to select the result.

The seed handles the value sum with Rune and UInt64 payloads used here.
[Case selection](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#case-heads-and-control)
evaluates the subject once. Each arm reads only the payload of its own
constructor, matching fields by name. The observer retains independent numbers
after its source storage is released. The [predicate scan](../predicates/README.md)
uses this same reader. General patterns and consuming parser sessions remain
separate work.
