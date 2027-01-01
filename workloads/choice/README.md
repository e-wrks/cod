# Retain a retry hint through failed recovery

[Example expectations](../README.md#retained-cod-examples) · [Production pcl](../../bundled/pcl/README.md) · [CoD v0.8.5 backtracking](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#backtracking-at-choice)

The [roadmap](https://github.com/e-wrks/cod-lang/blob/v0.8.5/design/ProductionCompilerRoadmap.md#preserving-diagnostic-hints-after-failed-recovery)
asks which expectation survives after both a choice and its recovery fail.
[The client](__main__.cod) supplies the first lines of the [four manifest inputs](https://github.com/e-wrks/cod-seed/tree/47b5362961be71025755dbc3dc0d28f429e4940a/workloads/level-3/transfer-manifest).
It prints the saved diagnostic offsets, one per line.

| Input | Diagnostic and recovery byte | Saved finding |
| --- | ---: | --- |
| `frame broken [x]:abc` | 14 | Expected payload length |
| `frame oversized [65536]:ignored` | 22 | Payload length exceeds 65535 bytes |
| `frame broken [12x]:abc` | 16 | Expected closing payload bracket and payload length, once each |
| `frame broken [12 x]:abc` | 17 | Expected closing payload bracket |

[Frame.cod](Frame.cod) recognizes just these malformed header forms. It
reads the name with the Rune predicates and calls
[read_byte_count](../../bundled/pcl/ByteStream.cod) with a limit of 65535.
The closing bracket rejection runs through `continue_with`. It retains
the length hint only at the end of the digits. [Recover.cod](Recover.cod) tries that
arm and a route arm under `ordered_choice`. The cursor rewinds to 0. The
recovery rule starts at the deeper failure, overwrites the working issue
and fails to find a semicolon before EOF.

The only retry item is the token `route`. Both `observing` after failed
recovery and [optional](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/Parser.md#transactional-parsing-state)
on the exhausted choice succeed empty. In each case the continuation
at 0 holds exactly those five bytes and the retry slot is empty. The
[expectation at entry](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/Parser.md#backtracking-at-choice)
survives alongside the farther frame diagnostic. After `observing`, a subsequent
empty failure at 0 acquires the hint through `sequence_with_diagnostics`.
The caller can still read the independent saved header and its original
labels or custom message. The [edit](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh) adds a digit to
the spaced case and changes only the final printed offset, to 18.

The same four inputs also exercise empty success at the recovery byte.
A separate run either tries `route` first or takes it as an optional
prefix. In each run the frame fails and recovery succeeds there without
moving again. A subsequent failure sees exactly the labels in the table.
Overflow has a custom message and leaves no continuation. The earlier
`route` belongs at byte 0. The [choice rule](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/Parser.md#backtracking-at-choice)
uses the retry list at entry. At another cursor, only a saved ordinary
failure at that byte can contribute alongside the successful arm's hints.

[Resume.cod](Resume.cod) retries with a committed middle arm. It increments
the session cut count to exercise [commitment](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#committing-to-a-production).
The third arm must stay uncalled. Recovery skips to the closing bracket,
matches the colon and reads the payload to EOF. Successful observation
returns null. All three recovery exits restore the enclosing count.

The seed admits a single nonrepeated [deferred block](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/ResultsAndCleanup.md#deferred-registration-and-execution)
in a void callable. Its [owning scope](../../design/ControlFlow.md#drain-the-owning-scope)
drains it on exit, with the live bindings still available. The client
uses synchronous forwarding of zero-input callbacks. The [full replay](../manifest/README.md)
shares this observer, installs `cut()` for the separate committed read
and checks the rendered bytes. General outward delivery and deferred
exception handling remain ahead.
