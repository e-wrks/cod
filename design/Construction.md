# Constructing and selecting array elements

[Decision index](README.md) · [CoD v0.8.3 construction](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Storage.md#nominal-declarations-and-construction) · [Owner and layout](Ownership.md)

## An inline fill

```cod
data Entry { n:UInt64 }
array Entries[(val | ref | ptr) T, I][I]:T
```

Given a live region `g`, the caller writes

```cod
const ref rows = make Entries[val Entry, UInt64](2, make Entry { n <- 17:UInt64 }) in g
```

Both rows initially contain 17. Selecting an exported `Entry` with the same contract in a second program must work too. Moving the definition changes its [key](ModuleWorlds.md#reject-global-registration). For an identity check instead, rename a re-export of the original declaration. Accept that type and reject an independent lookalike.

Resolve the element of the concrete member type once for use by construction and operand checks. Preserve ordinary field diagnostics for a nested initializer. A named value and an indexed read need the same element compatibility.

Evaluate the fill once. If it prints 71 and yields 17, reading row zero, changing it to 59 and reading both rows must give **71 17 59 17** including the fill's output.

## Preserve the reservation

Carry the original managed reservation through initialization to reference receipt. An initializer can move the backing before it returns. Keep owner, offset and target layout. Resolve a fresh address only for the immediate access.

Failed initialization cannot install a new reference over the previous binding. Preserve cleanup of reached work. See [typed reservations](https://github.com/e-wrks/cod-lang/blob/main/design/ConstructionAndAcquisition.md#typed-reservation-and-completed-construction) and [growth versus explicit resize](Ownership.md#growth-and-replacement).

**Reuse manager.** A collection keeps the [manager](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/BuiltinModules.md#intrinsic-storage-reuse) it selected at construction. Rebinding a root changes subsequent selections. It cannot direct an existing collection's returns to a different manager. `by noreuse` grants no allocation authority.

## Borrowing a row

For a reference array, `entries[1]` selects `item`, initially 17.

The first argument of `read` is `entries[coord()]` for `r:const Entry in A`. The coordinate prints 71 and returns 1. The second argument is a block that prints 73, rebinds slot 1 to `other` worth 41, grows the region and writes 23 to `item`.

The reader returns `r.n`. Print that result on success, then print `entries[1].n` after the call or its handler.

| Variation | Output | What must survive |
| --- | --- | --- |
| Reference slot | 71 73 23 41 | The first selection keeps `item`. A copy gives 17. Reading the slot again gives 41. |
| Inline row, second argument transfers 41 into that row | 71 73 41 41 | The loan observes the changed row. |
| Index 2 in a two-element array, handler prints 81 | 71 81 17 | Skip the later argument and call. The original slot remains unchanged. |

Use [ordinary readonly argument checks](Checking.md#receive-each-argument-under-its-formal) and shared reference receipt. Preserve a selected reference separately from an indexed destination. `entries[i] <- value` transfers into the destination. `entries[i] = target` changes an eligible reference binding. Check [builtin bounds](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/libraries/Collections.md#bounds-and-indexed-destinations) before evaluating a transfer source. Default failure raises `IndexOutOfBoundsError`.

## Count and axis

[Array size](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/libraries/Collections.md#array-size-and-index-type) has the declared index type and is the exclusive stop. Check representability before narrowing even with bounds checks disabled. Reject invalid static counts and stored shapes. An invalid runtime construction count raises `InvalidCapacityError`. A bounded fit fails with null. Keep the index type out of element storage and reference decisions.

[Visit each slot](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/libraries/Collections.md#array-iteration) when requested. A bits element gives an independent value. A borrowed element retains its target and owner. A nullable slot can supply null as an item. Availability determines exhaustion. [Zipped inputs](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/libraries/Collections.md#zipped-inputs) retain their individual contracts.
