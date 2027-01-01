# Historical booter assessment

The [original comparison](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/BooterAssessment.md) asked how often
a library or compiler edit would require changing an extra translator.
The [experiments](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/booter/README.md) did not establish a
complete rebuild at lower cost. The [current build](Bootstrap.md) goes
directly from trusted CoD through Haskell and C++ to the first compiler.
