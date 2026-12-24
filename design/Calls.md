# Preparing calls and composing actions

[Decision index](README.md) · [Choosing a method](Checking.md) · [CoD v0.8.3 argument binding](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Calls.md#argument-binding-and-defaults)

## When is a default evaluated?

A logging helper declares `{{ return source_location() }}` for its location. The result must identify the written caller. Replacing it with `{ source_location() }` identifies the intrinsic in the definition. Explicit forwarding preserves the selected location.

Match a label to its formal. After the first out-of-order label require labels for all remaining arguments. Explicit null supplies an argument. A written `-> name` requests the named default and has a source site. Omission can request a default without such a site.

| Phase | What happens once |
| --- | --- |
| Caller | Prepare explicit value arguments in written order. |
| After explicit arguments | Evaluate requested or omitted caller-context defaults in parameter order. They have direct access to the caller's live slots. |
| Callee entry | Initialize parameters in declaration order, evaluating definition-context defaults there. |

Failure skips the remaining work in its phase. Follow the [cleanup obligations](ControlFlow.md) of the reached operations. Preserve the actual owner and access for each loan, including [indexed arguments](Construction.md#borrowing-a-row). Check [forwarded placement](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Calls.md#forwarded-lexical-placement) at its required lifetime.

## Which receiver and which bindings?

Consider a composed rule that selects a supervisor now and runs after the supervisor field changes. If it saved a receiver, it still calls the selected supervisor. A later lookup of that field could give the same Boolean while calling the wrong receiver. Follow the [saved selection or live slot](Ownership.md#live-binding-or-saved-reference) and the [required dynamic bindings](ControlFlow.md#prove-supply-at-the-use) separately.

Keep [function values and receiver-bound functor values](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Calls.md#callable-selection-and-storage) distinct. Assignment requires the matching kind. Callable views require lexical storage even inside compound values. A synchronous `here` body uses its defining activation.

## What does the producer promise?

A [capability contract](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Calls.md#capability-contracts-for-actions) limits what a client can assume. An effect list alone supplies no nominal cap. Check a composed operation's own requirements. Keep invocation owners separate from owners captured at construction. Follow [passability](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Calls.md#passability-at-an-action-parameter) with the operand's actual formal and the same enclosing substitutions.

Look up `·`, `<$>` and `>>=` in the [monad library](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/libraries/Monad.md#capabilities-for-composition). Reserve [`cod/lang`](https://github.com/e-wrks/cod-lang/blob/main/design/ModuleWorlds.md#scope-of-the-bundled-codlang-module) for the language intrinsics it serves.
