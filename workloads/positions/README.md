# From a source offset to a diagnostic position

[Example expectations](../README.md#retained-cod-examples) · [Bootstrap stages](../../design/Bootstrap.md) · [Lean seed decisions](../../design/LeanSeed.md)

A diagnostic needs the line and byte column of the selected token. A reader already
tracking the line start can supply three zero-based quantities from one revision.
[`source_position`](../../bundled/pcl/SourceStorage.cod) converts those quantities
to the [CoD v0.8.5 coordinates](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/BuiltinModules.md#source-locations).
Its caller must supply an offset on that line and representable results.

The [caller](__main__.cod) supplies the offsets of both exclamation marks in
`a界!\n界🚀!` with a single LF. The first line occupies six bytes including LF.
The next mark follows a three-byte character and a four-byte character.

| Line index | Line start | Mark offset | Line | Byte column |
| ---: | ---: | ---: | ---: | ---: |
| 0 | 0 | 4 | 1 | 5 |
| 1 | 6 | 13 | 2 | 8 |

The second call receives the column first and prints the line first. Matching
[results by label](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/ResultsAndCleanup.md#receiving-destinations-and-overlap)
gives `2` then `8`. Positional matching would reverse them. Counting Unicode scalars
would give column 3 for both marks.

For current launch and source comparisons, see the
[production checks](../README.md#check-the-production-path).
