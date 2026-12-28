# From a checked operation to execution

[Decision index](README.md) · [Production commands](Building.md) · [Native C contracts](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/NativeInterop.md)

## Keep HLVM program meaning in the graph and its operations

Apply the [HLVM rule](https://github.com/e-wrks/cod-lang/blob/main/design/README.md#where-an-hlvm-program-gets-its-meaning) to every interpreter of a typed program graph. The graph selects and connects the operations. Their interpreter supplies their meaning. Reject a second language or an extra controller that supplies rules for order, results or failures absent from those two sources.

Ask what would happen if a compatible HLVM executed the graph directly with the same inputs and effects. Trace each observable decision back to a connection or an operation. If a required behavior has no such explanation, raise the missing rule with the domain's designers. Writing the controller in CoD still leaves the rule outside the graph and its vocabulary.

Share storage, implementation code and execution machinery where the behavior stays intact. For example, [two vector guards](Parsing.md#which-statements-enter-the-method) can use the same implementation of `unless`. A grammar interpreter can reuse a choice implementation but must respect [where that choice ends](Parsing.md#group-with-the-selected-vocabulary).

## Preserve the checked choice

A caller selects a reader directly and through a re-export. The two names can designate one definition with the same interpretation. Emission cannot change the argument check or owner merely because one spelling took a longer path. When [two bodies in different worlds](ModuleWorlds.md#reject-global-registration) use the same type UUID, preserve each body's checked operations.

| Operation | Required inputs |
| --- | --- |
| Call | Method fixed by method selection or checked alternatives and operand evidence for method dispatch. Preserve argument and result conventions, effects and cleanup in either case. |
| Symbolic invocation | The symbol contract, handler lookup and the binding requirements for live invocation or replay. |
| Constructor, field or indexed access | Completed shape, placement and target layout, including applicable widths, offsets and tags. |
| Capture | Live binding or saved target with the access, owner and lifetime the use requires. |
| Enum assertion | Checked domain, canonical codes, backing, input representation and failure site. |

Keep these distinctions in the input types. Do not expose the source route or tables that can reconstruct it. Physical numbering and ABI names may be resolved for emission. They cannot select a different method. A missing required input cannot justify a different operation. An optional constructor case that is absent cannot justify a lookup in an empty table.

## Which decisions can wait?

The methods for Letter and Crate can both return constants. Their different prices make the winner of [overload resolution](CoDIR.md#what-does-the-call-still-need) observable without any field reads. [Ahead-of-time preparation](https://github.com/e-wrks/cod-lang/blob/main/design/AheadOfTimeExecutionPreparation.md#responsibilities-and-native-path) must establish coverage of admitted uses, including the permitted dynamic cases.

- When method selection settles a call at compile time, a direct call can preserve its interpretation. Otherwise prepare method dispatch over the checked alternatives. Use the prepared operands at runtime, including the required type, conformance and value evidence. A runtime owner test cannot replace a required static proof.
- A method has one semantic definition. A general implementation and native specializations of it add no overloads. A missing specialization cannot change the source choice. Reuse a body only where the required meaning, calling convention and representation agree.
- Within a method, a still-variable access, conversion or arithmetic operation may need micro-dispatch at runtime. Carry its required evidence through forwarding. The runtime cannot install a new executable interpretation by presenting a value.

Keep [coverage limits](https://github.com/e-wrks/cod-lang/blob/main/design/AheadOfTimeExecutionPreparation.md#analysis-limits-and-concrete-diagnostics) visible at the use. Separate an unproved obligation from a demonstrated mismatch. A body that cannot be prepared must not silently disappear from consideration.

## Crossing the boundary

[Native providers](Native.md) implement the selected interface. Keep provider ABI details separate from semantic selection. Assembly may assign physical numbers, resolve diagnostic sites and partition code. Preserve [source interpretations](ModuleWorlds.md#end-the-distinction-at-world-formation) and [failure destinations](ControlFlow.md) across each boundary. The [build commands](Building.md) differ in how they deliver a successful program.
