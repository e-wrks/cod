# From a finding to a diagnostic

[Decision index](README.md) · [Compiler logging plan](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionFileIO.md#compiler-diagnostics-through-logging)

Compile the [two missing initializers](Parsing.md#recover-in-the-expected-role) with working stderr. Expect two findings in source order, empty stdout and a failed compilation. `cod` skips execution. `cfe` leaves the existing executable intact.

## Select the findings

Collect before reporting. Omit alternatives abandoned by the parser. Preserve later independent errors. Distinguish a proven violation, an unproved obligation and a compiler limitation. Identify the affected use and declarations. Worker completion order cannot reorder the reports.

| Legal source with an advisory | Required report |
| --- | --- |
| [Dotted call that can select a free implementation](https://github.com/e-wrks/cod-lang/blob/v0.8.4/spec/Calls.md#named-dotted-calls) | Warn by default. The option permits info. Identify the written member, canonical free callable and affected generic receiver. Suggest a rewrite only if it preserves meaning. |
| [Stored field shadowing an ancestor](https://github.com/e-wrks/cod-lang/blob/main/design/DomainLanguageDesign.md#production-diagnostic-for-a-shadowed-stored-field) | Warn once at the child declaration with the nearest hidden declaration. Info and error settings also exist in the plan. Error fails compilation. |

An illegal duplicate field still fails its own check. Suppressing an optional trace cannot change acceptance.

## Which source location?

The compiler's logging origin and the user's diagnostic span belong to different sources. Keep the latter tied to the [actual input revision](CompilerState.md). For a resolved alias show the written spelling and canonical fully qualified name. Follow the [method identity rule](ModuleWorlds.md#explaining-a-selection) in compiler and source-linked runtime errors.

The [fixed source location](https://github.com/e-wrks/cod-lang/blob/main/design/ModuleWorlds.md#building-the-compiler-before-locations-are-available) allowance names the C++ seed and CoD booter. The [retired Lean seed](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#preserve-real-source-locations) supplied real locations for the compiler's own logs from the first use. Even the first production compiler must emit actual [locations](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#source-locations) for client programs. Two calls in different files must show their respective filenames. Check [caller-context defaults](Calls.md#when-is-a-default-evaluated) separately.

In [the delivery workload](../workloads/delivery/README.md#two-owners-of-the-same-findings),
the [requested default](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#supply-the-requested-logging-site)
records the call to `send_finding` in `workloads/delivery/Answer.cod`.
The two reports for `rates/账单.cod` keep their own path and positions.
The observer checks the compiler origin privately. It does not add it
to the user's diagnostic or change whether delivery is required.

## Delivery

Deliver structured findings through the current `@logger`. Install the command logger on borrowed stderr, keep required reports visible even with `--log=off` and restore the previous binding before launching the program. Retain structured evidence for tools.

**A failed diagnostic write or final flush ends the standalone command with status 74.** Stop when the writer reports failure. A prefix may already be visible. Do not retry, replay the prefix, switch destinations or log the failure recursively. Complete diagnostic delivery, including the final flush, before `cod` launches a program or `cfe` publishes an executable.

For example, a valid `n.score()` selects a free `score(n)` and requires a warning by default. The logger may accept the warning into its buffer and fail only on flush. The source is still valid. Both commands exit with 74. `cod` prints no program result and `cfe` preserves the previous executable. If writing the second initializer error fails, both findings remain available to tools even if the user saw only the first.

In the example below, `command_status()` returns `74:Int32` on delivery failure. Its scope restores the prior logger, ends the stderr borrow and discards temporary outputs. Only the CLI entry calls [`exit`](https://github.com/e-wrks/cod-lang/blob/v0.8.4/spec/BuiltinModules.md#host-modules). Calling it inside the logger could terminate an embedding application. Keep required cleanup in the returning scope because process exit skips CoD frames and pending module defers.

```cod
using "os" { exit }

proc run() -> void {
    val status <- command_status()
    if (status != 0:Int32) { exit(status) }
}
```

### Checked delivery from a live run or a completed read

The [answer workload](../workloads/delivery/README.md) keeps the selected
issues in the caller’s parse run. It renders one record at a time and
makes one checked file write per record. The preceding installation
remains usable after the inner operation returns. The coordinated
descriptor, signal and buffering limits belong to this private POSIX
caller. It does not install a command logger or specify how an embedding
host supplies a stream.

For a [project read](../workloads/projects/README.md#replay-a-completed-read),
the read owner outlives every parse run. While saving each issue,
[Project](../compiler/Project.cod) can still match its identity against
the selected registration in that session. An offset alone could match
a different registration or a terminal error. Only a match attaches
the declaration note and records the requesting site. The original
render and any later render read those links without registering more
requests. A checked failure opening a later file can leave a completed
provider’s message in the original builder. It publishes no completed
document for replay.

The second [answer caller](../workloads/delivery/README.md#two-owners-of-the-same-findings)
lets that builder and all parse runs retire. Each checked write takes one
record from the read owner through `render_finding`, including a declaration
note when present. On a failed second write, the
first report remains visible once and the caller can still inspect both
findings after session cleanup. A failed final flush likewise leaves both
available. The caller compares their bytes in memory without retrying.

When a private declaration has [two requests](../workloads/delivery/README.md#two-requesting-sites-and-one-declaration),
the command also needs the declaration-side report. Finish the client
list first, then write one `render_conflict` record per declaration with
all of its requesting sites. The whole-document replay uses the same
two operations in the same order. A short third write ends delivery
without retrying or flushing. The read owner keeps the client and
declaration reports available to tools, including the original request links.
