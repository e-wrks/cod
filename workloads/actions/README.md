# Apply one frame grammar in two live sessions

[Example expectations](../README.md#retained-cod-examples) · [Parsing](../../bundled/pcl/Parsing.cod) · [CoD v0.8.8 byte positions](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Parser.md#byte-positions-in-a-revision)

[Frame.cod](Frame.cod) stores a length reader and a payload reader
in one grammar record. Both local bindings expire when `prepare` returns.

```cod
action length in G = frame_length $ settings.limit
Parsing::action body = make Body in G { empty <- true }
return make Readers in G { first = length; next = body }
```

[Binding one argument](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/Monad.md#binding-one-argument)
saves the current `ByteLength` limit in G. Each invocation of
`frame_length(maximum:ByteLength)` reads a `ByteLength` from its active session.
The `Body` action takes that same type and checks `span.byte_length`.
Changing settings.limit later leaves the saved value intact.

The caller owns the storage in G. Both fields must be initialized
before the caller receives the readonly reference. The [request reader](../rules/Requests.cod)
returns its prepared rule in the same way. See CoD v0.8.6
[Establishing a callable result](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/ResultsAndCleanup.md#establishing-a-callable-result).

The length reader keeps its original maximum of three after a second
pair is built with a maximum of zero. Each action
uses the [Parsing cap](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Calls.md#asserting-and-forwarding-a-cap)
at invocation. The outer session pauses after its count at byte 1. A
second session uses the same two actions, then the outer one resumes at
byte 1 to read its own payload.

| Input followed by LF | Result | Final byte offset |
| --- | --- | --- |
| `3:界` | Three payload bytes, so the empty test returns false. | 6 |
| `0:` | An empty payload returns true. | 3 |
| `3:a` | The bounded read reaches the line limit and rejects there. | 3 |

The same three-byte frame fails at byte 1 under the zero limit. The
fixed-size grammar reads `:界` followed by LF, ending at byte 5. Its
length reader takes no input bytes. It has the same signature as the
decimal reader and a different executable tag.

The [entry](__main__.cod) prints the sum of the distances from zero to the three
final `ByteOffset` values. `frames` returns a `ByteLength`, converted
to a word at `@print`. The sum is `12` with a 32-bit grammar
region and again with a 64-bit region. The two live parse runs have
independent widths and lifetimes.

The seed checks the selected procedure's requirements against the cap
even for an unused action. Invocation requires the entire cap, including
private symbols. The [executable selection](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Regions.md#executable-identity-in-graph-nodes)
uses a UInt64 tag and a receiver offset at the grammar region's width.
A [field read](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Calls.md#callable-selection-and-storage)
prepares the current selection before the call's arguments. This caller
uses zero or one `ByteLength` input and one Boolean or `ByteLength` result. The [quota reader](../rules/README.md) composes actions with generic
[Rules](../../bundled/pcl/Rules.cod) receivers.
