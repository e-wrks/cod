# Working on the CoD production compiler

Respond in English unless the user explicitly requests another language. Use the [CoD glossary](https://github.com/e-wrks/cod-lang/blob/main/docs/Glossary.md) and [idiomatics guideline](https://github.com/e-wrks/cod-lang/blob/main/docs/IdiomaticsGuideline.md). Use `gh` first for GitHub operations and `git` for local history, worktrees and transport.

## Start with the caller

Find the affected operation in the [decision index](design/README.md). Identify the outcome its caller needs and an implementation that would get it wrong. Trace ownership, failure and cleanup through delivery. Explain what a separate pass simplifies. Before adding a proof or gate, identify the obligation the simplest faithful implementation would miss.

Use [the compiler as a large CoD project](design/Bootstrap.md#maintaining-the-compiler-in-cod) to improve the language, libraries and tools. For ordinary production implementations within the same order of magnitude as hand-optimized code on equivalent work, prioritize how easily humans and agents can read, write, review and maintain the code. Show the trade-off through a real change.

[Minimize time to independent self-hosting](design/Bootstrap.md#keep-both-bootstrap-stages-practical). Accept large slowdowns in both the Haskell seed translator and the first compiler it builds when they save implementation effort and the build remains practical and correct. Neither has a speed threshold or benchmark gate. Optimize only for an observed obstacle to the build. Preserve the successor's performance goals.

[Minimize surprise](design/Bootstrap.md#keep-both-bootstrap-stages-practical) in the seed translator and its generated C++. Among faithful, practical choices, prefer the one a maintainer can predict from the CoD operation and ordinary Haskell or C++ idioms. Explain surprising dependencies where they arise. Give this priority over speculative machine performance in implementation and review.

Use simple copies, direct representations and additional passes over established facts when useful. [Share the decisions real callers need](design/HaskellSeed.md#share-operations-across-callers). Avoid separate syntax, selection and emission paths for every combination of argument, result and placement. No general rewrite is a prerequisite.

For the [CoD IR Core pilot](design/CorePilot.md#keep-construction-boring), keep the booter DCG construction program boring. Agents must write every node allocation, operand and edge explicitly in `.cod`, including repetitive wiring, forward references, sharing and cycles. Never generate this program or use helpers, a DSL, combinators or implicit wiring to construct it. Keep ergonomic helpers in the production compiler. Write reusable Core operations and emission in idiomatic CoD.

Prefer [numeric brands for compiler quantities](design/Bootstrap.md#give-compiler-quantities-distinct-types). Use a nominal integer brand for each distinct role, reuse it across callers and keep raw `UInt64` at boundaries that require that representation. Show the mistake the type distinction prevents. Extend the seed translator when needed to preserve the intended CoD interface.

When a real caller needs a settled CoD feature, [implement it](design/Bootstrap.md#what-the-seed-needs) in the component that owns it. Include the necessary trusted translation and pcl support. Bring concrete obstacles to Design and the human user early with the caller, result, cost and alternatives. Record peripheral gaps for after self-hosting.

Split large CoD implementations [by responsibility](design/CompilerModules.md). Assemble a narrow interface in `__modu__.cod` at each namespace level. Keep helpers private in ordinary files. Use named relative parent selections and publish only the chosen interface there. Preserve intentional direct child APIs. Check both readers on the private path, ordinary callers on the public path, and [defining identities before moving code](design/CompilerModules.md#account-for-identity-before-moving-code).

- Follow the [charter](https://github.com/e-wrks/cod-lang/blob/main/design/Manifesto.md#核心原则) and cite the applicable [released specification](https://github.com/e-wrks/cod-lang/releases) by version and section. Keep language guarantees and rationale in `cod-lang`. Maintain production engineering decisions, limitations and evidence here.
- Follow the [bootstrap decision](design/Bootstrap.md). Write the [CoD seed translator](design/HaskellSeed.md) in Haskell with Megaparsec under `translator/`. Use **seed translator** for short and `cod-seed-translator` for the executable, build targets and invocation examples. Resolve trusted CoD source trees and generate C++ for [the shared Clang++ toolchain](tools/README.md). Use pinned Stackage LTS dependencies. Normally follow the latest LTS. Upgrading the snapshot or LLVM requires explicit human confirmation. Verify the packaged linker, headers, libraries and GHC tools without falling back to a system compiler.
- Prioritize the real `cfe` build shared with `cod` and its selected dependencies. Keep production checking, diagnostics, preparation, CoD IR and LLVM lowering in idiomatic CoD. Assume correct CoD input to the seed translator. Limit its type analysis to facts required for faithful translation of the actual callers. Preserve observable results, control flow and cleanup. Record gaps in exception support. Full language coverage and legacy fixture parity can follow self-hosting.
- Choose the simplest translation that preserves the actual caller. Use C++ features where they reduce work. For [region storage and access](design/HaskellSeed.md#region-storage-and-access), start with the former Lean seed's generated C algorithms. Carry the actual owner and selected offset through growth, resolve the current base only at access and keep nontrivial C++ objects outside movable payloads.
- Check earlier algorithms independently against the released contract and the current caller. Keep `cod-seed/design/` for coverage questions. Keep the booter, prior seeds, Lean and production IR out of the bootstrap dependency graph.
- Development owns routine fixes and verification. Bring material choices of algorithm or representation to design before dependent implementation. Reserve new design decisions and conflicts for the human user. Record the caller, competing consequences and next review point in the design backlog. Continue independent work. Get human confirmation before creating an issue.
- Development must independently assess Design’s acceptance criteria and requested review changes. If a request exceeds the trusted seed translator’s role or conflicts with reaching independent production self-hosting as soon as possible, raise the objection with Design before adopting it. Explain the effect on the real caller and the cost. Propose a simpler faithful alternative or defer peripheral work. Preserve the behavior of valid CoD programs. Escalate unresolved material disagreements to the owner early and continue independent work.

## Improve pcl through the production compiler

Prioritize [independent self-hosting](design/Bootstrap.md#what-each-build-establishes). The [complete production lexer and parser](design/Parsing.md#complete-the-production-parser) with bundled pcl is the first milestone toward that goal. Start with the real `cfe` entry shared with `cod` and all selected compiler dependencies. Implement what blocks that read or invalidates the build. Record peripheral cases briefly with the triggering input and revisit them after self-hosting.

Until [independent self-hosting](design/Bootstrap.md#what-each-build-establishes) succeeds, [keep syntax recovery simple](design/Parsing.md#recovery-before-self-hosting). Use local grammar boundaries. Preserve whole-input recovery by default, located errors in the expected roles, later independent findings and failure of the damaged read.

Write the [intended CoD rule](design/GrammarRules.md) with its caller, result, sites, control, recovery and publication before deriving library and compiler changes. Use [pcl combinators in production grammar rules](design/Parsing.md#compose-production-rules). [Keep grammar decisions in the rules](design/Parsing.md#keep-grammar-decisions-in-the-rules). Reject per-decision records and flags that reproduce choice, retry or commitment. When an ordinary rule is awkward to express, improve pcl and show the revised compiler caller. Explain any procedural choice with the actual rule or measured cost. Keep [grammar, world formation and coordination](design/Parsing.md#separate-the-compiler-modules) independently changeable. Review [authoring effort, behavior and resource use](design/Parsing.md#accept-an-architecture-change) together.

## Enforce invariants at the operation that needs them

Within the seed translator and production compiler, [make the invalid internal operation impossible](design/CompilerState.md#enforce-invariants-at-the-use) where its prerequisites must hold. Preserve legal intermediate states and the full product semantics when limiting seed translator coverage.

1. Remove an unnecessary representation and reuse the ordinary operation.
2. Limit each consumer to the facts and operations it needs. Keep producer state private.
3. Use distinct types or opaque identities where confusing two roles would change the result.
4. If a meaningful obligation remains, consider a local proof about the actual implementation. State what the proof assumes and which mistake it rules out.

## Use the CoD¹ IR reference

Proofing leads [CoD¹ IR design](https://github.com/e-wrks/cod-lang/blob/main/design/CoDIR.md#coverage-and-order-of-work) in `cod-lang/ir/`. Prioritize comprehensive coverage of the semantic graph with algebraic data types (ADTs). Design reviews the architecture and accepts changes.

Share the next production caller and the failure it must prevent during ordinary design review. Develop reference semantics and proofs just ahead of that feature. For [billing](design/CoDIR.md), compare the available family and selected method even when the price agrees. Follow the released specification. Report ADT coverage, executable reference behavior and compiler acceptance separately.

For the [Core pilot](design/CorePilot.md#one-mistake-in-two-independent-graphs), Lean proofs cover a native Lean DCG in memory only. Do not involve DCGs from a CoD process or DBMR. Verify the manually wired CoD program separately.

Keep production storage, algorithms, execution preparation, lowering and bootstrap here. Reserve Lean for CoD IR design and proofs. There is no automatic translation or verified correspondence between the reference and production. Keep exploratory artifacts out of Git.

## Prohibitions

**Never silently mistranslate a CoD operation.** Determine its [meaning in CoD](design/HaskellSeed.md#decide-in-cod-before-generating-c)
before emitting C++. Never delegate grouping, overload or constructor
selection, argument order, type inference, widths, conversions, layout,
return and exception destinations, or cleanup lifetime to C++ defaults.
[Prepare explicit arguments](design/HaskellSeed.md#prepare-the-value-or-the-loan) once in written order. Save values before evaluating later inputs. Preserve the selected targets of loans and the live slots of callbacks.
Check the owning CoD scope before choosing a lambda or RAII guard. If an operation
cannot yet be represented faithfully, identify the unsupported use and fail
before producing usable output. Keep implementing what the compiler needs.

Before merge, Design traces the changed operation from the real caller to
the generated behavior. Compare valid callers with independently expected
results, including failure or cleanup when affected.
Block a wrong result even when the compiler sources build. Raise a concrete
obstacle early with its cost and alternatives.

**Reject the “external module” mental model in both compilers.** “Which source module's implementation should this use pick?” assumes the wrong operation. Ask where the contributions merge. In one module world [all aliases of a type see one effective definition](design/ModuleWorlds.md#one-world-two-aliases). Even a checker with no origin flag can get this wrong if its caller picks a method by import path.

| During this work | Rule to enforce |
| --- | --- |
| [Every HLVM](design/Execution.md#keep-hlvm-program-meaning-in-the-graph-and-its-operations) | Reject any second language or controller that supplies program meaning missing from the typed graph and its domain operations. Even a driver written in CoD can invent a dependency between independent expressions. |
| [World formation](design/ModuleWorlds.md#end-the-distinction-at-world-formation) | Only here may local and imported declarations be distinguished. Never give a module an identity or register a world's interpretation globally. |
| [World isolation](design/CompilerState.md#one-region-per-module-world) | Keep local references confined through formation and checking. Make cross-world operations explicit. Preserve ordinary protections against mixing references or candidate sets. Review actual uses without requiring a type-level ban on every deliberate inspection. |
| [Publication and selection](design/ModuleWorlds.md#end-the-distinction-at-world-formation) | Rematerialize authorized declarations under local references. Preserve defining keys, parent order, alias permissions and method interpretations. Represent each type and family explicitly as complete **Elaborated** contents or a checked direct **Verbatim** definition. Keep symbol contracts separate. A UUID alone never chooses an interpretation. |
| [Seed translator output](design/HaskellSeed.md#generate-a-source-directory-for-each-module) | Generate an independent C++ source subdirectory for each module by package and logical path. Check isolation separately from compiling and linking multiple units. Define shared runtime entry points once. |
| [Checking](design/Checking.md) and [fusion](design/ModuleWorlds.md#check-an-imported-helper-before-fusion) | Resolve calls from local facts. Compare `using` and `import` on the same helper. The fused world may explicitly connect already established interpretations. Never let origin, a linkage name, the command or the backend choose a method. |
| [Pass boundaries](design/CompilerState.md#never-restart-a-pass-from-entry) | Make it impossible for a consumer or fallback to restart a producer pass from entry. Separate collection from use of each kind of fact. |
| [Production source input](design/Native.md#reading-compiler-source-files) | Both compiler commands must use the bundled file API. Forbid compiler-specific native readers, line splitters and line-index providers. Keep the revision and [line index](design/Parsing.md#locate-a-span-in-the-read-revision) in CoD. |
| [Storage](design/Ownership.md) | Never prepare a managed address for later use or derive a managed offset from an address. Before CoD 2.0, do not develop or enable escape-analysis optimizations. |
| [Representations and proofs](design/CompilerState.md#enforce-invariants-at-the-use) | Reject wrappers that enforce no distinction, claims about implementation correctness based only on another model, and proofs that assume the disputed fact. Never require information before its producer can legitimately establish it. |
| [IR exploration](design/CoDIR.md) | Preserve real callers and the disputed operation when designing a proof. Report only what the verified operation establishes. No proof quotas or bootstrap proof gate. |
| [Review](https://github.com/e-wrks/cod-lang/blob/main/design/README.md#when-tests-cannot-settle-a-design-question) | Never use tests to guard a mental model. Explain why a result follows from the contract and inspect the facts available to the decision. |

## Build products

For a single feature branch, use the checkout’s ignored `.lake/` and ordinary disposable directories for development and review. When developing multiple features in parallel, agree on a `cod-stages/` location on that machine and collect build products there in separate feature directories. Keep machine paths out of portable defaults.

Keep generated products out of Git. Each owner removes temporary outputs after their last consumer finishes. At handoff, identify the owner and cleanup point for anything still needed.

## Choose verification for the change

Verify the actual candidate. Identify the revision and what ran. Combine the following checks when several risks apply.

For [seed translator acceptance](translator/README.md#acceptance-for-trusted-inputs), never make rejection of invalid CoD or completeness of diagnostics a prerequisite for delivery, merge or continued self-hosting work. Production owns both. Incidental refusals may remain. A valid parser processing damaged text must still exhibit the required behavior.

| Change | Evidence |
| --- | --- |
| Local grammar, recovery or diagnostic change | Translate and run affected real clients and focused regressions with the seed translator where available. Identify any client still blocked. |
| Representation, ownership or formation across module worlds | Run the full frontend regression and check the affected layouts, lifetimes, failure and cleanup paths. |
| Seed translator implementation, toolchain or build configuration | Establish the changed build with two independent clean builds and compare their results on the same candidate. |
| Stage milestone or release | Run the [independent stage checks](design/HaskellSeed.md#evidence-for-each-stage) and the stage's end-to-end callers. |

Reuse a verified seed translator only when its build inputs, configuration, recipe and toolchain match and its executable can be checked against the recorded result. Identify the evidence reused. On missing or inconsistent evidence, rebuild cleanly and verify before reuse. Prepare inputs from the candidate and rebuild its affected clients. An earlier result cannot establish the outcome of a changed caller. Report any remaining gap.

## Before handing off

Include the [project board](README.md) update in each PR before merge. Describe the result a caller can observe, the current work and the next unmet check. Keep **Needs human decision** first with only unresolved decisions. Put **Current work** second, split into **Dev** and **Proof**. Keep at most two recent completions across the whole board. Replace older entries and keep history in the owning issue, PR or guide. Update affected **Milestones** below current work. Link each item to its source. Keep build instructions in the [workloads guide](workloads/README.md) and temporary worklogs outside the repository.

Label each current work item after its status with the component that changes. Use `seed-translator` for the CoD seed translator. Other components include `toolchain`, `prod-compiler`, `pcl` and `cod-ir`. Link [evidence for each stage](design/HaskellSeed.md#evidence-for-each-stage) to its verified revision and actual callers. Update affected counts and outstanding work when coverage changes. Preserve earlier Lean and C++ seed estimates, names and commands with their original revisions.

Check affected callers against independent expectations. Reuse relevant evidence. Add a case only for an observable failure. Formal verification is optional during CoD¹. Keep CoD¹ design counterexamples with the affected rule as candidates for CoD² proof work. Report the revision, what ran, results and remaining gaps. Keep intended behavior separate from delivery.

Use the default pointer width unless representation affects the result. Vary the actual owner's width where it matters. Change `--ptr-bits` only for lexical pointer width.

For a documentation change, review the meaning of prose, examples, diagrams and diagnostics against the contract. Check links in both directions when moving a decision. Keep workloads with their observers, preserve concurrent work, review the staged diff and leave generated output and journals outside Git.

## After merging a development PR

Design and development own fix verification, regression runs, coverage and acceptance. Preserve concrete counterexamples at the affected decision. Share the next caller with Proofing for CoD IR work. Keep [previous Lean seed assessments](design/LeanProofs.md) as historical evidence.
