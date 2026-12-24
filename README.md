# CoD production compiler

A developer edits a dependency and runs the client with `cod`. With `cfe` they save the same program for a later launch. Both commands must use the chosen sources and give the same answer.

**Status · design only.** This repository starts the [greenfield production compiler](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#production-greenfield-development). It contains no compiler executable, build procedure or production verification results yet.

| Start here | What you can find |
| --- | --- |
| [Engineering decisions](design/README.md) | Follow a caller from source selection to execution, or find the rule for a particular change. |
| [Contributor instructions](AGENTS.md) | Scope, prohibitions, review and evidence. |
| [CoD v0.8.4](https://github.com/e-wrks/cod-lang/blob/v0.8.4/spec/README.md) · [release notes](https://github.com/e-wrks/cod-lang/releases/tag/v0.8.4) | The current language contract, including the [shared-owner requirement](design/Ownership.md#check-the-owner-before-comparing-targets). |
| [Bootstrap](design/Bootstrap.md) | Start with Lean 4. Build the [Lean seed](design/LeanSeed.md), then the production compiler written in CoD. Keep the seed after independent self-hosting. |
| [First milestone](design/Building.md) | Build `cod` and `cfe` with the Lean seed. Use pcl in production to parse the compiler's own sources. |

The [C++ seed and CoD booter](https://github.com/e-wrks/cod-seed) remain available for comparison outside the production build. The [language project](https://github.com/e-wrks/cod-lang) maintains the specification, rationale and [application roadmap](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md). The planned [tool family](https://github.com/e-wrks/cod-lang/blob/main/docs/Glossary.md#project-and-tools) also includes `codp` for packages and `ffe` for formatting.
