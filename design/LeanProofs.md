# Exploring correctness of the executable Lean seed

[Decision index](README.md) · [Seed boundaries](LeanSeed.md) · [Engineering priorities](CompilerState.md#enforce-invariants-at-the-use)

In [a repeated receipt](ControlFlow.md#receiving-one-field-twice), two fresh
variables receive the same field. Writing 9 to the first must leave the
second at 1. Selecting the other field instead must leave it at 5. A theorem
that the destinations differ could still pass if the seed always read the
first field. Requiring distinct source fields would exclude the failing
caller. This [previously corrected defect](https://github.com/e-wrks/cod/pull/54)
illustrates how to review a claim. Check prior findings before reporting a new defect.

## Verify the merged change

After each development PR merges, design sends the
[merge handoff](../AGENTS.md#after-merging-a-development-pr) to proofing.
Start from that merge commit in a separate checkout. Compare the changed
operation and its callers with the contract and the evidence already available.
For a correction, replay the original failure and a valid comparison.

For example, [publishing the path operator](https://github.com/e-wrks/cod/pull/197)
also caused the reader to reject a legal standalone overload. In
[Overload.cod](../examples/projects/types/Overload.cod), `import "./Combine.cod" (<+>)`
permits the body on that spelling. Selecting only `Combine` gives no bare
operation. To check the [correction](https://github.com/e-wrks/cod/pull/199),
follow both paths to [CombineValues.cod](../examples/projects/types/CombineValues.cod).
The two selections of `(⊕)` must agree on the original family and rank 1500,
so `a ⊕ b * c` groups as `a ⊕ (b * c)`. The overload alone supplies no
evidence for the head. See CoD v0.8.6
[Selecting knowhow implementations](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#selecting-knowhow-implementations).

Let the open question determine whether to minimize an input, run a native
caller or [prove a property of the seed](#review-the-claim). Reserve broader
cross-module investigation for major architectural changes or milestones.
Report the result, evidence and remaining limits to design. Once the handoff
has no actionable work left, stop. Resume on the next handoff. Do not poll
for merges, maintain a continuous goal or search for unrelated topics.

## Review the claim

1. Start with a real caller and an observable result. Cite the released
   language section or the engineering invariant. Identify later confirmed
   decisions separately. State the property independently of the code and
   give a mistake that should violate it.
2. Pin the revision and use the [repository toolchain](../lean-toolchain).
   Check the quantified inputs and hypotheses against reachable callers.
   Identify who establishes each prerequisite. Reject circular claims,
   assumptions of the disputed result and convenient restrictions that
   remove legal inputs.
3. Prove or refute the property against the executable seed definitions.
   Keep production architecture independent of proof convenience. Never
   maintain a second compiler for verification. A completed proof must
   check independently in Lean without `sorry`, fabricated axioms or
   equivalent shortcuts.
4. State exactly where the evidence ends. A theorem about selected operations
   alone cannot establish that emitted C, a native provider or the resulting
   program preserves them. Identify each additional observation or argument
   supporting a claim across those boundaries.

## Investigate and report

An unsuccessful proof attempt leaves the question open. Check the statement,
assumptions and implementation. Reduce a counterexample to the smallest
useful input, retain a valid comparison and reproduce the observable failure
with the compiler or generated program wherever applicable.

Report related failures together to the design mainline. Include the revision,
contract, replay instructions, expected and observed results, proof evidence,
impact and suggested correction. Design reviews the finding and coordinates
the correction with development. Escalate genuine design questions while
continuing independent work.

Formal proofs remain optional during CoD¹. Keep a lightweight external record of the area,
revision, claim, authority, assumptions, result, reproducer, disposition,
limits and reason to revisit. Retain a pending counterexample through replay
of the correction. Keep only material needed for active work, reproduction or review.
Judge the effort by defects found and prevented and the cost of doing so.

## Decide what to retain

Keep exploratory files and infrastructure out of repository history. Only a
proof that actually exposed a valuable defect is eligible. After correction,
prefer the [simplest structural fix](CompilerState.md#enforce-invariants-at-the-use).
Discard a redundant proof if the mistake is now impossible to express.

Before proposing a focused proof PR, show the design mainline how the old
revision violates the property and how the corrected revision satisfies it.
Name the remaining regression the proof prevents and justify its complexity,
dependencies and upkeep. Proceed only after design review finds sufficient
continuing value. The design mainline owns acceptance and merge.
