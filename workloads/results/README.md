# Return a setting through a parser choice

[Example expectations](../README.md#retained-cod-examples) · [Parsing](../../bundled/pcl/Parsing.cod) · [Choice](../../bundled/pcl/Choice.cod)

[Setting.cod](Setting.cod) reads a switch followed by `=` and an optional
`all`. The switch returns a Boolean. The limit returns a UInt64.
A [single-brace callback](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#direct-lexical-access)
supplies the value to its lexical caller. The receiver runs its
[deferred work](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/ResultsAndCleanup.md#deferred-failures-and-return-state)
before the value reaches that caller.

| Input followed by LF | Observed result | Final byte offset |
| --- | --- | --- |
| `off=` | Retrying the switch restores its [grammar mark](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#transactional-parsing-state). The results are false and zero. The empty limit retains the `all` hint and the preceding consumption. | 5 |
| `on!=all` | The first arms deliver true and 18446744073709551615. | 8 |
| `on=` | The cut after `on` commits the missing `!`. The error and cursor stay at byte 2 and the fallback never runs. | 2 |

The [entry](./__main__.cod) prints the three offsets. The two successful
paths observe their values before checking the final offsets. The
`RuleReturn` flag records successful preparation even for false and zero.

The seed handles synchronous returns of bool and UInt64 in this client.
A [full scope owns its own completion](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/ResultsAndCleanup.md#establishing-a-callable-result).
The admitted result block prepares local values and ends in a name.
Returning through an intervening full scope is unsupported. A bottom
statement call has no normal successor. General outward result modes,
exception aggregation and the [Rules](../../bundled/pcl/Rules.cod) action
receivers remain separate work.
