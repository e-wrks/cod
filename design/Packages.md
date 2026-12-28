# Selecting sources and reusing work

[Decision index](README.md) · [Project layout](https://github.com/e-wrks/cod-lang/blob/main/design/CodProjectStructureAndPkgMgmt.md#default-production-project-layout) · [Cache policy](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#package-cache)

Build the [billing caller](Building.md) against a managed dependency. Save a copy of the executable. Change the dependency, then select a worktree with an uncommitted edit.

| Selected billing source | Both new executions | Old saved program |
| --- | ---: | ---: |
| Original managed commit | 42 | 42 |
| New managed commit | 43 | 42 |
| Manual worktree | 44 | 42 |

## Select before looking in the cache

The project directory is the source and namespace root. Choose the entry's `__main__.cod`. Selecting the corresponding library resolves `__modu__.cod` without running the command. Keep private helpers behind their permitted paths. Follow [entry selection](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Modules.md#project-roots-and-entry-files) and include native providers, resources and project metadata among the inputs.

Apply the choice to each dependency, including transitive dependencies. An unrelated cached checkout cannot introduce a binding or ambiguity.

- **Active package and manual dependencies.** Read the current files on every invocation. Parse and check reached modules afresh. Read and write no persistent compiler cache for those packages. Explicit local selection wins. Leave the managed copy and developer's worktree untouched. Keep temporary build products outside the project and discard them after use. Share completed work within the invocation where valid.
- **Managed Git dependencies.** Both commands use `~/.cache/cod/`. Keep a local checkout and one current intermediate DBMR per [package UUID](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Modules.md#git-package-identity-and-local-worktree-dependencies). The key uses the canonical repository URL and stable branch. Record the resolved commit in the image. Two branches at one commit remain separate. Regenerate the whole package when the selected commit changes, including rollback. A loose source requires no invented package identity.

## Decide whether a result still applies

Check actual dependencies, [interpretation](ModuleWorlds.md), compiler and grammar versions, relevant options, target and ABI. Recompute when evidence is missing or differs. A valid package identity alone cannot justify a hit. Keep live LLVM handles and process addresses out of persistent results. An image neither grants visibility nor fixes an LLVM partition.

Treat missing, incomplete or incompatible images as misses. [Validate before typed access](Graphs.md#opening-and-publishing). Build privately, publish under a fresh name, then switch the current selection. Existing readers can finish. Failed refresh leaves the previous file intact and ineligible for changed inputs.

**Delivery order.** Persistent production compiler cache use starts
after self-hosting. [Retaining a dependency for its consumers](CompilerState.md#keep-a-request-connected-to-the-revision-it-read)
already matters within one compilation. When a compatible managed image
supplies revision facts, a caller's private-name error belongs to the
session. Even the finding displayed at the definition must leave the
image clean and reusable by another caller. Keep the evidence for cache
compatibility separate from those session findings. Test with a second
clean session and a repaired caller against the same image. The current
file reader cannot establish persistent cache behavior.

The intermediate contents, naming and eviction policy remain open. Measure package edit costs before considering finer invalidation.
