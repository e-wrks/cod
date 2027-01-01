# Locate a diagnostic span in a source revision

[Example expectations](../README.md#retained-cod-examples) · [CoD source](../../compiler/SourcePosition.cod) · [Caller](__main__.cod)

A diagnostic selects a half-open span `[first, past)` in the bytes it received.
The caller needs both endpoint positions, including a possible end of file.
It supplies only the bytes and offsets. The [original calculation](../positions/README.md)
uses a line index, line start and absolute offset to compute one-based coordinates.

| Source revision | Span | First (line, byte column) | Past (line, byte column) |
| --- | --- | --- | --- |
| `a界!\n界🚀!` | [4, 13) | (1, 5) | (2, 8) |
| `a界!\r\n界🚀!` | [7, 14) | (2, 1) | (2, 8) |

In the second input CRLF ends one line. Offset 7 is exactly the next line start.
The two scalars `界🚀` occupy seven bytes. These observations follow from
[CoD v0.8.6 source locations](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/BuiltinModules.md#source-locations).

The [archived comparison](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh) ran this example twice. A scratch edit replaces the first revision's
LF with a space, keeping the byte count and both spans fixed. Its past position
becomes **(1, 14)**. The second revision retains both original positions.
Reusing the old line starts based on byte count alone would miss the change.

## Who owns the inputs and results?

The [pcl indexed source contract](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Parser.md#byte-positions-in-a-revision)
keeps the bytes and their line index separate. The following choices are local
to this implementation.

1. `diagnostic_span` creates two result records and lends them to `locate_input`.
   The readonly static literal has intrinsic type `array[UInt8, UInt64]`. Its
   [index domain](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Collections.md#array-size-and-index-type)
   comes from the selected formal. `SourceBytes` aliases a distinct named byte
   array. `copy_source` returns one plus the number of LF bytes.
2. This count determines the exact length of `SourceLines`. The second
   loop in `index_lines` fills the index from the same revision. Entry zero starts at zero. Each
   LF adds the offset immediately after it, including an empty final line.
   Looking up either endpoint now requires no further scan.
3. `locate_span` calls [`locate_source_position`](../../bundled/pcl/SourceStorage.cod)
   for each endpoint. The free function borrows both arrays in the same owner
   and writes a position under the result's owner. It searches for the last
   line start at or before the offset. The lower bound is always a valid start
   and the exclusive upper bound is beyond it. Equality advances the lower
   bound, so a mark on a new line belongs to that line. The lookup costs
   logarithmic time in the number of lines.
4. The arrays expire together when `locate_input` returns. The two records remain
   live in `diagnostic_span`. It converts the pcl coordinates to
   [numeric brands](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Storage.md#numeric-brands)
   and returns a `LineNumber` and a `ByteColumn` at each endpoint.
   A failed call skips that delivery. Both pairs stay typed until the
   entry converts them to `UInt64` for printing after the second call.

[Selection](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/Seed/Select.lean) checks the actual owner relationship,
layout and requested write access for these calls. The [C runtime helpers](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/Seed/Runtime.lean)
keep a lexical owner and positive 32-bit offset across backing movement.
`SourceBytes` uses `ByteOffset` for both indices and the exclusive end.
`SourceLines` uses UInt64 line indices and stores `ByteOffset` starts. The seed checks an
[indexed destination](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Collections.md#bounds-and-indexed-destinations)
before the right operand. Only the immediate access resolves the current
backing. Each returning activation releases its own storage on success or
failure. See the [default lexical width](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Regions.md#graph-edges-and-backing-movement).

## Scope

This consumer handles one span per acquisition. It builds no persistent cache.
The [revisions caller](../revisions/README.md) keeps an acquisition live
across multiple findings. Passing the same owner alone cannot
establish that arbitrary supplied arrays describe the same revision.

The seed covers the trusted uses here, including byte literals, named arrays,
word and branded record fields, synchronous loans, conditional loops and direct calls.
Under the [CoD v0.8.5 loop body rule](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Iteration.md#loop-body-scope),
`middle` is declared before the search loop. The acquisition loop reads each
input byte once and tests the copied UInt8. The seed rejects declarations
inside ordinary loop bodies, including nested conditionals. It does not yet
translate explicit `{{ ... }}` scopes.

It has no general parser library, file acquisition API, exception handlers or
selectable backing widths. Compiler log origins through `source_location()`
are a separate use. Neither production entry is self-hosted.
