# One expression under two selections

[Production parser](../../design/Parsing.md#group-with-the-selected-vocabulary) · [CoD v0.8.5 module lookup](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#selecting-a-module) · [Operator selection](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#selecting-user-defined-infix-operators) · [Grouping](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#user-defined-infix-fixity)

The [project client](Score.cod) supplies two different definitions of
`(⊗)`, each multiplying its operands. Both clients select addition at
1500. They read the same routine.

```cod
func score(a:UInt64,b:UInt64,c:UInt64) -> UInt64 { return a ⊗ b + c }
```

| Defining file | Selected rank | Tree | Observer at 2, 3, 4 |
| --- | ---: | --- | ---: |
| `low/Math.cod` | 1450 | `a ⊗ (b + c)` | 14 |
| `high/Math.cod` | 1550 | `(a ⊗ b) + c` | 10 |

[Example expectations](../README.md#retained-cod-examples) for the native
output `14 10`. The observer applies the two known operations to the
located tree. It makes no decisions about precedence. [Overload resolution](../../design/CoDIR.md#what-does-the-call-still-need)
and execution of input programs belong to later compiler work.

## Check publication and lifetime

The [driver](Read.cod) gives each read a fresh tree region and parse run.
It supplies one revision per package-relative path and role, with dependencies
before consumers. The [catalog literal](__main__.cod) is compared byte for
byte with [cod/operators](../../bundled/cod/operators/__modu__.cod) by
[the clean suite](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh). Only the supplied catalog role
establishes intrinsic declarations.

The [formation code](../../compiler/Formation.cod) copies public spelling,
defining filename, original family name, significant rank digits and
associativity. This observer uses one project and a separate catalog for
top-level operator families. The source tree and private
bindings can retire immediately after publication. The [grouping step](../../compiler/Grouping.cod)
receives an ordinary pcl table with no lookup path.

- Supply the two definitions in either order. The low namespace re-exports
  `(⊗)` as `(⊙)`. Selecting it back as `(⊗)` alongside the direct definition
  preserves one family. Its helper still groups at 1450 after reading both clients.
- Two origins under one unused spelling conflict even with identical ranks.
  Check both original filenames, both family names and the entire conflicting
  span. Different local names work. A use of `甲⊗+乙` reports the whole `⊗+`.
- [reserved_catalog](Score.cod) submits ordinary project text at the
  catalog spelling. A later request for either `cod/operators` or
  `cod/operators/__modu__.cod` must report the builtin conflict at the
  written path. This holds after a clean or a failed project read.
  Only the supplied catalog has intrinsic operator authority.

## Reject a complete selection during formation

While switching the score calculation to the high rank, leave the
earlier group asking for a name that the low provider does not offer.

```cod
using "low/Math.cod" { (⊗), Absent }
using "high/Math.cod" (⊗)
using "cod/operators" (+)
func score(a:T,b:T,c:T)->T { return a ⊗ b + c }
```

The [reader](Read.cod) retains one finding on `Absent`. After the
parse run ends the [score visitor](Score.cod) gets 10. The high
selection supplies the rank, so multiplication groups first. Getting
14 would show that a rejected group changed the expression. Both
requests parsed completely. The [receiving world](../../design/CoDIR.md#commit-the-selected-group-together)
admits only the successful group and the independent addition.
See CoD v0.10.0 Modules, [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.10.0/spec/Modules.md#public-selectors)
and [Selecting user-defined infix operators](https://github.com/e-wrks/cod-lang/blob/v0.10.0/spec/Modules.md#selecting-user-defined-infix-operators).

## Recover a selection before formation

The [damaged project](Read.cod) supplies this unit with LF between lines.

```cod
using "cod/operators" (+)
using "low/Math.cod" { (⊗) as (⊙), (⊗), , (⊗) }
using "./Missing.cod" { E { ..; }, F { func as x }, default { X }, }
using "high/Math.cod" (⊗)
func score(a:T,b:T,c:T)->T { return a ⊗ b + c }
func lost(a:T,b:T)->T { return a ⊙ b }
```

The second comma at [72,73) rejects the first group. The semicolon at
[112,113) interrupts the next member list. Recovery consumes its close
and uses the comma to resume scanning the outer group. The sibling head
`F` opens another member list. Here `func as x` selects an operation.
Treating it as a routine declaration loses the high-precedence import.
The earlier example placed that alias directly in the outer list.
The `default` selection still exercises that outer boundary. Neither
member list supplies a binding.

The earlier addition survives. The selection from high supplies the only
`⊗`, so the [observer](Score.cod) gets 10. The tentative alias `⊙` remains
unavailable at [262,265). All three findings survive in order. The tree
reaches EOF with two requests and two routines. It fails `parsed_cleanly`
and contributes no public definitions.

After `recover_group` releases the parse run, `retained` traverses
the first request at [7,20) to its successor. A full synchronous
callback returns that successor to `check_tail` as a required readonly
reference. Its other argument, the unit, supplies the same nonallocating
owner N. The callback has no owner slot to fill when invoked. The
observer requires [158,171), checks it against the independent tail
link and checks for a null successor. The two abandoned paths at
[33,45) and [89,102) would each fail that comparison.

See CoD v0.8.8 Calls, [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#direct-lexical-access)
and [Declaration and call clauses](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaration-and-call-clauses),
and Storage, [Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#owner-qualified-construction).

The [reader](../../compiler/grammar/Selections.cod) gives each selection its own
[pcl recovery boundary](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/Parser.md#transactional-parsing-state).
In `read_request`, [`recover_committed`](../../bundled/pcl/Parsing.cod)
delivers a complete request on ordinary success and null after successful
synchronization. On rejection the caller never reaches the append.
Only the present arm links the request and increments both counters.
Opening the group commits the item. The comma list requires a first
selector and leaves the closing brace for the selection rule. All
selectors, aliases and nested members stay on one private request until
that rule succeeds. A damaged group leaves no link for discovery to
follow, even when its earlier selectors were complete.

A nested selector such as [`Result { Decoded }`](../projects/types/FirstRune.cod)
has its own [member list](../../compiler/Inventory.md#choose-a-member-list).
For [`Ordering {..}`](../projects/types/OrderClient.cod) the first arm of
`choose` checks the whole lexeme before saving its span and advancing.
A miss leaves the lexeme untouched. The second arm creates its own list
and checks for a following declaration before reading the member name.
Both arms return a list and leave the closing brace to the common rule. A missing close after `..` therefore reports `}` directly.

Inside an outer selector group, `default { (==) }` can select a head
named `default`. The [outline example](../declarations/__main__.cod)
also uses this spelling after `as`. After the path or a standalone export
mark it starts a default group. A deeper `default { Eq { (==) } }`
starts a following declaration even during recovery from a damaged
selector.

In [`X, ..`](Score.cod), the named list fails at the two dots at [31,33).
[The outer choice](../../bundled/pcl/Parsing.cod) returns one request.
The quiet wildcard arm checks the current token before constructing
its request. The named arm owns a different list. Retrying after an
append there could discard that list but would leave the cached
lexeme on `..`. Keep the quiet test first. Require the close outside
the choice so a successful wildcard followed by a comma cannot retry.
Both operands are explicit because a trailing block
fills the first callback slot. See CoD v0.8.6
[argument binding](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Calls.md#argument-binding-and-defaults)
and [backtracking at choice](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/Parser.md#backtracking-at-choice).

The last step appends the request to the unit in source order. The
session mark counts completed requests independently of the cursor
and the count of published items. A later failure leaves this prefix
available for the outline and for formation. The declaration loop never
retries a completed selection. If it ever runs inside a retryable branch,
the branch must keep its requests private until it succeeds. Restoring
the mark cannot undo an ordinary write to the unit. The separate
[choice client](../choice/Frame.cod) exercises rollback of the mark
itself.

The [raw byte client](../syntax/__main__.cod) places a malformed byte
at 23 in a quoted token containing `} func fake()->T {return y}`.
The [observer](../syntax/Check.cod) sees only `real` at byte 60, returning
`x` at 78. With an earlier empty selector, an escaped quote and a second
damaged byte, it sees the comma at 21 and the first malformed byte at 25.
Both inputs discard the whole request. The scanner keeps the quote opaque
through its unescaped closing delimiter, physical line end or input limit.

## Select one public type spelling by default

[Score](Score.cod) uses the two-word product from the
[UUID module](../../bundled/uuid/__modu__.cod). In `Wire.cod`,
`default { Id }` precedes a private product called `Id` and the
publication of the original `UUID` as both `Id` and `Other`.
The completed public table determines which definition a client gets.
Selecting `UUID` directly as `Id` must agree. The original default
still selects `UUID` from `Ids.cod`. An
omitted selector leaves `Other` unavailable, even though the same
type is public under both names.

An omitted `import` selector permits a method on `Id`. The same
selection with `using` rejects that extension. The default chooses
the spelling and the verb controls the grant.
See CoD v0.8.8 [Publication prefixes and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#publication-prefixes-and-module-defaults)
and [UUID public module](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/UUID.md#public-module).

## Select distinct aliases for two operations

In [Score](Score.cod), Compare publishes ByWeight and ByVolume, each
declaring its own `cross_cmp`. The requirements have no prefix.
`export ByWeight { cross_cmp, }` and `export ByVolume {..}` each publish
a head and its own family. Selecting the bare name would be ambiguous.
WrongHead selects ByWeight as `array` and takes only ByVolume’s
`cross_cmp`. Its local `export array { cross_cmp }` fails at [83,92)
and identifies Compare.cod ByWeight. The public slot on `array` permits a
qualified call, but the only short spelling belongs to ByVolume.

The façade `Both.cod` uses a grouped `export import` with
`ByWeight { cross_cmp as by_mass }` and
`ByVolume { cross_cmp as by_volume }`. A client selects both names.
Using `compare` for both reports the second alias at [83,90) and names
both original heads, even without a call.

Compare marks both operations in `default { ByWeight {..}, ByVolume {..} }`.
This succeeds because the declaration only marks public entries. An
omitted selector tries to bind both as `cross_cmp` and reports the
conflict at the path [7,20). Selecting both groups explicitly reports
the second `..` at [49,51). Both diagnostics name the two heads.

Relay offers both names unchanged through one publication-only request.

```cod
export from "./Compare.cod" { ByWeight { cross_cmp }, ByVolume { cross_cmp } }
```

Relay binds neither short name. Pair selects both families under
distinct aliases. Flat asks for just `cross_cmp` and gets both origins
at [20,29). Changing the verb in Relay to `export import` makes the
second `cross_cmp` conflict locally at [67,76). See CoD v0.8.8
[Selecting method families](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-method-families).

Scales uses `export from` to publish ByWeight as H and its operation
as both `mass` and `weight`. Its local function `mass` stays private.
A client can select `H { mass as compare_text }`. The public
spelling names the same family as the published slot on H. The original
`cross_cmp` remains usable in `H::cross_cmp`, but Scales has no short
entry for `H { cross_cmp }`. The group `default { H { mass } }` adds H
and just that spelling to the defaults. The omitted request gets
`mass`, and an attempt to publish `weight` from that request fails.
`Expanded.cod` selects `H {..}` and can publish both spellings.

In Mix, H has two operations. One declares `(⊗)` and one shares
`(==)` with the catalog. Mix also publishes the catalog operation
as `(⊗)`. The selection `H { (⊗) as (⊕) }` must report both origins
at the original `⊗`. The alias takes effect only after a unique
family has been found.

All forwards `H {..}` from Mix, including both public families spelled
`⊗`. Head can still select H alone and write `H::(⊗)(x,y)`. Expanded
selects `H {..}` from All and the two short names conflict at [21,23).

Third adds a public free `(⊗)` beside the same wildcard publication.
This conflicts with the catalog's free equality family under its
alias. The observer expects both free origins and the two dots at
[38,40) after the comment. Looking up the dots as a name would miss
the collision.

## Publish one operation through a head

In [Score](Score.cod), Base publishes `Admission` with two private
requirements. Offer imports the head and implements both for Key.
The standalone `export accept` has the same effect as marking just
that operation inside the block. The earlier body of `deny` can call
`Admission::accept(k)` because formation resolves publication marks
before checking qualified uses.

Gate forwards the original and enriched heads under the same name.
A client can call `Gate::accept(k)`. The sibling `Gate::deny` stays
hidden, and a separate selection of the original head from Base
still has no visible `accept`. Gate forwarded only the head and Key,
so selecting a short `accept` directly from Gate fails. The same
applies to `Gate { accept }` under both `using` and `export from`,
even though `Gate::accept(k)` works.
`Gate {..}` supplies Gate alone. `Admission { accept }` from Offer
supplies both names.
The client can publish `accept` in turn.

The separate `Private.cod` caller selects H as M and a free `(>>=)`.
The free family cannot expose the private requirement of H. The observer
expects `no visible member M::(>>=) from Ops.cod H` and the exact inner
operator bytes [54,57).

Open writes `default { Gate { accept } }`. Its local `Gate` comes
from Base. A publication-only path from Offer adds the public slot
to the outgoing head, and a separate selection publishes `accept`.
All three facts meet in the public table. The omitted selector in
Implicit receives both names. A fresh free function named `accept`
in Unrelated fails the same default at the written member.

The matching head and operation keys determine which slot gains
visibility. Each alias keeps its own grant and default. Detached
publications meet local publications only in the outgoing copy.
Checking signatures and choosing an implementation remain separate.
See CoD v0.8.8 [Selecting method families](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-method-families)
and [Selecting knowhow implementations](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-knowhow-implementations).

## Publish without a local binding

[Score](Score.cod) supplies a private `answer` returning 2 in a façade
that publishes the original `answer` returning 1 under two spellings.
The client brings the default, the alias and the direct selection
together under one name. A local publication of the other definition
must conflict in the façade itself, even without that client. This
checks the binding identities. The separate seed example below also runs the two routines.

For a visible consequence in the trees, the façade publishes
`export from "cod/operators" (+)`. Its own binary use still needs
a local family. With a private one at rank 1700, the observer scores
`a + b * c` as `(2 + 3) * 4`, giving 20. The client selects the published
family and keeps the catalog's rank 1500, giving `2 + (3 * 4)` or 14.
Both trees survive another client selecting the original and forwarded
family together.

See CoD v0.8.6 [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#public-selectors),
[Selecting user-defined infix operators](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#selecting-user-defined-infix-operators)
and [Publication-only re-export](https://github.com/e-wrks/cod-lang/blob/v0.8.6/design/ModuleWorlds.md#publication-only-re-export).

### Execute the two answers

The seed accepts the named selection in a library's selection header.
Use these three files together. The same source selection can be
repeated through another façade without adding an overload.

`Core.cod`

```cod
export func answer() -> UInt64 { return 1:UInt64 }
```

`Facade.cod`

```cod
export from "./Core.cod" answer
func answer() -> UInt64 { return 2:UInt64 }
export func local_answer() -> UInt64 { return answer() }
```

`__main__.cod`

```cod
using "./Facade.cod" { answer, local_answer }
symbol from "std:io" @print
behave @print(answer())
behave @print(local_answer())
```

The translated program prints 1 and then 2. Remove the private
definition and the local call has no binding. Mark that definition
public and the two different families conflict even when only
`local_answer` is selected. A separate `using "./Core.cod" answer`
in place of the definition makes both calls return 1.

The entry also checks publication conflicts. Put the second answer
in `Other.cod` as `export func answer() -> UInt64 { return 2:UInt64 }`.
In the entry, combine `export import "./Core.cod" answer` with
`export from "./Other.cod" answer`. The public name conflicts in either
order, even without a call. Dropping only the first `export` keeps
the import private and a local call returns 1.

The seed also admits the [unary knowhow head and constrained helper](../../compiler/Inventory.md#borrow-a-lexical-record-through-a-knowhow-constraint)
under this form. The head's private operation stays private through
publication. Only a receiving import authorizes an implementation.
Other kinds of entries, aliases, nested members, operator selectors
and publication after declarations remain outside this seed subset.

## Current limits

This client supplies the bytes and dependency order. The separate
[file-backed caller](../sources/README.md) uses the shared POSIX reader.
The [project reader](../projects/README.md) discovers operator and type dependencies.
General project lookup, cycles, persistent declaration identifiers
and delivery through `cod` and `cfe` remain open. This stage covers
explicit operator selectors, grouping, renaming, `export import` and explicit `export from`.
A damaged operator group can resume at a closing brace, explicit terminator
or recognized following declaration. An [outline](../declarations/README.md#discover-requests-before-dependency-lookup)
can retain unresolved ordinary names. Wider default and wildcard forms, general callable
selection, broader grammar recovery and command reporting remain ahead.
