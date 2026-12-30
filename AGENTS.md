# Working on the CoD production compiler

Respond in English unless the user explicitly requests another language. Use the [CoD glossary](https://github.com/e-wrks/cod-lang/blob/main/docs/Glossary.md) and [idiomatics guideline](https://github.com/e-wrks/cod-lang/blob/main/docs/IdiomaticsGuideline.md). Use `gh` first for GitHub operations and `git` for local history, worktrees and transport.

## Start with the caller

Find the affected operation in the [decision index](design/README.md). Identify the outcome its caller needs and an implementation that would get it wrong. Trace ownership, failure and cleanup through delivery. For each additional pass, proof or gate, explain which obligation the simplest faithful implementation would miss.

Use [the compiler as a large CoD project](design/Bootstrap.md#maintaining-the-compiler-in-cod) to improve the language, libraries and tools. For correct implementations within the same order of magnitude as hand-optimized code on equivalent work, prioritize how easily humans and agents can read, write, review and maintain the code. Show the trade-off through a real change.

For the [CoD IR Core pilot](design/CorePilot.md#keep-construction-boring), keep the booter DCG construction program boring. Agents must write every node allocation, operand and edge explicitly in `.cod`, including repetitive wiring, forward references, sharing and cycles. Never generate this program or use helpers, a DSL, combinators or implicit wiring to construct it. Keep ergonomic helpers in the production compiler. Write reusable Core operations and emission in idiomatic CoD.

Prefer [numeric brands for compiler quantities](design/Bootstrap.md#give-compiler-quantities-distinct-types). Use a nominal integer brand for each distinct role, reuse it across callers and keep raw `UInt64` at boundaries that require that representation. Show the mistake the type distinction prevents. Extend the seed when needed to preserve the intended CoD interface.

When a real caller needs a settled CoD feature, [decide immediately to implement it](design/Bootstrap.md#what-the-seed-needs), including the necessary Lean seed and pcl support. Choose how to deliver it by authoring ergonomics. Cost, a workaround and the current subset cannot delay that decision. Only complex diagnostic analysis may be deferred temporarily. Discuss alternatives to implementing the feature with the human user only on concrete evidence of an engineering obstacle intrinsic to Lean.

Split large CoD implementations [by responsibility](design/CompilerModules.md). Assemble a narrow interface in `__modu__.cod` at each namespace level. Keep helpers private in ordinary files. Use named relative parent selections and publish only the chosen interface there. Preserve intentional direct child APIs. Check both readers on the private path, ordinary callers on the public path, and [defining identities before moving code](design/CompilerModules.md#account-for-identity-before-moving-code).

- Follow the [charter](https://github.com/e-wrks/cod-lang/blob/main/design/Manifesto.md#核心原则) and cite the applicable [released specification](https://github.com/e-wrks/cod-lang/releases) by version and section. Keep language guarantees and rationale in `cod-lang`. Maintain production engineering decisions, limitations and evidence here.
- Follow the [bootstrap decision](design/Bootstrap.md). Write the [seed](design/LeanSeed.md) from scratch in Lean 4 and the production compiler in idiomatic CoD. Apply the same engineering principles and prohibitions to both. Limit trusted-source translation to what the production sources need. Production owns full soundness checks, diagnostics, execution preparation and native code generation.
- For generics and other substantial seed gaps, [study both earlier implementations](design/LeanSeed.md#study-the-earlier-compilers). Reimplement suitable algorithms in idiomatic Lean using today's types and invariants. Establish correctness independently. Keep `cod-seed/design/` for coverage questions. Do not extract the booter, import historical limitations or depend on either old compiler for the build.
- Development owns routine fixes and verification. Bring material choices of algorithm or representation to design before dependent implementation. Reserve new design decisions and conflicts for the human user. Record the caller, competing consequences and next review point in the design backlog. Continue independent work. Get human confirmation before creating an issue.

## Improve pcl through the production compiler

Prioritize [independent self-hosting](design/Bootstrap.md#what-each-build-establishes). The [complete production lexer and parser](design/Parsing.md#complete-the-production-parser) with bundled pcl is the first milestone toward that goal. Start with the real `cfe` entry shared with `cod` and all selected compiler dependencies. Implement what blocks that read or invalidates the build. Record peripheral cases briefly with the triggering input and revisit them after self-hosting.

Until [independent self-hosting](design/Bootstrap.md#what-each-build-establishes) succeeds, [keep syntax recovery simple](design/Parsing.md#recovery-before-self-hosting). Use local grammar boundaries. Preserve whole-input recovery by default, located errors in the expected roles, later independent findings and failure of the damaged read.

Write the [intended CoD rule](design/GrammarRules.md) with its caller, result, sites, control, recovery and publication before deriving library and compiler changes. Use [pcl combinators in production grammar rules](design/Parsing.md#compose-production-rules). [Keep grammar decisions in the rules](design/Parsing.md#keep-grammar-decisions-in-the-rules). Reject per-decision records and flags that reproduce choice, retry or commitment. When an ordinary rule is awkward to express, improve pcl and show the revised compiler caller. Explain any procedural choice with the actual rule or measured cost. Keep [grammar, world formation and coordination](design/Parsing.md#separate-the-compiler-modules) independently changeable. Review [authoring effort, behavior and resource use](design/Parsing.md#accept-an-architecture-change) together.

## Enforce invariants at the operation that needs them

For both compilers, [make the invalid operation impossible](design/CompilerState.md#enforce-invariants-at-the-use) where its prerequisites must hold. Preserve legal intermediate states and the full product semantics when limiting seed coverage.

1. Remove an unnecessary representation and reuse the ordinary operation.
2. Limit each consumer to the facts and operations it needs. Keep producer state private.
3. Use distinct types or opaque identities where confusing two roles would change the result.
4. If a meaningful obligation remains, consider a local proof about the actual implementation. State what the proof assumes and which mistake it rules out.

## Use the CoD¹ IR reference

Proofing leads [CoD¹ IR design](https://github.com/e-wrks/cod-lang/blob/main/design/CoDIR.md#coverage-and-order-of-work) in `cod-lang/ir/`. Prioritize comprehensive coverage of the semantic graph with algebraic data types (ADTs). Design reviews the architecture and accepts changes.

Share the next production caller and the failure it must prevent during ordinary design review. Develop reference semantics and proofs just ahead of that feature. For [billing](design/CoDIR.md), compare the available family and selected method even when the price agrees. Follow the released specification. Report ADT coverage, executable reference behavior and compiler acceptance separately.

For the [Core pilot](design/CorePilot.md#one-mistake-in-two-independent-graphs), Lean proofs cover a native Lean DCG in memory only. Do not involve DCGs from a CoD process or DBMR. Verify the manually wired CoD program separately.

Keep production storage, algorithms, execution preparation, lowering and bootstrap here. There is no automatic translation or verified correspondence between the two. Production proofs remain optional. A [targeted assessment of executable seed code](design/LeanProofs.md#assess-a-proof-opportunity) is secondary to IR work. Keep exploratory artifacts out of Git.

## Prohibitions

**Reject the “external module” mental model in both compilers.** “Which source module's implementation should this use pick?” assumes the wrong operation. Ask where the contributions merge. In one module world [all aliases of a type see one effective definition](design/ModuleWorlds.md#one-world-two-aliases). Even a checker with no origin flag can get this wrong if its caller picks a method by import path.

| During this work | Rule to enforce |
| --- | --- |
| [Every HLVM](design/Execution.md#keep-hlvm-program-meaning-in-the-graph-and-its-operations) | Reject any second language or controller that supplies program meaning missing from the typed graph and its domain operations. Even a driver written in CoD can invent a dependency between independent expressions. |
| [World formation](design/ModuleWorlds.md#end-the-distinction-at-world-formation) | Only here may local and imported declarations be distinguished. Never give a module an identity or register a world's interpretation globally. |
| [World isolation](design/CompilerState.md#one-region-per-module-world) | Give each world its own region in CoD and its own abstract reference type in the [Lean seed](design/LeanSeed.md#interleave-work-on-isolated-module-worlds). Keep local objects confined to their world even during formation. |
| [Checks](design/Checking.md) and [emission](design/Execution.md) | Exclude declaration origin by type. Never change a selection because a body, command or backend lacks evidence. |
| [Pass boundaries](design/CompilerState.md#never-restart-a-pass-from-entry) | Make it impossible for a consumer or fallback to restart a producer pass from entry. Separate collection from use of each kind of fact. |
| [Production source input](design/Native.md#reading-compiler-source-files) | Both compiler commands must use the bundled file API. Forbid compiler-specific native readers, line splitters and line-index providers. Keep the revision and [line index](design/Parsing.md#locate-a-span-in-the-read-revision) in CoD. |
| [Storage](design/Ownership.md) | Never prepare a managed address for later use or derive a managed offset from an address. Before CoD 2.0, do not develop or enable escape-analysis optimizations. |
| [Representations and proofs](design/CompilerState.md#enforce-invariants-at-the-use) | Reject wrappers that enforce no distinction, claims about implementation correctness based only on another model, and proofs that assume the disputed fact. Never require information before its producer can legitimately establish it. |
| [Lean exploration](design/LeanProofs.md#review-the-claim) | Do not reshape production for proof convenience, exclude legal callers to make a theorem hold, or claim evidence beyond the verified operation. No proof quotas or mandatory proof gate for production work. |
| [Review](https://github.com/e-wrks/cod-lang/blob/main/design/README.md#when-tests-cannot-settle-a-design-question) | Never use tests to guard a mental model. Explain why a result follows from the contract and inspect the facts available to the decision. |

## Build products

For a single feature branch, use the checkout’s ignored `.lake/` and ordinary disposable directories for development and review. When developing multiple features in parallel, agree on a `cod-stages/` location on that machine and collect build products there in separate feature directories. Keep machine paths out of portable defaults.

Keep generated products out of Git. Each owner removes temporary outputs after their last consumer finishes. At handoff, identify the owner and cleanup point for anything still needed.

## Choose verification for the change

Verify the actual candidate. Identify the revision and what ran. Combine the following checks when several risks apply.

| Change | Evidence |
| --- | --- |
| Local grammar, recovery or diagnostic change | Translate and run the affected real clients and focused regressions with a verified matching seed. |
| Representation, ownership or formation across module worlds | Run the full frontend regression and check the affected layouts, lifetimes, failure and cleanup paths. |
| Seed implementation, toolchain or build configuration | Establish the changed build with two independent clean builds and compare their results on the same candidate. |
| Stage milestone or release | Run [full independent acceptance](workloads/positions/check.sh) and the stage's end-to-end callers. |

Reuse a verified seed only when its build inputs, configuration, recipe and toolchain match and its executable can be checked against the recorded result. Identify the evidence reused. On missing or inconsistent evidence, rebuild cleanly and verify before reuse. Prepare inputs from the candidate and rebuild its affected clients. An earlier result cannot establish the outcome of a changed caller. Report any remaining gap.

## Before handing off

Include the [project board](README.md) update in each PR before merge. Describe the result a caller can observe, the current work and the next unmet check. Keep **Needs human decision** first with only unresolved decisions. Put **Current work** second, split into **Dev** and **Proof**. Keep at most two recent completions across the whole board. Replace older entries and keep history in the owning issue, PR or guide. Update affected **Milestones** below current work. Link each item to its source. Keep build instructions in the [workloads guide](workloads/README.md) and temporary worklogs outside the repository.

Label each current work item after its status with the component that changes, such as `lean-seed`, `prod-compiler`, `pcl` or `cod-ir`. Keep [seed acceptance](design/Bootstrap.md#lean-seed-acceptance-evidence) tied to the verified revision and the callers that ran. Refresh affected counts and the [estimate](design/Bootstrap.md#remaining-lean-seed-work) when coverage or assumptions change.

Check affected callers against independent expectations. Reuse relevant evidence. Add a case only for an observable failure. Formal verification is optional during CoD¹. Keep CoD¹ design counterexamples with the affected rule as candidates for CoD² proof work. Report the revision, what ran, results and remaining gaps. Keep intended behavior separate from delivery.

Use the default pointer width unless representation affects the result. Vary the actual owner's width where it matters. Change `--ptr-bits` only for lexical pointer width.

For a documentation change, review the meaning of prose, examples, diagrams and diagnostics against the contract. Check links in both directions when moving a decision. Keep workloads with their observers, preserve concurrent work, review the staged diff and leave generated output and journals outside Git.

## After merging a development PR

Design [assesses proof opportunities](design/LeanProofs.md#assess-a-proof-opportunity) individually for changes to the executable Lean seed, new invariants, concrete defect counterexamples and changes in meaning across stages. Group other coverage and recovery work in the same syntax family for one assessment at the stage boundary. Escalate individual triggers as they arise. Reconcile the merged range before closing the stage.

Design and development own fix verification, regression runs, coverage and acceptance. Close each seed assessment after reporting the finding or its limits. Resume proactive IR work independently. Design decides which seed proofs to retain and coordinates fixes with development.
