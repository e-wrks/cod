# Building CoD from source

[Decision index](README.md) · [Bootstrap decision](https://github.com/e-wrks/cod-lang/issues/110#issuecomment-8041599240) · [First production milestone](Building.md#what-establishes-readiness)

A maintainer has the sources and Lean 4, with no working CoD compiler. How can they build both production commands?

**Lean 4 → CoD seed written in Lean → production compiler written in CoD → self-hosted production compiler**

The initial [seed toolchain](../lean-toolchain) is [Lean 4.37.1](https://github.com/leanprover/lean4/releases/tag/v4.37.1). Pin the exact version so a new stable release leaves existing builds unchanged. Upgrade deliberately when the seed benefits.

## Maintaining the compiler in CoD

**Optimize for the people and agents who read, write and maintain large CoD
projects.** Writing the production compiler in CoD gives us a demanding
project on which to improve the language, libraries and tools throughout
bootstrap and after self-hosting.

Consider a maintainer investigating why a [fixed pointer binding](Parsing.md#use-the-compiler-to-improve-pcl)
became mutable after a module started exporting a name. Starting from the
affected source, can a new reader find the decision, explain the interaction
and change it once? Can a reviewer see which other callers are affected
and verify the repair without the original conversation? Count the work
on both sides of a library interface. A shorter call can still require
every author to reconstruct the same hidden ordering rule.

When an ordinary edit is hard, show the troublesome code and the CoD the
author wanted to write. Locate the obstacle in the compiler's organization,
the [seed's coverage](#what-the-seed-needs), a library interface, a tool or
the language itself. Improve the responsible layer and try the edit again
in the compiler. Bring changes to the language contract to
[design review](../AGENTS.md#start-with-the-caller). Track the support needed by the original caller through delivery.

**Machine performance in the same order of magnitude as hand-optimized
code is acceptable.** Compare equivalent work on representative inputs,
including the same results, diagnostics and lifetime obligations. Within
that range, prefer the design that makes the change easier to understand,
implement and review. Investigate a larger gap or a cost that obstructs
the real workflow, such as a long wait for feedback after an edit. Keep
the [distinct command targets](Building.md#one-compiler-two-entries).

### Give compiler quantities distinct types

A diagnostic for the [edited revision](../examples/revisions/__main__.cod)
starts at line 2, byte column 4. The first byte is LF, followed by a
three-byte character. At [764ab34](https://github.com/e-wrks/cod/blob/764ab340fa307d603507e65302fb734d31b3599d/examples/revisions/Compare.cod),
both numbers travel as `UInt64`. Swapping the two values in the last
return preserves all four labels and silently reports line 4, column 2.

Prefer [numeric brands](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Storage.md#numeric-brands)
in compiler CoD. Give the two roles distinct nominal types with the
appropriate integer backing. For example, use the following design for
[diagnostic_span](../compiler/SourcePosition.cod) and its callers.

```cod
type LineNumber =: UInt64
type ByteColumn =: UInt64
```

Both endpoints have a `LineNumber` and a `ByteColumn`. Keep those types
through result delivery, reception and forwarding. A return that supplies
a `ByteColumn` for `first_line` must fail even if the backing types agree.
A synonym would still allow the swap. Endpoint order and the choice of
source revision need their own checks.

Use an existing brand for the same role across modules. For example,
both ends of a byte span measure offsets in the same coordinate system.
Consider a separate type for a length when confusing it with a position
would change the operation. Keep raw integers where the operation really
takes them. Convert when reading the current pcl position fields and
when passing a number to a printer that requires `UInt64`. If a caller
has to erase and reconstruct a brand at each step, revisit the shared
interface and the seed's coverage.

## What each build establishes

| Builder | Input and result | What remains to show |
| --- | --- | --- |
| Lean 4 | Build the new seed from its Lean sources without a prior CoD compiler. | Can it translate the actual compiler sources? |
| Lean seed | Faithfully translate trusted, idiomatic CoD sources to build production `cod` and `cfe`. | Do the commands check clients and preserve immediate and saved execution? |
| Production compiler | Check and build its own sources without either seed or the old booter. | Can the resulting compiler handle the [production callers](Building.md)? |

The first milestone includes parsing the compiler's sources with [pcl](Parsing.md) and running independent clients. Parsing alone cannot establish self-hosting.

After independent self-hosting, retain the Lean seed permanently. A maintainer must still be able to rebuild it from source. Check what a generated CoD program needs to run. The program must have no permanent dependency on the Lean runtime.

Follow [the idiomatic workload through acceptance](https://github.com/e-wrks/cod-lang/blob/43cf08bd2a89561d7bafda1bbf17fffe2459d73c/design/ProductionCompilerRoadmap.md#accounting-for-seed-work-and-acceptance).
A newly exposed gap changes the estimate within this build. For the
[progress flags](GrammarRules.md#direct-symbol-initialization), record
four results separately.

| Evidence | What to observe |
| --- | --- |
| Production syntax | [Progress.cod](../examples/projects/writers/Progress.cod) retains the block and the constructor inputs as distinct installations. |
| Seed execution | Run that caller. The parent sees the helper's writes, the child sees `(true, false)`, and the parent recovers `(true, true)`. |
| Integration | The actual grammar uses those flags through recursive reads and rollback, preserving [the originating findings](Parsing.md#report-a-failed-dependency). |
| Independent builds | Rebuild the seed twice from the pinned toolchain, compare the results and identify which production clients ran. Building both commands from their trusted sources and dependencies remains the bootstrap criterion. |

The [syntax delivery](https://github.com/e-wrks/cod/pull/625) establishes
the first row. [Read.progress](../examples/projects/Read.cod) now also
runs the same source through the [seed's live table](LeanSeed.md#install-progress-for-one-read).
The compiler grammar still needs its own installation per module read.

## What the seed needs

Write the seed from scratch. Let the production compiler's own source and library uses determine coverage. For each gap, identify the operation, its expected result and the first caller that needs it. A smaller translator still has to preserve the meaning of every admitted use.

[The first real need decides implementation](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#building-from-lean-4).
Start with the idiomatic CoD the author would write under the settled
contract. Include any required seed and pcl work immediately. A workaround
can hide this need even when every existing source translates. Use
ergonomics to choose between faithful implementations. Cost and the
current subset can inform the delivery steps but cannot postpone the
decision.

For example, [copying a formed requirement](LeanSeed.md#represent-a-formed-requirement)
needs alternatives that hold references. Implement construction and
matching in the seed and follow through to the receiving world. Keep
[grammar authoring](Parsing.md#borrow-the-state-a-grammar-rule-needs)
and the necessary allocating view support connected in the same way.

Only complex diagnostic analysis may be deferred temporarily. Record
the remaining analysis and its next review point while preserving the
required findings. Discuss alternatives to implementing a settled feature
with the human user only if the obstacle is intrinsic to Lean. Show the
smallest relevant source, the Lean limitation, the affected guarantee
and the consequences for the caller. A missing translator branch is
ordinary implementation work.

For example, if those sources use the [inline array fill](Construction.md#an-inline-fill), both rows must start at 17. Moving the `Entry` declaration into the caller's file changes the [defining key](ModuleWorlds.md#reject-global-registration). The same constructor check must still apply. The [engineering prohibitions](../AGENTS.md#prohibitions) apply to both implementations. A trusted input still needs the correct selected type, owner and layout.

Production owns full soundness checking, diagnostics, execution preparation and native code generation. Follow the [Lean seed decisions](LeanSeed.md) for parsing, typed operations, C emission and compiler log origins. Formal verification is optional during CoD¹.

Keep [cod-seed](https://github.com/e-wrks/cod-seed) for historical evidence, workloads and counterexamples. Neither its C++ seed nor its CoD booter is a build prerequisite. Leave the booter unchanged for the [v0.8.4 reference identity correction](Ownership.md#check-the-owner-before-comparing-targets). Its [earlier behavior](https://github.com/e-wrks/cod-seed/pull/15) cannot establish the new static check.
