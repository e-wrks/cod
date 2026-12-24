# Building CoD from source

[Decision index](README.md) · [Bootstrap decision](https://github.com/e-wrks/cod-lang/issues/110#issuecomment-8041599240) · [First production milestone](Building.md#what-establishes-readiness)

A maintainer has the sources and Lean 4, with no working CoD compiler. How can they build both production commands?

**Lean 4 → CoD seed written in Lean → production compiler written in CoD → self-hosted production compiler**

The initial [seed toolchain](../lean-toolchain) is [Lean 4.37.1](https://github.com/leanprover/lean4/releases/tag/v4.37.1). Pin the exact version so a new stable release leaves existing builds unchanged. Upgrade deliberately when the seed benefits.

## What each build establishes

| Builder | Input and result | What remains to show |
| --- | --- | --- |
| Lean 4 | Build the new seed from its Lean sources without a prior CoD compiler. | Can it translate the actual compiler sources? |
| Lean seed | Faithfully translate trusted, idiomatic CoD sources to build production `cod` and `cfe`. | Do the commands check clients and preserve immediate and saved execution? |
| Production compiler | Check and build its own sources without either seed or the old booter. | Can the resulting compiler handle the [production callers](Building.md)? |

The first milestone includes parsing the compiler's sources with [pcl](Parsing.md) and running independent clients. Parsing alone cannot establish self-hosting.

After independent self-hosting, retain the limited Lean seed permanently. A maintainer must still be able to rebuild it from source. Check what a generated CoD program needs to run. The program must have no permanent dependency on the Lean runtime.

## What the seed needs

Write the seed from scratch. Let the production compiler's own source and library uses determine coverage. For each gap, identify the operation, its expected result and the first caller that needs it. A smaller translator still has to preserve the meaning of every admitted use.

For example, if those sources use the [inline array fill](Construction.md#an-inline-fill), both rows must start at 17. Moving the `Entry` declaration into the caller's file changes the [defining key](ModuleWorlds.md#reject-global-registration). The same constructor check must still apply. The [engineering prohibitions](../AGENTS.md#prohibitions) apply to both implementations. A trusted input still needs the correct selected type, owner and layout.

Production owns full soundness checking, diagnostics, execution preparation and native code generation. Follow the [Lean seed decisions](LeanSeed.md) for parsing, typed operations, C emission and compiler log origins. Formal verification is optional during CoD¹.

Keep [cod-seed](https://github.com/e-wrks/cod-seed) for historical evidence, workloads and counterexamples. Neither its C++ seed nor its CoD booter is a build prerequisite. Leave the booter unchanged for the [v0.8.4 reference identity correction](Ownership.md#check-the-owner-before-comparing-targets). Its [earlier behavior](https://github.com/e-wrks/cod-seed/pull/15) cannot establish the new static check.
