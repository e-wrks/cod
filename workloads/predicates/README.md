# Which Rune ends the spelling?

[Example expectations](../README.md#retained-cod-examples) · [Production pcl](../../bundled/pcl/README.md) · [CoD v0.8.5 bounded input](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#bounded-input)

[Spelling.cod](Spelling.cod) asks [rune_end](../../bundled/pcl/RuneInput.cod)
for a spelling that begins with 界 and can continue with rockets. The two
[function values](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#callable-selection-and-storage)
have the same signature, `func(Rune) -> bool`. The first accepts U+754C and
the second accepts U+1F680.

[The client](__main__.cod) starts at byte 1 of `!界🚀🚀界`. The head takes three
bytes. The tail accepts four bytes twice and rejects the final 界. The
exclusive end is 1 + 3 + 4 + 4, so the program prints `12`.

[The checks](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh) make the indicated predicate fail on
every call in a disposable copy. The end offset alone would miss an extra
call that returned false.

| Range | Predicate that would fail | Expected observation |
| --- | --- | --- |
| [1, 1) | Head | 1 at end of input |
| [2, 15) | Head | 2 at a continuation byte |
| [4, 15) | Tail | 4 when the head rejects a rocket |
| [1, 4) | Tail | 4 after exactly one Rune |
| [1, 7) | Tail | 4 before the incomplete rocket |
| [1, 15) | Tail | The first rocket reaches the assertion. The command fails before printing. |

The seed handles named functions and forwarded parameters of this signature.
It evaluates the chosen branch of the CoD conditional and propagates a
callback failure through the active calls. Receiver-bound values, actions
and consuming parser sessions still need their own callers.

## Preparing a Rune before a call

[Arguments.cod](order/Arguments.cod) passes a callback, a local Rune
and a decode that writes that same slot. Under CoD v0.8.8
[argument binding](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#argument-binding-and-defaults),
`pack` receives A (65) before the decoder writes 🚀 and returns its
width (4). The caller checks that `pack` returns the original Rune.

The callback receives their sum and reads the live slot through
[direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#direct-lexical-access).
[The observer](order/__main__.cod) prints `69`, then `128640`.
Delaying the argument read would give `128644` and fail the check on
the returned Rune. Saving the slot's initial contents in the callback
would give `65` on the second line.
