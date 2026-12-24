# CoD production compiler

A developer edits a dependency and runs the client with `cod`. With `cfe` they save the same program for a later launch. Both commands must use the chosen sources and give the same answer.

**The Lean seed now builds a first native program.** It translates the compiler's
[source-position calculation](compiler/SourcePosition.cod) and a
[caller](examples/positions/__main__.cod) to C. The production commands above and
self-hosting remain ahead.

## Run the first caller

From the repository root, use Elan with the [pinned Lean 4.37.1](lean-toolchain)
and a host C11 compiler. No previous CoD compiler is needed.

```sh
(
    set -eu
    work=$(mktemp -d)
    trap 'rm -rf "$work"' EXIT
    lake build
    .lake/build/bin/cod-lean . examples/positions/__main__.cod > "$work/positions.c"
    cc -std=c11 -O1 "$work/positions.c" -o "$work/positions"
    "$work/positions"
)
```

Expect `1`, `5`, `2`, `8` on separate lines. Run `examples/positions/check.sh` for
two independent builds, a source edit and a located rejection. See the
[workload and limits](examples/positions/README.md) for the expected observations.

## Engineering decisions

| Start here | What you can find |
| --- | --- |
| [Engineering decisions](design/README.md) | Follow a caller from source selection to execution, or find the rule for a particular change. |
| [Contributor instructions](AGENTS.md) | Scope, prohibitions, review and evidence. |
| [CoD v0.8.5](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/README.md) · [release notes](https://github.com/e-wrks/cod-lang/releases/tag/v0.8.5) | The current language contract, including [DBMR publication](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Regions.md#publishing-a-private-graph). |
| [Bootstrap](design/Bootstrap.md) | Start with Lean 4. Build the [Lean seed](design/LeanSeed.md), then the production compiler written in CoD. Keep the seed after independent self-hosting. |
| [First milestone](design/Building.md) | Build `cod` and `cfe` with the Lean seed. Use pcl in production to parse the compiler's own sources. |

The [C++ seed and CoD booter](https://github.com/e-wrks/cod-seed) remain available for comparison outside the production build. The [language project](https://github.com/e-wrks/cod-lang) maintains the specification, rationale and [application roadmap](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md). The planned [tool family](https://github.com/e-wrks/cod-lang/blob/main/docs/Glossary.md#project-and-tools) also includes `codp` for packages and `ffe` for formatting.
