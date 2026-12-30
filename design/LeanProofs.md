# Exploring correctness of the executable Lean seed

> Historical Lean seed material. Use the [CoD seed translator](HaskellSeed.md) for new compiler builds. Keep these results with their original revisions.

[Decision index](README.md) · [Seed boundaries](LeanSeed.md) · [Engineering priorities](CompilerState.md#enforce-invariants-at-the-use)

In [a repeated receipt](ControlFlow.md#receiving-one-field-twice), two fresh
variables receive the same field. Writing 9 to the first must leave the
second at 1. Selecting the other field instead must leave it at 5. A theorem
that the destinations differ could still pass if the seed always read the
first field. Requiring distinct source fields would exclude the failing
caller. This [previously corrected defect](https://github.com/e-wrks/cod/pull/54)
illustrates how to review a claim. Check prior findings before reporting a new defect.

## Assess a proof opportunity

At [development review](../AGENTS.md#after-merging-a-development-pr),
design identifies the proof questions raised by the work. Documentation
and routine build maintenance alone need no handoff.

- **Individual assessment.** Send each change to the executable seed, new
  invariant, concrete defect counterexample or change in meaning across
  stages. Escalate as soon as one appears, including during a series of
  related edits. A change entirely in CoD can expose a seed obligation.
- **Stage assessment.** Group the remaining coverage and recovery edits
  for one syntax family. At its handoff, change of focus or completion,
  check the merged range against the last assessment. Account for each
  relevant change, identify any individual assessments already made and
  send the outstanding questions together. If a trigger was missed,
  separate it for individual review.

Give proofing the revision or range, PRs, caller, expected outcome and
the possible failure. Keep the assessed range, decision and any follow-up
with the review evidence outside Git. A proof assessment is independent
of the build checks and imposes no merge gate or quota during CoD¹.

For example, the [field](https://github.com/e-wrks/cod/pull/468) and
[formal](https://github.com/e-wrks/cod/pull/469) readers both retain an
empty owner after a written `in`. The seed requires an owner there.
One assessment can cover the common recovery question. If a missing
owner and a missing binder compare equal and admit a borrowed contract,
raise that counterexample separately. The question now concerns which
contracts can reach a consumer. A theorem that the seed rejects an empty
name would leave the reported mistake untouched.

Ask which executable Lean seed definition establishes a fact the caller
needs, what mistake a proof could expose and whether the benefit justifies
the effort.

In [the nullable pointer input change](https://github.com/e-wrks/cod/pull/203),
the reader distinguishes `ptr child:T` from a parameter named `ptr` in `ptr:T`.
The CoD parser [recognizes the marker](https://github.com/e-wrks/cod/blob/e8ac3a14bcb1a5d31ffd5048af7f1883d6ab70b0/compiler/Parser.cod#L583-L587)
and [checks for a following name](https://github.com/e-wrks/cod/blob/e8ac3a14bcb1a5d31ffd5048af7f1883d6ab70b0/compiler/Parser.cod#L832-L840).
Proving a separate Lean model of that lookahead would leave the actual
decision unchecked. The change raised no new question about how the seed
translates it. A brief assessment ends the handoff in this case.

These handoffs concern the seed. Development and design own regression
runs and production acceptance. Report a finding or the limits of a trial
and close the assessment. Proofing's primary work continues independently
in the [CoD¹ IR reference](https://github.com/e-wrks/cod-lang/blob/main/design/CoDIR.md#executable-semantic-reference).
A useful reference proof can explain a wrong tariff choice before the
compiler implements the call. A claim about the seed itself still needs
evidence from its executable definitions.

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

An unsuccessful proof attempt leaves the question open. Check the claim,
its assumptions and the executable definitions. Minimize examples and run
the compiler or generated program only as needed to investigate a finding
from this proof work, confirm a counterexample or assess the continuing
value of a proof. Keep a valid comparison when it helps isolate the defect.

Report related findings together to design. Include the revision, contract,
affected caller, proof evidence, assumptions, expected and observed outcomes
and remaining uncertainty. Supply a reproducer when available. Design
coordinates real defects with development and brings genuine language
questions to the user.

## Decide what to retain

Propose a proof to design only if it exposed a valuable real defect and
still protects a meaningful obligation after repair. Explain the remaining
mistake it would catch and the cost of its hypotheses, dependencies and
maintenance. A [structural correction](CompilerState.md#enforce-invariants-at-the-use)
can make that mistake impossible and the proof redundant.

Design decides admission to the maintained proof set and handles the PR
and merge. Keep exploratory work out of repository history. Discard
low-value proofs even when they succeed. Remove temporary artifacts once
the finding or proposal has been handed over. Leave a brief history outside
Git with the revision, question, result, limits and disposition.
