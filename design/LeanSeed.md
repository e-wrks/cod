# Translating the production compiler with the Lean seed

[Decision index](README.md) · [Adopted decisions](https://github.com/e-wrks/cod-lang/issues/110#issuecomment-8042522405) · [Build stages](Bootstrap.md)

A maintainer has the [pinned Lean toolchain](../lean-toolchain) and the production compiler's CoD sources. The seed must translate those trusted sources faithfully. Their actual uses drive coverage. The examples below show how to preserve meaning when a form is needed.

## Interleave work on isolated module worlds

In the [declaration cycle](https://github.com/e-wrks/cod-lang/blob/v0.8.4/design/ModuleWorlds.md#declaration-only-cycles), `even` calls `odd` and `odd` calls `even`. Establish both declarations, public aliases and independently available signatures before checking either body. Each world keeps its local state while the other makes progress.

**Share one outer [`runST`](https://github.com/leanprover/lean4/blob/v4.37.1/src/Init/System/ST.lean#L154-L160) for interdependent work. Hide a separate abstract type `X` for local references in each world.** The shared `σ` lets the driver sequence operations. It cannot distinguish two worlds' references.

In this sketch the producer opens each world once. It records the needed signature through `receive` and advances its own pending work. Reading `result` only observes the saved judgment. Repeating either operation cannot restart checking.

```lean
structure Pending (σ : Type) where
  published : Sig
  receive   : Sig → ST σ Unit
  result    : ST σ (Option Bool)

def cycle (arity : Nat) :=
  runST fun σ => do
    let a : Pending σ ← start "even" "odd" 1
    let b ← start "odd" "even" arity
    a.receive b.published
    b.receive a.published
    let okA ← a.result
    let okB ← b.result
    return (okA, okB)
```

In this sketch each body passes one argument. A pending judgment reads as `none`. After both signatures arrive, `cycle 1` gives `(some true, some true)`. With `cycle 2`, only the call inside `even` fails. Returning to a world uses its saved references and [continues the work](CompilerState.md#never-restart-a-pass-from-entry).

In this example the local scope takes a callback of type `∀ {X : Type}, Build σ X → ST σ R`, with `R` fixed outside the scope to `Pending σ`. Keep the representation private. Even if both declarations occupy row zero, a view accepting `X` must reject a read or comparison using another scope's `Y`. Exposing a raw row number or a common type such as `ST.Ref σ Row` as the local reference loses that distinction.

Only [formation](ModuleWorlds.md#end-the-distinction-at-world-formation) receives published contributions. Merge them by declaration identity in the [receiving world](https://github.com/e-wrks/cod-lang/blob/v0.8.4/spec/Modules.md#a-type-in-the-receiving-module-world). Keep local references out of publications. Give checking a read-only view of the established facts. The example leaves the operation names, table layout and scheduling algorithm open.

## Read the expression in its caller's world

Use recursive descent with small parser combinators in Lean. Compose repeated grammar patterns and use a Pratt loop for expression precedence. Read a leading form, then extend it with trailing forms according to their binding powers. Use the fixity of the operator family selected in the [caller’s module world](ModuleWorlds.md#end-the-distinction-at-world-formation).

For [`2 ⊗ 3 + 4`](Parsing.md#group-with-the-selected-vocabulary), `⊗` multiplies. A lower rank than `+` gives 14. A higher rank gives 10. A fixed table keyed only by spelling loses one result. The production frontend uses [pcl](Parsing.md).

Keep the body parser and its saved position private. A consumer holding `finish : Vocabulary → Except String (List Declaration)` can parse the same pending body again with a different rank for `⊗`. Hiding the cursor alone leaves that route open. Neither `runST` nor a function type limits calls to one. Let dependency resolution see the selections and let publication read the declared fixities and completed items it needs. Only the producer [resumes parsing](CompilerState.md#never-restart-a-pass-from-entry).

## Preserve evaluation order in typed operations

Build a small typed intermediate representation from completed selections and layout facts. Pass the [selected operations](Execution.md#preserve-the-checked-choice) to the C emitter in evaluation order. Its input types must exclude the route by which a declaration became visible. Represent a saved target and a live binding distinctly.

Follow the [indexed argument](Construction.md#borrowing-a-row) through a later argument that rebinds the slot, grows the region and writes to the old target.

1. Evaluate the coordinate once and select the target. Carry its owner, offset and layout.
2. Evaluate the later argument. Keep the selection valid through backing movement.
3. The reader sees 23 through the saved reference. A fresh indexed read sees 41. Copying the initial value would give 17.

The concrete data structures remain open. Preparing these operations need not add another whole-program traversal.

## Generate C

Emit C for a host C compiler. Prepare effectful arguments in CoD order before the C call. Leaving both expressions in its argument list would let C choose their order. Preserve CoD arithmetic, layout, storage and calling conventions explicitly. Resolve a managed address only for the [immediate access](Ownership.md#no-early-managed-address).

The translator itself may use Lean's runtime. Generated CoD programs must have no permanent Lean runtime dependency. The [production commands](Building.md#one-compiler-two-entries) keep their initial LLVM bitcode and Clang path.

## Preserve real source locations

Supply real [CoD v0.8.3 source locations](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/BuiltinModules.md#source-locations) from the first use, including the compiler’s own [log origins](Diagnostics.md#which-source-location). Select the site at call binding. A [caller-context default](Calls.md#when-is-a-default-evaluated) uses the requesting call. A definition-context default uses the intrinsic in its declaration. Explicit forwarding preserves the selected value.

Retain original UTF-8 offsets and the selected source's package UUID and logical filename. Number lines from one. Compute the byte column as one plus the distance in bytes from the start of that line. After the prefix `界🚀`, the next character starts at byte column 8. Counting characters would give 3.
