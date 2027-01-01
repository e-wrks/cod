# Revisit two live parser runs

[Example expectations](../README.md#retained-cod-examples) · [Production pcl](../../bundled/pcl/README.md) · [CoD v0.8.8 byte positions](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Parser.md#byte-positions-in-a-revision)

[Parse.cod](Parse.cod) checks the terminator of a nonempty record. A missing
semicolon registers an unexpected end at the byte limit. The grammar then
clears the working issue and reports a consumed success. The observer reads
the saved finding through [bundle visitation](../bundles/README.md).
After both runs, the caller finishes each session again.

| UTF-8 input in [the caller](__main__.cod) | Region pointer width | First visit | Revisit |
| --- | --- | --- | --- |
| α | 32 | 2 | 2 |
| 界🚀 | 64 | 7 | 7 |

The program prints `2 7 2 7`. [The checks](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh) append
the semicolon byte to the second input. Its bundle is then empty and the
program prints `2 0 2 0`. Zero denotes an empty bundle for this client.

## Construction and cleanup

[Run.cod](../../bundled/pcl/Run.cod) builds the two required roots in order.
An unsupported [pointer width](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#region-construction-options)
fails before acquiring that region. A partially initialized graph still
belongs to the constructor. After successful delivery, the receiving
activation releases the regions in reverse order, including on failure.

The seed computes record layouts for both [graph formats](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Regions.md#graph-edges-and-backing-movement).
A loan carries a relative offset. Each operation uses the actual backing
to select the field placement and stored edge width. This keeps the
selected target valid through [growth](../../design/Ownership.md#growth-and-replacement).

The [synchronous callbacks](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#direct-lexical-access)
receive writable grammar inputs and readonly observation inputs. They
borrow the supplying activation's live slots, including the `ByteOffset`
that receives the finding's position. This seed subset
covers inline and trailing void bodies with reference parameters.
Forwarding, nested literals, control transfers out of a callback and
general region transfers remain outside the subset.
