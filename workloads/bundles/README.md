# Visit a completed diagnostic bundle

[Example expectations](../README.md#retained-cod-examples) · [Production pcl](../../bundled/pcl/README.md) · [CoD v0.8.5 parser API](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#parser-library-api)

[Review.cod](Review.cod) finishes a successful empty session, then registers
five findings and finishes a failed parse. It restores a saved history and
edits the working issue **before** visiting the failed parse's bundle.

| Observation | Expected | Reason |
| --- | --- | --- |
| Empty bundle size | 0 | No terminal failure or registration. The observer would fail if called. |
| Failed bundle size | 6 | Five registrations and a terminal failure. |
| Start bytes | 144447 | Each digit is the start of one span in visit order. |
| Exclusive ends | 276658 | At byte 4 the terminal span ends at 7. Two identical newer registrations end at 6. The oldest ends at 5. |
| Restored span | 45 | Finishing again after restoration gives just the original span from 4 to 5. |

The [repeatable check](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh) moves only the terminal start
from 4 to 3. The second digit of the starts changes, giving 134447. The
endpoints still occur in the same order.

## Distinguish two identical registrations

The two registrations of `[4,6)` have identical contents. Swapping
their positions leaves every digit above unchanged. [Review](Review.cod)
keeps both snapshots and uses [original](Snapshots.cod) on a separate
visit after restoration. The third finding must be the newer snapshot
and the fourth the older one. Reversing the saved references trips the
first assertion. Giving the visit argument an independent owner in
`original` fails at `is` before C generation.

The [production reader](../projects/README.md#recognize-a-saved-diagnosis)
groups the two comparisons. The [seed](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#identify-a-registered-diagnosis)
executes them under the common owner P.

## How the observer reads the result

[DiagnosticBundles.cod](../../bundled/pcl/DiagnosticBundles.cod) imports
`ParseSession` to add `finish_diagnostics`. The client selects the session
from [Session.cod](../../bundled/pcl/Session.cod) and from [pcl](../../bundled/pcl/__modu__.cod).
Both selections contribute to [one type in this world](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#a-type-in-the-receiving-module-world).
The seed currently accepts repeated contributions of the same method and
distinct method names. Competing same-name definitions remain unsupported.

The library sorts a separate linked view in the session owner. The seed
selects both [range bounds](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Iteration.md#range-and-slice-values)
once in order. A present arm keeps its selected target when the loop
advances the pointer. Managed links retain relative offsets across growth.

The [synchronous observer](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#direct-lexical-access)
receives one readonly loan. Each call updates the same three lexical
`UInt64` slots. This client uses lexical storage. The [run client](../runs/README.md)
visits bundles under both region pointer widths and supplies inline grammar
and observation callbacks.
