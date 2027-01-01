# Historical Lean seed

Use the [Haskell seed translator](HaskellSeed.md) for [current builds](../workloads/README.md).
The former `cod-lean` translated trusted CoD to C. Its [source](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/Main.lean),
[implementation notes](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md) and [old commands](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/README.md)
are archived together. Use the recorded revision for each measurement.

- At [f67c5303](https://github.com/e-wrks/cod/tree/f67c5303f49e3cf65eebb2a7baa04ecbd0173a58)
  two Lean builds agreed on 55 C outputs. 48 direct entries and seven LLVM checks passed.
- At [ac4545c9](https://github.com/e-wrks/cod/tree/ac4545c972f5522fc0c464d58a5a50a9ac4c1b87)
  the seven frontend groups included 233 direct project reads.
- At [the transition](https://github.com/e-wrks/cod/tree/360ba09dcacc3d4c5a25a15f8ed6fb5a17af0ccb)
  both commands read their sources. Neither could prepare the whole program.
  The [60–120 change estimate](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/Bootstrap.md#remaining-lean-seed-work)
  covered the Lean route to a first serial build only.

## Pass the owner and the selected offset

The historical C runtime kept a [controller and offset](https://github.com/e-wrks/cod/blob/9bf9628ac8fc7543f678946bfef8bcc8cffc5249/Seed/Runtime.lean#L13-L30)
across [growth and link access](https://github.com/e-wrks/cod/blob/9bf9628ac8fc7543f678946bfef8bcc8cffc5249/Seed/Runtime.lean#L89-L130).
A later argument can move the backing before a write. Keep the selected
offset and load the current base at the write. See the [original reasoning](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#pass-the-owner-and-the-selected-offset)
and the [current C++ implementation](../translator/runtime/region.hpp).
