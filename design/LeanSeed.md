# Translating the production compiler with the Lean seed

[Decision index](README.md) · [Adopted decisions](https://github.com/e-wrks/cod-lang/issues/110#issuecomment-8042522405) · [Build stages](Bootstrap.md)

A maintainer has the [pinned Lean toolchain](../lean-toolchain) and the production compiler's CoD sources. The seed must translate those trusted sources faithfully. Their actual uses drive coverage. The examples below show how to preserve meaning when a form is needed.

## Read a production name and body

[Source](../Seed/Source.lean) uses the same pinned Unicode 18.0.0
[generated data](../Seed/CharacterData.lean) as [pcl](../bundled/pcl/README.md#unicode-data).
Lake needs only the committed Lean module. Read a complete scalar sequence
before testing the 41 [reserved words](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#reserved-words)
in CoD v0.12.1. Do not normalize names. `if界` is one identifier.
[Read](../Seed/Read.lean) keeps symbols and grammatical modes separate.
The first slot of the monad library's symbolic composition family
needs `(func | proc) K` and the corresponding alternatives.

At [adjacent opening braces](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#adjacent-opening-braces)
compare the second token's start with the byte after the first brace.
Preserve a group as a group even if its only statement is a full scope.
[Selection](../Seed/Select.lean) checks the group in its supplying
activation. The [retry caller](../workloads/delivery/Retry.cod)
observes which invocation catches the departure.

## Study the earlier compilers

When extending the Lean seed for generics or another substantial gap, start with the operation a production caller needs. Study the corresponding algorithms in **both** the C++ seed and the CoD booter in `cod-seed`. Reimplement the compatible parts from scratch in idiomatic Lean over the current typed operations. Use the [released contract](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/README.md), the caller and a counterexample to check the result independently. Keep both earlier compilers, their library snapshots and their generated products outside the build.

Take [readonly dictionary lookup](../bundled/containers/dict/__modu__.cod#L24-L27). The [index](../bundled/containers/HashIndex.cod#L225-L242) uses `K` for both the stored key and the search key. They can have different owners. The matching `Entry[K,V]` supplies a readonly loan of its value in the table owner. Matching two unrelated key types merely because both implement `Hashable` would lose the repeated `K` requirement. CoD v0.11.0 also requires [the selected key operations](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Collections.md#selecting-key-operations), including `Eq[K]`.

| Question for this call | Earlier algorithms to examine |
| --- | --- |
| Which parameters can this judgment solve? | Compare [recursive matching and repeated substitutions](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/seed/lang_declarations.hh#L466-L527) with [matching nested applications](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/booter/cod/semantics/GenericTypes.cod#L1048-L1129). Keep each candidate's bindings separate. |
| Which positions share an owner? | Compare [correspondence in callable signatures](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/seed/lang_declarations.hh#L539-L565) with [access and repeated roles](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/booter/cod/semantics/GenericInterfaces.cod#L3851-L3883). Check binder correspondence across positions even when the names differ. |
| How does the backing array represent the entry? | Trace [type defaults](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/seed/lang_declarations.hh#L1925-L1945), [element modes and recursive layout](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/seed/lang_nominal_layouts.hh#L320-L375) and the booter's treatment of modes in the application match above. A pointer to another entry leaves a finite record layout. |

Form one effective definition per identity in the [receiving world](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#a-type-in-the-receiving-module-world). Two aliases see the same contributions there. A contribution in this world must leave an independent importer unchanged. Leave the old [local versus imported choice](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/booter/cod/semantics/GenericBodyChecking.cod#L2877-L2899) out of checking. Consume formed facts without [restarting an earlier pass](CompilerState.md#never-restart-a-pass-from-entry). A declaration identity alone cannot identify a specialization across interpretations. Include the actual type arguments, interpretation and selected evidence wherever they affect the result.

Exercise insertion, growth and lookup through both aliases. Follow [the backing cells](../bundled/containers/Backing.cod) through [index growth](../bundled/containers/HashIndex.cod#L172-L223) and [vector growth](../bundled/containers/vector/__modu__.cod#L77-L150). Keep the live owner and offset across relocation. Check the value or selected target afterwards. The earlier [String conformance gap](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/seed/lang_seed_bodies.hh#L1295-L1301) cannot decide today's [String key](../bundled/containers/interfaces/__modu__.cod#L11-L30).

Use the same approach for checked callbacks, defaults, text, paths, UUIDs and native cleanup as actual uses arise. For example, compare [labelled slot selection](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/seed/lang_seed_bodies.hh#L4926-L4964) with the booter's [call preparation](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/booter/cod/semantics/GenericBodyChecking.cod#L2660-L2696). Check [written evaluation order and delivery](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults) separately. If the operands in source order select formal positions 1, 2, 0, supply saved operands 2, 0, 1 in declaration order. Swapping just two would hide using the same map twice.

### Generic declarations on the parser build

At [55256fc9](https://github.com/e-wrks/cod/tree/55256fc90271eaa158bef5d3a42b07e90710ac3a) with the verified Lean 4.37.1 seed `aa86d1ce`, put one declaration prefixed by `export` in `trial/Types.cod`. In `trial/__main__.cod` write `using "./Types.cod" Entry`, substituting `Vec` or `A` as appropriate. Run `cod-lean . trial/__main__.cod` from the project root. Each left-hand case produced C. Each right-hand edit independently stopped translation with zero C.

| Accepted declaration | Change and first refusal |
| --- | --- |
| `data Entry[K,V] { const ref key:const K, const ref value:const V }` | Replace the second field by `value:V`, or keep both references and add `hash:UInt64`. Both hit [the reference field restriction](https://github.com/e-wrks/cod/blob/55256fc90271eaa158bef5d3a42b07e90710ac3a/Seed/Form.lean#L1048). |
| `array Vec[UInt64]:UInt64` | `array Vec[T][UInt64]:T` stops at the second opening bracket, even without a default or mode choice. `array Vec[T, I = UInt32][I]:T` stops at the comma. The [full mode choice](../bundled/containers/Backing.cod#L1) stops at the opening parenthesis. |
| `type A[T];` | `type A[K,V];` exceeds the single abstract parameter. Separately, after `export type A;` the seed refuses `export const func A.hash() -> UInt64;` because it expects a `const proc` renderer. |

These probes measure declaration admission only. Extend the seed when the parser or a dependency needs the operation. Continue [production parser work](Parsing.md#complete-the-production-parser) without waiting for a general redesign of generics.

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

## Resolve a request before reusing a read

The [revision client](../workloads/revisions/__main__.cod) selects its
sibling through `./Compare.cod`. A later logical selection of the same
file must still diagnose a competing provider. [Main](../Main.lean)
resolves each use before checking the completed publication list. A
relative request stays in the caller's root. A logical file present in
both roots fails at that request with both origins. Neither order nor a
previously completed publication settles it. A probe distinguishes a
missing final directory entry from a dangling link. Follow an existing
link and require a regular file. Propagate metadata errors and reject a
directory before reporting a conflict. Compare the [file client](../workloads/files/README.md#delivery-and-cleanup).

Keep the builtin paths exact. For example, a project
`ordering/Scalar.cod` conflicts with the builtin definition even in a
partial installation. An unrelated `ordering/Report.cod` remains
available. Both `cod/operators` and `cod/operators/__modu__.cod` reach
the same operator catalog. Its special reader requires that resolved
catalog source. The separate `cod/operators/Vocabulary.cod` contributor
uses ordinary source syntax. A relative request from an ordinary
distributed file cannot reach into the builtin package.

This implements the [v0.11.0 conflict rule](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#resolution-and-conflicts)
at requested files in the loose two-root seed. [Builtin facilities](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#builtin-facilities)
can share a directory prefix with ordinary packages. The seed still
lacks [package inventories and replacement](Packages.md#resolve-the-dictionary-before-reading-its-implementation).
It cannot detect unrequested collisions or enforce relative boundaries
between ordinary packages sharing the distribution root. The production
reader has a separate migration.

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

### Bind written operands to a selected signature

In [the reader](../compiler/Inventory.md#build-the-reader-with-labelled-inputs),
`line_start` and `offset` both take a `ByteOffset`. A type check alone
cannot tell whether the subtraction will run backwards. Follow
[v0.11.0 Calls § Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults).

1. [Read](../Seed/Read.lean) each supplied expression with its optional
   label. [Formation](../Seed/Form.lean) keeps the public input names on
   a direct signature. They contribute neither to positional signature
   identity nor to overload ranking.
2. In [selection](../Seed/Select.lean), `bindFixedInputs` takes one
   candidate's parameter names, in declaration order. It returns one
   slot per written argument. Reject unknown names, occupied slots,
   extra inputs and unfilled required slots. A positional input can
   follow an in-position label. Once a label displaces an input,
   every subsequent input needs a label. Check even a sole candidate.
   Probe each operand against its mapped formal. The full visible
   family still supplies the call's symbol requirements.
3. `prepareCall` visits the written operands once, under the selected
   formals and their allocation roles. `inFormalOrder` reorders saved
   values, loans and deferred uses. Each deferred use receives the
   corresponding instantiated formal. A failed operand leaves earlier
   effects intact and skips later operands and the call.

This applies the [earlier compilers' distinction](#study-the-earlier-compilers)
between a written input and its destination to the seed's own signatures.
The [positions check](../workloads/positions/check.sh) calls
`source_position` as `locate`. Three increments select slots 1, 2, 0.
Pass saved positions 2, 0, 1, giving values 3, 1, 2. The observable
line, column and final count are 4, 2, 3. Sorting before the increments
or applying the forward map twice changes the answer.

A written request for the trailing
[source location](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#source-locations)
occupies that slot without supplying an operand. An omitted location
leaves the same default to supply. Order the saved explicit inputs
first, then append that location once. A renamed call still selects
the written call site for the caller default. The definition default
selects the intrinsic's own site. Explicit forwarding preserves the
supplied site. Only this immutable intrinsic has this treatment.
General defaults, labelled receivers and combining labels with supplied
callback bodies remain outside this cut.

`runConstructor` binds the public inputs of the selected constructor.
The reserved destination stays last and is unavailable to the caller.
Both in-place installation and construction use this path. In the UUID
control, `9 -> low, 7 -> high` supplies 7 and 9. Using the arm's private
names, trying to fill the destination or omitting a required word fails
before C output.

At [44906ef0](https://github.com/e-wrks/cod/tree/44906ef08537065b164d76e5ee9092e4b38e2274)
a disposable three-input caller varied each argument across positional,
three known names and a foreign name, with and without a trailing comma.
Including arity controls, 28 of 261 calls produced the expected permutation
and count at both `-O0` and `-O2`. The other 233 emitted no C. A failing
second operand printed only 1 and 2. In a separate call a value saved
as 3 remained 3, a writable loan observed the later increment to 4,
and the callee's write of 29 reached the caller.

### Keep a live reference slot distinct from its selected target

The [file observer](../workloads/files/Read.cod) changes which snapshot
`current` names only when the next load returns. It checks the earlier
selection and its bytes after an I/O failure. The original binding
remains fixed even when the selected object is writable. See CoD v0.11.0
[Storage, Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#binding-access-and-placement).

For an inferred local `ref` with a stored target, carry the original
layout alongside a required slot. Reuse the existing owner-relative
reference operations. The binding accepts only a non-null source with
the same target and owner and sufficient access. A presence arm can
supply that evidence. The slot write follows successful preparation.
A leading `const` keeps a fixed selection instead.

In a nonempty run of [catch clauses](../compiler/Parser.cod), a local
`ref last` can advance without redirecting the first clause. In
`observe(last, read_after(edit, read))`, prepare the first loan
before either callback runs. If the supplied edit rebinds `last`,
a fresh read sees the new clause and `observe` still sees the first
one. Capturing a prepared loan for both would hide the edit. Reading
the live slot for both would lose the earlier argument.

This covers inferred local references to targets with a stored
identity. Explicitly typed reference declarations, rebinding scalar
cells, and declaring a local inside an ordinary loop remain separate.

The [empty-call observer](../workloads/projects/Read.cod) names one
diagnostic line and appends it once for each call missing its close.
For an inferred local `const ref close = "..."`, [selection](../Seed/Select.lean)
uses the same readonly String loan as a literal argument. The [static
literal owner](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/RegionalOwnership.md#static-literal-owner)
survives callbacks and supplies no allocation authority. Binding
the literal does not copy it into the observer's region. The
[decoded text](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#numeric-inference-and-text-literals)
retains its full byte length through interior zeros. This covers the
literal itself. A grouped producer, array literal, text rebinding and
general static-owner result annotations remain separate.

### Bind the selected revision once

In [check_origin](../workloads/projects/Read.cod),
`const ref body = provider.revision` selects the same readonly revision for the spelling
and the line lookup. Reuse [field selection](../Seed/Select.lean) at the
initializer. Its loan carries the declared layout, the actual owner,
effective access through that path and the selected offset. The ordinary
local binding then fixes the selection or gives the local its own slot.
See CoD v0.11.0 [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#binding-access-and-placement).

A mutable field exposes the distinction. Select it into both a fixed
reference and a rebindable one, redirect the field and grow the owner.
Both locals still reach the earlier record. A write through the fixed
reference changes that record when access permits it. Rebinding the
other local changes neither the field nor the fixed selection.

The same path includes embedded records and fixed view components,
including those in an active installation. Selection still requires
the active symbol and observes its owner roles. A nullable edge needs
a separate presence check. This does not add scalar field loans to
inferred initializers or expand the set of supported applications.

### Select a readonly record input

[Score](../workloads/worlds/Score.cod) accepts either the whole document
or a revision. In [lookup](../workloads/booter/README.md#direct-lookup-with-both-heads)
the distinguishing operand can be `provider.revision` before the caller
gives it a name. See CoD v0.11.0 [Overload resolution](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#overload-resolution)
and [Member selection and receiver access](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#member-selection-and-receiver-access).

For two free heads of equal arity, a position with distinct plain
readonly record types establishes disjoint inputs. Compare resolved
identities. Aliases for one type give no distinction. Two declarations
with identical fields can still be distinct. During selection, inspect
a named binding or a field declared on a named record. A known mismatch
eliminates that candidate. A different kind of formal gives no evidence
in this comparison. For example, the second input separates a pair of
Runes from both `visit(record, callback)` overloads. Requiring all three
first inputs to be records would lose the distinction between the other
two heads.

Looking up a binding here must neither capture it nor load a field.
A previous operand may still redirect the field. A later operand must
leave the earlier prepared selection intact. The ordinary call path
prepares each operand once, checks access and owner, and keeps incoming
requirements from every visible sibling. This step supplies no ordering
between overlapping candidates and no new inference from literals,
result types or record applications.

### Distinguish a line table from an index

The [staged pcl edit](BooterAssessment.md#change-a-library-on-both-sides)
uses `source_position(lines, low, offset)` to find a line start, then
`source_position(line_index, lines[line_index], offset)` to format
the answer. Both calls have three inputs. The first takes a readonly
`SourceLines` array. The other takes its `UInt64` index. See CoD
v0.11.0 [Calls § Overload resolution](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#overload-resolution).

Formation admits these disjoint inputs. Selection uses the existing
type of a named operand, including a grouped name, to exclude only
known mismatches. It never reads the table or computes an index to
choose a head. Ordinary argument preparation still checks the actual
array type and owner. In either declaration order, a different array
with the same axes failed there. A branded offset and an untyped
literal supply no evidence for the unbranded index. The seed has no
new numeric conversion or rule for ordering competing array types.

### Pass a readonly entry operand to the project reader

[The billing client](../workloads/projects/Read.cod) receives
`entry:const CString in T` and supplies it to a `const String in T`
input for both reads. The [reader](../compiler/Project.cod) still
takes the project root, relative entry and bundled root separately.
CoD v0.11.0 [Immutable text](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/String.md#immutable-text)
allows this widening. It preserves the original owner and byte count.

[Formation](../Seed/Form.lean) keeps the two intrinsic types distinct
on readonly parameters. [Selection](../Seed/Select.lean) checks a
literal at the receiving type after [escape decoding](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#numeric-inference-and-text-literals).
Both `"a\0b"` and `"a\u{0}b"` can supply String but fail at a
CString input. `"a\\0b"` contains a backslash and a digit and can
supply both. A String binding initialized from a NUL-free literal
still cannot directly supply CString. The seed implements no general
runtime refinement check here.

For overloaded procedures and methods, a NUL-free literal can supply
either readonly text input. A choice between literals must qualify on
both branches, including a branch skipped at execution. When both
inputs compete for that literal use, the seed refuses the call. This
subset does not settle general [member selection and receiver access](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#member-selection-and-receiver-access).
A bound value keeps its known type for this comparison.

For a bound CString, [the builder](../workloads/builder/Message.cod)
can accept a String or another builder. Only String fits the text.
The same directional check applies to [a writer requirement](../workloads/output/Field.cod)
after selection. Requiring exact type identity again at that send would
reject the selected input. The original loan keeps its backing and owner.
The implementation of the requirement still has to match it exactly.

If both text inputs fit a known CString, the seed selects CString only
in the simple nonthrowing shapes with the same callable kind and matching
owner positions. A free procedure has just the input owner. A writer
method also has a distinct allocating receiver owner. Different demands
or additional roles exceed this comparison. Every visible sibling still
contributes its symbol requirements, even when a different body runs.

The project client uses [a literal operand](../workloads/projects/__main__.cod).
The [launch client](../workloads/launch/__main__.cod) supplies a host argument
to the same reader.

### Read the host vector before the first initializer

A [dependency](../workloads/launch/Read.cod) compares the first and last
argument, checks an empty element and two copies of `账单`, and prints
the count. The entry passes the relative filename at index one to the
billing reader, with project and bundled roots still explicit.
[CoD v0.11.0 Host modules](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#host-modules)
distinguishes the host vector of this executable from the written selector
used at index zero for a source launch. Neither the translator's arguments
nor a reconstructed source path supply this executable's program spelling.

[Resolution](../Main.lean) adds the global to the installed builtin
`os/__modu__.cod`. The [ordinary selection](../Seed/Form.lean) survives
renaming and forwarding. A local binding can shadow it. At an actual
read, [selection](../Seed/Select.lean) requires a procedure context,
including in supplied bodies. A function can relay another caller's
callback, but a locally authored callback may receive a null context.
An unrelated callback input cannot make the function eligible. A
function can still receive an argument as an ordinary readonly loan.

The [C host adapter](../Seed/Runtime.lean) copies the vector and its
UTF-8 bytes into one private launch owner. Borrowing native strings could
avoid the copy but would require another way to read lengths, bounds and
bytes. Copying lets ordinary indexed access check the count and follow a
required edge. Reservations can move the backing. Only owner-relative
offsets survive between copies. The launcher rejects malformed UTF-8 or
an allocation failure before entering the first initializer and releases
even a partially filled owner.

[Generated startup](../Seed/Emit.lean) lends the completed vector through
one fixed field on the existing invocation context. It requires no dynamic
symbol. All elements share this owner, distinct from a literal image and a
caller's frame. No write or allocation right follows. The launcher releases
the owner after `start` and its cleanup return, including failure. Without
a selected read the generated program retains its previous entry and
does no argument preparation. This is a private seed representation.
It promises no native trailing zero.

### Return a signed status through cleanup

[Diagnostic delivery](Diagnostics.md#delivery) needs the caller of
`command_status()` to receive an `Int32` only after required cleanup.
The [launch observer](../workloads/launch/Read.cod) registers the report
length before reading either billing project and returns zero on success.
Its entry checks the received value. An assertion failure during a read
still runs the observer. This measures the report buffer and does not
write or flush a command diagnostic stream.

Use the ordinary [private result slot](#keep-constructor-findings-through-a-product-return)
for this scalar. A return prepares the bits once. Changing the source
during cleanup cannot change the prepared status. A failure escaping
cleanup prevents the caller from using it. Keep nonlocal status delivery
unavailable. See CoD v0.11.0 [Deferred failures and return state](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#deferred-failures-and-return-state).

An unbound `Int32` denotes the signed type. A selected or local type
with this spelling keeps its own identity. Read an adjacent sign at a
numeral operand and check the mathematical integer before constructing
the signed value, including −2147483648. See [Numeric inference and text literals](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#numeric-inference-and-text-literals).
The trusted caller uses typed and contextual decimals, scalar storage,
value arguments, results and selected equality. Select `(==)` explicitly
for the status comparison using `!=`. A caller that keeps the earlier
`inspect(argv[1])` statement still runs the call and its cleanup,
discarding the successful scalar result under [Normal tails in a void context](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context).
Signed arithmetic and general conversions remain outside this path.

### Store the checked status beside its expression

The checker needs both the returned `Int32` and its located expression.
Only keeping the syntax would leave the next consumer to decode a
literal again. A `StatusTest` has a different source for its value.
It refers to a preceding call whose status becomes available at runtime.

At [8105a254](https://github.com/e-wrks/cod/tree/8105a254dcd4b50f47b4686636bcd6c421d2be47)
the [record layout](../Seed/Form.lean) gives an unbound `Int32` a
four-byte signed field. A local declaration can hide that spelling
even before its layout is complete. The [stored example](../workloads/positions/check.sh)
puts the field after a required reference, at byte 4 or 8 according
to the actual owner. The [runtime](../Seed/Runtime.lean) copies just
four bytes at the immediate access.

Follow CoD v0.12.1 [Numeric inference and text literals](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#numeric-inference-and-text-literals)
and [Numeric conversions](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#numeric-conversions).
For a bare literal, `-2147483648` fits while `2147483648` fails during
translation. For `measured(n):Int32` the [emitter](../Seed/Emit.lean)
evaluates the call once, checks the full `UInt64` against `INT32_MAX`,
then converts. Truncating first would make `4294967360` appear to be
64. The failed conversion reports `InexactError` at the annotation,
runs the deferred write and withholds the result. This covers the
trusted caller's failure path. General exception dispatch, signed
arithmetic and other narrowing conversions are separate.

### Write the command status in a synchronous callback

A diagnostic caller starts with `val status <- 55:Int32`. In
`during() { status <- command_status() }` the writer must reach that
activation’s live local. Saving the value 55 in the callback would lose
the write on return. See CoD v0.11.0 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#direct-lexical-access).

Select the signed slot in [prepareObserver](../Seed/Select.lean).
The [emitter](../Seed/Emit.lean) lends the address of the automatic
`int32_t` local for the synchronous call. A nested callback passes the
same slot on. No managed address is saved. This adds no callback input
or result mode, and does not make an immutable value writable.

The [nested caller](../workloads/positions/check.sh) prepares 74 and
then overwrites its local in cleanup. Its caller still receives 74.
When the inner procedure prepares 74 but its own cleanup fails, the
assignment never commits. The outer cleanup prints 55 once. This uses
the existing [scalar return path](#return-a-signed-status-through-cleanup).
At `44906ef0` the supplying procedure could declare `throws IOException`
and its caller could catch the failure. Moving that catch around the
supplying call itself failed selection.

### Catch a checked callback at its destination

The [delivery caller](../workloads/delivery/README.md#which-invocation-retries)
passes a write through a forwarding procedure. CoD v0.11.0
[Incoming bindings and checked departures](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#incoming-bindings-and-checked-departures)
and [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#direct-lexical-access)
give the two bodies different destinations. As in
[`retry_once`](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/CallableStorageAndHereAccess.md#single-brace-bodies-for-a-here-callable),
a full invocation can fail back to the receiver. A group can leave
directly for the supplier's handler. Catching every I/O failure at the
nearest receiver would repeat a write on the grouped path.

The earlier C++ [signature reader](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/seed/lang_declarations.hh#L455-L464)
separates the callback's checked type from the enclosing one. Its
[transfer path](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/seed/lang_llvm.hh#L3135)
and the booter's [completion checks](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/booter/cod/semantics/CompletionChecking.cod#L1352-L1373)
also distinguish a protected destination from a departure that escapes.
Here [formation](../Seed/Form.lean) checks the selected `IOException`
identity at each written clause. The seed can then keep the callback
permission on `HereContract` through instantiation and forwarding.
A checked input cannot be forwarded into an unchecked slot.

[Preparation](../Seed/Select.lean) assigns an I/O exit to each invocation.
A full body needs the callback permission to propagate. A group records
whether any checked call escapes to its supplier. That fact can require
a handler at the supplying call even when the relay itself declares no
checked failure. Acquisition and flush still belong to the receiver.

[Emission](../Seed/Emit.lean) targets a grouped failure at the live
supplier only on its first escape. A nested group can belong to a full
callback activation. Forwarding preserves the chosen destination.
A catch requires an I/O failure with either no target yet or this very
activation as its target. Test that before finishing the frame, release
intervening scopes, then enter the handler. An outward return or an
assertion bypasses it. This covers the seed's existing I/O category,
supported try blocks and callback result modes. General exception
objects, checked functions and nested handlers remain outside this cut.

### Keep a pointer local to one callback

[Positional payloads](../compiler/Inventory.md#keep-a-doclet-through-one-list-item)
need a nullable doclet while reading the following type. Previously
`payload_position` took the reader through another call solely to
declare that pointer. At [f670317b](https://github.com/e-wrks/cod/tree/f670317b49cc11a355e77c4976b4b3919cbcc15d)
the full body supplied to `comma_list` declares it where the field is made.
A single slot carried across the whole list could accidentally reuse the
preceding doclet when the next field has none.

CoD v0.11.0 [Incoming bindings and checked departures](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#incoming-bindings-and-checked-departures),
[Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#binding-access-and-placement)
and [Stored fields](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#stored-fields)
separate the local slot from the target it selects. The historical
[C++ binding check](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/seed/lang_seed_bodies.hh#L8870-L8923)
and [booter operand check](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/booter/cod/semantics/OperandChecking.cod#L5190-L5222)
both check the initializer's owner before making the name available.
The present seed already does this for ordinary local pointers.

[Read](../Seed/Read.lean) reads a full supplied block as a group, then
checks its commands with `restrictedStatement`. Admit the existing
`.pointer` command there for `.observer`, including branches and presence
arms. The restrictions on grouped suppliers, loops and deferred bodies
are unchanged. [Select](../Seed/Select.lean) uses `localType`,
`placementOwner` and `linkSource` to check the target, owner and access
before binding a fresh slot in that block. [Emit](../Seed/Emit.lean)
gives the slot an automatic `Ref` in each invocation. Constructing
`PositionalField` saves the selected offset in the same syntax owner.
The field never needs the callback's slot or a saved managed address.

In disposable variants the branch and presence arms could clear and
restore the selection. Using a branch name after its arm or `doc` after
the supplier failed before C. Both initializing and rebinding with
`null in I` failed the owner check. Moving the declaration into a
single-brace supplier, an explicit full loop or a deferred body also
produced zero C. These last three are seed coverage limits.

### Pass a span to a callback by value

[Formation](../compiler/Formation.cod) calls `bundle(site)` after a
successful unit request. The callback needs the first selected span.
CoD v0.11.0 [Bits payloads](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#bits-payloads)
uses this very product as an example. [Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults)
requires a snapshot at the actual's evaluation. A later argument can
overwrite both offsets before the body starts.

At the historical pin, the [C++ preparation](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/seed/lang_seed_bodies.hh#L1120-L1139)
keeps value offers out of the loan owner list. The [CoD booter](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/booter/cod/object/HereObjectPlan.cod#L165-L205)
distinguishes a written operand from the formal order. The current
seed already prepares positional inputs in written order. The missing
operation was to take an ordinary value input through that path.

- [Form](../Seed/Form.lean) resolves ordinary and callback value inputs
  through `bitsInput`. It admits the existing scalars and flat products
  of words, branded words and enum tags.
- [Select](../Seed/Select.lean) compares the actual value types when
  forwarding. A loan still needs a matching target, owner and access.
  At invocation, `readProduct` loads the selected fields into a value
  before preparing the next actual. Capturing an earlier by-value
  binding can reuse that fixed value.
- [Emit](../Seed/Emit.lean) defines each product before the callback
  input union. Only the C types used by emitted contracts and bodies
  need value members. This includes a contract a procedure only
  forwards. The C initializer uses prepared operands. The callback
  takes the product directly from that member.

At [f4fea344](https://github.com/e-wrks/cod/tree/f4fea344791f309b0221a4a2efb8f51a77b20149)
a disposable `visit(target, change(target), target)` sent [7,9), 31
and [17,19) at both `-O0` and `-O2`. With a readonly loan first, the
first input also saw [17,19). Direct, forwarded, captured and renamed
inputs worked. A same-shaped foreign record, a loan in place of a
value and different word brands stopped translation before C. An
unrelated six-word product had its definition and no callback union
member. This covers synchronous inputs. Callback results and general
nested products have separate requirements.

### Terminate only after preparing the status

The [dependency example](../workloads/projects/types/RequireOperand.cod)
selects the installed `os.exit` under [Host modules](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#host-modules),
CoD v0.11.0. The [independent run](../workloads/positions/check.sh)
appends a publication for `require_operand` and selects it from the
entry. The dependency itself calls the procedure. Absence terminates
the process with status 64 before the entry body. An empty argument
satisfies the check.

Resolve the ordinary name before admitting the builtin call, including
through a rename or forwarding file. Keep this operation distinct from
a local procedure named `exit` and from a symbolic return to a supplier.
[Selection](../Seed/Select.lean) prepares one `Int32` argument in a
procedure. A failing preparation still takes the ordinary departure
path, including cleanup and any enclosing handler. Only successful
preparation reaches the terminating operation. There is no normal
continuation even in a callable with a result.

[Emission](../Seed/Emit.lean) invokes C `exit` directly. An explicit
`exit(0)` skips the caller's registered work just as `exit(74)` does.
A normal return of zero runs it. This is why the [command](Diagnostics.md#delivery)
must finish its own cleanup before returning a status to its entry.
The trusted path does not implement diagnostic stream delivery, module
defers or a public command interface.

### Deliver a file request once

[Discovery.deliver](../compiler/Discovery.cod) consumes the recorded
outcome. Only `Available` sends entries to formation. `FailedProvider`
already contributes to the dependency path and returns without a second
finding. A cycle, missing file or unanswered presence probe needs its
own diagnosis. Adding an outcome must prompt the author to handle it here.

CoD v0.11.0 [Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control)
evaluates the subject once. Statement and expression cases resolve short
names against that enum's own member table. The statement switch uses
the prepared scalar and the existing arm and exit handling. An arm
with a predicate requires a final wildcard in this subset.

In the statement case in [match_word](../bundled/pcl/ByteInput.cod),
`following(value)` decides whether a decoded scalar blocks the match.
Removing that expression leaves a [bare bar](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/DomainLanguageDesign.md#case-expressions-and-branch-local-variables).
Every decoded scalar then enters the arm, including the space after
`let` in the [record reader](../workloads/bytes/README.md). The sum and
enum statement reader gives this form the same unconditional operation
as an arm with no bar. Once the predicate starts, it must be complete.
The [production reader](../workloads/projects/README.md#keep-the-byte-readers-guard-with-its-case-arm)
also retains the written bar for source consumers. The seed's separate
nullable and expression cases do not yet accept that punctuation.

In [read_statement](../compiler/Parser.cod), two expression boundaries
need a different host. The final `_ -> site` keeps every other boundary,
including future members. An enum expression prepares one subject and
checks the wildcard result against the same result type as the named
arms. Only the selected body runs, with the surrounding departure path.
A sole wildcard also works. The seed requires a wildcard to be last
and does not yet read expression guards.

[Typed enum domains](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#typed-enum-domains)
counts canonical values for coverage. The seed accepts one to 256
distinct labels with consecutive implicit UInt8 codes from zero. Only
in that subset does covering each index cover each value. Explicit
codes and member aliases remain outside it.

### Identify a registered diagnosis

After restoring its session, the [bundle visitor](../workloads/bundles/README.md#distinguish-two-identical-registrations)
can still distinguish two diagnoses with identical contents. The argument
and both saved references name records in P. CoD v0.10.0
[Reference identity](https://github.com/e-wrks/cod-lang/blob/v0.10.0/spec/Source.md#reference-identity)
requires proof of one actual owner before comparing targets. An unrelated
owner can have the same numeric offset. A writable and a readonly path to
one target still compare equal, independently of allocation authority.

Prepare the two stored references once, in order. For example, the
right operand can replace the left field and grow its region. The first
selection keeps its relative offset. Require the same concrete, nonempty
plain record type for this comparison. A record and its first embedded
field could start at the same byte, but the same record type cannot
nest inline inside itself. Within one managed region the selected
offsets distinguish those targets without reading any payload.

The seed accepts required record references here and named arrays
[in the outline observer](#compare-the-arrays-kept-by-an-outline). Nullable operands,
mixed types, independent scalar places, applied records and comparisons
of owner names remain outside this cut. An owner test can establish a
new branch fact in the language. The seed requires sharing to be known
already and rejects an unproved comparison at the operator.

### Compare the arrays kept by an outline

[Read.cod](../workloads/sources/Read.cod#L57-L85) checks both
`outline.source is source` and `outline.lines is lines` after releasing
the parse run. Supplying a byte-for-byte copy or building the line
index again preserves every declaration span and line start. Either
change loses a selected target.

[Selection](../Seed/Select.lean#L2385-L2407) keeps each required loan's actual
layout. A stored reference keeps a target link, but a record lookup
on that link cannot recover a named array layout. Select the left
target before evaluating the right. A later call can move the backing
and rebind the original field. Its old offset remains the left operand.
Only compare after proving that both selected targets have one actual
owner, as required by CoD v0.11.0 [Reference identity](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#reference-identity).

The seed additionally requires the same nominal type. `SourceBytes`
aliases `Bytes`. A separately declared array with identical axes and
elements fails this restriction. [Reservation](../Seed/Runtime.lean)
gives even a zero-length array its own eight-byte header. Under those
conditions two array offsets in the owner coincide exactly when the
targets do. `same_target` accepts two already prepared references. No
effect depends on C argument order. The helper also lets the
[bundle client](../workloads/bundles/Snapshots.cod) compare
`saved is saved` under strict GCC warnings, which previously rejected
the direct comparison of the same C expression.

In a disposable caller `box.selected is switch(box, y)`, the right
operand saved the old selection, grew its owner, rebound the field
and returned the saved loan. The comparison was true and the field
then selected `y`. This held at both owner widths with the ordinary
allocator and in a separate copy forcing every growth to move. Two
fresh empty arrays and two equal three-byte arrays compared distinct.
Independent owner parameters, two different live owners, unrelated
array declarations with matching shapes and a nullable input each
stopped translation with zero C.

The [earlier C++ seed](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/seed/lang_seed_bodies.hh#L10117-L10147)
prepared borrowed operands in order. The [old booter](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/booter/cod/semantics/OperandChecking.cod#L37825-L37837)
examined regional loan owners but could fold a mismatch to a constant.
Here a mismatch or insufficient evidence must stop translation.
Nullable targets and new owner equality facts remain open.

### Distinguish two images and recognize one borrowed slot

The same owner can have several [source location images](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#source-locations).
In a loose file bind `const ref a = source_location()` on line 7 and
`const ref b = source_location()` on line 8. Different immutable lines
require distinct containing records here. Both embedded UUIDs have
offset 8 and equal contents. At `c2367140` comparing offsets alone made
`a.pkg_uuid is not b.pkg_uuid` fail. Passing those two fields to
`same(a:const UUID in O, b:const UUID in O)` with one shared owner
and body `return a is b` also gave the wrong answer.

[Emission](../Seed/Emit.lean) preserves the stable base of each image
through projection and forwarding. A product field lent from a lexical
view has a stable automatic base for the synchronous call. A writable
loan also takes a temporary controller for writes. Comparing controllers
would make two writable loans to `p.point` appear different. Keeping
the base only on readonly loans would lose identity between writable
and readonly paths. Neither loan may escape this slot.

After the static owner check, [same_target](../Seed/Runtime.lean)
compares the stable base and offset. A managed reference always leaves
that base null, so moving a region does not change the answer.
At `dd758f6b` both UUID comparisons passed at `-O0` and `-O2`.
Two loans of one point agreed with either input writable, both writable
and both readonly, directly and through another call. A write of 19
through either writable input was visible through the other.

### Keep the record when a loop binding ends

[Revision.copy_sites](../compiler/Revision.cod) copies private access
sites while the provider world is still live. Each iteration needs one
new binding for the copy. Under CoD v0.11.0 [Loop body scope](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Iteration.md#loop-body-scope)
the ordinary loop body shares the enclosing scope. The receiving arm
uses `{{ ... }}` to give the binding its own lifetime.

The [seed reader](../Seed/Read.lean) admits explicit record placement,
a presence case and reference assignments in that scope. A present
tail can link the new record. The first record instead becomes the
head. The record and its two byte arrays are allocated in the read
owner S. When the iteration ends, `copy` goes out of scope but the list
still refers to that record. The next iteration can extend it.

[Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#binding-access-and-placement)
keeps the fixed binding separate from the record's writable access.
The ordinary owner checks refuse to link an iteration-local record
into S. The [edit](../workloads/positions/check.sh) moves all three
allocations into `here` to exercise this refusal at the head assignment.
Omitting placement and returning directly from this explicit loop
scope remain outside the seed subset.

### Preserve scalar field access

The [quota reader](../workloads/rules/Fields.cod) initializes
`const maximum:UInt64` and `permitted:const bool` when it prepares the
action. Both can be read. Even a writable receiver cannot overwrite
either. CoD v0.8.9 [stored fields](https://github.com/e-wrks/cod-lang/blob/v0.8.9/spec/Storage.md#stored-fields)
distinguish an inline payload from a binding to a target. See also
[independent binding and target qualifiers](https://github.com/e-wrks/cod-lang/blob/v0.8.9/design/RegionalOwnership.md#independent-binding-and-target-qualifiers).

The [production outline](../workloads/declarations/README.md#discover-requests-before-dependency-lookup)
retains each written position. For a scalar field the seed needs one
effective permission. [Form](../Seed/Form.lean) carries it with the
element kind without changing the field's offset. [Select](../Seed/Select.lean)
intersects it with the containing path when deriving a place for a
store or a writable alias. A plain embedded product still has the
permissions of its own fields. Initialization writes each field once.
Reading a scalar into a fresh local gives that local its own access.
On a reference field, fixing the binding still permits writes through
a writable target and a writable path.

The seed still declines qualifiers on an embedded product as a whole.

### Replace a product through a live reference

[Issued](../workloads/projects/types/Issued.cod) updates the existing
TypeId with `key <- typed`. The binding stays fixed. A caller can
also write `h.focus <- change(h, other)`. If the call redirects
`h.focus`, writing through the new binding would corrupt `other`.

For a statement transfer, keep the selected loan and its access.
A required reference field contributes its current target before
the call. An embedded product uses its existing location. The
present arm of a pointer case already holds the target selected by
that case. In each path retain the owner and relative offset across
backing movement. Prepare one value of the destination's nominal type
before projecting its fields into that loan. For example, in the
[files caller](../workloads/files/Read.cod) adapted to receive a UUID,
`saved <- finish_read(path)` must leave both original words intact if
the read fails before delivery.

This seed path requires a writable target with writable scalar fields
supported by `RecordShape.scalarStorage?`. It excludes fixed payload
fields, unchecked nullable targets and whole region holders. It does
not add a transfer expression result or user-defined transfer overloads.

In [Issued.cod](../workloads/projects/types/Issued.cod), `typed.low <- typed.high`
writes one scalar field of a local `val`. Reading `typed` as an operand
would project a copy. Select its automatic slot and field index first,
check the field permission retained by `RecordShape.place`, then store
the prepared value there. A fixed `high` field in a copied product stays
readable and cannot be written individually, even beside a writable
`low`. This applies to a local in the routine or a nested full scope.
Captured products and writes through nested automatic fields are still
unsupported. The older whole-slot assignment can replace a local
product containing fixed fields. Its acceptance establishes no permission
to write those fields individually. See
CoD v0.11.0 [Selecting the operation](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Transfer.md#selecting-the-operation)
and [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#binding-access-and-placement).

### Lend a scalar field before a later argument grows its owner

[Flags.cod](../workloads/projects/writers/Flags.cod) passes a flag and a
word, then calls `grow` in the same region and finally supplies the record
itself. The two field loans and the record must agree on one actual owner.
Using the current call frame for the fields would fail this check. Saving
addresses in the region would leave them stale after movement. Passing
copies would lose both edits made through the nested callbacks.

At each argument [select the place](../Seed/Select.lean) once. The
record and field both restrict its access. Keep the actual owner for
the ordinary owner and allocation checks. Add the field offset to the
managed reference before preparing the next argument. On each use
[resolve the reference](../Seed/Emit.lean) against its current backing.
The pointer field before the flag makes the flag and word offsets 8
and 16 with 32-bit edges, 16 and 24 with 64-bit edges. The movement
comparison relocates the backing on the sibling allocation at both
widths. Adjacent fields must retain their original values.

The formal can further restrict access. Carry this permission through
forwarding and callback capture, including a readonly explicit `ref`
to a word or a branded word. Boolean and enum slots already carry that
distinction. The loan needs the exact scalar type even when an independent
value could widen. See CoD v0.9.0 [Stored fields](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Storage.md#stored-fields)
and [Numeric conversions](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Storage.md#numeric-conversions).

### Lend a local from its declaring full scope

[Scoped.cod](../workloads/projects/writers/Scoped.cod) passes a word to
`increment`. Its `owner O` grants allocation in the actual owner. The
helper constructs a row there and writes 21 through the loan. Moving
the word inside `{{ ... }}` used to leave the seed without backing for
that call. Reusing the surrounding routine's owner would also accept a
pair of words from distinct full scopes for one repeated binder. See
CoD v0.9.0 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Calls.md#direct-lexical-access)
and [Specificity of input owner equalities](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Calls.md#specificity-of-input-owner-equalities).

[Selection](../Seed/Select.lean) gives each full scope its own identity.
A grouping callback can receive the only scalar slot in that scope
through a case arm. Pass the declaration fact back through each grouping
supplier. Keep the owner for equality checks and relay its controller
through each observer's allocator captures. A capture index is local to
that observer. Allocating in the innermost observer would still give 21
but lose the row at the wrong exit.

A full callback can also use an earlier slot through a nested grouping
callback. In `take(empty(second))`, the nullable result needs the
controller even when its offset is zero. The immediate supplier may own
neither that controller nor the one in the next call on `inner`. Relay
each through the supplier chain until the controller is declared in
the executing function.

The same relay applies to an owned region. In [Scoped.cod](../workloads/projects/writers/Scoped.cod)
the outer procedure owns `store`. The nested supplier can read
`store.root.n` through its captured reference. The result of
`empty(store.root.n)` is null, so `take` needs the actual controller for
that region too. Emitting a use of the declaring function's C variable
inside the callback would leave it out of scope. Capture the controller
through each intervening supplier when allocation needs it. Independent
regions with the same schema still have distinct controllers.

In [check_conflict](../workloads/projects/Read.cod) a visitor asks
`case declared_in(doc.texts, request.access) of { ... }` for each
request. Evaluate the subject once before choosing an arm, as required
by [CoD v0.10.0 Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.10.0/spec/Source.md#case-heads-and-control).
[Selection](../Seed/Select.lean) prepares the same stored reference as
for a pointer initializer. Test that receipt for presence and bind its
target only in the present arm. Keep the returned owner for
`provider is row.provider` and check the arm's requested access.
Reevaluating a call in the present arm could repeat a write or select a
different target. This covers the existing null and present cases in
statements and value expressions. It adds no general pattern matching
or target inference for a bare null.

[Check.acquire](../workloads/declarations/Check.cod) uses
`where [tree -> W]` to keep the source bytes with its document, then
checks an expected item `in run` during a visit. An owning declaration
identifies the region for placement. An ordinary use lends its root.
A loan into the region does not make the loan's name an owner argument.
The seed admits direct region bindings at callable scope and in an
[explicit full scope](#release-the-run-in-its-declaring-full-scope).
Temporary identities span the callable and its observers.
Owner parameters still need the corresponding grant for allocation.
Forwarded lexical placement through `there` remains separate.
[CoD v0.9.0 declaration and call clauses](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Calls.md#declaration-and-call-clauses)

An explicit `here` can require backing even if there are no scalar locals.
In the module reader, checking a default group needs a table in the
full callback's own scope while the finished diagnostic bundle belongs
to the caller's P. Using P for both would retain scratch with the result.
[Scoped.cod](../workloads/projects/writers/Scoped.cod) isolates that
distinction with `take(null in here)` in a full callback and through two
grouping callbacks. Select the nearest full scope, or the defining
callable when there is no inner scope. Record the need for backing
during placement selection and relay it through grouping callbacks as
for a received slot. A new full callback starts its own scope. A loan
prepared there cannot satisfy a result promised in P.
[CoD v0.9.0 owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Storage.md#owner-qualified-construction)

[Emission](../Seed/Emit.lean) uses the invocation frame for a full callback.
A nested full block with scalar slots or an explicit placement in its
own scope gets an independent controller.
Restore its installations before releasing that controller on fallthrough,
departure or failure. A caught departure unwinds only to its handler.
The callable's own installations remain live for its deferred work.

Recording that need during selection avoids a separate walk and any
assumption about how a slot will be used. In the earlier [slot
comparison](https://github.com/e-wrks/cod/pull/643) on the fixed 81-file reader
this required three extra controllers and used four existing
callback frames. Giving every full body a new controller required 78.
Both had the same allocation counts and peaks. The seed still rejects
a `var` declaration directly inside an explicit full scope. Capturing
an alias declared earlier is a separate operation.

### Release the run in its declaring full scope

In [outline](../workloads/sources/Read.cod#L57-L86) the source, line
index and outline must outlive the parser session. Only the present
arm needs a run. In its `{{ ... }}` block, `fresh_run` returns an owned
region. The block must drain that region while its controller is live,
even when no other local needs backing. Attaching it to the procedure
frame would leave a pointer to a controller whose C lifetime ends at
the closing braces.

[Selection](../Seed/Select.lean) keeps the fresh owner distinct from
the frame responsible for releasing it. `localHome` requests that frame
at the declaration and `receiveRegion` carries it to
[emission](../Seed/Emit.lean). Only a successful call attaches the
received controller. Construction still uses `beginRegion` in the
factory's own frame. Each visit enters a fresh block frame. Its existing
cleanup runs on normal exit and before an enclosing catch resumes.
See CoD v0.11.0 [Loop body scope](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Iteration.md#loop-body-scope)
and [Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#deferred-registration-and-execution).

The earlier [C++ binding](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/seed/lang_seed_bodies.hh#L6623-L6638)
paired the holder with [scope cleanup](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/seed/lang_llvm.hh#L5010-L5020).
The [old booter](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/booter/cod/semantics/NameResolution.cod#L4344-L4383)
resolved the initializer before introducing the name. Both restricted
repeated acquisition. Here the block frame makes a second visit safe.
A disposable two-visit caller at `53af51d7` printed 23 at `-O0` and
`-O2`. Tracing attachment and release in a separate generated copy
showed one release per receipt, cleanup before a checked catch, no
receipt on a failed factory call and the earlier outer owner last.

The seed still refuses acquisition inside a supplied body or a grouping
branch. A group inside a full scope could end its controller's lifetime
before that scope drains. Lending an already live outer region to a
supplier remains possible. The owning handle restriction is unchanged.

### Keep a loan on its selected installation

In [Prior.cod](../workloads/projects/writers/Prior.cod), two fields of
`@pair` supply a single owner. Preparing the middle argument temporarily
replaces that binding. The first loan still reaches the original field
and the third argument selects its neighbor after restoration.

Under CoD v0.9.0 [Declared place aliases](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Storage.md#declared-place-aliases),
`var prior -> @pair.low` selects a place once. Reuse the managed
scalar slot, with its actual owner, relative location and access, through
forwarding and callback capture. The seed takes these aliases on writable
UInt64 fields. It does not alias the binding. Each fresh field selection
still reads the live row.

[Specificity of input owner equalities](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Calls.md#specificity-of-input-owner-equalities)
requires evidence for the repeated owner. A fresh receipt for every
load would fail even for two fields of one installation. A symbol link
alone would continue to match after a replacement. Associate the
destination with the slot on successful publication. Nested exit
restores the earlier association. At entry, reads of the same incoming
binding agree within that invocation. A callback or deferred action
starts with fresh incoming evidence. Captured aliases keep the evidence
from their own selections. A failure to establish equality does not
prove disjointness. Neither kind of payload evidence supplies allocation
authority.

Under [Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/ResultsAndCleanup.md#deferred-registration-and-execution),
the deferred action writes 71 to the earlier field and 42 to the
current high field. If publication never happened, both writes reach
the caller. Otherwise the caller sees 71 alongside the earlier high
field's 6, whether the replacement ended normally or by rejection.

### Call a product constructor in its destination

The child in [Progress.cod](../workloads/projects/writers/Progress.cod)
needs a constructor for its [new installation](GrammarRules.md#direct-symbol-initialization).
Exercise the ordinary construction path first. Given that declaration,
let `first()` return false and `second()` return true.

```cod
const ref p = make DiagnosticProgress(first() -> local, second() -> failed)
assert p.dependency_failed && !p.reported_here
```

CoD v0.8.9 [Member type inference in make by ctor](https://github.com/e-wrks/cod-lang/blob/v0.8.9/spec/Storage.md#member-type-inference-in-make-by-ctor)
and [Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.9/spec/Calls.md#argument-binding-and-defaults)
give three distinct orders here. Reserve the actual destination first.
Evaluate `first` then `second` once each. Pass the prepared results to the
arm as `has_failure` then `is_origin`, using the header labels `failed`
and `local`. Looking up an arm name at the call would expose a private
rename. Preparing in parameter order would reverse the two calls.

[Formation](../Seed/Form.lean) puts the checked signature and labels on
the nominal type. Local synonyms share the constructor. A synonym named
`String` still selects the product. Checking the spelling first accepted
`make String("wrong")` for a product expecting a UInt64. Resolve the
type at construction and at a loan of that type, including a fixed view
component. Only an absent binding falls back to intrinsic String. The private
link stays in the defining body environment, even when a parent can name
the product. [Selection](../Seed/Select.lean) appends the reserved loan
after the written arguments. The arm has no source binding or allocation
authority for that loan. Its field writes use the same completion checks
as ordinary field initialization. The [reservation](Construction.md#preserve-the-reservation)
survives growth during argument preparation.

A marked constructor travels with the published type. For example,
CoD v0.11.0 [UUID § Public module](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/UUID.md#public-module)
requires the same result from `make UUID(7 -> low, 3 -> high)` and
`make UUID(3, 7)`. A second selection through a forwarder must preserve
that operation for both ordinary construction and direct installation
when the type is in scope. [Read.cod](../workloads/projects/Read.cod)
can also install `@request_id` without a local `UUID` name. At publication
the free or cap slot keeps the public arm of its declared product by
identity. A forwarder can carry that arm without selecting the type.
The body environment uses the complete local view. Filter private
constructor and call operator links before exporting the type or
providing its constructor through a slot. A constructor mark publishes
neither a free family nor the type itself. See [Visibility and family identity](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#visibility-and-family-identity).

[Identities.cod](../compiler/Identities.cod) defines the five roles for
[CoD IR](CoDIR.md#start-at-publication). Under CoD v0.11.0
[Nominal brands of bits products](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#nominal-brands-of-bits-products),
a TypeId and a SymbolId must remain distinct as values and loan targets.
Each has a fresh nominal link and retains its exact backing target.
Reuse the backing's fields, permissions and offsets. Following
[Methods of a nominal brand](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#methods-of-a-nominal-brand),
adapt only the constructor's hidden destination. Its labels, explicit
inputs, family and implementation stay the same.

This path currently requires a selected plain product with a flat
value representation of words, branded words or enum tags. It excludes
owner parameters and additional member methods or conformances.
A prepared product value keeps its exact backing even if it arrived
through a selected slot with no local name for its type. An explicit
conversion checks that relationship, then projects the fields from the
one evaluated value into a fresh value. No constructor runs. A direct
conversion between sibling brands fails. See [the checking example](Checking.md#explain-a-mismatched-defining-id).
Local and applied backings, product patterns, sum fields and further
derived behavior remain separate steps. The seed's
builtin spelling guard also applies to the new product brand and its
aliases so a formal cannot silently acquire a scalar representation.
The numeric path still accepts `UInt64` selected from
[string/Output.cod](../bundled/string/Output.cod). A different product
selected under that spelling supplies its own layout. Renaming the
builtin word itself and writing a constructor call directly as a value
argument remain separate seed limits.

The same spelling can denote a different type in a different world.
Under CoD v0.11.0 [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#public-selectors),
`using "cod/lang" UUID as UInt64` keeps a product. Its ordinary parameter
cannot accept `42`. In this seed a product result needs `val`. Keep
the written parameter type through reading, including the implicit
readonly receiver, and resolve it alongside the result. The final word
input in a view requirement needs the resolved word type too.
[Output.cod](../bundled/string/Output.cod) publishes the actual word
with its display behavior. Both that selection and an unbound intrinsic
spelling work in [Limit.cod](../workloads/display/Limit.cod)'s ordinary
word positions. This does not extend the seed's specialized callback,
field or literal forms to general type shadowing.

The [short receiver](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#short-and-explicit-instance-receivers)
keeps a product loan. For example, import `UUID as UInt64` and select
the same type as `Packet`. Let `change` set its argument's high word
to 9 and return true.

```cod
export const proc UInt64.observe(done:bool) -> void { behave @print(self.high) }
```

With `ref row = make Packet(3, 7)`, the call
`row.observe(change(row))` must print 9 just like the explicit
`(const UInt64 in O)` receiver. Copying the fields while preparing
`self` would print 3.

For the actual word in [Output.cod](../bundled/string/Output.cod),
`row.observe(change(row))` has the same obligation when `change` writes
through a word reference. Both receiver forms take the selected readonly
word slot. A later argument can edit the target or temporarily install a
different one over its symbol. A selected managed field keeps its owner
and relative offset through movement.

An ordinary word input such as `maximum` in
[Limit.cod](../workloads/display/Limit.cod) initializes a local slot in
the callee. Under CoD v0.11.0
[Independent binding and target qualifiers](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/RegionalOwnership.md#independent-binding-and-target-qualifiers),
`receive(x:UInt64)` may lend its own copy to `change`. For an original
of 3, `x.observe(change(x))` sees the edited 9 and the caller retains 3.
An earlier by-value actual still delivers 3. A callback capturing the
slot observes later writes. If `x` and `b` belong to `receive`, calling
`x.pair(b)` inside a full callback can still meet one owner binder.
Moving the declaration of `b` into the callback breaks that agreement.

The readonly receiver path can also prepare an immutable word operand
such as a loop index. This preparation cannot supply an ordinary `ref`
argument. Literal and grouped scalar loans remain unsupported, as do
explicitly const by-value word parameters. The seed continues to
distinguish readonly `self` and declared loans from ordinary word inputs.
Here inputs keep their separate callback contract.

The seed also resolves the type for
[construction](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#nominal-declarations-and-construction).
With those two aliases, `make UInt64(3, 7)` uses the UUID constructor
and `make UInt64 { low <- 7 high <- 3 }` initializes the same product.
Accepting `make UInt64 { 42 }` here would create a word in its place.
The single expression form still works for the actual word in
[Lengths.cod](../workloads/stream/Lengths.cod) and for the Boolean in
[Choose.cod](../workloads/failures/Choose.cod).

The seed currently supports one function arm on a local, nongeneric
product with scalar fields and scalar parameters. The body
initializes each field once by direct transfer. The comparison above
used ordinary `make`. A failed reservation skipped both calls, a failed
first input skipped the second and neither reached a field write.
Forcing the backing to move during preparation preserved both writes.
The same cut keeps the existing String, builder and array operations.
The same arm can initialize a [new dynamic binding](#install-progress-for-one-read).

### Number values during one emission

[ValueNumbers](../compiler/core/Values.cod) issues a fresh position on
each call. In the [counter workload](../workloads/booter/core/__main__.cod),
the second call to `left` discards its result. The next calls still see
0 on `right`, 2 on `left` and 1 on `right`. Copying the receiver for
each call would keep returning 0. Sharing one counter across emissions
would advance both.

Under [v0.11.0 Short and explicit instance receivers](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#short-and-explicit-instance-receivers),
`proc ValueNumbers.(())()` borrows a writable target through a fixed
`self`. The explicit spelling `proc (ValueNumbers in N).(())()` declares
the owner in its ordinary binder list. For a call on a named record
loan, select the call operator in that receiver's members and prepare
the receiver before any explicit arguments. Rebinding the local in a
later argument leaves the prepared loan on the original counter.
Use the same path when discarding the result.

This covers ordinary positional calls returning bits or void on named
record references. A readonly path cannot supply the writable receiver.
The seed still counts implicit `self` in its arity diagnostic. For example,
`left(1:UInt64)` reports one expected argument although the caller supplies none for `left()`.
Packing a receiver as an action still requires the action contract and
a readonly call operator. A value number is local to one emission.
It gives no identity to a graph node and supplies no graph wiring.

## Stored conditions

The command [guard](../compiler/checking/Regions.cod) compares a text length or
short-circuits between conditions. An optional right operand on a comparison
would make it possible to drop the second test when a disjunction is copied.
The [sum](../compiler/checking/Calls.cod) gives each operation its required
inputs. Both arms refer to their written operation. Only a comparison takes
a byte length. A recursive edge needs the declared identity of the enclosing
sum and the width of an offset. It can never need an inline copy of the sum.

At [a3b8375d](https://github.com/e-wrks/cod/tree/a3b8375d18067508be8053f8e1138660674ab6ec)
the [seed](../Seed/Code.lean) shares field placement with records, starting
after the one-byte tag and reserving the largest aligned alternative for
each graph width. The three edges occupy offsets 4, 8 and 12 in a 32-bit
owner and 8, 16 and 24 in a 64-bit owner. The comparison's eight-byte
`ByteLength` starts at 16 or 32. Both arms reserve 24 or 40 bytes.
The actual owner selects the layout even when the lexical width differs.

[Formation](../Seed/Form.lean) allows up to 256 alternatives in this subset,
including empty ones, fixed readonly references to records, arrays or the
enclosing sum, and `UInt64` or branded words. A stored edge anywhere
keeps the whole sum out of bits transfer. [Construction](../Seed/Select.lean)
checks labels and completeness, prepares fields once in written order,
and writes the tag last. A selected arm binds by field name and mode.
A borrowed field retains its nominal target, source owner and readonly
access. A scalar binding receives the value. See CoD v0.11.1
[Bits payloads](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Storage.md#bits-payloads)
and [Stored fields](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Storage.md#stored-fields).

The [contracts comparison](../workloads/contracts/README.md) exercises
both owner widths. Thirteen disposable edits each produced a rejection
and no C, including a different recursive sum with the same layout,
`ByteOffset` in place of `ByteLength`, a different owner, an attempted write
through the loan and mismatched modes. A same-layout replacement would
preserve every byte position but bind the wrong nominal target.

## Represent a formed requirement

In [Rated](../workloads/projects/writers/Rated.cod) the free variable
`@score` reaches one client directly and through
[Rating](../workloads/projects/writers/Rating.cod). Both paths must retain
[Score](../workloads/projects/writers/Score.cod)'s identity and its function
value returning `UInt64`. The absence of an input to that function says
nothing about whether the symbol is a variable or an exit.

At [#119](https://github.com/e-wrks/cod/blob/216ce7c2924cc28854772e41daa23904056b9034/compiler/Formation.cod#L45-L48)
an optional view contract distinguished the two contracts, a view and a zero-input
exit. [Value](https://github.com/e-wrks/cod/pull/436),
[procedure](https://github.com/e-wrks/cod/pull/438),
[function](https://github.com/e-wrks/cod/pull/451),
[borrow](https://github.com/e-wrks/cod/pull/453) and
[exit input](https://github.com/e-wrks/cod/pull/454) work changed that
trade-off. The later layout comparisons measured useful costs within
the seed's subset. They left out the cost of extending the seed to
express the alternatives directly. That omission can hide the very
[demand for an extension](Bootstrap.md#what-the-seed-needs).

At [#470](https://github.com/e-wrks/cod/blob/38b8b32a6c6f988bd0d8e9938944397b8535eb65/compiler/Formation.cod#L87-L96)
five optional fields can denote several contracts at once.
[Classification](https://github.com/e-wrks/cod/blob/38b8b32a6c6f988bd0d8e9938944397b8535eb65/compiler/Formation.cod#L855-L867)
reads five absent fields as `here () -> ⊥`. In a disposable copy,
changing only `entry.function = value` to `entry.function = null` in
[`copy_member`](https://github.com/e-wrks/cod/blob/38b8b32a6c6f988bd0d8e9938944397b8535eb65/compiler/Formation.cod#L3242-L3290)
made this client fail.

```cod
using "./Rating.cod" Rating { @score as @points }
export var @points
```

`Rated` failed too. Replacing the first line with
`using "./Score.cod" var @score as @points` still worked, as did reading
`Rating` and `Score` themselves. All five succeeded unchanged. The induced
fault demonstrates a maintenance risk. No such omission was found in the
merged copy.

**Implementation decision.** Add stored sums to the seed and use a
separate contract on the formed requirement. The following source
illustrates the intended operation. Delivery and migration are separate
steps. Give each completed membership a required
`const ref contract:const Contract`. Keep its name, visibility and list
link on the membership. Construct the contract before linking the member.

```cod
data Contract =
    ValueContract { const ref spelling:const SourceBytes }
  | Loan { const ref target:const BorrowedTarget }
  | Holder { const ref function:const FunctionValue }
  | Lexical { const ref view:const ViewContract }
  | Calls { const ref signature:const SymbolSignature }
  | EmptyExit {};
```

`Calls` preserves the existing signature kind. A procedure can have zero
inputs and no written result. A nonempty exit has its ordered inputs.
Only the checked zero-input exit takes `EmptyExit`. A separate enum beside
the five optional fields would still allow a function tag without a function.

In a disposable caller the production reader accepted the declarations,
`make ValueContract in W { spelling = ty }` and the observation below. This establishes syntax
coverage only.

```cod
case member.contract of {
    ValueContract { const ref ty = spelling } -> { return ty.size };
    _ -> { return 0:ByteOffset }
}
```

Keep a total branch for each alternative when copying. A default arm
returning `EmptyExit` would reintroduce the fault. For an inclusion in
the same world, [`include_symbol`](../compiler/Formation.cod) can bind
the same immutable contract on a fresh membership. At a world boundary
reconstruct the active alternative and everything it references in the
destination. Check the declaring key, optional function input, output and
receiver after disposing of the source, including a short alias alone.

Keep [`CapMember`](../compiler/Syntax.cod) separate. In
[CapGaps](../workloads/projects/writers/CapGaps.cod) a whole missing member
can retain a doclet. In [CapInputs](../workloads/projects/writers/CapInputs.cod)
a damaged signature still owns later inputs. A syntax sum would also need
cases for gaps and both forms of inclusion, and sites for unfinished
contracts. An incomplete view can also fail during formation. Build the
contract only after its roles are established. Require a complete contract
when admitting a requirement.

### What the seed would have to translate

[CoD v0.8.8 bits payloads](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#bits-payloads)
and [nominal construction](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#nominal-declarations-and-construction)
make the whole sum non-bits, including its empty alternative.
[PathComponent](../bundled/os/path/PathComponents.cod) gives another
caller with an empty alternative and a stored spelling.
[The original seed operation](https://github.com/e-wrks/cod/pull/18)
served [RuneRead](../bundled/pcl/RuneDecode.cod). Preserving
[ByteOffset](https://github.com/e-wrks/cod/pull/287) on `Decoded.past`
still needed only a bits payload.

At the same revision, the seed translated a product with the required
spelling, construction in `W` and a read through `member.contract.spelling`.
Three smaller probes isolate the sum gap.

| Operation | Observed boundary |
| --- | --- |
| Declare the `ValueContract` alternative | [Read](https://github.com/e-wrks/cod/blob/38b8b32a6c6f988bd0d8e9938944397b8535eb65/Seed/Read.lean#L1538-L1548) expects `:` at `ref`. |
| Write just `spelling:SourceBytes` | [Form](https://github.com/e-wrks/cod/blob/38b8b32a6c6f988bd0d8e9938944397b8535eb65/Seed/Form.lean#L684-L697) admits only `Rune`, `UInt64` and the supported numeric brands. |
| Try a reference binding in an isolated case arm | [Read](https://github.com/e-wrks/cod/blob/38b8b32a6c6f988bd0d8e9938944397b8535eb65/Seed/Read.lean#L326-L344) expects `val`. This probes parsing only. |

The work spans the translator. [Result formation](https://github.com/e-wrks/cod/blob/38b8b32a6c6f988bd0d8e9938944397b8535eb65/Seed/Form.lean#L122)
classifies sums as bits. [Variants](https://github.com/e-wrks/cod/blob/38b8b32a6c6f988bd0d8e9938944397b8535eb65/Seed/Code.lean#L208-L216),
[construction](https://github.com/e-wrks/cod/blob/38b8b32a6c6f988bd0d8e9938944397b8535eb65/Seed/Select.lean#L1294-L1306),
[matching](https://github.com/e-wrks/cod/blob/38b8b32a6c6f988bd0d8e9938944397b8535eb65/Seed/Select.lean#L1930-L1952)
and [emission](https://github.com/e-wrks/cod/blob/38b8b32a6c6f988bd0d8e9938944397b8535eb65/Seed/Emit.lean#L165-L172)
use values throughout. This is a limit of the chosen translation.

Implement a distinct stored path. Start with a tag and either
no field or one required readonly reference under the same owner.
Reuse the [product field and offset rules](../Seed/Code.lean). Construct
in the given owner, select only the active arm, and lend its target with
the original owner and restricted access. Reject bits transfer of this
sum. Check region growth between selection and use, wrong-owner edges
and attempts to gain writable access. Keep `RuneRead` working by value.

### Compare the ways to store a contract

[Rated](../workloads/projects/writers/Rated.cod) exercises four free
declarations, one direct member, ten detached and thirteen linked
cross-world copies, and nine further inclusions. These counts come from
observing the four requirement allocation sites and the two callers of
`copy_member` in an otherwise unchanged [frontend](https://github.com/e-wrks/cod/tree/9edc6eec890af4a0d886545db7ce0b567b7779d2/compiler).
The linked copies and direct member need list membership. Detached
bindings can stand alone.

| Layout | Reservations | Bytes at 32 bits | Bytes at 64 bits |
| --- | ---: | ---: | ---: |
| Current membership with five optional payloads | 37 | 1,184 | 2,368 |
| Product with a separate stored contract | 65 | 816 | 1,632 |
| Whole requirement as a sum with a separate list cell | 51 | 632 | 1,264 |

The alternatives project the observed events onto uniform owner widths.
These figures cover the objects shown, excluding the referenced payloads
and allocator rounding. They predict neither peak memory nor speed.

* A byte tag beside the publication bit would fit existing padding.
  It still takes a check on each path to ensure the tag and payload agree.
* With a separate contract, 37 memberships of 16/32 bytes need 28 new
  contracts of 8/16 bytes. A one-byte tag and one aligned edge fit that
  size. Each inclusion can share the contract. A copy handles only the
  active payload. Lookup can still follow `name`, `published` and `next`
  directly.
* With the whole requirement as a sum, 28 objects each hold a tag,
  name, publication bit and payload space in that order for 16/32 bytes.
  The 23 list cells each need two edges. This saves reservations but
  repeats the common metadata on each alternative, including the empty
  exit. Reading the name now requires projecting it through a match.
  A separate trace counted 46 visits to members in `member_named` alone.

Keep the common operations simple. Compare actual construction,
matching, copying, growth, cleanup and storage in the migration.
The first seed step needs only empty and single-reference alternatives.
A change to the set of contracts must be visible at the exhaustive
copy. The [first-use rule](Bootstrap.md#what-the-seed-needs) applies
as other real callers need further forms.

## Generate C

Emit C for a host C compiler. Prepare effectful arguments in CoD order before the C call. Leaving both expressions in its argument list would let C choose their order. Preserve CoD arithmetic, layout, storage and calling conventions explicitly. Resolve a managed address only for the [immediate access](Ownership.md#no-early-managed-address).

The translator itself may use Lean's runtime. Generated CoD programs must have no permanent Lean runtime dependency. The [production commands](Building.md#one-compiler-two-entries) keep their initial LLVM bitcode and Clang path.

### Pass the owner and the selected offset

Keep the direct bootstrap. Lean specializes concrete callers, selects
operations and emits standalone C. Prefer a direct expression or statement
for an operation whose evaluation order is already explicit. Put repeated
mechanics in [C runtime helpers](../Seed/Runtime.lean). At a difficult
caller compare direct emission with a shared C routine consuming the
same checked facts as C data. Keep the simpler faithful implementation
while the build remains practical. Slower translation and a slower first
compiler are acceptable here. The successor keeps its production
performance goals. No Lean execution dependency, separate instruction
language or interpreter is needed.

For example, a field write can select its destination before a call
on the right grows the owner's storage. [Emit](../Seed/Emit.lean)
can pass a `Frame *destination` when backing is required. A managed
`Ref` carries the stable controller and selected offset. After the
call, form `base.frame->data + base.offset + delta` at the actual store.
Never retain the earlier payload address or subtract addresses to recover
the offset. Reentry and a rebind can change the live slot independently
of the selected target. Use the actual owner's 32- or 64-bit width for a
stored edge. Keep lexical slots, immutable images and native handles in
their own representations. Equal physical bases establish neither CoD
identity nor access.

A helper must preserve the selected operation, identity, access, evaluation
order, effects, diagnostics, recovery and cleanup on every exit. It must
not dispatch on a source name. Keep [production lowering](Execution.md)
in CoD. Bring an actual [engineering obstacle](Bootstrap.md#what-the-seed-needs)
to the owner early, with the caller and alternatives.

### Share dynamic context

Both the Lean seed and the first compiler it builds need only
[single-threaded compilation](Bootstrap.md#what-each-build-establishes).
For generated C, [Emit](../Seed/Emit.lean) uses one file-local
`static Bindings *active`. Each `start` initializes its own actor,
saves the prior pointer and installs the fresh table before calling
`entry`. The entry frame and all its cleanup run inside that call.
`start` then restores the pointer and returns the same `Departure`.
An early return or a failed cleanup in the generated body cannot
skip the restoration. No OS thread-local storage is needed.

[Selection](../Seed/Select.lean) still checks the supplies and effects
of each invocation. For example, a function can relay a procedural
`here` argument through a [local wrapper](../workloads/output/Relay.cod)
without gaining permission to call the writer itself. A synchronous
callback sees the live supplies at invocation. Its own lexical captures
and managed owners remain separate. Removing the hidden argument also
lets both kinds of writer method use the same C function pointer type
directly. Ordinary parameters and caller-supplied result storage keep
their existing roles. See CoD v0.12.1
[Installing a declared symbol](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#installing-a-declared-symbol)
and [Deferred failures and return state](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#deferred-failures-and-return-state).

Only an installation saves a slot. Its automatic byte array preserves
the complete C row, including controller and offset for a managed loan.
The emitter knows which saves a departure crosses. A shared deferred
action can be reached before a later installation, so its epilogue checks
which of those saves actually happened. The [two writer paths](../workloads/output/README.md)
exercise this distinction. No change to ordinary frame cleanup is needed.

At [3fcd4a66](https://github.com/e-wrks/cod/tree/3fcd4a667d4303cd6e637daf8c9c1d0aef6eba75)
a disposable C bridge called `start` with the outer writer installed.
At `-O0` and `-O2` the inner invocation had a separate actor. Both
normal completion and a failing assertion in the detail writer restored
the outer pointer and its selected target. Clearing the pointer instead
failed the check immediately on return. The unmodified [output client](../workloads/output/README.md)
also checks the hidden writer during deferred calls and resumes with
its own writer after each exit.

This only covers nesting. The earlier [bridge experiment](https://github.com/e-wrks/cod/blob/abc2a60dc32f671a95891fedb28f11e2d1dea663/design/LeanSeed.md#share-dynamic-context)
also re-entered the suspended caller **during** the inner start.
An actual foreign bridge doing that would have to install the suspended
actor for that call and restore the nested one on return. Waiting for
the nested start to finish would send output to the wrong writer.
This bootstrap has no such general bridge. It does not transfer a
`here` callback to another actor or change CoD concurrency semantics.

The earlier comparison used the same 81-file compiler graph for clean, damaged
and repaired reads. With GCC at `-O1`, checking for saves in every
frame's cleanup cost about 45 ms per read in an interleaved comparison.
The separate run with direct saves and the then-current signature
distinction measured 163–164 ms beside
165–167 ms for the previous seed, with the same backing peaks and
allocation counts. These are reader CPU observations on one host.
That comparison covers writers, lexical views and rejection destinations.

### Keep constructor findings through a product return

The [constructor input reader](../compiler/Parser.cod) returns the byte
span of a parenthesized list. Its deferred action reports missing
arguments even when a later input or the closing parenthesis rejects.
In [the checkpoint edit](../workloads/syntax/__main__.cod), returning
the span directly past that action would silently accept the empty
first slot in `effect init @checkpoint(, false)`.

For a plain bits product, prepare the result once in the invocation's
private result slot. The caller reads the slot only on success. Run
registered work before completing the call, keeping its own
installations live as on an ordinary void exit. Editing a source
field during cleanup cannot change the prepared copy. If preparation
fails there is no new result. An assertion failure in cleanup also
prevents reception in the seed. This path supports a single
nonrepeated registration with function locals. It does not implement
the general [deferred failure queue](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#deferred-failures-and-return-state).

A procedure's `throws IOException` cannot discharge a failure left
by its [deferred pass](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#L926-L960).
With no deferred handler in this subset, refuse a checked call in
that work, including in a `here` body supplied there. A helper that
handles its own failure has no such outward requirement. The ordinary
call to `body()` in [forward](../workloads/projects/Read.cod) still
routes an I/O failure to its supplier and runs the deferred trace edit.
This check covers the supported lexical uses. It does not establish
general coverage across registrations and deferred handlers.

### Install progress for one read

[Progress.cod](../workloads/projects/writers/Progress.cod) needs one live
pair of flags. A helper writes both. A child supplies its own pair and
leaves the parent's edits intact. CoD v0.8.9
[Initializing a bits symbol](https://github.com/e-wrks/cod-lang/blob/v0.8.9/spec/Calls.md#initializing-a-bits-symbol)
and [Writing a field of an installed bits value](https://github.com/e-wrks/cod-lang/blob/v0.8.9/spec/Calls.md#writing-a-field-of-an-installed-bits-value)
separate the destination being initialized from the current installation.

[Formation](../Seed/Form.lean) associates the product layout with the
cap member's defining link. The [selector](../Seed/Select.lean) reserves
fresh storage in the executing frame, including for a full callback.
The live actor table holds the frame and offset. Helpers reach the same
fields across backing movement. A field selection supplies no allocator
or permission to replace the binding. Writes respect
[both const positions](#preserve-scalar-field-access).

Prepare the block's transfers in written order or pass the destination
to the [selected constructor](#call-a-product-constructor-in-its-destination).
Both routes check symbolic uses against the preceding supplies. Only
after success does the installation add a supply and save and replace
one table entry. The frame retains the hidden payload. Restore its
selection on every exit after the installing scope's cleanup.

[Restoration.cod](../workloads/projects/writers/Restoration.cod) checks
three entries on a cap literally named `init`. An item changes module
progress and its deferred helper observes the item before it disappears.
On success the grouping callback in `check_item` receives
`const val saved <- item(reject)`. Its copy shows a changed, open
module. The active installation is already closed. The [value
return](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#scalar-result-reception)
prepares the bits before cleanup and delivers them afterwards. The
ordinary constant binding stays local to that body. A rejection
skips reception. Both paths keep the module edits and leave the
outsider alone.

The next installation's first written argument edits
the previous item. Its second observes the edit and rejects. The old
item still carries that edit. Without the earlier supply either a direct
read or an incoming requirement from a helper must fail.

This step supports qualified `val` members with nongeneric scalar-field
products. A block writes each field once in straight-line statements.
It may reorder fields and call helpers in operands. General control flow
and deferred actions inside the initializer remain open. Replaying
an editable product through a [procedure handler](#replay-an-installed-procedure)
uses a fresh snapshot for each invocation. The grammar's own
recursive use is a separate [integration result](Bootstrap.md#maintaining-the-compiler-in-cod).

### Transfer a snapshot into a new binding

[Restoration](../workloads/projects/writers/Restoration.cod) reads the
active item, clears `closed` on that installation and then writes
`effect init::@item <- prior` inside a full scope. Here `init` names
the cap. The inner item has the saved `closed` bit. Clearing its
`changed` bit leaves both the saved value and the outer installation
unchanged. See CoD v0.9.0 [Installing a declared symbol](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Calls.md#installing-a-declared-symbol).

Prepare the whole value once under the preceding supplies. A read of
the active slot still needs its binding, even on the right of its own
installation. A rejecting source can edit that binding before it exits.
Only a successful transfer publishes a fresh payload. Check its nominal
type and use the destination layout to store each projected field.
Copying a reference would share future edits. Copying the C representation
would assume the same padding on both sides.

[Completed value projections](../Seed/Code.lean) cover Boolean fields
alongside UInt64, branded words and enum tags. The comparison includes
a Boolean on either side of a word and a distinct product with the same
fields. Ordinary product inputs and lexical product loans retain their
word layout restriction. Reading a snapshot grants no loan of the slot.

### Reach free and qualified bits through the same operation

In [Restoration](../workloads/projects/writers/Restoration.cod), the helper
that edits `init::@module` also edits the private `@checkpoint`. Its
deferred partner reads both changes and closes both records before the
item goes away. The edits must survive successful return and rejection.
Exiting the checkpoint's own scope restores the earlier checkpoint.

CoD v0.9.0 [Declaring a symbol by kind or by type](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type)
gives `val symbol @checkpoint:Progress;` and `symbol @checkpoint:Progress;`
the same bits contract. [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Modules.md#public-selectors)
preserve the identity under a receiving alias. [Formation](../Seed/Form.lean)
gives each defining declaration a fresh link. A free selection carries
the slot directly. Qualification finds it among the accessible members
of the selected cap. Both routes then use the same demand, initialization,
transfer, field access and cleanup operations. A different module's
private checkpoint cannot satisfy a helper's incoming requirement just
because its spelling and layout match.

The comparison runs both free spellings of the
[progress caller](../workloads/projects/writers/Progress.cod) alongside
its original qualified form. The production reader requires the
semicolon on the free declaration before the next procedure. The seed
also translates this example without it. Resolve this reader discrepancy
separately from the installation contract.

### Read a scalar at its evaluation

[Level.cod](../workloads/projects/writers/Level.cod) transfers a UInt8 value of 10 into
the UInt64 symbol `@level` and changes the source to 99. The preparing helper still
reads 10. It edits another symbol and either rejects or returns 20.
After publication a deferred read sees 20. Both departures leave the
caller with 10 and the other edit intact.

CoD v0.9.0 [Installing a declared symbol](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Calls.md#installing-a-declared-symbol)
requires a bits transfer. For a scalar the actor table can hold the
value directly. Reserving a payload in the installing frame would add
an allocation without supplying a field to edit. The defining link
identifies the row even through a receiving alias. A scalar read copies
the current value into a temporary. It cannot give a caller an address
for later writes. This decision needs review if a caller needs a loan
that survives a change of binding.

The seed covers Boolean, UInt8, UInt64, UInt64 brands and UInt8 enums
here. The [numeric conversion](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Storage.md#numeric-conversions)
to UInt64 widens a UInt8 or UInt32 value at transfer. It does not
change the source slot, brand, enum identity or loan contract.
Supply is checked independently of the stored bits, including
zero and false. The right operand still needs the preceding supply in
`effect @level <- @level`. Only a completed transfer saves and replaces
the row. Normal return and abrupt exit use the same [live table](ControlFlow.md#borrow-the-actors-live-bindings)
cleanup as product installations. The separate `perform` and `behave`
observations in [Symbolic dynamic scope](https://github.com/e-wrks/cod-lang/blob/v0.9.0/design/SymbolicDynamicScope.md#declaring-a-bits-value-symbol)
run in [Replay.cod](../workloads/projects/writers/Replay.cod).

### Rebind a scalar reference in a cap

In [CheckReference.cod](../workloads/projects/writers/CheckReference.cod),
`effect Cells::@cell = second` selects a writable word inside a full scope.
The helper allocates a row in the [word's actual owner](#lend-a-local-from-its-declaring-full-scope)
and writes 21. On leaving, `Cells::@cell <- 11` reaches the first word.
Keeping a copy of the bits would lose the writes. Keeping a reference
to the table row for an earlier argument would redirect that loan on
replacement. See CoD v0.9.0 [Declaring a symbol by kind or by type](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type)
and [Installing a declared symbol](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Calls.md#installing-a-declared-symbol).

Use the ordinary scalar loan for a required reference. [Select](../Seed/Select.lean)
prepares the target once under the preceding supply, checking its exact
type and access. An allocating contract also requires evidence from the
actual owner. The defining link selects the row and supplies no grant.
A `const owner` can carry a writable word without permission to allocate.
A readonly target stays readonly even with an allocating owner. With a
repeated owner binder both actuals must establish equality and the
weaker permission survives in either order.

In `take(empty(Cells::@cell))`, a null result has no target from which
to recover a controller. The incoming reference's prepared loan still
carries it. Two reads of the same incoming role can agree on the owner
with different receipt IDs. Retain the selected receipt for allocation.
If a later callback uses the earlier result, relay that controller from
the selection site. A new read inside the callback sees the current
binding, which can belong to another owner.

[Emit](../Seed/Emit.lean) publishes only after preparation. A managed
field retains its controller and offset across growth. A read, store or
loan selects the current target before later operands run. Restoring
the row leaves both referents' edits intact. The comparison forces
movement with a flag and word installed at both regional widths and
rejects allocation through an installed bits field.

The same loan rules cover [FreeReference.cod](../workloads/projects/writers/FreeReference.cod).
Both words live across both writes in the [released example](https://github.com/e-wrks/cod-lang/blob/v0.9.0/design/SymbolicDynamicScope.md#declaring-a-bits-value-symbol).
[Read](../Seed/Read.lean) keeps the target, access and owner grant
from either declaration. Only an empty parameter list can introduce
the supported `here` exit on a cap.

Keep expression parentheses until the consumer establishes the category.
Erasing them made `effect @cell = (first)` write through to `first`.
Under CoD v0.9.0 [Parenthesized value expressions](https://github.com/e-wrks/cod-lang/blob/v0.9.0/design/SymbolicDynamicScope.md#parenthesized-value-expressions-and-operator-idioms),
`(first)` projects independent scalar bits. Evaluate the operand once with
its numeric context. A fresh `val` can hold the result, as in
`val snapshot <- (@cell)`. An existing-place loan cannot select the
original storage. The seed refuses projected scalar loans at both a
reference installation and an explicit owner formal. It does not
materialize fresh reference targets here. A transfer to `(first)`
also fails. In `(first <- value):void` the group encloses the transfer.

The same boundary preserves an admitted borrowed record's owner and
access for a subsequent field selection. A grouped action plan in
[Requests.cod](../workloads/rules/Requests.cod) still carries its actual
owner through composition. Inspect the producer at an immediate call
or typed borrow. In particular, preserve a pointer result's controller
and check the owner of `(null in O)` both on an argument and on return.
Looking through a group to recognize a named `here` input during
selection must leave capture to preparation of the chosen signature.

The free symbol `@sout` uses the same declaration syntax. Resolve its
target in [Form](../Seed/Form.lean) with the available methods before
choosing the writer contract or the scalar loan. An alias of the writer
still requires a conforming concrete writer and allocation authority.
A record with a familiar name cannot acquire either contract by spelling.

These paths cover one owner binder and targets supported by the scalar
loan path (UInt64, its numeric brands, Boolean and UInt8 enum tags).
Byte loans and nullable symbols remain outside this path. A constant bits expression cannot
supply an existing writable slot.

### Select an unapplied abstract type

[The collection interfaces](../bundled/containers/interfaces/__modu__.cod)
forward `Iterable[T]` from [cod/lang](../bundled/cod/lang/__modu__.cod).
Their client can also select that declaration directly. Keep one
nominal head through both routes, including a rename. A lookalike
declared in another file conflicts under the same receiving name.
See CoD v0.11.0 [Intrinsic dependencies](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#intrinsic-dependencies).

The reader retains one ordinary type parameter. Formation gives the
unapplied head an identity and no layout. In particular it cannot be
used as a plain writer contract by omitting the argument. The seed
recognizes several builtins by spelling, including `UInt64` in a
formal. It refuses to introduce or receive an abstract head
under these spellings, even through a forwarding alias. This is a
seed restriction. Selecting the full catalog also requires the
[open procedure declaration](#select-an-empty-procedure-family).
The seed does not yet check applications, the required `.iter()`
member or array traversal through that head.

### Rename an abstract type

A client of [Offer.cod](../workloads/projects/writers/Offer.cod)
can select `Reuse as Holder` and declare the borrowed pool as
`pool:Holder in O`. A direct `export from` can give the same type
a new public spelling without adding a local name. Keep the
abstract type link and its published requirements when merging
the received view. An ordinary `using` grants no extension.

For example, receive `Utf8StreamOut as Writer` from
[Builder.cod](../bundled/string/Builder.cod) and declare
`@sout:Writer in O` in [Output.cod](../bundled/string/Output.cod).
Both text and builder pieces must still reach the installed writer.
Declaring the same two requirements on another type cannot give it
the original `StringBuilder` conformance.

Rename support concerns the published surface. The seed still lacks
the namespace parent's private child selection for a zero-parameter
abstract type under CoD v0.11.0 [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#public-selectors).
The seed can select the published concrete `UInt64` and `String`
from Output directly. Their [Count and Text aliases](../workloads/projects/writers/Display.cod)
are still production reader coverage.

### Select an empty procedure family

[Offer.cod](../workloads/projects/writers/Offer.cod) republishes the
empty `cod/lang` procedure family under `@offer`. A client can select
that family as `@reuse` and also select the symbol identity directly.
[OtherPolicy.cod](../workloads/projects/writers/OtherPolicy.cod)
uses the other declaration form to declare its own `@reuse`. Even
identical input labels and types do not unify two declarations.
See CoD v0.11.0 [Intrinsic storage reuse](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#intrinsic-storage-reuse)
and [Symbol-named family](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#stable-uuid-derivation).

[Formation](../Seed/Form.lean) resolves the first input to a declared
abstract type. The second uses the bound item type. Both borrow
writable targets in the same allocating owner. Keep the two labels
and the actual abstract type link. The binder spellings can change.
The admitted open contract returns void and has no declared checked
departure. A different pool declaration confers no builtin authority.

Give the symbol and its family separate build-local links. A
`symbol from` selection carries the contract and the incoming
requirements but no lexical family. Only combine views of the same
symbol in the receiving world. An empty family contributes no
startup handler. The open contract still belongs in the supply
inventory. It cannot use the niladic word handler ABI even when
there is no capture plan.

This step covers declaration and selection. Calling, implementing
or installing that open procedure, running a manager and checking
storage reuse remain separate. [Policy.cod](../workloads/projects/writers/Policy.cod)
also calls an ordinary procedure at module initialization.

### Call a procedure symbol lexically

In [Replay.cod](../workloads/projects/writers/Replay.cod), `@read()` needs
the current `@level` through `current()`. Requiring a handler would reject
the first call. Saving the value at that call would hide the later 20.
See CoD v0.9.0 [Procedure call forms](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Calls.md#procedure-call-forms)
and [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Modules.md#public-selectors).

[Form](../Seed/Form.lean) gives the declaration its own link. Both
`proc symbol @read() -> UInt64` and `symbol @read:proc() -> UInt64`
start with no method. A matching body contributes its own signature
and callable link. A bare call goes through ordinary selection and
[incoming requirements](../Seed/Supply.lean) on that method. Supplying
`@level` within the method discharges the read there.

`symbol from` brings the identity. Selecting `proc @read` brings the
visible family. Merge these contributions by declaring link across
aliases in the receiving world. A sibling selecting only the identity
still has no method. The seed currently admits a free symbol with one
niladic UInt64 method and refuses extension of a selected family.
The symbol identity suffices to look up an installed handler. Neither
`effect proc @read` nor a bare call can use that route.

### Replay an installed procedure

[Replay.cod](../workloads/projects/writers/Replay.cod) installs `@read`
at 10. Under a later 20, `perform` sees 10 on each invocation and
`behave` sees 20. Both require the handler. Only `behave` adds the
method's current requirements at the call. See CoD v0.9.0
[Installing a declared symbol](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Calls.md#installing-a-declared-symbol)
and [family-wide requirements](https://github.com/e-wrks/cod-lang/blob/v0.9.0/design/SymbolicDynamicScope.md#family-wide-effect-requirements-before-20).

[Supply](../Seed/Supply.lean) uses the existing fixed point for two
questions. Which incoming requirements remain after the method's own
supplies? Capture those rows at installation. Which ones must the
installer itself receive? Its local supplies can discharge any of them.
Subtracting those supplies from the capture would lose `@level`.
Even a helper with only `symbol from` must contribute the current
requirements for `behave`. Formation retains the method link for that
edge separately from the lexical signature. Revisit this summary and
the single implementation per symbol before admitting extensions or
anonymous methods with different requirements.

[Emission](../Seed/Emit.lean) prepares an immutable record in the
installing scope, then publishes a pointer in the live table. A required
handler contributes its installed pointer. Saving the address of its row
would follow a later replacement. In a nested check, install `@read` at
7, install an outer handler at 10, replace `@read` at 20 and change the
level to 30. An identity-only helper performing `@read` gives 7 under
outer replay and 20 under outer `behave`. With the helper using
`behave`, those results are 10 and 30.

Save and restore just the affected rows around the invocation. The
invoked code drains under replay. Restore the caller before propagating
a departure to its own cleanup. A captured
[synchronous exit](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Calls.md#bottom-returning-here-symbols)
retains its actual supplying activation. With two live suppliers of one
niladic exit, replay reaches the earlier one and `behave` the current
one. The record and its prerequisites stay on the synchronous chain
through cleanup. There is no escaping exit or direct replay of a here
symbol.

A [reference installation](#rebind-a-scalar-reference-in-a-cap)
contributes its existing typed loan. In
[CheckReference.cod](../workloads/projects/writers/CheckReference.cod)
the target changes from 10 to 12 after handler activation. Two
invocations under replay must observe both that change and each
other's writes, yielding 13 and 14. Saving the bits would lose those
edits. Looking up the live symbol again would instead reach the second
target. Only `behave` increments that word to 21. See CoD v0.9.0
[Symbolic storage and regional provenance](https://github.com/e-wrks/cod-lang/blob/v0.9.0/design/SymbolicDynamicScope.md#symbolic-storage-and-regional-provenance).

The method checks access and allocation authority against the declared
role. The loan carries the actual controller and either a direct slot
or a relative location. In the managed comparison the captured flag
and word both survive relocation. At both regional widths an allocating
helper still receives the selected word's original controller and
offset after growth. A departure keeps the edit and restores the
caller's selection before its drain.

[ReplayBits.cod](../workloads/projects/writers/ReplayBits.cod) needs both
operations at once. A reference selects a field of the original counter.
Capturing that counter must instead preserve the value of each field.
Copying its live reference would expose later writes. Reusing a writable
snapshot would expose a previous replay's writes.

Only flat scalar fields enter these bits symbols. Their widths and
storage offsets agree at both pointer widths. At activation copy each
field to its checked offset in a zero-initialized byte array. Leave
padding alone. The saved value has no address into itself. For each
`perform`, copy those bytes to fresh automatic storage with its own
controller and a nonzero starting offset. Field loans use the ordinary
relative locations and cannot allocate there. Keep this storage through
callee cleanup, then restore the previous rows before returning a
departure. A heap reservation would add a failure path and a release
for this fixed layout.

In the isolated counter and reference caller, the capture occupied
64 bytes including 16 for the counter. GCC 14.2 on x86-64 reported
336 bytes of static stack use for the replay function at `-O0` and
240 at `-O2`. These are per-invocation measurements. Revisit automatic
backing before extending capture beyond fixed scalar-field products.

### Install eligible entry families

The [projects entry](../workloads/projects/__main__.cod) selects
`proc @initial_level` from [Replay.cod](../workloads/projects/writers/Replay.cod).
Its method supplies the level before calling `current()`. That removes
the incoming requirement, so the entry can install it for the calls
inside `replay()`. Selecting just the identity or selecting the family
only inside another library leaves those calls without a handler.
See CoD v0.9.0 [Entry and lifetime](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Modules.md#entry-and-lifetime),
step 2.

Use the entry's merged signatures. The seed has a fixed host output
operation and no other fresh supplies. Check each candidate against
that same set after computing family requirements. Record one eligible
installation per symbol, then use those links when checking entry
demands and emit the installations before its explicit statements.
Another eligible handler cannot satisfy a startup requirement. An
empty family contributes nothing. A later explicit supply cannot retry
a skipped installation.

### Run calls in a dependency prefix

The [projects entry](../workloads/projects/__main__.cod) selects
`proc @reuse` through [Policy.cod](../workloads/projects/writers/Policy.cod).
The family is empty. The ordinary call `symbol()` in that file still
runs once, even when two routes reach the file. See CoD v0.11.0
[Entry and lifetime](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#entry-and-lifetime),
steps 1–4.

[Read](../Seed/Read.lean) keeps ordinary niladic calls and private
`val` initializers in written order alongside the declarations.
`val()` can call a procedure. [Main](../Main.lean) completes each
source once after its dependencies. That order suffices for the
accepted prefixes. The seed still rejects dependency cycles and
does not schedule `postpon` blocks or module defers.

The [host argument example](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ModuleWorlds.md#L1110-L1118)
evaluates `val has_operands <- argv.size > 1` before calling
`require_operand()`. The [launch dependency](../workloads/launch/Read.cod)
makes the evaluation visible. Even with no read of `argument_count`,
its initializer must check the arguments and print the count once.
Dropping unused declarations would skip both the output and any failure.

[Form](../Seed/Form.lean) reserves each value name in the same world
as the other declarations before resolving any bodies. An imported
homonym collides even if the value is never read. [Selection](../Seed/Select.lean)
uses the ordinary value initializer and keeps its effects in the
dependency sequence. Its temporary grants no access to a global.
Reading the value, even in a later initializer, and publishing it
remain unsupported until the seed can supply module storage and check
readiness. A local binding in a procedure still has its own ordinary scope.

[Supply](../Seed/Supply.lean) checks the prefix demands before the
ordinary entry demands against the same initial bindings. An explicit
installation in the entry comes too late. Emit each prefix with its
own temporary names after eligible startup and before the entry
body. The ordinary call path drains the callee on failure and the
departure skips all remaining work.

For a visible check, let Policy print 1 and 2 from successive calls,
a forwarding consumer print 3 and the entry print 42. Selecting both
files in either order gives 1, 2, 3, 42. If the first call registers a
cleanup printing 9 and fails after 1, the output ends at 1, 9.

### Admit a checked native constructor

[Diagnostic delivery](Diagnostics.md#delivery) may fail while preparing
the provider session, before the first write. Given
`func "C" StandardError() throws FileFailure;`, resolve `FileFailure`
by the [same exception identity](#select-a-standard-exception-by-its-defining-name)
as a checked native procedure. Join the private handle type and its sole
constructor in either declaration order. Do this before checking brand
backings. If `handle type UInt64` and `type Ticket =: UInt64` share
a world, a source-order lookup can silently accept the builtin word
before it encounters the handle. All declarations need the same answer.

A handle parameter only borrows the instance. Acquiring one in this
callable-level subset requires the
declared departure to be covered by the caller's own throws clause.

On constructor failure the provider rolls back any partial acquisition.
Even if it filled the temporary output, the caller must skip installation
of the disposal hook. On success, register a deferred action after the
acquisition and check that the action runs before native disposal, both
on normal return and when a later call fails. See CoD v0.11.0
[Native handles](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/NativeInterop.md#native-handles)
and [Native handle disposal](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/NativeInterop.md#native-handle-disposal).

[InputFile](../bundled/os/file/Input.cod) still has an unmarked
constructor. Its first checked file operation is `input_open`.
The seed trusts the provider's declared ceiling and supports one
parameterless private constructor per handle type.

### Borrow one installed handle across diagnostic writes

In [Delivery.cod](../workloads/projects/writers/Delivery.cod), the file
library owns a session for one borrow of stderr. The supplied body can
call a helper twice to write two selected reports. The final flush
must use that same session. Disposing the session ends the borrow.
It must never close stderr, flush or retry a failed write.

Keep the private symbol's nominal handle identity in its slot. A
native handle parameter reads the current binding for the duration of
the call. It has the same type check as a local loan and the same
supply check as other symbol reads, including reads in a supplied body.
An unbound call cannot borrow a session just because another caller
installed one.

Reuse the local acquisition operation. A local and an installation in
either order would otherwise overwrite the single disposal hook. The
constructor runs under the previous binding. Save and replace that
binding only on success. Registered work runs while the installation
is live. On departure restore the prior binding and dispose the
acquired session once. In a nested call, check that the outer helper
can write again after an inner return, failed acquisition or checked
departure. A failed acquisition installs nothing.

This seed path supports one acquisition per procedure activation at
callable level. Keep the symbol private even on a separate publication.
After one handle the seed accepts either an independent byte array
or zero or more UInt64 inputs. The [LLVM caller](../workloads/booter/projection/README.md)
passes the actual output position, aggregate position and field ordinal
in that order. Keep their nominal roles until the native call.
The selected native step retains the number of words or the access of
the byte loan. A mixed input list stays unsupported. The native status
precedes any ordinary result in both cases.

Stored procedure captures of the session,
public handle symbols and owning children remain outside the subset.
See CoD v0.11.0 [Symbolic storage categories](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#symbolic-storage-categories)
and [Owning native handle effects](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/NativeInterop.md#owning-native-handle-effects).

### Select a standard exception by its defining name

The [file observer](../workloads/files/Read.cod) passes a checked I/O
failure through a procedure and handles it at a typed catch. Calling
the selected type `FileFailure` changes neither operation. Replacing
that selection with `PostPublishSyncException as FileFailure` still
selects a public type, but its narrower promise cannot cover every
I/O failure. The [positions check](../workloads/positions/check.sh)
compares the first translation and requires refusal on the second.
It also keeps both declarations valid with `throws Real` for the
original `IOException`, then selects the narrower type as `IOException`
at the catch. The refusal identifies the written name and the selected
standard exception at the handler itself.

The seed has a closed key for each of the 22 [standard exceptions](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#standard-exceptions-and-output).
The receiving name locates the fact. Repeated selections compare its
key, including through a source publication. The only checked departure
and catch supported by the native seed remain those for `IOException`.
This does not implement general exception layouts, classification,
subtype matching or trace construction. The keys are local to the seed
and do not assign UUIDs to the compiler's defining records.

In a variant of `observe`, the protected group returns
`case choice of { Skip -> 17:UInt64; _ -> compare(path, expected) }`.
Only the fallback can raise the checked error. Looking for a call among
the outermost steps misses it. Record use of the active handler when
preparing an invocation with that exact checked exit. Both arms are
checked, and only the selected arm executes. On a directory the first
arm returns 17 and the fallback reaches the existing catch for 2.
A subsequent try needs its own checked use.

This is a seed restriction on callable-level `try`. An unused handler,
a nested try and a checked call in a supplied body relying on this
handler are still unsupported. Restore the enclosing departure route
before checking the catch itself. See CoD v0.11.0
[Incoming bindings and checked departures](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#incoming-bindings-and-checked-departures).

### Select host output with the other symbols

In the [output entry](../workloads/output/__main__.cod), select the
[writer](../workloads/output/Field.cod) as `@print` just before
`symbol from "std:io" @print`. Treating the host selection as a Boolean
let both identities occupy one spelling and the program still printed
13, 6 and 1. The [positions check](../workloads/positions/check.sh)
requires a conflict at the second selector even without a use of the
writer alias. See CoD v0.9.0 [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Modules.md#public-selectors)
and [Standard exceptions and output](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/BuiltinModules.md#standard-exceptions-and-output).

[Formation](../Seed/Form.lean) gives the host declaration one link for
the build. Apply the ordinary selection, spelling and publication rules
in each world. A user procedure named `@print` keeps its own signature.
Only the resolved host operation accepts the supported one-word output
call. A direct use or a helper call needs that binding, including when
checking an unused action against its cap. Discharge the host supply at
entry, after those checks. The seed cannot rebind the host operation,
so an installed handler retains the requirement without saving a mutable
row for it.

The seed supports a UInt64 input here. That selected destination gives
a bare integer its context and accepts the ordinary lossless transfers.
The [output check](../workloads/positions/check.sh) prints 7 in the
producer and 42 from its returned byte. An extra evaluation would
print 7 again. A departure from the producer skips the outer output.
The released output example does not enumerate all possible signatures.

### Transfer into a selected destination

In [Level.cod](../workloads/projects/writers/Level.cod), the same UInt8
local now holds 99. Initializing the UInt64 field `last` must accept
it just as installing `@level` did. A later write takes 17 from a
procedure that marks the same installation. Calling the procedure
twice would encounter an already set flag.

Use the destination type when preparing the value for
[transfer](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Transfer.md#selecting-the-operation).
This includes a field initializer, a later store through a declared
place alias, a payload field of a sum and a fill value. Widen a byte
or UInt32 to UInt64 once. The index that selected the element and
the permissions on a loan remain independent. The seed does not
implement the full numeric conversion table.

For scalar and record arrays the seed evaluates the count and fill
once in that order, even at zero length. Forcing array reservation
to fail in the emitted code still observed both evaluations. This
describes the current array path. A fixed-layout constructor secures
its destination before evaluating its arguments.

### Prepare a selected value input

A nested `Note` in [Level.cod](../workloads/projects/writers/Level.cod)
takes the same byte under the second constructor label, written first.
Passing the result of `mark()` to `record` also needs a UInt64 value.
On return the outer note must still hold 99 with its flag clear.

Under CoD v0.9.0 [Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Calls.md#argument-binding-and-defaults),
the selected formal gives the destination. Prepare a value argument by
transfer. Prepare a scalar loan by selecting a place and checking its
actual type and access. Even an index used to find that place keeps its
own check. Overload resolution and incoming family requirements are unchanged.

For the product constructor resolve the label, transfer the operand
and save the result at that position. Only after all written operands
succeed can the seed arrange the invocation in formal order. A failure
in the first written operand skips the second even when its label
denotes the first formal.

The [quota reader](../workloads/rules/Fields.cod) passes a byte to a
bound action taking a word. That input has its type from the action
contract. Use the same value transfer when reading a result from a
stored action field and when supplying a `here` input. Explicit discard
of a bound action or callback result still prepares the inputs.
A callback returning a loan keeps its declared result owner and access. A callback
taking [a byte offset](../bundled/pcl/Parsing.cod) still needs that
brand. The shared expression reader also checks UTF-8 offsets and
predicate inputs, which keep their existing checks.

### Call an action as a statement

In [Requests.cod](../workloads/rules/Requests.cod), the two calls on
`rules.head` must reach the stored parser. Looking only for a method
would lose the first call before the parser saw any input.

Use the same field lookup as in a value expression. Only a miss permits
member family lookup. Once the field supplies an action, a wrong argument,
absent binding or departure cannot select a different operation.
An action bound directly to a local name uses the same invocation
whether the caller writes `:void` or simply ignores the result.
Both forms preserve effects and cleanup under CoD v0.9.0
[Normal tails in a void context](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context).
An explicit return checks the operand against its own destination.

### Complete a return through a call

[Completions.cod](../workloads/projects/writers/Completions.cod) returns
`visit(stop)` from a grouping callback. A normal return must leave the
supplier. A full callback instead returns `note():void` locally, and
the relay must resume. The returner and relay each have deferred work.
Finishing before the callee or taking the normal path after a departure
would break the observed order.

CoD v0.9.0 [Normal tails in a void context](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context)
distinguishes an ignored result from an explicit departure. Use the
ordinary statement call path for these operands. The selected signature
must supply void or bottom on a bare return to void. An explicit
`:void` also admits a value and leaves an already void call intact.
Discarding a reference result still requires its owner. The call can
fail or depart outward. Only normal completion reaches the same local
or outward exit as a bare `return`.

This covers immediate calls. The seed still excludes named results
here, arbitrary discarded expressions and deferred registration in
a Boolean-returning callee. A Boolean or reference callback used as a
statement still needs explicit discard. The statement reader also
does not retain an explicit discard on a dotted call separately from
an ordinary statement.

### Reach one installation through several cap names

[Restoration](../workloads/projects/writers/Restoration.cod) selects
`Parsing as Parent` and installs `Parent::@reject`. Its child cap
`init` can call that same exit as `init::@reject`. Resolving a new
slot by the spelling of either qualifier would lose the installation.
Resolving by the member name alone would conflate unrelated declarations.

Under CoD v0.9.0 [Cap identity across modules](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Modules.md#cap-identity-across-modules)
and [Selecting cap members](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Modules.md#selecting-cap-members),
[formation](../Seed/Form.lean) binds the existing cap under the received
identifier. A cap can be called `val` where a type cannot. A direct
`export from` contributes only to the outgoing table. In both cases
the ceiling retains every symbol link, including private requirements.
Only the filtered names can be qualified by the client or its child cap.
The prepared [compiler reader edits](../workloads/projects/prepare.sh)
exercise both routes to the same exit and the refusal of private
`@active`. This seed step covers the cap head. Selecting an individual
member into a short name and parent lookup of a private cap remain separate.

In [Rules.cod](../bundled/pcl/Rules.cod), let `Reading` alias `Parsing`
on just the first stored action of `Bound`. Comparing spellings rejects
its initialization from `source`, even though the concrete implementation,
its constructor and its stored actions agree. Check the defining cap link
at every concrete occurrence, including the result. A derived cap with
the same ceiling still has a different link. In the [generic requirement](../bundled/monad/Operations.cod)
the cap is a bound parameter. There each occurrence must refer to that
parameter, even if another name would denote a cap outside the declaration.

## Preserve real source locations

Supply real [CoD v0.11.0 source locations](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#source-locations) from the first use, including the compiler’s own [log origins](Diagnostics.md#which-source-location). Select the site at call binding. A [caller-context default](Calls.md#when-is-a-default-evaluated) uses the requesting call. A definition-context default uses the intrinsic in its declaration. Explicit forwarding preserves the selected value.

Retain original UTF-8 offsets and the selected source's package UUID and logical filename. Number lines from one. Compute the byte column as one plus the distance in bytes from the start of that line. After the prefix `界🚀`, the next character starts at byte column 8. Counting characters would give 3.

The [delivery caller](../workloads/delivery/Answer.cod) selects
`source_location as origin` and declares `{{ return origin() }}` on its last input.
The installed language catalog supplies the nominal type and the
function. A rename preserves the selected fact. A user routine of
the same name still uses its own body. To project `pkg_uuid`, require
the link of the catalog’s own published `UUID` and its two-word layout.
Looking up a visible type of that spelling alone let an imported
lookalike change which formal could receive the value.

For a loose source, carry the root-relative filename alongside the
display name during scanning. In particular, the diagnostic prefix
`project/` on a loose file under `bundled/` must never enter that
filename. The selected token supplies both coordinates. Only loose
sources get the all-zero package marker. Reject intrinsic sites in
installed files and under `.cod/packages/` until their actual package
identities are available.

Each direct use in this subset gets a readonly image. After the image
tag, four aligned 64-bit words hold the UUID pair, line and byte column.
The filename starts at offset 32 from the record with its byte count
and then exactly that many UTF-8 bytes. An ordinary readonly `String`
loan can select it. No stored edge, regional allocation or cleanup is
needed. This representation is private to trusted translation.
Construction of a `SourceLocation` by user code remains outside this step.

The [delivery observer](../workloads/delivery/Answer.cod) asks for
`site:const SourceLocation in static` and passes its filename alongside
a literal to another readonly static input. Follow v0.11.0
[Static literal owner](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/RegionalOwnership.md#static-literal-owner).
For these two types the formal requires an existing image loan.
Prepare the ordinary typed borrow once, check its owner and carry the
same readonly reference. There is no owner argument to infer or
allocation permission to pass. A restriction on a view component
preserves the identity of the image. An abstract owner, even one
spelled `static`, gives no such evidence. An equally spelled runtime
`String` or launch argument cannot satisfy the input by its bytes.

### Supply the requested logging site

Follow v0.11.0 [Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults)
and [Source locations](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#source-locations).
Resolve the direct intrinsic in the procedure’s declaration. Keep its
nominal location input and parameter name on the signature through
renaming and forwarding. A client can lack that intrinsic or have an
unrelated same-spelled routine. Resolving the name again in the client
would change the answer.

The seed admits this default on one trailing static input of a single
free procedure or record procedure method. Prepare the preceding arguments once in order. For
omission or a matching `-> site`, `{{ return source_location() }}` selects
the first token of the written call. A wrapper calling the helper
without a location therefore reports
the wrapper’s own call. Forwarding a value instead preserves the
selected image and skips the default entirely. Even a file without
a supported package identity can forward an existing site.

The single-braced `{ source_location() }` selects the intrinsic token in
the declaration. Save that token with the resolved default. An installed
caller can request the site of a loose declaration. In the reverse
direction, requesting an installed site fails, while passing an explicit
value still works. Eagerly demanding a supported package identity at
declaration would reject that forwarding path.

[Definition-context evaluation](Calls.md#when-is-a-default-evaluated)
belongs at callee entry. For this niladic intrinsic the answer is
immutable image data with no evaluation effects, failure or guaranteed
object identity. Supplying the selected constant when requested needs
no extra parameter or branch in the generated C. This shortcut cannot
evaluate a computed default.

For a record method, carry the selection of the receiver separately
from the token used to look up the method. The actual receiver is
already the first prepared argument. Use its syntax for the position
without evaluating it a second time. For example, a private delivery
observer can take a message and a trailing default.

| Request | First token selected by the caller-context intrinsic |
| --- | --- |
| `state.submit(message)` | `state` |
| `batch.state.submit(message, -> site)` | `batch` |
| `(state).submit(message)` | the opening parenthesis |
| `(state.submit(message)):void` | `state` |

An unknown member or wrong arity still points to the method name.
An unknown requested label points to that label. The single-head
restriction says nothing about language
[overload resolution](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#overload-resolution).
