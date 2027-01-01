# Checking a use

[Decision index](README.md) · [Argument binding](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Calls.md#argument-binding-and-defaults) · [Generic terminology](https://github.com/e-wrks/cod-lang/blob/main/docs/Glossary.md#generic-calls-and-implementations)

Two otherwise aligned fixed overloads accept readonly arguments. One requires the same actual owner for both. The other permits independent owners. A caller with two targets in the same region can use the stricter overload even when their storage layouts differ.

## What proves the choice?

[Overload resolution](CoDIR.md#what-does-the-call-still-need) checks applicability and a unique winner. A required owner equality needs static proof even if a different input still requires method dispatch. Check the admitted alternatives before execution. An ambiguity for the same inputs cannot wait for runtime.

1. Start with the [contracts in this module world](ModuleWorlds.md#end-the-distinction-at-world-formation). Never recover candidates from an alias's supplier. Keep visibility independent of body shape and demand for code. Name the judgment and which parameters may be solved. Preserve binder correspondence through scope changes. A new spelling alone supplies no equation.
2. Check each candidate against call facts, including valid branch facts. With no proof of sharing, only the independent-owner overload applies. Runtime coincidence cannot supply a static proof.
3. Compare [declared owner equalities](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Calls.md#specificity-of-input-owner-equalities) at corresponding input positions after closure. `(O,O)` implies `(L,R)` and the reverse fails. Distinguish admissible requirements by strict implication under their mandatory consequences. Equivalent demands add no distinction. Leave incomparable best candidates ambiguous.
4. Keep mandatory constraint reduction, fallback implementation and ranking distinct. For requirement strength, never use counts of constraints, proof paths, private implementations, expected results, runtime tests or source order. Bring a new distinction or a priority between kinds of requirement to design review.

The separate [default rule](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Calls.md#argument-binding-and-defaults) applies ordinary specificity before fewest used defaults. A remaining tie is ambiguous. Counting defaults cannot prove a stronger owner requirement.

A pending result or body proof can delay checking. It cannot silently remove a candidate, justify fallback or establish `void`. For one source revision, interpretation and target, use the same semantic facts across commands. Additional evidence may block delivery. It cannot reinterpret a completed selection.

For the [launch vector](../compiler/Inventory.md#launch-operands-in-the-command-entries),
the standard equality between its immutable size and a count justifies
a strictly smaller index on the true path. Carry that fact only into the
corresponding branch. An operator with the same spelling can return
true for different inputs. It supplies no such evidence. Check the
selected operation before eliminating a runtime check. Even a link
to the standard family can survive a user extension.

## Receive each argument under its formal

Keep the selected formal's [argument and default contract](Calls.md) through [invocation and cleanup](ControlFlow.md). A [readonly indexed argument](Construction.md#borrowing-a-row) uses ordinary operand checks and reference receipt. A named intermediate cannot be required just because the slot contains a reference.

When [repeated checking](../compiler/Inventory.md#share-completed-function-checks)
obstructs a read, share the completed body within that demand. First
select and link the actual call and handle any edge to an active
ancestor. For an ordinary function require the same interpreted body,
free header and input forms. A pending child, recursive dependency,
supplied group or installed effect prevents sharing this path.
Preparation still chooses each layout and evaluates the written inputs.

Keep returned loans separate. In [find](../compiler/Discovery.cod#L50),
the matched publication borrows the particular sources input of that
call. Reusing a previous check of this nullable result made the second
call point to the first one's input. The [two notifications](../compiler/Discovery.cod#L68)
also need their own allocation grant for the filename.

The [command entries](../compiler/Inventory.md#calls-in-the-command-entries)
need the same distinction. The first three inputs to `save` widen
from `CString` to `String`. Each loan retains the selected indexed read
and the launch owner. A literal message for `usage` borrows the image.
A formal demanding equal owners can distinguish these two sources.
Keep the application of `exit` separate from preparation of its status.
Only its normal input path terminates the process.

## What can be solved?

At a call to `compare_pair(shipping.parcel, warehouse.limit)`, match the formal inputs to these two fixed targets. Solving for the comparison's two input types and owners does not supply the required comparison operation. Find that operation in the selected interpretation.

For [implementation checking](https://github.com/e-wrks/cod-lang/blob/main/design/ParameterUnification.md#what-may-the-checker-solve), keep the requirement's independent owners fixed. Solve only the implementation's flexible roles.

For a requirement `C(L,R)` and an offer `C(S,T)` with private binder order `[T,S]`, the correspondence `S = L` and `T = R` gives private order `[R,L]`. Renaming in order would miss that solution. A body requiring one shared owner cannot fulfill the independent-owner promise.

In [the parser bind operation](../bundled/pcl/Rules.cod), rename the constructor's private `A` and its uses to `SourceT`. Leave the data declaration and call operator unchanged. The first action still produces the first type argument of `Bound`. The same check applies to [ordinary composition](../bundled/monad/__modu__.cod). Establish correspondence from scoped uses and equations. Spelling, declaration order and equal layouts cannot establish it.

A consistent permutation of independent private binders may work. Changing a repeated use, pack, mode, owner equation, result dependency or checked exit can break the contract. Preserve [public binder names and positions](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#public-binder-names-on-an-action-result) for callers and inference. Keep source spellings for diagnostics.

## Explain a mismatched defining ID

[Issued.cod](../workloads/projects/types/Issued.cod) passes a TypeId to
`first_word`. Suppose its author selects `TypeId as DeclKey` and
`SymbolId as NameKey` and passes the symbol directly. Report at the
offending argument that the parameter expects DeclKey (TypeId) and
received NameKey (SymbolId). Link each role to its canonical declaration
in [Identities.cod](../compiler/Identities.cod) in the reached package
and revision. Use those links to explain the mismatch. They confer no
access or extension rights.

The shared two-word layout cannot authorize a conversion. CoD v0.11.0
[Nominal brands of bits products](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#nominal-brands-of-bits-products)
allows an explicit conversion via the exact UUID backing when the author
intends to change roles. It supplies a copy. It cannot retarget a loan
or establish that the resulting key names a definition. The production
checker still owes the located explanation. The seed's
`incompatible value type` and `wrong target type` establish refusal only.

## Keep scalar domains intact

A [declared result](ControlFlow.md#join-only-delivered-results) supplies context to every delivery. Preserve [numeric conversion rules](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Storage.md#numeric-conversions), exactness, units and nominal identity. The same bits in unrelated brands cannot justify a match.

For [enum cases](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Source.md#typed-enum-domains), resolve members and coverage against the completed subject domain. An alias of an existing code adds no case. Preserve borrow semantics. Give a dynamic assertion that same domain, its backing and the assertion site for failure.

Keep future [fixed-width fractions](https://github.com/e-wrks/cod-lang/blob/main/design/FixedWidthFractions.md) compatible when reviewing syntax, promotion, overload resolution, layout, borrowing, transfer and formatting. Preserve the `//` reservation and `#` line comments. Fraction implementation remains deferred.
