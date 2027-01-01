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
