# Read a quota through bind and choice

[Build and run](../../README.md#run-the-first-caller) · [Rules](../../bundled/pcl/Rules.cod) · [Operations](../../bundled/monad/Operations.cod)

[Fields.cod](Fields.cod) reads two switch spellings. A modern field ends
in `=`. A legacy field spells `on?`. The example selects the two
[knowhow implementations](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#selecting-knowhow-implementations)
from Rules and the operators through the [monad entry](../../bundled/monad/__modu__.cod).
Outside any parse session, `initial >>= cap_value` binds under
`Ordinary` and caps the requested 64 at 42. That result supplies the
modern grammar's maximum.

```cod
action modern in here = on <|> off >>= amount
action rule = modern <|> legacy >>= check
```

The first binding names the current callable’s owner with `in here`.
The second takes the common owner of its configured operands. The seed
checks the written placement against the selected action and uses the
ordinary allocation checks when building a composition. See CoD v0.8.6
[Owned callables](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Calls.md#owned-callables).

The [defining fixities](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#user-defined-infix-fixity)
group each choice before its bind. The first bind supplies a Boolean to
the quota reader. The second supplies a UInt64 to a check that returns a
Boolean. The caller checks the result before consuming the final LF.

| Input before LF | Observation | Printed byte offset |
| --- | --- | --- |
| `off=` | The first arm consumes `o` and misses `n`. Retry starts at zero. False reaches the quota reader and zero reaches the check. | 5 |
| `on=` | The quota is 42. | 4 |
| `on?` | The missing `=` after `on` permits a retry from entry. The legacy quota is 17. | 4 |
| `on?` with a cut after `on` | The missing `=` commits the rejection at byte 2. Entering the legacy reader would fail its assertion. | 2 |
| `x` | Both switch arms miss. Entering the quota reader would fail its assertion. The legacy reader also misses. | 0 |

## Translation boundary

The seed reads both complete requirements and their implementations.
It checks the same-owner action constructor initializers in written
order and carries the prepared operands in the typed operations.
The three generic call bodies use their defining world's operations.
Each has one native body for the supported scalar presentations.
An invocation uses its selected target's delivery slot. A delivered
false or zero still completes its [parser choice](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Monad.md#parser-choice-and-sequencing).

This example admits nonthrowing, ready Boolean and UInt64 actions. The
supported [continuation handoff](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#passability-at-an-action-parameter)
passes one matching scalar to a private formal. The declared pack and
independent result remain part of the receiver contract. Other modes,
checked departures and general knowhow inference remain outside this
slice. See the [full inventory](../../bundled/pcl/Inventory.md) for the
other monad templates and their translation limits.
