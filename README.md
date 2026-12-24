# CoD production compiler

A developer edits a dependency and runs the client with `cod`. With `cfe` they save the same program for a later launch. Both commands must use the chosen sources and give the same answer.

**Status · design only.** This repository starts the [greenfield production compiler](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#production-greenfield-development). It contains no compiler executable, build procedure or production verification results yet.

| Start here | What you can find |
| --- | --- |
| [Engineering decisions](design/README.md) | Follow a caller from source selection to execution, or find the rule for a particular change. |
| [Contributor instructions](AGENTS.md) | Scope, prohibitions, review and evidence. |
| [CoD v0.8.3](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/README.md) · [release notes](https://github.com/e-wrks/cod-lang/releases/tag/v0.8.3) | The language contract used for these examples. |
| [First milestone](design/Building.md) | The booter builds both commands. The production frontend parses its own sources with pcl. Production self-hosting is a separate outcome. |

The [bootstrap project](https://github.com/e-wrks/cod-seed) maintains the trusted-source C++ seed and the CoD booter. The [language project](https://github.com/e-wrks/cod-lang) maintains the specification, rationale and [application roadmap](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md). The planned [tool family](https://github.com/e-wrks/cod-lang/blob/main/docs/Glossary.md#project-and-tools) also includes `codp` for packages and `ffe` for formatting.
