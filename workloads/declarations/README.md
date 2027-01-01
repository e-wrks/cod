# Read the checkpoint declarations

[Example expectations](../README.md#retained-cod-examples) · [Production parser](../../design/Parsing.md) · [CoD v0.8.5 doclets](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#module-and-definition-doclets) · [Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#comma-separated-lists)

The [client](__main__.cod) supplies the complete [pcl checkpoint definitions](../../bundled/pcl/State.cod).
The [clean build](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh) compares the supplied bytes with
that file before running the native program. The program reads three
independent revisions and prints their byte counts, `478 467 478`.

| Revision | Field in ParseState | Start of the final enum | Findings |
| --- | --- | ---: | --- |
| Original | `visible:GrammarMark` | 382 | None |
| Remove [161,172) | `visible:` followed by a comma | 371 | Expected field type at [161,162) |
| Restore the bytes | `visible:GrammarMark` | 382 | None |

The [reader](../../compiler/Parser.cod) keeps the missing type at [161,161).
The comma belongs to the list. The next field and all later declarations
survive. A field with an empty type span differs from an enum member, which
has no field type. The damaged revision reaches EOF and fails the clean
syntax check.

After the parse runs retire, the [observer](Check.cod) uses each tree's own
byte spans to reconstruct the brand, products and enum with their names,
bases and members in written order. It also checks the module doclet,
empty default group, publication marks and declaration boundaries.

## Which payload has a name?

In `data Limits = Both { Int64, Int64 } | Bounds { low:Int64, high:Int64 }`
the two `Both` fields have distinct positions and no labels. The
[observer](Check.cod) walks their types in order and checks that
`Bounds` still has named fields. An empty alternative has neither list.
In `Scaled` the first and third positions carry different doclets.
The middle position has none. The client also distinguishes the arrow
and output in `func(UInt8) -> bool` from the unit in `func(m)`.

In a disposable `Scaled` run at [f670317b](https://github.com/e-wrks/cod/tree/f670317b49cc11a355e77c4976b4b3919cbcc15d)
I moved the syntax owner's backing after the [callback](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#keep-a-pointer-local-to-one-callback)
had read each type and before it reserved the field. The three selected
offsets were 496, 0, 856 with a 32-bit tree and 688, 0, 1216 with a
64-bit tree. These numbers describe this run only. The outline matched
the same expected text at both widths and at `-O0` and `-O2`. Clearing
the selected offset before storage broke the comparison in all four
runs. Clearing the local pointer after field construction left the
ordinary workload output unchanged.

These are [declaration checks](../../compiler/Inventory.md#positional-sum-payloads).
For the construction rules see CoD v0.11.0
[Nominal declarations and construction](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#nominal-declarations-and-construction).

## Supply the byte offset definition

Run the [Example expectations](../README.md#retained-cod-examples) from the
repository root. The executable needs the installed operator catalog,
`bundled/bytes/Storage.cod` and `bundled/bytes/__modu__.cod`.
[Dependencies.cod](Dependencies.cod) reads them in that order through
the bundled file API. Each provider's temporary tree and session can
retire once its publication has been copied into the project. The
in-memory State revision then resolves `ByteOffset` with a fresh
session. The [file client](../sources/README.md) uses the same setup.

## Choose where to keep the line index

The [client](Check.cod) supplies bytes in [FileBytes](../../bundled/os/file/Storage.cod).
The compiler's [source_lines](../../compiler/SourcePosition.cod) counts LF in
those bytes, reserves the exact number of starts and fills them once.
`where [N -> B]` places the result beside the retained tree. The outline
caller uses `where [here -> B]` for a temporary index. The input can be
readonly in a different owner. The caller must supply allocation authority
for B. Borrowed array inputs still use `copy_source`, which counts lines
during the copy.

The seed admits a single labeled allocating owner on a call binding a
reference result. It checks agreement with ordinary arguments and passes
a separate backing only when no argument carries that owner. Forwarded
lexical placement through `owner there` and general explicit clauses remain
outside this slice. See CoD v0.8.5 [call clauses](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#declaration-and-call-clauses)
and [owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#owner-qualified-construction).

## Where does the selector end?

The [outline client](__main__.cod) reads `using "./Defs.cod" type slot[i] <- y`.
The request selects `type`. The next module statement starts at `slot`.
In `import "./Defs.cod" func f({ x <- y })[i] <-:+ z` the selection
is `func`. Only the value transfer after `[i]` settles that boundary.
The earlier write belongs to the argument.

In `using "./Defs.cod" data Row[X] { x:X }` the request has no
selector. The outline retains the product declaration and its type
parameter. The [project comparison](../../compiler/Inventory.md#a-selector-before-a-named-destination)
also checks which names reach the receiving world.

### A field assignment or swap after the path

Compare `using "./Defs.cod" type obj.n = v` with
`using "./Defs.cod" type Row = T`. The [client](__main__.cod)
checks that the first request selects `type`, leaving the field
assignment to the statement reader. The second request has no selector
and the next declaration is a synonym. In `import "./Defs.cod" data slot[i] <-> other`
the swap also leaves `data` on the request.

The [project checks](../../compiler/Inventory.md#a-selector-before-an-assignment-or-swap)
compare the actual destination and swap operands with the same inputs
separated by a semicolon.

### When does one bracket contain an index?

In `using "./Defs.cod" type slot[1] = v` the digit rules out a
declaration binder. The same is true of the call in
`slot[g(y -> arg)]` and the operand after `not` in `slot[not flag]`.
The [outline client](__main__.cod) checks the selected name in all
three cases. [Project comparisons](../../compiler/Inventory.md#one-bracket-before-reference-assignment)
also check the actual reference assignment and a later error.

Contrast `data Maybe[(val | ref | ptr) T] = Nothing {} | Just { value:T };`.
The parenthesized modes introduce a binder. Here the request uses
the default selection and `data` starts the declaration.

## Discover requests before dependency lookup

The [outline client](Check.cod) can inspect the request for `ByteSpan` as
`Span` and the original name of a re-exported operator before acquiring
their defining sources. A [field](../../compiler/Syntax.cod) retains
its written mode, binding qualifier and target qualifier separately.
For example, `const ref target:Node` has a fixed binding and a writable
target. See CoD v0.8.5 [stored fields](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#stored-fields)
and [binding and access](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#binding-access-and-placement).

The `Flags` outline checks both positions of `const` on a plain field
and with explicit `val`. The retained type span begins at `bool` in all
eight forms. A leading `const` sets `fixed`, one after the colon sets
`readonly`, and either can occur without the other. The last two
fields use `val` and `const` as names. This checks spelling and extent.
See CoD v0.8.9 [type names](https://github.com/e-wrks/cod-lang/blob/v0.8.9/spec/Source.md#type-names)
and [stored fields](https://github.com/e-wrks/cod-lang/blob/v0.8.9/spec/Storage.md#stored-fields).

The [parser](../../compiler/Parser.cod) collects once per request.
[Check.entry_outcomes](Check.cod) compares empty input and a stray
`)` with the same inputs after a seven-byte comment and CRLF.
The [initial look](../../design/GrammarRules.md#enter-the-grammar-once)
turns each empty outcome into a consumed one when it skips the prefix.
Both failures finish with a single `routine declaration` expectation
at the unmatched token. No declaration or gap has been registered.

The lower-level `collect` needs the module's progress installation.
[Check.collected](Check.cod) selects `with_progress` and `reported_here`
from [compiler/grammar](../../compiler/grammar/__modu__.cod). A direct
caller can return the collected unit in its own owner N.

```cod
return with_progress() where [Unit -> T, N -> O] {{
    const ref unit = new_unit() where [N -> N]
    collect((request) => {}, unit, source, lines, session, issue):void
    return unit
}}
```

The two unmatched closes set local progress at the end of collection
without registering an extra finding. A missing initializer alone leaves
one registration. Adding a stray close leaves that registration and a
terminal failure. `export Missing` is clean at this boundary because
checking the binding belongs to formation. Each case starts both a failed
and a clean nested outline and checks that the outer answer survives.
The regular [revision operations](../../compiler/Revision.cod) and
`read_outline` establish their own installations.

The empty operation above leaves every linked request available without
opening a file. In [Check.acquire](Check.cod), the module reader supplies
a resolver instead. Both A and B are absent. At A the first request is
already visible but the following initializer has yet to fail. At B that
failure is the sole registration. After formation the ordered bundle has
A, the initializer, B and the terminal rejection on the unmatched close.
The cursor stays at byte 49. Only the first three are registrations.
The document, source and line index belong to `tree`. The diagnostic
visitor checks the last expectation in the separate `run` region.
Both use [the owning declaration](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#lend-a-local-from-its-declaring-full-scope)
to name the actual owner.

[Check.origin](Check.cod) reads a broken child whose own tree and run
retire before the first supplier returns. The parent is still clean in
that supplier. An intervening `std:exceptions` selection consumes no file
answer. At the next file request the parent has `dependency_failed()` alone.
The missing path adds a local cause. At the last request both flags hold
and the parent's parse history still has no registrations. The two local path failures
are registered during formation. The child's failure adds one message
at [0,0) after local checks. The visitor checks that it has no unexpected
token and names `Broken.cod`.

`entry_outcome` receives the bundle from
`run.session.finish_diagnostics(run.issue)`. Only the readonly result
goes to `entry_reports`. The [earlier seed](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/Seed/Select.lean) uses the declared
target of the required field to select the method with its arguments.
It reads the receiver once before evaluating those arguments. Even if a
later argument changes the binding, the call uses the saved target.
A [direct assignment](../projects/Reading.cod) checks the delivered
target, owner, access and nullability before writing the slot. The
destination does not select a different method. See CoD v0.8.8
[Declaration and call clauses](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaration-and-call-clauses).
The seed supports a named receiver or one required component here.
Nullable receivers still need a presence check.

On a reference or pointer receipt, the placement clause belongs to the
call. Write it after the argument list and before any trailing callback,
as in `p.active.fresh() where [here -> W] {{ observe() }}`. Parentheses
around that entire expression preserve the placement. Closing the group
before `where` cannot supply an owner for the enclosed call.

An independent outline request returns a readonly `Outline`
with unresolved requests and type declarations under the input owner.
The last example records `./Absent.cod` and reaches the private type
`Later` after `a ⊗ b + c`. It needs neither the file nor ranks for
those operators. Inspect the findings before releasing the parse run.
A [compilation request](../../compiler/Revision.cod) uses its own
collection, forms the vocabulary and groups its saved
chains. There is no conversion from an outline to a successful revision
or a publication. [Integrated formation](../../compiler/Formation.cod) now selects
[ordinary types](../projects/README.md#follow-the-defining-type) and operator families.

The [file-backed client](../sources/README.md) uses the same observers.
The complete [compiler syntax source](../../compiler/Syntax.cod) can be
supplied to `outline_of` with its expected request and declaration list.
This check exercises the source's own record fields and recursive links.
The checked-in example keeps a short caller with both kinds of qualifiers.

This stage reads supplied bytes. It handles a leading module doclet,
empty defaults, simple type synonyms and brands, named field types and
enums with a named backing and implicit member codes. Named arrays retain
a located axis type and a separate element span. The
[Rates caller](../projects/README.md#keep-the-representation-and-unit-together)
checks the unit on the axis and two units on stored fields.
The [project reader](../projects/README.md#locate-a-type-doclet)
uses the same declaration renderer for type doclets. Member doclets,
general type applications, callable selection and checking remain separate work.

The outline also distinguishes `export from "./Characters.cod" { initial, following, }`
from an import. It preserves the path and both selectors before a
provider is needed. Both predicates come from [Characters](../../bundled/pcl/Characters.cod).
See the [two receiving worlds](../worlds/README.md#publish-without-a-local-binding).
