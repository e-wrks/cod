# How much compiler work can move past a fixed Lean seed?

[Assessment of all 19 specification areas](../../design/BooterAssessment.md) · [Current bootstrap](../../design/Bootstrap.md) · [Billing smoke test](billing/README.md)

The [lookup trial](lookup/Location.cod) changes the compiler's caller and
a library dependency after building the experimental translator. Compare
that with passing the same inputs straight to the seed. Neither route
here builds a finished command or changes the bootstrap decision.

From the repository root with the [build tools](../README.md#run-the-first-caller)
and a POSIX host, run the following.

```sh
lake build
python3 workloads/booter/lookup/check.py .lake/build/bin/cod-lean --direct
workloads/booter/check.sh .lake/build/bin/cod-lean
```

The [driver](lookup/check.py) prepares a fresh private tree and builds
the CoD translator once. It accepts only the prescribed edits to
`trial/Location.cod` and `bundled/pcl/SourceStorage.cod` over the checkout's
trusted sources. Run the driver, since the binary alone assumes those
interfaces and imports. The optional `--direct` builds separate controls.
The second command above preserves the billing comparison.
