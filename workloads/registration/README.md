# Restore a saved diagnostic history

[Example expectations](../README.md#retained-cod-examples) · [Production pcl](../../bundled/pcl/README.md) · [CoD v0.8.5 session operations](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#parser-library-api)

[History.cod](History.cod) registers the working issue at byte 2 and
saves the history head and count. It then moves that same issue to byte 9,
clears its expectation and registers it twice. Each registration in
[Session.cod](../../bundled/pcl/Session.cod) saves a separate header and
prepends a new entry. The caller restores the saved head and count after
observing the three entries.

| Observation in print order | Expected result |
| --- | --- |
| Count and sum before restoration | 3 entries with offsets 9 + 9 + 2 = 20 |
| Count, offset and token size after restoration | 1 entry at byte 2 with the three bytes of 界 |
| Cursor, final error offset and expectation bits | 11, 11 and 8 |

[The checks](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh) change both later registrations to byte
6 by editing the working issue once. The sum becomes 14. Every other number
stays the same.

The client also checks three cursor transitions on this session. Moving to
the current offset clears the retry and recovery fields while keeping the
continuation. Restoring a choice clears the continuation even there.
Finishing the error at a different offset clears the newly supplied
continuation.

## What runs

The client uses the default lexical owner. Its session contains the state,
hints and error records inline. The seed carries their offsets relative to
the same backing through allocations. Each [snapshot](../snapshots/README.md)
and history entry belongs to that owner. The seed checks the declared
[callable kind](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#procedure-call-forms)
before preparing a direct invocation or a function value.

The [bundle client](../bundles/README.md) checks ordering and visitation
after restoring an earlier history. The [run client](../runs/README.md)
revisits two histories in separate regions.
