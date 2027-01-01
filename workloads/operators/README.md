# Scan an expression operator

[Example expectations](../README.md#retained-cod-examples) · [Production pcl](../../bundled/pcl/README.md) · [CoD v0.8.5 parser API](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#parser-library-api)

[Scan.cod](Scan.cod) reads [`x +  y ⊕ z ++ t`](__main__.cod) with two
declared infix spellings. The grammar owns the table. A separate source
owner holds the input. The parse run owns the reusable operator span
and two independent diagnostic headers.

| Spelling | Token bytes | Next non-space byte | Classification |
| --- | --- | ---: | --- |
| `+` | [2, 3) | 5 | Leftward, rank 20 |
| `⊕` | [7, 10) | 11 | Rightward, rank 40 |
| `++` | [13, 15) | 16 | Unavailable |

The [Rune predicate](../../bundled/pcl/Parsing.cod) finds the entire
symbol run before [classification](../../bundled/pcl/ExpressionOperators.cod).
A prefix match on the final operator would incorrectly consume one plus.
The scanner leaves the cursor alone and the caller advances only on a hit.
The program prints `13`. After the miss, the two exit diagnostics still
expect their respective tokens and the working issue covers both pluses.

The [rebuild check](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh) runs this caller with both
32-bit and 64-bit parse owners. The generic expression algorithms still
need their own clients to exercise precedence and result delivery.
