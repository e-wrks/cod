# Look up complete operator tokens

[Example expectations](../README.md#retained-cod-examples) · [Production pcl](../../bundled/pcl/README.md) · [CoD v0.8.8 byte positions](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Parser.md#byte-positions-in-a-revision)

[Lookup.cod](Lookup.cod) keeps one grammar alive while each call to
`lookup` copies a separate UTF-8 revision into its own source storage.
The grammar uses byte spans [0, 1), [1, 3) and [3, 6) in `+++⊕`.
The client prints `1 0 1 2 3 17 41`.

- The [inline fill](../../design/Construction.md#an-inline-fill) calls
  `default_rank` once. Initially all three rows describe the same spelling.
  The [child selection](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Parser.md#direct-child-selections)
  `unique_fixities` rejects that table. After two span changes it accepts
  the table. Its [explicit iteration scope](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Iteration.md#loop-body-scope)
  supplies fresh bounds for each comparison.
- In `α + β`, `α ++ β` and `α ⊕ β` the operator starts at byte 3.
  The complete tokens match rows 0, 1 and 2. For `α +++ β` the result is
  the count 3, even though two shorter operators match prefixes.
- Reading back through the table gives ranks 17 and 41. Changing the
  second row leaves the other two ranks and their associativity intact.

The [repeatable checks](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh) change the fill to 29 and
expect only the printed 17 to change. A separate edit writes to row 3
with a division by zero on the right. The [destination bounds check](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Collections.md#bounds-and-indexed-destinations)
fails before the division runs.

This client uses a named array of inline records with scalar fields and
a UInt64 row index. Each row's spelling starts and ends at `ByteOffset`
positions. The [expression callers](../expressions/README.md) use the
table while parsing calls and groups.
