# From a finding to a diagnostic

[Decision index](README.md) · [Compiler logging plan](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionFileIO.md#compiler-diagnostics-through-logging)

Compile the [two missing initializers](Parsing.md#recover-in-the-expected-role) with working stderr. Expect two findings in source order, empty stdout and a failed compilation. `cod` skips execution. `cfe` leaves the existing executable intact.

## Select the findings

Collect before reporting. Omit alternatives abandoned by the parser. Preserve later independent errors. Distinguish a proven violation, an unproved obligation and a compiler limitation. Identify the affected use and declarations. Worker completion order cannot reorder the reports.

| Legal source with an advisory | Required report |
| --- | --- |
| [Dotted call that can select a free implementation](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Calls.md#member-selection-and-receiver-access) | Warn by default. The option permits info. Identify the written member, canonical free callable and affected generic receiver. Suggest a rewrite only if it preserves meaning. |
| [Stored field shadowing an ancestor](https://github.com/e-wrks/cod-lang/blob/main/design/DomainLanguageDesign.md#production-diagnostic-for-a-shadowed-stored-field) | Warn once at the child declaration with the nearest hidden declaration. Info and error settings also exist in the plan. Error fails compilation. |

An illegal duplicate field still fails its own check. Suppressing an optional trace cannot change acceptance.

## Which source location?

The compiler's logging origin and the user's diagnostic span belong to different sources. Keep the latter tied to the [actual input revision](CompilerState.md). For a resolved alias show the written spelling and canonical fully qualified name. Follow the [method identity rule](ModuleWorlds.md#explaining-a-selection) in compiler and source-linked runtime errors.

The [fixed source location](https://github.com/e-wrks/cod-lang/blob/main/design/ModuleWorlds.md#building-the-compiler-before-locations-are-available) allowance names the C++ seed and CoD booter. The [Lean seed](LeanSeed.md#preserve-real-source-locations) supplies real locations for the compiler's own logs from the first use. Even the first production compiler must emit actual [locations](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/BuiltinModules.md#source-locations) for client programs. Two calls in different files must show their respective filenames. Check [caller-context defaults](Calls.md#when-is-a-default-evaluated) separately.

## Delivery

Deliver structured findings through the current `@logger`. Install the command logger on borrowed stderr, keep required reports visible even with `--log=off` and restore the previous binding before launching the program. Retain structured evidence for tools.

The command's behavior on a failed diagnostic write or final flush remains [open](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionFileIO.md#first-production-review). Do not infer a decision from the proposed failure policy.
