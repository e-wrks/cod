# CoD seed translator

[Bootstrap stages](Bootstrap.md#what-each-build-establishes) · [Decision](https://github.com/e-wrks/cod-lang/issues/110#issuecomment-8221797814) · [Roadmap](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#building-from-haskell)

The **CoD seed translator** (short **seed translator**) is the Haskell
tool under `translator/`. Use `cod-seed-translator` for the executable
and `seed-translator` on the [project board](../README.md#current-work).

Start from [cfe](../compiler/cfe/__main__.cod) and [cod](../compiler/cod/__main__.cod).
They share [Command.cod](../compiler/Command.cod). Both
[read the compiler sources](../README.md#production-compiler) including
bundled pcl. The open [successor build](Bootstrap.md#what-each-build-establishes)
must complete preparation and produce a runnable compiler.

[Build the translator and inspect both source lists](../translator/README.md#build-and-read-the-compiler-inputs).
At `933e305f` the two commands select 100 common sources and one entry
apiece. Megaparsec reads their headers before body translation.

## Toolchain

Use Stack with [Stackage LTS 25.3](https://www.stackage.org/lts-25.3),
GHC 9.12.5 and [Megaparsec 9.8.3](https://www.stackage.org/lts-25.3/package/megaparsec).
Normally choose the latest LTS. Obtain human confirmation before changing
the snapshot. Use the [shared C and C++ tools](../tools/README.md)
for Clang++ 23.1.7 and C compilation. LLVM upgrades require separate human confirmation.
Packages can provide C++ implementations behind a C interface. The
translator uses the same headers, linker and runtime as those providers.

Check native dependencies with system development tools hidden. Trace
the compiler, assembler and linker invoked by GHC as well as the tools
building the generated program. Check startup objects, the C sysroot,
C++ headers, standard library and unwinder. Run the resulting programs
with a clean environment and check which shared libraries actually load.
Record host loader and platform dependencies separately.

## Trusted translation

1. Parse CoD with Megaparsec into a source tree. Preserve written sites,
   distinctions between names and grammar, nested scope forms and argument
   order. Design for the [full grammar](Parsing.md#complete-the-production-parser)
   and implement the real inputs first.
2. Resolve the facts needed by each trusted use. Merge authorized
   contributions by identity in each [receiving world](ModuleWorlds.md#one-world-two-aliases)
   under local references before selection. Preserve the established
   source interpretation for `using`. Check an [imported helper](ModuleWorlds.md#check-an-imported-helper-before-fusion)
   under the receiving interpretation, including changes in the families
   its body calls.
3. Generate a C++ tree per module and emit its source files. Choose the simplest
   faithful implementation for each caller. Where they save work, consider
   templates for the concrete uses of [HashIndex](../bundled/containers/HashIndex.cod),
   tagged alternatives for sums, explicit receivers for stored functors
   and aggregates for results. A C++ overload set must never decide
   CoD selection. Evaluate each written input once into a local before
   passing values in [formal order](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#argument-binding-and-defaults).
4. Build production with the packaged tools and required native providers.
   Production retains its own pcl frontend, checks, diagnostics, CoD IR,
   execution preparation and LLVM lowering. The translator has no
   dependency on Lean, production IR or another CoD compiler.

Assume correct CoD inputs. Analyze types only as far as faithful
translation of the actual callers requires. Production checks source
validity and delivers diagnostics. Incidental refusals may remain.
Fail explicitly on a required operation
that cannot yet be translated. Record the first actual caller, expected
result and remaining limitation. Preserve behavior needed by that caller
without reproducing production diagnostics or the entire exception model.
[Both bootstrap stages](Bootstrap.md#keep-both-bootstrap-stages-practical)
may run much more slowly to save engineering work. This includes the
translator itself and the first compiler it builds. Optimize only to
remove a demonstrated obstacle to a practical build.

[The first generated program](../translator/README.md#translate-and-run-a-launch)
uses the [shared toolchain](../tools/README.md). CoD v0.12.1
[Host modules](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/BuiltinModules.md#host-modules)
requires C exit for the process operation. Returning a status from
`main` would let automatic objects run cleanup that CoD skips here.
Keep pending CoD cleanup off the C exit handler list too.

## Share operations across callers

Use simple copies, direct representations or an extra traversal of
established local facts when they save implementation effort. Keep
[world isolation](CompilerState.md#one-region-per-module-world) and
[pass boundaries](CompilerState.md#never-restart-a-pass-from-entry).
Avoid multiplying parser nodes, selection routines and emitters for
combinations that reuse the same decisions.

For example, [the case on `check_calls`](../compiler/Command.cod#L122-L124)
has a call as its subject and a nullable result. Read the subject and arms
once. The resolved result distinguishes a nullable loan from a copied
sum. Likewise [`recover_committed`](../compiler/grammar/Selections.cod#L358-L366)
takes two different supplied signatures and returns a nullable target.
Compose the needed input modes, result, access, owner and destination
from the selected declaration and specialize the actual call. These
are directions for those callers. They require no general checker or
upfront rewrite.

Retire temporary replacements as each original compiler body runs.
Report which calls still have bounded implementations. Keep comparisons
that expose a real difference on valid inputs.

### Map the end of an indexed input

A caller locating EOF needs the byte end even when there is no
readable element. Try this operation first against the
[planned pcl capability](Parsing.md#index-the-input-in-its-own-domain).
The [indexed input contract](https://github.com/e-wrks/cod-lang/blob/52f4d9de9ca9d4d2b59fe259d02c10ea63571cc5/spec/libraries/Parser.md#indexed-inputs)
is unreleased. Keep the v0.13.1 [nominal type view](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#named-library-capabilities)
and [call clauses](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#declaration-and-call-clauses).

```cod
export func byte_end(input:const T in O) -> ByteOffset
    ∀[E, I, T <: IndexedInput[E, I], const owner O] {
    return input.byte_offset(input.size)
}
```

The library imports `Bytes` for extension and exports the resulting
view with `data Bytes <: IndexedInput[UInt8, ByteOffset];`. Its
`byte_offset` returns the supplied position, including EOF.
[SourceBytes](../bundled/pcl/SourceStorage.cod) keeps the same identity.
The client selects that view, `IndexedInput` and `byte_end` together.

For the second view take one revision containing just the two ASCII
digits `77`. The [lexer](../compiler/ConcreteLexical.cod) supplies one
piece spanning both bytes. A test provider can therefore borrow that
single leaf. This keeps storage growth out of the comparison.

```cod
type PieceIndex =: UInt64
data One { const ref leaf:const Piece }
data One <: IndexedInput[Piece, PieceIndex];
const func One.@size() -> PieceIndex { return 1:PieceIndex }
func (const One in O).([])(i:PieceIndex) -> ref const Piece in O ∀[const owner O] {
    assert i == 0:PieceIndex
    return self.leaf
}
func (const One in O).byte_offset(i:PieceIndex) -> ByteOffset ∀[const owner O] {
    if (i == self.size) return self.leaf.site.past
    return self.leaf.site.first
}
```

With `bytes` the supplied source and `pieces` the provider over the
retained leaf, compare the two specializations.

```cod
assert bytes.size == 2:ByteOffset
val stop <- byte_end(bytes) where [UInt8 -> E, ByteOffset -> I]
assert stop == 2:ByteOffset
assert pieces.size == 1:PieceIndex
val finish <- byte_end(pieces) where [Piece -> E, PieceIndex -> I]
assert finish == 2:ByteOffset
```

Returning the element count as a byte offset gives the wrong answer
on the second call. Reading at that index is out of bounds in both.
The generic body needs neither arithmetic nor ordering on `I`.
A consuming loop must separately resolve its zero, comparison and
one-step advance using the actual brands and operators.

**Current evidence.** On [#1385](https://github.com/e-wrks/cod/pull/1385)
the production syntax reader accepted the private library and client
and their second formatting matched. Seed `bde5ba90` ran the direct
`bytes.byte_offset(bytes.size)` and `pieces.byte_offset(pieces.size)`
control without either conformance. It checked both counts and
returned 2 for each end. A separate byte control mapped the empty
input's end to zero. These runs establish only concrete calls.
The private draft of the abstract read used an element-mode binder.
That draft predates the ordinary `E` decision. The EOF caller uses
only size and byte mapping. It establishes no abstract read signature.

The seed stops at the opening bracket in `export type IndexedInput[E, I];`
on the byte-only path and in `data One <: IndexedInput[Piece, PieceIndex];`
on the combined path. A separate declaration of the byte conformance
stops at its bracket too. The [declaration reader](../translator/src/CoD/Declaration.hs)
takes bare names at these sites.

**Scope of a fix.** Skipping the brackets would lose the actual
element and index types. Preserve the application through the selected
[world](../translator/src/CoD/World.hs) and specialize the [call](../translator/src/CoD/Calls.hs)
with the same receiver, owner and result as the direct member call.
The current generic producer path supports one type binder. This
caller needs the relation between three. Duplicating the operation
for each input would leave that relation untested.

**Isolated formation comparison.** On a private copy of
[#1387](https://github.com/e-wrks/cod/pull/1387), a declaration and
formation experiment retained the abstract parameters in order.
It represented each applied parent by its defining family and
ordered actual heads. Reconnecting the family alone would leave
the arguments in the source world. Reconnect each actual in the
receiving world as well.

Two clean builds of the private observer gave the same results under
`using` and `import`. Selecting `IndexedInput as Access` preserved the
definition. A second declaration with the spelling `IndexedInput`
stayed distinct. The renamed receivers and axes gave these exact
parents in the receiving scope and its definition view.

| Selected receiver | Applied parent |
| --- | --- |
| `Bytes` as `Wire`, also reached by `SourceBytes` | `Access[UInt8,ByteOffset]` |
| `One` as `Borrowed` | `Access[Piece,Ordinal]` with `PieceIndex` as `Ordinal` |

Both concrete `byte_offset` headers survived separately. The observer
found all three abstract member names but could not prepare their
generic headers or that of `byte_end`. No generic call ran. The probe
changes are outside the seed. Next check specialization and the
two byte ends through the selected views.

### Receive the selected element once

Use the [result mode of the selected producer](Parsing.md#index-the-input-in-its-own-domain).
For the two digits above, the first byte read gives independent
`UInt8` bits equal to 55. The only piece read lends the original
leaf spanning [0,2) as `ref const Piece in O`, with O the actual
receiver owner. Check identity with the retained leaf. Preserve
its lifetime and access. The generic consumer writes
`view element := input[i]` once. The receiving declaration cannot choose
the producer contract. The [bodyless requirement](Parsing.md#require-a-view-result-on-a-bodyless-read)
is now `-> view E`. It introduces no binder. The CoD v0.13.1
[view result binder](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#results-admitted-by-the-view-kind)
has a separate role.

**Separate translation limits.** In private concrete calls on the
same pin, both `view element := bytes[0:ByteOffset]` and
`view element := pieces[0:PieceIndex]` passed the production syntax
read. The seed's [statement reader](../translator/src/CoD/Body.hs)
stopped at the opening bracket. It expects a named call after `:=`.
A named producer returning `ByteOffset` got past that point but
`receiveView` required a lexical record. Widening syntax alone
would still leave that restriction.

Without fresh reception, `pieces[0:PieceIndex]` reaches the seed's
array-only loan path and stops with `expected an array`. Direct field access retained the
original target. Require the chosen indexed member to return that
same readonly target in its actual owner. A copied record or a host
subscript chosen without CoD selection cannot establish this. Revisit
at the first generic reader without gating independent self-hosting.

### Forward a byte or a loan

For [`peek`](Parsing.md#forward-the-selected-read), preserve the result
of the selected producer through the generic return and fresh reception.
The following expectations separate three paths. Looking only at `E`
would classify both scalar reads alike.

| Selected read | What the caller must be able to observe |
| --- | --- |
| `SourceBytes` at index zero on `77` | Independent bits equal to `55:UInt8`, with no source target. |
| The same revision's one piece | The borrowed leaf itself in its revision owner. |
| An indexed member returning `ref const UInt8 in O` | The same scalar target in O, even if its current bits are also 55. |

Compare the loan by identity. Equality of bits or byte spans would
miss a copy. Carry the selected result through cleanup without
evaluating the index or producer again. Check any later explicit
scalar read separately.

For [`take`](Parsing.md#advance-after-receiving-an-element) save the
selected result once at the old index. A return of the received name
uses that saved contract after advancing. A scalar loan still needs
the original owner and target. Do not use the address of the binding
or a lookup at the updated index. Keep the installed rejection path
separate from the normal result through cleanup.

**Evidence at [#1389](https://github.com/e-wrks/cod/pull/1389).**
A private concrete helper returning a stored `ref const Piece in O`
ran with seed `bde5ba90` and preserved the target by identity.
This bypassed member indexing. A separate `read_byte` returning
`UInt8` from `input[i]` stopped at its call with
`unsupported selected result`. The generic client still stopped at the capability declaration.
The three generic outcomes above remain to be demonstrated. Keep this
work independent of the existing byte clients and bootstrap.

### Keep a failed result private

In an isolated [digit choice](../workloads/context/Grammar.cod) on
[f6932823](https://github.com/e-wrks/cod/tree/f6932823e9f947fbe36d6d1c21245d4701d0ba6e),
seed `bde5ba90` stopped at the comma of `where [ByteSpan -> T, P -> O]`
on the assignment. With a fresh `const ref` in the void procedure,
[scopeReader](../translator/src/CoD/Calls.hs) could not use P as
the enclosing result destination.

A private `select_digit(commit:bool) -> ref ByteSpan in P ∀[owner P]`
received the same `choose` call with a fresh `const ref` and returned
that name. Inside `item` the caller assigned the helper result with
`where [P -> P]`. The original two callback bodies ran with
`text_bytes("a界 ++ 3:界")`, `source_lines` and `during`. Both
32-bit and 64-bit parse runs preserved the sentinel after a cut and
delivered the retry span otherwise at packaged `-O0` and `-O2`.
This tests [writable reference choice](../bundled/pcl/Parsing.cod)
with adapted reception. The original example entry also stops at
`behave @print`. No result under `-> view E` was executed.

## Prepare the value or the loan

[CoD v0.12.1](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#argument-binding-and-defaults)
requires explicit values to be prepared once in written order.
In a private copy of [RuneDecode.cod](../bundled/pcl/RuneDecode.cod)
we added a helper returning its first input and called it with
`before(current, try_decode_utf8(current, first, limit, source))`.
The Rune starts at `A`. Decoding byte 66 in [0,1) writes `B` and returns
width 1. The first input must still be 65.

At [f77a56de](https://github.com/e-wrks/cod/blob/f77a56dee59d8cc71788a611e5550bdc6624dde3/translator/src/CoD/Calls.hs#L793-L795)
the selected invocation lost its passing modes. The [two C++ call paths](https://github.com/e-wrks/cod/blob/f77a56dee59d8cc71788a611e5550bdc6624dde3/translator/src/CoD/Cpp.hs#L383-L399)
used `auto&&`. The first temporary still referred to the mutable slot
when the decoder changed it. Through the actual CLI the direct call
returned 66 at -O0 and -O2. Explicitly saving the first value gave 65
at both levels.

Use the selected parameter's passing mode for ordinary calls and calls
with a result destination. Save each value at its evaluation point.
A loan keeps the selected target, so later writes to that target remain
visible. Copy a controller and offset together for movable storage.
Preserve the live slots of writable references and callbacks through
their use. Only then pass the prepared inputs in formal order.

### Forward a readonly array to a nullable result

A [protected binding](Parsing.md#format-safe-parts-of-a-damaged-revision)
can keep its exact bytes together with its statement and finding. An
earlier interface offered a separate optional copy. This smaller caller
exposes the same seed limitation with [copy_span](../compiler/Spelling.cod).

```cod
func copied(source:const SourceBytes in N, keep:bool)
    -> ptr const SourceBytes in R ∀[const owner N, owner R] {
    if (!keep) return null in R
    const ref copy = copy_span(source, 0:ByteOffset, source.size) where [R -> S]
    return copy
}
```

With `keep` true the required readonly result of `copy_span` supplies
the present pointer in R. Preserve [CoD v0.13.1 access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement)
on that same target. At [d09ed8ea](https://github.com/e-wrks/cod/blob/d09ed8ea9c6ed67c19196ef0a4d86dd4ae8b851c/translator/src/CoD/Calls.hs#L2008-L2011)
seed `bde5ba90` stopped at `wrong pointer result` when the caller received
`copied(input, true) where [N -> R]` into `ptr output:const SourceBytes in N`.
The nullable array return path expects a pointer or a writable array loan
with allocation permission. Revisit this conversion when a caller needs
that interface. The current optional binding has a required bytes field.

## Decide in CoD before generating C++

Trust the validity of the input. For every admitted operation the
translator still owes the caller its CoD behavior. Use a C++ facility
only after establishing the corresponding CoD decision. For example,
`auto` can preserve an already converted value. It can also silently
retain an eight-bit result when the CoD local needs 64 bits.

Before merging a change, Design follows the affected expression from
the selected vocabulary and local declarations through the generated
operations. Derive an expected result from the released rule. Run the
caller and a valid contrast that would expose the relevant mistake. Check
the owner, active bindings, cleanup and failure path where they matter.
A successful build or agreement between two optimization levels alone
cannot establish the answer.

For example, observe which overload receives the size of a byte array
through a view. The [launch comparison](../translator/README.md#acceptance-for-trusted-inputs)
distinguishes the array axis from two other types with the same storage.
Rejecting an ill-typed comparison would give no evidence about that call.
Never require rejection of invalid source for delivery, merge or progress
toward self-hosting. Development should challenge a proposed requirement
before adopting it if it exceeds this scope or diverts effort from the build.

If the translator lacks the required behavior, fail at the unsupported
use before emitting a usable program. Report the source location and
operation. Continue implementing required compiler operations and raise
a genuine obstacle early with its caller, consequences and alternatives.
The limited exception support below does not license a changed normal
return, a wrong handler or early destruction of an active binding.

### Cases that passed translation with the wrong meaning

The [reviewed draft](https://github.com/e-wrks/cod/tree/6392aa408efe6df175e8e649d851fa4921c0623b/translator)
accepted all six cases below through `cod-seed-translator cpp`.
Compiling the separate units with packaged Clang++ 23.1.7 at `-O0` and
`-O2` gave the same failures. These are historical observations on that
revision. Check subsequent changes against the expected behavior.

| CoD decision | Observable contrast at that revision |
| --- | --- |
| [Return target](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access) | `once` invokes a single-brace body, then exits 9. An empty body reaches 9. A `return` must leave its lexical supplier and let that caller exit 7. Both gave 9 because the C++ lambda returned locally. |
| [Lifetime of an installation](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#symbolic-storage-categories) | A taken `if` installs ticket 2 over 1. A later read in the same owning scope must see 2. It saw 1 when the block guard unwound. Check restoration to 1 on actual scope exit, including cleanup and resource release. |
| [Stored reference](Ownership.md#keep-four-facts-separate) | Check the link slot at the owner's edge width and the selected object at its own alignment and extent. A one-byte cell at the next byte or at the end of storage aborted at both widths. Unrelated padding made the aligned final cell work. |
| [Grouping](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Modules.md#selecting-user-defined-infix-operators) | With `(-) as (>)`, `9 > 4 + 1` means `(9 - 4) + 1` and yields 6. Grouping by the new spelling yielded 4. The original spelling and explicit left group yielded 6. |
| [Numeric inference](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#numeric-inference-and-text-literals) | With no other evidence or directive, `val n <- 1` establishes `Int64`. The branch `n - 2 > 0` was taken after an unsigned translation. |
| [Explicit conversion](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#numeric-inference-and-text-literals) | Widening the first UTF-8 byte of `"A"` to `UInt64` and adding 300 back into the same local must leave 365. The inferred C++ slot held 109. Establishing the wide slot first gave 365. |

Use the written order to evaluate inputs once. C++ parameter order or
function argument evaluation order cannot supply that guarantee. Resolve
the actual constructor before using aggregate or default initialization.
A storage field alone establishes neither a constructor nor permission
to omit its body.

## Generate a source directory for each module

[The counterexample at 047b336b](../translator/README.md#correct-the-shared-tables-before-extending-translation)
showed that a foreign head could query another scope.
[The correction at 6392aa40](../translator/README.md#isolate-each-receiving-world)
confines references to each receiving world and generates separate C++
translation units. Preserve both boundaries as more callers enter the build.

1. Start each module with its own [local references](CompilerState.md#one-region-per-module-world).
   Check declarations, signatures, fields and demanded bodies in their
   proper interpretations. Transfer only authorized descriptions and
   [rebuild the references locally](ModuleWorlds.md#end-the-distinction-at-world-formation).
2. Use the original [method definition keys](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Modules.md#method-definition-keys)
   to distinguish contributors and overloads. A temporary key for a loose
   source build stays within that build. Report its limits separately
   from production UUID support. Resolve selection before lowering. A call carries a checked target in
   the required interpretation. A build driver may schedule that target
   by a linkage name. Fusion can explicitly obtain the established
   operations from several worlds. It cannot assemble a candidate set
   from them or select a body by its source location. Preserve private
   helper calls and distinct interpretations of one declaration.
3. Generate C++ separately into **one source subdirectory per selected
   module**, using its package and logical path to keep files apart.
   Account for modules that only forward selections. Keep equal relative
   paths in different packages distinct. The directory layout supplies
   neither declaration identity nor evidence of isolation.
4. Compile the units separately with [packaged Clang++](../tools/README.md)
   and link them with their native providers. Give shared C entry points
   such as `input_bytes` and `output_bytes` one definition each. Preserve
   initialization order and one active dynamic context across calls
   between units, including checked exits and restoration.

Verify the boundary with the [Session counterexample](../translator/README.md#correct-the-shared-tables-before-extending-translation)
and the [two Parcel orders](ModuleWorlds.md#one-world-two-aliases).
Check the private helper separately. When the relay exports only the
policy, its own call must still return 29 while a client selecting
the base family independently gets 11.
At [e9028776](https://github.com/e-wrks/cod/tree/e90287761296265d975bab134196d6f1401637b3/translator),
the linked direct overload comparison gave 11 and 29. Routing the
second call through the imported helper gave 11 twice. Switching that
helper to `using` left the generated C++ unchanged. Both optimization
levels exposed the error despite correct directories and rejection of
foreign lookups. The [imported helper comparison](../translator/README.md#check-imported-helpers)
now exercises both interpretations and a mixed selection outside the
translator's coverage. Report formation evidence separately from executing a call. Compare the
source inventory with the generated directories and run an actual linked
client across units. A successful link cannot establish world isolation.

## Calls and cleanup

Keep compilation single-threaded through self-hosting. A lambda can
retain lexical slots and the applicable control destination of its
supplying activation. Calls nest, and recursion creates fresh activations.
The invocation supplies the current dynamic bindings. In
[Relay.forwarded](../workloads/output/Relay.cod), only `during` installs a
writer. The forwarded body must send byte 98 there. See CoD v0.12.1
[Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access).

In the same file, `write(false, left, right)` sends both `x` and the deferred
`d` to the right. Independent C++ guards that first undo the later
installation lose the second byte. Drain defers for the full scope in
reverse registration order with slots, resources and installations live,
then restore and release. A scope guard can enforce that order on exit.
A targeted private C++ exception can carry a far return to its intended
activation. Preserve the required checked outcomes, including a failed
write skipping flush in [StandardError](../bundled/os/file/StandardError.cod).
Translate provider failures at the C boundary. Document any difference in
exception aggregation that affects a trusted input.

## Replay the required symbols

[The rate reader](../workloads/symbols/rate/__main__.cod) installs
`@read` while `@rate` holds 10 and replaces the rate with 20. The
two `behave` calls must return 20 on either side of `perform`, which
must return 10. All three use the same installed procedure.

[The provider](../workloads/symbols/Tariff.cod) adds a synchronous
input. Only `@rate` is outstanding in its `@quote` family. The
[client](../workloads/symbols/__main__.cod) installs the family with
debug disabled, enables it and supplies a new body at each call.
The body sees true during replay. Its first increment survives
restoration. The second call uses the current rate and increments
the same counter to two. Replaying all active bindings would hide
the new flag. Saving and restoring all caller bindings around the
correct replay would still undo the increment.

### Choose the snapshot in the calling interpretation

1. Resolve a symbolic variable or procedure to its defining identity
   before assigning a slot. Keep the symbol and its named family
   distinct through [publication and renaming](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Modules.md#publishing-a-symbol-and-its-family).
   One identity gets one slot across aliases. A selected family
   belongs to an established interpretation. Its methods supply
   the invocation choices and requirements.
2. At each use, subtract the identities definitely supplied there.
   Account for the evaluation of installation operands before
   publishing the new binding. Include reads, field writes, explicit
   demands and transitive calls. Intersect definite supplies on paths
   continuing past a join. Union the outstanding requirements of all
   visible methods in that family, even an overload that will not
   run. Propagate through recursive calls to a fixed point. Preserve
   the family at each use until this step is complete. A selected
   object link alone can miss another method's requirement.
3. Capture the resolved set once at the reached installation. A
   later supplied body belongs to its supplier. Its private
   requirements cannot enlarge the installed provider's snapshot.
   Resolve unsupported uses before publishing a generated tree.

This pass over established calls lets selection stay independent of
the binding values at runtime. See CoD v0.13.1 [Incoming bindings](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#incoming-bindings-and-checked-departures)
and the [family rule](https://github.com/e-wrks/cod-lang/blob/v0.13.1/design/SymbolicDynamicScope.md#family-wide-effect-requirements-before-20).

### Save and restore the same ranges

Generate one fixed, aligned native TLS layout for the target. Use
the target C alignment, field offsets, tail padding and array stride
throughout. Include presence in the slot layout. The base must
satisfy the strongest alignment. Copy only the required slots with
`memcpy`, including their presence. Adjacent slots outside the set
must remain live. Keep each snapshot independent of subsequent
writes, including writes in an earlier invocation of that handler.
See the [fixed slot decision](https://github.com/e-wrks/cod-seed/blob/5221c5a44b86305b1c676ec6ea263979111618c0/design/CallEntry.md#thread-local-slots-and-variable-length-state).

Keep [bits fields](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#writing-a-field-of-an-installed-bits-value)
inline. Copying a pointer to a mutable record would replay later
writes. A view borrows its live slots. A reference retains its
actual owner and locator across backing movement. Copying the
binding neither rolls back nor extends the target's life. Keep
resources, controllers and nontrivial handler storage outside the
copied bytes. Retain the hidden installation through restoration.

For both [invocation forms](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#procedure-call-forms),
obtain the installed handler first. Prepare arguments once in
written order under the caller's bindings. `behave` uses those
bindings throughout. For `perform`, save the caller's corresponding
slots and install the snapshot only after preparation succeeds.
Keep the supplier's live activation and control destinations.
Save the result before cleanup. Restore exactly the saved ranges
after callee cleanup on every exit, including transfers through
nested replay. See [captured values](https://github.com/e-wrks/cod-lang/blob/v0.13.1/design/SymbolicDynamicScope.md#captured-values-and-call-behavior)
and [selected worlds](https://github.com/e-wrks/cod-lang/blob/v0.13.1/design/AheadOfTimeExecutionPreparation.md#selected-worlds-and-required-dynamic-context).

### Verification boundary

At [#1460](https://github.com/e-wrks/cod/tree/2fe955688f3fce8e0e5fc829387d5c1fbf15d479)
the [seed translator](../translator/src/CoD/Cpp.hs) emits a native
thread-local context. The handle, view and synchronous exit paths
have scoped restoration. Installed records use a pointer to a
location. Seed `bde5ba90` stops at `@rate` in both new inputs.
The production reader built at `500d166f` reaches pending program
preparation on each. Neither result demonstrates native delivery.
At [20e098ee](https://github.com/e-wrks/cod/commit/20e098eee9366e1b3e01f83ccc7a2e640452e912)
[both callers](../workloads/README.md#check-symbolic-replay) run
natively. The [build comparison](../translator/README.md#replay-symbolic-bindings)
also covers the production readers after #1465. This work adds no
prerequisite to [independent self-hosting](Bootstrap.md#what-each-build-establishes).

### Follow an uncalled method to its cleanup

In the [overload comparison](../translator/check-symbols.py), the
provider calls `relay`, which invokes `inspect(7:UInt64)`. The Boolean
overload of `inspect` can still require `@audit`. The snapshot is
observable because a later callback reads that slot before the call to
`relay`. It sees 11 if the family requires the incoming binding and
22 if the binding is supplied locally on every relevant path.

[Requirements](../translator/src/CoD/Requirements.hs) visits resolved
operands for two purposes. Ordinary code reachability follows the
selected links. For installations the translator also demands the
bodies of visible overloads in the established interpretation, then
computes their incoming sets together. A nested `behave` follows the
installed procedure. A nested `perform` brings its own saved ranges.
See CoD v0.14.0 [Procedure call forms](https://github.com/e-wrks/cod-lang/blob/v0.14.0/spec/Calls.md#procedure-call-forms).

The forward walk records supplies at use sites. A delayed read needs
the bindings at drain. Working backward from exits identifies which
later supplies are guaranteed after **that registration**. With
`defer { check_rate() }` followed by a literal installation and a
return, the callback sees 22. An early return before registration
leaves that result unchanged. A return between registration and
installation can drain the read immediately, so the callback sees 11.
A potentially failing assertion there, including one in a helper,
has the same consequence. The overload never runs in this comparison.
The analysis tracks the possible departure independently of runtime
support for throwing and aggregating exceptions. See v0.14.0
[Incoming bindings and checked departures](https://github.com/e-wrks/cod-lang/blob/v0.14.0/spec/Calls.md#incoming-bindings-and-checked-departures)
and [Family-wide effect requirements](https://github.com/e-wrks/cod-lang/blob/v0.14.0/design/SymbolicDynamicScope.md#family-wide-effect-requirements-before-20).

### Keep replay within the supported contracts

[Calls](../translator/src/CoD/Calls.hs) admits one free method with
a copied result for the symbolic procedure. An overloaded symbolic
installation or an ambiguous interpretation for a captured `behave`
stops translation before output. For a caller needing either, retain
the distinct installation choices and their complete requirements
before widening dispatch. Ordinary overloads reached by the provider
already contribute their whole family.

The [runtime](../translator/runtime/delivery.hpp) copies one complete
`Slot` per required identity. Its inline bits support fixed scalar and
embedded fields with the same layout at both owner widths. Each
`Range` includes presence and padding. Borrowed targets and procedure
snapshots stay in stable activation storage outside the copied bytes.
[Emission](../translator/src/CoD/Cpp.hs) places the replay guard after
argument preparation and outside callee cleanup. A checked I/O failure
through two replays tests both ends of that lifetime. The inner defer
sees the replayed rate and the outer handler sees the caller's rate.
General exception aggregation remains outside this comparison.

## Region storage and access

Keep ordinary C++ values for stable lexical storage, control flow,
scoped cleanup and native handles where they already work. A region
controller can likewise have a C++ owner. Keep nontrivial objects
outside the bytes that move when the backing grows.

Start with the former Lean seed's generated C
[`Ref`](https://github.com/e-wrks/cod/blob/9bf9628ac8fc7543f678946bfef8bcc8cffc5249/Seed/Runtime.lean#L13-L30)
and [`reserve`, `read_edge` and `write_edge`](https://github.com/e-wrks/cod/blob/9bf9628ac8fc7543f678946bfef8bcc8cffc5249/Seed/Runtime.lean#L89-L130).
See [Pass the owner and the selected offset](LeanSeed.md#pass-the-owner-and-the-selected-offset)
for the reasoning. Adapt the algorithms in the translator as the current
callers need them. The historical seed and runtime stay outside the build.

Keep the actual owner and offset from selection through the last use.
Resolve the current base at the immediate load or store. For a valid
scalar representation, `memcpy` between backing bytes and a local scalar
avoids treating raw storage as a live C++ object. Check alignment,
extent and representability first. A stored edge uses its containing
owner's 32- or 64-bit width and can only point within that owner.
Reserve zero for absence. Keep [authority and identity](Ownership.md#keep-four-facts-separate)
independent of physical addresses.

The [first tree acquisition](../translator/README.md#acquire-the-syntax-tree)
uses a flat record. When a loop adds many nodes, copying all used bytes
on every allocation would make total copying quadratic. A separate
capacity with bounded geometric growth can avoid those repeated copies.
Keep logical extent and format limits checked on every reservation.
Follow the [two destinations for `text_bytes`](Ownership.md#two-destinations-for-text_bytes)
and CoD v0.12.1 [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#binding-access-and-placement).

## Evidence for each stage

- Build `cod-seed-translator` from the pinned inputs twice in clean locations.
  Compare its results on the same callers and record the actual build
  commands, tool versions, selected dependencies and output checks.
- Translate each production entry and build it with the packaged tools.
  Check its real source closure, a changed dependency, error delivery and
  protection of existing output. Record any explicit refusal. A reader
  can pass these checks before it can emit a program.
- Use the first production compiler's saved build to compile its own
  sources and selected dependencies without the seed or a booter. Run the
  successor on an independent program with a known result. Keep the
  [immediate and saved results](Building.md#one-compiler-two-entries)
  distinct. Record revisions and command lines at each stage.

Use earlier workloads as independent controls where relevant. Replaying
every old fixture and completing peripheral grammar work can wait until
after the independent build. Revisit the pending byte array construction
in [text_bytes](../compiler/Spelling.cod) when production checking resumes.
