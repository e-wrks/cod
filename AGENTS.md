# Working on the CoD production compiler

Respond in English unless the user explicitly requests another language. Use the [CoD glossary](https://github.com/e-wrks/cod-lang/blob/main/docs/Glossary.md) and [idiomatics guideline](https://github.com/e-wrks/cod-lang/blob/main/docs/IdiomaticsGuideline.md). Use `gh` first for GitHub operations and `git` for local history, worktrees and transport.

## Start with the caller

Read the [decision index](design/README.md) and the topic for your change. Identify the source operation, the outcome its caller needs and a plausible implementation that would get it wrong. Trace ownership, failure and cleanup through delivery. Keep the smallest implementation that preserves the confirmed contract.

- Follow the [charter](https://github.com/e-wrks/cod-lang/blob/main/design/Manifesto.md#核心原则) and cite the applicable [released specification](https://github.com/e-wrks/cod-lang/releases) by version and section. Keep language guarantees and rationale in `cod-lang`. Maintain production engineering decisions, limitations and evidence here.
- Build [independently](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#production-greenfield-development). Do not extract the booter or require a bootstrap cleanup before starting. Use `cod-seed/design/` to spot missing questions. Neither a bootstrap note nor passing bootstrap tests authorizes a production decision.
- Bring new design questions, conflicts and material choices of algorithm or representation to the design mainline for the human user's decision. Record the caller, competing consequences and next review point in the design backlog. Continue independent work. Never settle a conflict by copying an implementation. Get human confirmation before creating an issue.

## Prohibitions

| During this work | Rule to enforce |
| --- | --- |
| [Resolution](design/ModuleWorlds.md) | Never give a module an identity. Never register a world's interpretation globally. Only world formation may distinguish local from imported declarations. |
| [Checks and emission](design/Checking.md) | Exclude declaration origin by type. Never change a selection because a body, command or backend lacks evidence. |
| [Storage](design/Ownership.md) | Never prepare a managed address for later use or derive a managed offset from an address. Before CoD 2.0, do not develop or enable escape-analysis optimizations. |
| [Review](https://github.com/e-wrks/cod-lang/blob/main/design/README.md#when-tests-cannot-settle-a-design-question) | Never use tests to guard a mental model. Explain why a result follows from the contract and inspect the facts available to the decision. |

## Before handing off

Check affected callers against independent expectations. Reuse relevant evidence. Add a case only for an observable failure. Keep CoD¹ design counterexamples with the affected rule as candidates for CoD² proof work. Report the revision, what ran, results and remaining gaps. Keep intended behavior separate from delivery.

Use the default pointer width unless representation affects the result. Vary the actual owner's width where it matters. Change `--ptr-bits` only for lexical pointer width.

For a documentation change, review the meaning of prose, examples, diagrams and diagnostics against the contract. Check links in both directions when moving a decision. Keep workloads with their observers, preserve concurrent work, review the staged diff and leave generated output and journals outside Git.
