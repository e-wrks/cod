# State held by the compiler

[Decision index](README.md) · [Grammar sessions](Parsing.md) · [Compiler workload](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#what-the-first-compiler-must-demonstrate)

A parser produces trees for two source revisions. The client releases one owner while the other tree still needs its spans. The same byte interval can designate different names in the two revisions. A diagnostic must still show the correct original name.

## What has to stay live?

These are review questions about a CoD program that happens to be a compiler. Apply the same [ownership](Ownership.md) and [publication](Graphs.md) rules as for its clients.

| At this boundary | Inspect |
| --- | --- |
| A token becomes a diagnostic | Does its byte span still refer to the acquired revision? Can the reporter recover the written and canonical names for that use? |
| A reader grows storage during a callback | Does a suspended operation still reach its selected target? Trace the reachable rows and their spans. A count alone can survive lost links. |
| A second visit begins | Can it overwrite a live position needed by the first? Are consulted fields initialized before a reader uses them? |
| Two worlds reuse a definition | Does the result still have the right interpretation and permissions? A local table position cannot stand in for a declaration UUID. |

The required outcomes leave the table organization, source retention strategy and navigation mechanism open.

## What justifies more work?

For a given revision, make [dependencies](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#bootstrap-output-and-production-parallelism) explicit. Identify the fact a consumer needs and what changes when it becomes available. An unresolved recursive result cannot be used as independent evidence. A check for one declaration's identity and a search for the best overload can have different stopping conditions.

Use the [analysis guideline](https://github.com/e-wrks/cod-lang/blob/main/design/README.md#when-to-defer-stronger-analysis). Preserve promised inference, rejection, cleanup and diagnostics. A small checked producer declaration can express a guarantee the client needs. Revisit the cost when real callers are blocked or keep writing the same workaround. Measure the decision that would change before adding complexity.

Within a build, reuse only applicable results. Across invocations follow the [package policy](Packages.md). Neither a specific work queue nor a permanent compiler graph format has been selected.
