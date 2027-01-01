# Deliver typed leaves to a tree

[Example expectations](../README.md#retained-cod-examples) · [Production pcl](../../bundled/pcl/README.md) · [CoD v0.8.5 parser API](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#parser-library-api)

[Leaves.cod](Leaves.cod) parses [`界 = 42` followed by LF](__main__.cod).
The name occupies bytes [0, 3) and the decimal [6, 8). Only after
`end_line` succeeds does the parser publish both leaves in the caller's
[typed result slots](../../bundled/pcl/ExpressionSlots.cod).

The parse run closes before the tree receives either leaf. The generic
forwarder passes a readonly node to each callback after clearing its slot.
The tree retains the nodes under its own owner. Reading the tree prints
`3` and `2`. The [rebuild check](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh) repeats this with
a wide tree and extends the decimal by one byte, predicting `3` and `3`.

The two leaf types have the same fields. Their [nominal declarations](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#nominal-declarations-and-construction)
distinguish them. A call to `publish(name, value)` would give the same
[parameter](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#declaration-and-call-clauses)
two different types. The seed rejects it at `value`. The direct synonym
`NameSlot` and `ResultSlot[Name]` agree.

The seed checks one body with fixed parameter identities. Calls solve the
selected signature's input parameters before preparing callback bodies.
References use the same operations for either node type. Stored links use
the actual tree width. The current subset admits flat record arguments
and generic fields that reference those arguments. It does not yet cover
nested applications, local synonym chains, type parameter results or
inline fields of unknown layout.
