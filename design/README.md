# Production engineering decisions

Start with the operation you are changing. Each chapter gives a caller, the governing decision and evidence that can expose a mistake. For the current build see the [CoD seed translator](HaskellSeed.md) and [shared C and C++ tools](../tools/README.md).

Before introducing a representation, pass or proof, check [where the invariant must hold](CompilerState.md#enforce-invariants-at-the-use) and the [prohibitions](../AGENTS.md#prohibitions).

## Build and read a program

| Change | Start here | Check |
| --- | --- | --- |
| Bootstrap, seed coverage, self-hosting | [Bootstrap](Bootstrap.md) | A maintainer can start without a CoD compiler. |
| Trusted source translation | [Haskell seed translator](HaskellSeed.md) · [Build and checks](../workloads/README.md) | Do the generated units preserve the selected operands, targets and cleanup? |
| Language, library and tooling ergonomics | [Maintaining the compiler in CoD](Bootstrap.md#maintaining-the-compiler-in-cod) | Can a human or agent find, change and review a rule without reconstructing the original conversation? |
| Earlier compiler builds | [Lean seed](LeanSeed.md) · [Proof assessments](LeanProofs.md) | Keep historical results tied to their source revisions. |
| Commands, performance, first milestone | [Building](Building.md) | Immediate and saved executions agree. |
| Resolving a replacement | [Packages](Packages.md#resolve-the-dictionary-before-reading-its-implementation) · [CoD IR](CoDIR.md#when-the-provider-or-route-changes) | Billing and Reports must agree on one dictionary. Withdrawing a route to Iterable still matters when its defining key is unchanged. |
| Source selection and cache invalidation | [Packages](Packages.md) | A manual edit wins over a cached commit. |
| Dependency revisions and later findings | [Session lifetime](CompilerState.md#keep-a-request-connected-to-the-revision-it-read) and [propagation](Parsing.md#report-a-failed-dependency) | Can a later consumer visit a failed child whose publication was withheld? |
| Reading compiler source files | [Bundled file API](Native.md#reading-compiler-source-files) and [revision indexing](Parsing.md#locate-a-span-in-the-read-revision) | Can a real file reach pcl without a compiler-specific native reader or line index? |
| Damaged source and whole-document formatting | [Lossless CST](Parsing.md#keep-one-lossless-tree-through-damage) · [Child ownership](Parsing.md#keep-damage-on-its-grammatical-owner) · [Publication](CompilerState.md#retain-damage-without-publishing-it) | Can both calls around an unfinished binding stay editable in a callback, catch and case arm? |
| Highlighting during an edit | [Syntax and semantic display](Parsing.md#highlight-a-damaged-revision) | Can the editor still color `return item.` and the preceding comment before the body closes? |
| Source display and editor updates | [One display per written occurrence](CompilerState.md#display-the-source-modules-answer) · [Imported helpers](ModuleWorlds.md#check-an-imported-helper-before-fusion) | Does Base still show the method returning 11 after Adapter checks its import at 29? |
| Formatting and byte-exact reconstruction | [Concrete syntax](Parsing.md#format-one-revision) · [Written leaves](Parsing.md#use-piece-as-the-written-leaf) | Can a later edit at the same path move a comment between identical arguments? |
| Grammar, recovery or quoted code | [Parsing](Parsing.md) | One expression gives 14 or 10. |
| Parser architecture and pcl usability | [Indexed inputs](Parsing.md#index-the-input-in-its-own-domain), [one input cursor](Parsing.md#read-tokens-with-one-session-cursor), [Composition](Parsing.md#compose-production-rules), [module boundaries](Parsing.md#separate-the-compiler-modules) and [acceptance](Parsing.md#accept-an-architecture-change) | Can an author add a binding form without duplicating the selection rule or losing recovery? |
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
| Callable contracts | [Shared semantic signatures](CoDIR.md#share-semantic-callable-signatures) | How do two Rune predicates with the same signature keep distinct selections? |
| Overload resolution and native specialization | [CoD IR](CoDIR.md#what-does-the-call-still-need) and [execution](Execution.md) | Does the runtime choose a method or an operation inside it? Several bodies can serve one method. |
| C providers, files and streams | [Native boundaries](Native.md) | A byte of 2 can be data or an error. |

## What counts as a decision

Use the [released language contract](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/README.md) for program meaning. This collection records the human-confirmed engineering constraints on how production preserves that meaning. See the [greenfield decision](https://github.com/e-wrks/cod-lang/issues/110#issuecomment-8041139020) and [current bootstrap](Bootstrap.md). The [roadmap](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#first-production-milestone) sets milestones. [Contributor guidance](../AGENTS.md) explains what to do when a question is open.

[Greenfield development](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#production-greenfield-development) replaces compiler extraction. Reuse a fitting operation after checking its contract. For example, Unicode classification can serve pcl independently of the bootstrap operator vocabulary. For region access, compare the [archived C algorithms](HaskellSeed.md#region-storage-and-access) with the actual caller and released contract. [Historical bootstrap notes](https://github.com/e-wrks/cod-seed/blob/main/design/README.md) can reveal missing topics. They cannot authorize production rules.

The production design builds [each world's CoD IR](CoDIR.md#resolve-each-relationship-in-its-world)
from [shared concrete syntax](Parsing.md#format-one-revision). The exact layouts,
pass count and scheduling algorithm remain open. Keep a rule with the operation
that needs it. Distinguish design decisions from delivery evidence.
