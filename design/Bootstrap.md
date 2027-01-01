# Building CoD from source

[Decision index](README.md) · [Bootstrap decision](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#building-from-haskell) · [First production milestone](Building.md#what-establishes-readiness)

A maintainer starts from source without a CoD compiler. Build the
[CoD seed translator](HaskellSeed.md) in `translator/` with Stack and
its pinned Stackage snapshot. The executable is `cod-seed-translator`.
Use Megaparsec to read the trusted, correct CoD sources. Resolve their uses in [isolated module worlds](CompilerState.md#one-region-per-module-world),
[generate a C++ source directory for each module](HaskellSeed.md#generate-a-source-directory-for-each-module)
and build the first production compiler with the
[shared Clang++ toolchain](../tools/README.md).
Lean is now reserved for CoD IR design and proofs.

**Independent self-hosting is the first priority.** The first milestone exercises the [production lexer and parser](Parsing.md#complete-the-production-parser) with bundled pcl on the compiler and its selected dependencies. Keep full grammar as the design scope. Exercise the reader through the saved
[`cfe` build](Building.md#one-compiler-two-entries) and the compiler it
shares with `cod`. Build the real entry and its selected dependencies
with the seed translator. Use that executable to read, resolve, check
and compile the same sources into a runnable successor. Run the successor
on an independent program with a known result. Record the revisions,
commands, selected dependencies and outcomes for both builds. No seed translator
or booter may perform the successor build.

Follow the next missing operation in that path. Fail explicitly where
the operation is unavailable. Record [peripheral gaps](../compiler/Inventory.md)
with their triggering inputs and revisit them after self-hosting.

Keep both the seed translator and the first production build single-threaded.
Preserve [current dynamic supplies and lexical captures](HaskellSeed.md#calls-and-cleanup)
through cleanup. Revisit parallel compilation after independent self-hosting.

## Keep both bootstrap stages practical

The scarce resource is engineering time to [independent self-hosting](#what-each-build-establishes).
Accept substantial slowdowns in both the Haskell seed translator and
the first compiler built from its C++ when that simplifies delivery.
Keep the real build correct and practical. Neither stage has a speed
threshold or a benchmark prerequisite. If an actual build becomes
impractical, identify the caller, cost and simplest remedy. Leave
speculative optimization for later.

**Minimize surprise.** Follow the agreed design. To depart from it,
record the specific constraint, why the expected approach falls short,
and how far the exception applies. Review existing deviations on the
same terms. Prefer predictable behavior over speculative machine speed.

For active effect bindings the seed translator should use thread-local
storage (TLS) by default. The [earlier emitter](https://github.com/e-wrks/cod/blob/f451ff30243830962184830c3d581010bd55bc80/translator/src/CoD/Cpp.hs#L244-L246)
passed a context reference through generated calls. The
[shared launch context](../translator/README.md#share-launch-state-on-each-thread)
now uses one thread-local definition for the bindings and the remaining
launch state. This keeps initialization in one place and removes the
implicit input from ordinary procedures and function values.
Keep the active bindings shared across compilation units on the same
thread and restore shadowed bindings on every exit.

Use a copy when the caller needs a value, a direct descriptor when
it needs a loan, or a separate pass when that makes decisions easier
to share. Follow the [translator guidance](HaskellSeed.md#share-operations-across-callers)
and retain the [pass boundaries](CompilerState.md#never-restart-a-pass-from-entry).
The successor retains the ordinary production targets.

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
the [seed translator's coverage](#what-the-seed-needs), a library interface, a tool or
the language itself. Improve the responsible layer and try the edit again
in the compiler. Bring changes to the language contract to
[design review](../AGENTS.md#start-with-the-caller). Track the support needed by the original caller through delivery.

**Ordinary production performance.** The following comparison excludes
[both bootstrap stages](#keep-both-bootstrap-stages-practical). Machine
performance in the same order of magnitude as hand-optimized code is
acceptable. Compare equivalent work on representative inputs,
including the same results, diagnostics and lifetime obligations. Within
that range, prefer the design that makes the change easier to understand,
implement and review. Investigate a larger gap or a cost that obstructs
the real workflow, such as a long wait for feedback after an edit. Keep
the [distinct command targets](Building.md#one-compiler-two-entries).

### Give compiler quantities distinct types

A diagnostic for the [edited revision](../workloads/revisions/__main__.cod)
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
interface and the seed translator's coverage.

## What each build establishes

| Builder | Input and result | What remains to show |
| --- | --- | --- |
| Stack and GHC | Build `cod-seed-translator` from the pinned sources and dependencies. | Can it translate the actual compiler sources? |
| CoD seed translator and packaged Clang++ | Translate the real entries and build production `cod` and `cfe` from C++ and the selected native providers. | Do the commands check clients and preserve immediate and saved execution? |
| Production compiler | Check and build its own sources without a seed translator or booter. | Can the resulting compiler handle the [production callers](Building.md)? |

The first milestone includes parsing the compiler's sources with [pcl](Parsing.md) and running independent clients. Parsing alone cannot establish self-hosting.

Keep the source bootstrap reproducible after self-hosting. A successor
must perform its own build and execution without the translator or the
Haskell runtime. Record [evidence for each stage](HaskellSeed.md#evidence-for-each-stage).

### Historical comparisons

The [Lean seed](LeanSeed.md) and [Core pilot](CorePilot.md) are retired.
The [old estimates, coverage and open comparisons](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/Bootstrap.md#historical-comparisons)
describe those builds. For the current path see [build evidence](HaskellSeed.md#evidence-for-each-stage)
and [runnable checks](../workloads/README.md#check-the-production-path).

## What the seed needs

Let the production compiler's own source and library uses determine coverage. For each gap, identify the operation, its expected result and the first caller that needs it. Choose the simplest faithful translation that keeps the build practical. Use C++ facilities where they simplify that caller. For [region storage and access](HaskellSeed.md#region-storage-and-access), consult the former Lean seed's generated C algorithms first and check them against the current contract.

Limit seed type analysis to facts needed to preserve these callers.
[Check valid inputs by their behavior](../translator/README.md#acceptance-for-trusted-inputs).
An unsupported valid operation must stop translation explicitly before
usable output. Invalid-source rejection and diagnostic coverage are
production responsibilities and never conditions for seed delivery.

For requirements beyond reading, use the feature range actually
translated by the earlier trusted C++ seed as a reference. An application
built by its booter gives different evidence. A custom string table
does not establish `dict[String,V]` support. A list of native commands
does not establish support for a recursive typed IR or its live owners.
Adapt useful algorithms independently in Haskell or generated C++ when current CoD callers
require them. Keep historical code out of the build.

The open engineering question is what the seed translator must support for idiomatic diagnostic analysis and emission. Keep LLVM
lowering in production CoD. Bring a concrete engineering obstacle
to the owner early with the caller, expected result, observed failure,
cost and alternatives. No parity survey is required before proceeding.

[The first real need decides implementation](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#building-from-haskell).
Start with the idiomatic CoD the author would write under the settled
contract. Include any required seed translator and pcl work immediately. A workaround
can hide this need even when every existing source translates. Use
ergonomics to choose between faithful implementations. Cost and the
current subset can inform the delivery steps but cannot postpone the
decision.

For example, [copying a formed requirement](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#represent-a-formed-requirement)
needs alternatives that hold references. Implement construction and
matching in the seed translator and follow through to the receiving world. Keep
[grammar authoring](Parsing.md#borrow-the-state-a-grammar-rule-needs)
and the necessary allocating view support connected in the same way.

In production, only complex diagnostic analysis may be deferred temporarily. Record
the remaining analysis and its next review point while preserving the
required findings. Raise material obstacles early with the actual trusted caller,
required outcome, observed failure, alternatives and cost. A missing translator branch is
ordinary implementation work.

For example, if those sources use the [inline array fill](Construction.md#an-inline-fill), both rows must start at 17. Moving the `Entry` declaration into the caller's file changes the [defining key](ModuleWorlds.md#reject-global-registration). The same constructor check must still apply. The [engineering prohibitions](../AGENTS.md#prohibitions) apply to both implementations. [Review the generated operation](HaskellSeed.md#decide-in-cod-before-generating-c) against an independent expected result. A trusted input still needs the correct selected type, owner and layout.

Production owns full soundness checking, diagnostics, execution preparation and native code generation. Follow the [seed translator decisions](HaskellSeed.md) for trusted translation. Formal verification is optional during CoD¹.

Keep [cod-seed](https://github.com/e-wrks/cod-seed) for [algorithm study](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#study-the-earlier-compilers), workloads and counterexamples. Neither its C++ seed nor its CoD booter is a build prerequisite. Leave the booter unchanged for the [v0.8.4 reference identity correction](Ownership.md#check-the-owner-before-comparing-targets). Its [earlier behavior](https://github.com/e-wrks/cod-seed/pull/15) cannot establish the new static check.
