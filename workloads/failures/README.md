# Choose a diagnostic for two alternatives

[Example expectations](../README.md#retained-cod-examples) · [Production pcl](../../bundled/pcl/README.md) · [CoD v0.8.5 backtracking at choice](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#backtracking-at-choice)

[Choose.cod](Choose.cod) uses the UTF-8 revision `a界🚀!` under one
source owner and the diagnostic under a separate [run owner](../runs/README.md).
It prints `4 5 7 9` once with 32-bit links and again with 64-bit links.

| Observation | Result | Why |
| --- | --- | --- |
| Exclusive end at a tie | 4 | At byte 1, three unexpected bytes extend farther than one. |
| Retained token bytes | 5 | The three bytes of 界 appear once, plus one byte each for ! and ?. Merging the list again adds nothing. |
| Retained custom message bytes | 7 | A custom finding wins at the same byte. Merging 界 and 🚀 keeps both messages, counting the repeated 🚀 once. |
| Selected offset | 9 | A later failure at EOF wins even over the earlier custom finding. An earlier custom finding cannot replace it. |

The [repeatable edit](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh) changes the second message
to 界. The two messages now have the same spelling, so the third result
becomes 3 in both runs. The input stays the same.

The caller retains a snapshot while extending a different list. It also
copies the saved header back after checking a continuation label. The
`previous` result of `select_choice_failure` records whether the left arm
replaced the other header completely. Its explicit `make bool` reserves
lexical storage. The input and expectation byte arrays keep the sizes,
relative offsets and lifetimes of their own backings.

For a consumer in another owner, `keep` selects the diagnostic while the
run is live, then calls `retain_diagnostic` through `pcl`. After both runs
retire, `check_saved` visits the unexpected bytes at [1, 4), the token
界 followed by an end-of-input item with zero payload bytes, and the
custom messages `note` then 界. Prepending during the copy would reverse
these orders. A header alone would leave dangling links.

Each [iteration](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Iteration.md#loop-body-scope)
binds one node locally. Its [placement](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#binding-access-and-placement)
in the receiving owner keeps the node and its bytes alive for the visitor.

The client exercises [working diagnostics](../../bundled/pcl/WorkingDiagnostics.cod).
It does not yet run the choice combinator or [render](../../bundled/pcl/Diagnostics.cod)
the selected diagnostic.
