# Reusing a working diagnostic

[Example expectations](../README.md#retained-cod-examples) · [Production pcl](../../bundled/pcl/README.md) · [CoD v0.8.5 diagnostic operations](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#direct-child-selections)

[Save.cod](Save.cod) calls [Diagnostic.snapshot_failure](../../bundled/pcl/DiagnosticStorage.cod)
before reusing the working header. The method reserves a separate header
under the same owner and copies the original links. The receiver stays
readonly. A second call saves a different finding. The client then takes
another snapshot through the first readonly result.

| Header | What the client reads after all three calls |
| --- | --- |
| Missing token | Unexpected span [1, 5), three bytes for the expected token 界, no custom message |
| Custom failure | Offset 9, four bytes for the message `name`, no expected tokens |
| Working issue | Offset 12 after the caller clears the custom message |

[The program](__main__.cod) prints `1 5 3 9 4 12`, one number per line.
[The checks](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh) change the final working offset to 16.
Only the last result changes.

## Why the saved header survives

The method declares a [reference result in P](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#owner-qualified-construction).
That declaration permits an allocating owner role despite readonly
`self`. The caller supplies the authority through P. Each reservation
uses the current backing of that owner. The returned loan remains valid
after the method releases its own activation. Further growth leaves the
stored [relative offsets](../../design/Ownership.md#growth-and-replacement)
valid. A mutable borrow of the original issue lets the caller change it
without writing through a saved loan.

The [registration client](../registration/README.md) saves these headers
in a session. The [bundle client](../bundles/README.md) checks their visit
order and the [run client](../runs/README.md) keeps them live across
region growth. The [failure client](../failures/README.md) merges a later
expectation list and checks the saved spelling again.
