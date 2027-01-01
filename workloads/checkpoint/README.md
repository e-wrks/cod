# Probe an operator declaration

[Example expectations](../README.md#retained-cod-examples) · [Production pcl](../../bundled/pcl/README.md) · [CoD v0.8.5 transactional parsing state](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#transactional-parsing-state)

[Probe.cod](Probe.cod) starts at byte 4 after `界 `. The operator `⊕`
occupies three bytes. The probe advances the visible grammar mark from
2 to 3, registers a finding on the operator and tries to read its name.
The name starts at byte 7. The identifier predicate accepts A and rejects
a leading digit.

| Revision | Cursor after `attempt` | Cursor after `look_ahead` | Failure offset |
| --- | ---: | ---: | ---: |
| `界 ⊕A` | 8 | 4 | 0 (no failure) |
| `界 ⊕1` | 4 | 7 | 7 |

On success, `attempt` retains the new mark, publication count and history.
On rejection it restores the entry checkpoint and sets recovery to byte 4.
The diagnostic stays at 7. The retry expectation from byte 7 cannot apply
at byte 4. Lookahead always restores the mark. It restores the remaining
checkpoint on success and retains the failing cursor, history and name
expectation on consumed failure. The client inspects the saved header
and continuation spelling length after the callback has grown the backing.

Each run owns its session and working diagnostic. The [synchronous callback](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#direct-lexical-access)
uses their live owner and offsets plus a separate readonly source loan.
The attempt uses 32-bit links and lookahead uses 64-bit links. Both owners
remain live for the comparison.

The [repeatable edit](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh) replaces A with α. Only the
successful attempt advances an extra byte, to 9. These two operations
use the [checkpoint child](../../bundled/pcl/Checkpoint.cod). Ordered
choice and recovery are still ahead.
