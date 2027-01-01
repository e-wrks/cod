# A diagnostic excerpt with one line of context

[Example expectations](../README.md#retained-cod-examples) · [Production pcl](../../bundled/pcl/README.md) · [CoD v0.8.8 byte positions](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Parser.md#byte-positions-in-a-revision)

[Excerpt.cod](Excerpt.cod) indexes the supplied bytes using the compiler's
[revision helpers](../../compiler/SourcePosition.cod). It asks
[try_locate_line](../../bundled/pcl/IndexedSource.cod) for the mark's line,
byte column and line end. The client saves the line's half-open range in
a `ByteSpan`. When another line follows, `try_line_past` updates the same
end slot with the next line's boundary.

[The input](__main__.cod) is `界\r\n🚀!\n`. The first LF at offset 4
belongs to the first line. The CR occupies byte column 4, so LF is at
column 5. The rocket starts at offset 5. The final LF is at offset 10.

| Mark | Line | Byte column | First | Past | Context past |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4, first LF | 1 | 5 | 0 | 4 | 10 |
| 5, rocket | 2 | 1 | 5 | 10 | 11 |
| 11, empty last line | 3 | 1 | 11 | 11 | 11 |
| 12, beyond EOF | 0 | 0 | 12 | 12 | 12 |

On a miss the client retains its initial empty span and zero coordinates.
The [checks](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh) also move just the second lookup past
EOF. It fails and leaves the already selected end at 4.

This client lends a writable `ref` to a `ByteOffset` slot. Its type is a [numeric brand](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#numeric-brands)
backed by UInt64. A forwarded loan still names the caller's slot and
retains the defining brand through a nested `here` body. For the
[v0.8.8 byte roles](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Parser.md#byte-positions-in-a-revision),
passing a length slot for the line end would overwrite a count with a
position even when both numbers fit.

A value argument retains the bits read at its turn in [argument preparation](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#argument-binding-and-defaults).
Managed targets retain their [relative positions](../../design/Ownership.md#no-early-managed-address).
The index check uses [same-type equality](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Ordering.md#same-type-equality)
for `!=` and negates its successful result.
