# Apply one frame grammar in two live sessions

[Build and run](../../README.md#run-the-first-caller) · [Parsing](../../bundled/pcl/Parsing.cod)

[Frame.cod](Frame.cod) prepares a length reader and a payload reader
before opening either input. The length reader keeps its original maximum
of three after the settings change. Each [receiver](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#short-and-explicit-instance-receivers)
uses the [Parsing cap](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#asserting-and-forwarding-a-cap)
at invocation. The outer session pauses after its count at byte 1. A
second session uses the same two actions, then the outer one resumes at
byte 1 to read its own payload.

| Input followed by LF | Result | Final byte offset |
| --- | --- | --- |
| `3:界` | Three payload bytes, so the empty test returns false. | 6 |
| `0:` | An empty payload returns true. | 3 |
| `3:a` | The bounded read reaches the line limit and rejects there. | 3 |

The [entry](__main__.cod) prints the sum `12` with a 32-bit grammar
region and again with a 64-bit region. The two live parse runs have
independent widths and lifetimes.

The seed checks the selected procedure's requirements against the cap
even for an unused action. Invocation requires the entire cap, including
private symbols. The [executable selection](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Regions.md#executable-identity-in-graph-nodes)
here pairs a tag with a receiver loan. This caller uses immutable local
actions, forwarding and synchronous captures with zero or one scalar
input and one Boolean or UInt64 result. Stored action fields and generic
[Rules](../../bundled/pcl/Rules.cod) composition remain to be exercised.
