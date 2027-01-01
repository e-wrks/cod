# Token bytes in a diagnostic

[Example expectations](../README.md#retained-cod-examples) · [Production pcl](../../bundled/pcl/README.md) · [CoD v0.8.5 stored fields](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#stored-fields)

[Report.cod](Report.cod) counts the bytes of token spellings in a
[diagnostic](../../bundled/pcl/DiagnosticStorage.cod). It copies the
[example inputs](__main__.cod) into the owner of the working issue. Each
item has a required reference to its bytes. Its next item can be absent.
A present [case arm](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#case-heads-and-control)
borrows the selected item under that same owner.

| Input list | Bytes counted |
| --- | ---: |
| 🚀 then 界 | 4 + 3 = 7 |
| A label then the token 界 | 3 |
| No expectation | 0 |

The [checks](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh) change the first item's kind, then
clear the diagnostic's head in a separate input. The first edit still
requires following the link to the second item.

This client uses the default 32-bit lexical backing. A stored edge
is a relative offset under the containing owner, with zero for absence.
Later allocations can move the backing, so each read uses the current
base and the stored offset. See [ownership and growth](../../design/Ownership.md#growth-and-replacement).

This client selects the storage child. The [snapshot client](../snapshots/README.md)
uses the same list reader after changing the working issue. The [failure client](../failures/README.md)
checks spelling deduplication. [Rendering](../../bundled/pcl/Diagnostics.cod)
still requires the string writer.
