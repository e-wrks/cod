# Restoring the grammar at an unchanged cursor

[Example expectations](../README.md#retained-cod-examples) · [Production pcl](../../bundled/pcl/README.md) · [CoD v0.8.5 transactional parsing state](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#transactional-parsing-state)

[Checkpoint.cod](Checkpoint.cod) probes an operator followed immediately by
a name. The grammar uses the number of visible rows as its mark. In
[the input](__main__.cod) `界 ⊕🚀 `, two rows are already visible when
the cursor reaches byte 4. The operator takes seven bytes, so the probe
tries a third row and looks for a name at byte 11. It leaves the cursor at
4 until it has a complete match.

The final space cannot start a name. The client restores the saved mark
and hint, while retaining the more distant error. In a second input the
last byte is `x`. That name completes the match and keeps the new row.

| Printed observation | Space | x |
| --- | ---: | ---: |
| Mark tried | 3 | 3 |
| Visible mark after the probe | 2 | 3 |
| Cursor | 4 | 12 |
| Recovery offset | 4 | 4 |
| Error offset | 11 | 4 |
| Hint bits | 1 | 2 |
| Hint offset | 4 | 11 |
| Error expectation bits | 8 | 0 |

The successful call leaves both error offsets at their initial value.
[The checks](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh) also change only the enclosing row
count to 6. The probe tries 7 and restores 6 with all offsets unchanged.

The [state declarations](../../bundled/pcl/State.cod) keep the
[nominal mark](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#numeric-brands)
distinct from the UInt64 cursor. The seed accepts explicit annotations and
conversions with its backing. It uses separate byte and word fields for
the hint and error. [ParseOutcome](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#typed-enum-domains)
uses the declared order of implicit UInt8 codes.

This client exercises the state records directly. The production
[choice operations](../../bundled/pcl/Choice.cod) still need grammar
callbacks with [session history](../registration/README.md). Their recovery and hint cases
remain separate acceptance work.
