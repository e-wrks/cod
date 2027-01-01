# Keep the last complete payload

[Example expectations](../README.md#retained-cod-examples) · [Production pcl](../../bundled/pcl/README.md) · [CoD v0.8.5 parser API](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#parser-library-api)

[Records.cod](Records.cod) copies and indexes one supplied revision.
Each record needs a keyword, a name, a colon and three payload bytes.
The [input](__main__.cod) ends immediately after Y.

```text
let界
let x9:ABC # ok
let z:XY
```

- At byte 0, an empty keyword before l fails with the preceding optional
  `!` still expected. Both deeper rejections exclude that earlier hint.
  The byte predicate rejects `le` before t. The [guarded case](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#case-heads-and-control)
  in `match_word` rejects `let` before 界 and reports the full scalar at
  [3, 6). Recovery registers that finding and resumes after LF at 7.
- The span form of `take_byte_run` captures x9. At the colon, a missing
  optional `!` contributes [one expectation](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/Parser.md#backtracking-at-choice)
  alongside end of input, the keyword `let` or the label `name` in three
  separate probes. Reading a second name immediately afterwards reports
  only `name` and preserves the x9 span. The payload spans [14, 17).
  Trivia consumes the comment up to the next LF.
- The form without a span consumes z. Only two payload bytes remain.
  The short read consumes XY, reports a missing byte at EOF and preserves
  the previous span. Recovery at EOF succeeds without advancing.

The program prints `14 17 3 31` for the retained span and two registered
diagnostic offsets. The [repeatable edit](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh) removes
Y and moves only 31 to 30.

The seed forms both [callable heads](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#visibility-and-family-identity)
together. Their parameter counts are disjoint. The applicable head still
requires the declared predicate type, target, access and owner relationships.
Overlapping arities remain unsupported in this step.
