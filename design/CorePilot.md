# Historical CoD IR Core pilot

The [pilot](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/CorePilot.md) explored building a production graph
by hand. The [experiments](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/booter/README.md#cod-ir-core-pilot)
did not establish a cold build of the changed compiler. See the
[assessment](BooterAssessment.md) and [current bootstrap](Bootstrap.md).

## One mistake in two independent graphs

The [Lean reference](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md)
and the [hand-wired CoD graph](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/CorePilot.md#one-mistake-in-two-independent-graphs)
were independent. A proof about the reference does not verify production
graph construction or emission. The [manual wiring rules](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/CorePilot.md#keep-construction-boring)
belong to that experiment.
