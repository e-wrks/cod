# Production engineering decisions

Start with the operation you are changing. Each chapter gives a caller, the governing decision and evidence that can expose a mistake. See the [first Lean seed workload](../workloads/positions/README.md) for current delivery.

Before introducing a representation, pass or proof, check [where the invariant must hold](CompilerState.md#enforce-invariants-at-the-use) and the [prohibitions](../AGENTS.md#prohibitions).

## Build and read a program

| Change | Start here | Check |
| --- | --- | --- |
| Bootstrap, seed coverage, self-hosting | [Bootstrap](Bootstrap.md) | A maintainer can start without a CoD compiler. |
| Bootstrapping from prepared production operations | [CoD IR Core pilot](CorePilot.md) · [Lean seed bounds](BooterAssessment.md) | Can the finished compiler and its dependencies change without another seed extension? |
| Language, library and tooling ergonomics | [Maintaining the compiler in CoD](Bootstrap.md#maintaining-the-compiler-in-cod) | Can a human or agent find, change and review a rule without reconstructing the original conversation? |
| Lean seed worlds, parser, typed operations, C output and source locations | [Lean seed](LeanSeed.md) | [Mutually recursive declarations](LeanSeed.md#interleave-work-on-isolated-module-worlds) keep distinct local references. |
| Seed support for stored sums | [A formed requirement](LeanSeed.md#represent-a-formed-requirement) | Can a copy lose the function payload and turn a variable into an exit? |
| Assessing an individual change or a stage of related grammar work | [Lean proof opportunities](LeanProofs.md#assess-a-proof-opportunity) | Does the changed feature expose a property worth proving about an executable seed definition? |
| Proving a property of the seed | [Lean proofs](LeanProofs.md#review-the-claim) | Which real mistake does the property detect, and what will the proof still prevent after correction? |
| Commands, performance, first milestone | [Building](Building.md) | Immediate and saved executions agree. |
| Resolving a replacement | [Packages](Packages.md#resolve-the-dictionary-before-reading-its-implementation) · [CoD IR](CoDIR.md#when-the-provider-or-route-changes) | Billing and Reports must agree on one dictionary. Withdrawing a route to Iterable still matters when its defining key is unchanged. |
| Source selection and cache invalidation | [Packages](Packages.md) | A manual edit wins over a cached commit. |
| Dependency revisions and later findings | [Session lifetime](CompilerState.md#keep-a-request-connected-to-the-revision-it-read) and [propagation](Parsing.md#report-a-failed-dependency) | Can a later consumer visit a failed child whose publication was withheld? |
| Reading compiler source files | [Bundled file API](Native.md#reading-compiler-source-files) and [revision indexing](Parsing.md#locate-a-span-in-the-read-revision) | Can a real file reach pcl without a compiler-specific native reader or line index? |
| Grammar, recovery or quoted code | [Parsing](Parsing.md) | One expression gives 14 or 10. |
| Parser architecture and pcl usability | [Composition](Parsing.md#compose-production-rules), [module boundaries](Parsing.md#separate-the-compiler-modules) and [acceptance](Parsing.md#accept-an-architecture-change) | Can an author add a binding form without duplicating the selection rule or losing recovery? |
| Designing a rule and its dependencies | [Cap members, action signatures and module selections](GrammarRules.md) | Who consumes the closer, recovers a gap or publishes a request? |
| Splitting a large CoD implementation | [Compiler modules](CompilerModules.md) | Can a parent publish a private child definition through two routes without leaking it to a sibling? |
| Authoring a cap rule | [Committed inputs](Parsing.md#read-committed-inputs-once) and [borrowed state](Parsing.md#borrow-the-state-a-grammar-rule-needs) | Can an author remove the second scan and still diagnose a real unsupported input? |
| Errors, warnings or log delivery | [Diagnostics](Diagnostics.md) | Two damaged declarations yield two findings. A failed [diagnostic flush](Diagnostics.md#delivery) gives exit status 74. |

## Establish the meaning

| Change | Start here | Check |
| --- | --- | --- |
| CoD IR delivery and acceptance | [From publication to execution](CoDIR.md) | Does a withdrawn re-export invalidate the call even when the defining body is unchanged? |
| Identity, merging, permissions, startup | [Module worlds](ModuleWorlds.md) | Two aliases of one type share a definition. Separate worlds can give different prices. |
| Applicability, inference, scalar domains | [Checking](Checking.md) | Strict implication decides owner specificity. |
| Defaults, callable values, composition | [Calls](Calls.md) | A default can locate the caller. |
| Results, effects, loops and cleanup | [Control flow](ControlFlow.md) | A callback can leave its supplier. |
| Compiler storage, passes, dependencies | [Compiler state](CompilerState.md) | [One region per module world](CompilerState.md#one-region-per-module-world). A consumer cannot [restart a pass](CompilerState.md#never-restart-a-pass-from-entry). |

## Preserve the result at execution

| Change | Start here | Check |
| --- | --- | --- |
| Storage layout, movement, permission | [Ownership](Ownership.md) | A shared owner can serve different layouts. |
| Arrays, initialization and rebinding | [Construction](Construction.md) | A saved target yields 23, a fresh read 41. |
| Transfer, images, swarms | [Graphs](Graphs.md) | Matching UUIDs can hide incompatible layouts. |
| Every HLVM | [Program meaning](Execution.md#keep-hlvm-program-meaning-in-the-graph-and-its-operations) | Can the interpreter execute the graph directly without extra rules in the driver? |
| Overload resolution and native specialization | [CoD IR](CoDIR.md#what-does-the-call-still-need) and [execution](Execution.md) | Does the runtime choose a method or an operation inside it? Several bodies can serve one method. |
| C providers, files and streams | [Native boundaries](Native.md) | A byte of 2 can be data or an error. |

## What counts as a decision

Use the [released language contract](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/README.md) for program meaning. This collection records the human-confirmed engineering constraints on how production preserves that meaning. See the [greenfield decision](https://github.com/e-wrks/cod-lang/issues/110#issuecomment-8041139020) and [revised bootstrap](https://github.com/e-wrks/cod-lang/issues/110#issuecomment-8041599240). The [roadmap](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#first-production-milestone) sets milestones. [Contributor guidance](../AGENTS.md) explains what to do when a question is open.

[Greenfield development](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#production-greenfield-development) replaces compiler extraction. Reuse a fitting operation after checking its contract. For example, Unicode classification can serve pcl independently of the bootstrap operator vocabulary. For substantial seed work, [study the algorithms in both earlier compilers](LeanSeed.md#study-the-earlier-compilers) and reimplement the applicable parts in idiomatic Lean. [Historical bootstrap notes](https://github.com/e-wrks/cod-seed/blob/main/design/README.md) can reveal missing topics. They cannot authorize production rules.

Chapter boundaries organize review. The production compiler's intermediate representation, source tree, pass count and scheduling algorithm remain open. Keep a rule with the operation that needs it. Link related callers and distinguish the open choices from delivery evidence.
