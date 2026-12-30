# Discover declarations on disk

[Project reader](../../compiler/__modu__.cod) · [Project and bundled lookup](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#resolution-and-conflicts) · [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#direct-lexical-access) · [Supplied project](../worlds/README.md)

Run the [observer](Read.cod) from the repository root on a POSIX host.

```sh
lake build
(
    set -eu
    d=$(mktemp -d)
    trap 'rm -rf "$d"' EXIT
    .lake/build/bin/cod-lean . workloads/projects/__main__.cod > "$d/project.c"
    cc -std=c11 -O1 -Wall -Wextra -Werror -D_POSIX_C_SOURCE=200809L \
        -include "$d/project.c" bundled/os/file/InputPosix.c -o "$d/project"
    ln -s "$PWD/bundled" "$PWD/workloads" "$PWD/compiler" "$d"
    workloads/projects/prepare.sh "$d"
    cd "$d"
    ./project
)
```

The program prints `10` for the edited project and exits successfully.
The [project interface](../../compiler/__modu__.cod) supplies the reader
and its result types. In [Read.changed](Read.cod), give each edit a fresh
`SyntaxTree` from `new_tree`. Pass its root `Document` to `read_project`.
Keep the tree alive while inspecting its revision. Check the returned
Boolean for the entire project. `parsed_cleanly` describes one revision.
[Score.result](../worlds/Score.cod) inspects that same revision through
direct selections from Revision and Syntax. The other file and grammar
observers use additional child modules for their particular checks.

[Main.cod](graph/Main.cod) selects the same family from [Math.cod](graph/low/Math.cod)
directly and through [the renamed re-export](graph/low/__modu__.cod).
The third argument of `read_project` is the bundled root. The [preparation
script](prepare.sh) supplies `installed` with the operator catalog for the
earlier graphs, and `libraries` with the real [Builder](../../bundled/string/Builder.cod)
for the two-root checks. Only bundled `cod/operators/__modu__.cod` has
the catalog role. It is read on demand.

The [two-root reader](../../compiler/Discovery.cod) checks committed
requests under [CoD v0.11.0 Modules](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#resolution-and-conflicts).
It has no declared replacement. If the project and installation both
offer a logical path, the request fails at that path. In the prepared
`split/Use.cod`, selecting `pcl/Parsing.cod` reports both origins at
1:8. The subsequent `pcl` entry can still select its installed sibling
by relative path. [split_provider](Read.cod) checks the first request
still has no target and the independent initializer still fails at 3:14.
The conflict explains the absent receiving name in `export Local`.
Both selections rename Parsing, so `export Parsing` still fails at 5:8.
Keep the [older two-definition result](../../design/Packages.md#migrate-the-current-readers)
as v0.10.0 migration evidence.

This check covers requested paths. The reader does not yet enumerate
all providers, activate replacements or identify boundaries between
ordinary packages within one root. The `types` fixtures include a small
local pcl. The `clients` root holds the top-level examples selecting
the full distribution without also offering that local library.

In the prepared `failed/Marked.cod`, the project Builder exists and fails.
Its explicit selection could supply `Builder`, so the mark on that local
name adds no diagnostic. The mark on the original `StringBuilder` still
fails at 3:8. Neither name becomes available through the failed request.

The adjacent `Short.cod` selects members. The cap symbol written as
`@slot` and the operation written as `mapped` account for both marks.
Checking `E { A }` can leave `A` unbound even when the provider succeeds.
Keep that independent finding at 4:8.

A relative request stays in the selecting package. The reader first
recognizes the written `./`, then removes one directory from the
requester's path for each immediately following `../`. A request can
return to the package root. Going above it or starting with bare
`../` produces a finding at the written path. Later embedded dot
segments remain unsupported. See CoD v0.8.6
[Selecting a module](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#selecting-a-module).

The installed [deque](../../bundled/containers/deque/__modu__.cod)
selects `containers/Reuse.cod` and the [path diagnostics](../../bundled/os/path/diagnostics/__modu__.cod)
select `./../PathComponents.cod`. These paths now reach their actual
dependencies. The [deque client](#read-the-installed-deque-arms)
uses the complete installed entry.
In the two-root examples `string/Facade.cod` reaches its installed
sibling via `./Builder.cod`. The logical `string/Builder.cod` conflicts
in either order. A completed read establishes presence. Otherwise a
[regular-file presence check](../files/README.md#delivery-and-cleanup)
can establish a conflict without reading either body. A relative
request after a probe still needs the actual bytes. In `Hidden.cod`
the reader reports the conflict alone. In `Inspect.cod` a separate
relative request exposes the damaged installed sibling.

Only project absence allows a logical request to proceed directly to
the distribution. A unique project hit needs a full read after the
probe. If it disappears, the request fails without retrying the
distribution. A checked failure propagates in either root. For a
reserved builtin, a project offer conflicts even if the distribution
lacks that file. A relative request from an installed file cannot
cross between ordinary and builtin packages.

Diagnostics prefix installed paths with `bundled/`. A project path that
itself starts with `bundled/` or `project/` gains a leading `project/`.
This keeps both locations distinct when compiling a checkout that includes
its own bundled tree.
Each new file has its own syntax tree and parse run. While a dependency
is being read, the requesting file retains the declarations and
ungrouped expressions collected through the committed request. The supplier receives only the normalized spelling and the requested operation.
The caller groups once using the completed vocabulary.

### Follow a file request after the read

Start at `Document.texts` for the entry. In each [ReachedText](../../compiler/Revision.cod),
follow `requests` and `FileUse.next` in written order. Slice the client's
`revision.source` at `site` for the spelling inside the quotes. Follow
`provider` for the resolved role and path. Its `revision` holds the
bytes, line starts, syntax, completion, error count, cursor and denials,
including on a failed read. [Discovery](../../compiler/Discovery.cod) records the outcome
at acquisition. [Project](../../compiler/Project.cod) connects those
observations to the actual texts when all reads have finished.

| RequestOutcome | What the caller can follow |
| --- | --- |
| `Available` | A provider with a public table. An individual selector can still fail. |
| `FailedProvider` | A completed read without usable entries. |
| `Cycle` | The ancestor that was still reading. In [Again.cod](graph/Again.cod) the target is the original [Loop.cod](graph/Loop.cod), even though Loop has since failed. |
| `MissingFile` | No target for a missing or invalid path. |
| `PresenceOnly` | No target when a specialist supplier confirmed presence but never delivered a read. |
| `ConflictingProviders` | No target for competing paths or a builtin takeover. |
| `BuiltinBoundary` | No target for a relative request across that boundary. |

A presence probe adds no request or text. Catalog resources such as
`std:exceptions` have no file request. A route confers no permissions.
Start a new read in a fresh tree. Keep each tree through its last use.

[Read.math_routes](Read.cod) follows the direct and forwarded requests
after a fresh repair. In each document the two spellings `low/Math.cod`
and `./Math.cod` lead to one revision. The entry revision is also the
one on the first reached text. The visitor checks the written rank in
the provider and finds `helper` at 4:6 in the unchanged intermediary.
[Scoring its saved expression](../worlds/Score.cod) gives 14 at rank
1450 and 10 at 1550. With both initializers damaged in the provider,
the visitor still finds the final return there. Neither client got the
operator. Both saved expressions are `Ungrouped`.

For inputs 2, 3 and 4, rank 1450 gives `2 * (3 + 4) = 14`.
[High.cod](graph/High.cod) selects rank 1550 and gives `(2 * 3) + 4 = 10`.
The [edit](prepare.sh) changes only the rank in the first project's
`low/Math.cod`. Reading the same logical entry in a fresh project now
gives 10. Its original tree still gives 14.

[The entry](__main__.cod) also compares the exact report bytes.

* Two missing initializers in the shared dependency give byte columns
  14 and 25 on line 5. They appear once. Its two consumers retain their
  own failed selections and ungrouped expressions. No tentative fixity
  escapes a failed file. In `low/__modu__.cod`, the failed selection
  would have supplied `⊙`. In Main it would have supplied `⊗`. Neither
  missing spelling adds a local cause. Main first sees the route through
  `low/__modu__.cod`, then keeps the shorter path to `low/Math.cod`.
  Each dependent reports one failure at its own file top.
* An active cycle gives a located limitation at the back edge. Relative
  lookup cannot reuse the catalog even after a logical lookup of the same
  file. A grouped selection from a path competing with the catalog
  gives one error identifying both origins.
* A directory in the project slot raises a checked I/O error. A single-brace
  supplier passes it through three intervening calls with local handlers.
  All three deferred appends run before the supplier's caller catches it.
* A separate log in [check_io](Read.cod) observes bare returns through
  the same handlers. A single-brace callback leaves `stop_early`.
  Three intervening cleanups append `!` before the supplier appends
  `s` in its own cleanup. A nested single-brace callback then returns
  from a double-brace invocation. Both guards run cleanup, the outer
  caller resumes and appends `c`, and the complete log is `!!!s!!c`.
  Both paths skip their intervening assertions. See CoD v0.8.8
  [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#direct-lexical-access)
  and [Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/ResultsAndCleanup.md#deferred-registration-and-execution).

The seed distinguishes a void destination from a frame that accepts
no delivery. The supplier owns the former in a void callable or a
double-brace callback. A single-brace body passes the destination on
to nested grouping callbacks. Each intervening invocation leaves
through its ordinary cleanup path. A value-required supplier still
rejects a bare return. This example covers void `here` inputs.
See also the Boolean observer below and the
[required reference result](../worlds/README.md#recover-a-selection-before-formation).
General returns from nested full scopes remain separate.

## Borrow the current token and diagnostic state

[Reading](Reading.cod) exercises the [grammar caller](../../design/GrammarRules.md#enter-the-grammar-once)
with the current lexer and pcl. The comment and CRLF put the comma at
byte 7. The token spans [7,8). The missing member spans [7,7), leaves
the cursor at 7 and registers one finding covering the comma.

The supplying procedure makes the scratch token before entering
`during`. Its double-brace callback receives the reader from the
factory. The record belongs to that callback. Inside it, `check_close`
forwards a Boolean callback to `at_close`.
The first observation tests `}` and the second tests `,`. Both use
`r.at` to compare the complete current token. After the miss and hit,
the cursor and token span are unchanged and the registration count
is still zero.

For the second input the supplier receives the reader itself. The
nested callbacks borrow that outer record to exercise the
[separated list](../../design/GrammarRules.md#reading-a-separated-list)
through [Reader.commas](../../compiler/grammar/reader/Reader.cod). The trailing body visits
`T`, an insertion at [2,2) and the complete operator `->+` at [3,6).
The final comma, comment and CRLF leave `->` at [15,17). The call
returns true. A second call supplies a close observer in place of the
string. It observes the initial arrow once, skips the element body,
ignores the Boolean answer and leaves the same token to the caller.

The seed compares the two written input lists after identifying the
lexical receiver. The second position distinguishes a String loan
from a synchronous body. The receiver still belongs to the selected
signature. Both methods remain in the family for checking incoming
bindings. A publication prefix marks the family through either
spelling of the reader. See CoD v0.8.8
[Publication prefixes and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#publication-prefixes-and-module-defaults)
and [Incoming bindings and checked departures](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#incoming-bindings-and-checked-departures).

The first element uses `r.expect("T")` as a statement. This consumes
the token and discards its span. On the final arrow the caller binds
`val past <- r.expect("->").past` and checks the end at byte 17 and
the one finding covering [2,3). In each case the method requires the
whole token before taking it. The [seed](../../Seed/Select.lean)
projects the saved product after the call. Calling again to read the
field would find the end of input instead of the arrow. See CoD v0.8.8 [Normal tails in a void context](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context).
The [pcl overloads](../../bundled/pcl/README.md#read-a-separated-list)
are available directly from `pcl/Parsing.cod`. The compiler's existing
single-Rune lists still use the Rune overload.

Before the first call, `begin_list` stores the span of `T` in two
required fields of one `Spans` record in P. The first binding is fixed.
At the missing input, `remember_gap` constructs a fresh `ByteSpan` in P
on the right of `spans.current =`. The old edge remains in place until
construction succeeds. The observer reads [2,2) after the list, then
`spans.current = r.retain()` selects the span of `->` in the same owner.
Both targets are readonly. The observer checks [0,1) and [15,17)
after that change. The [seed](../../Seed/Select.lean) checks permission
to change the binding separately from target access and nullability.
A fixed pointer accepts initialization with null but forbids a later
rebind. A rebindable reference still requires a non-null target.
See CoD v0.8.8 [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#binding-access-and-placement)
and [Stored fields](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#stored-fields).

After consuming the arrow, `r.run.finish_diagnostics(r.issue)` returns
the bundle through a fixed component of the lexical record. The one
report still belongs to the parse run. The [outline observer](../declarations/README.md#choose-where-to-keep-the-line-index)
makes the same call through a stored reference.

The seed checks the declared callback result on forwarding. A Boolean
body in this subset needs double braces and a value on every normal
path, even for an explicitly discarded call. A nested single-brace
return can deliver to that full body. The invocation uses the same
Boolean output slot for either route. A checked departure skips the
read of the slot. Ordinary false reaches the caller as a value.

The nested single-brace `item` body binds
`saved` to the span returned by `r.retain()`, then passes the record
and that span to `declarations`. Its two inputs require the same P.
The name is local to the callback. The span belongs to the parse
region. The procedure checks the retained token and the gap.
After both callbacks return, the supplier checks the cursor, registration
count and unexpected span. See CoD v0.8.8 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#direct-lexical-access).

The seed passes a typed pointer to the automatic record in the existing
capture array. The pointer retains the borrow's access through each
intervening callback. Bits slots stay live and the fixed fields carry
owner-relative references. Each access uses the current backing even
after growth. The seed projects a fixed field at its use in the
invoked body. The borrow lasts only through the synchronous call.

In either brace form, the seed reads callback-local reference results
and record construction with an explicit owner role. Allocation still
requires authority on that role. Implicit placement and explicit
`in here` for such construction remain outside this callback subset.
In particular a double-brace body's current full scope would need
its own backing.

In `missing`, the writable reader has fixed references to the mutable
session and issue in P. They support allocation in P for the spelling
and registered history. In `retain`, the reader is readonly. The declared
reference result independently supports allocation in P. Both calls
need authority from the actual parse owner. The revision I remains
readonly and L permits token updates without allocation. See CoD v0.8.8
[Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#owner-qualified-construction).

[Seed formation](../../Seed/Form.lean) checks each declared role before
the caller can supply the same actual owner twice. It also records
where to find that owner's storage. A reference in a view needs both
the formal and component positions. The [selector](../../Seed/Select.lean)
uses the same component path for an allocation as for a loan. It can
also select `self.run.register_diagnostic` from the fixed target's type.

`r.missing` borrows the writable record. Its call to `self.start()`
borrows that record readonly, as does `r.retain()`. See CoD v0.8.8
[Lexical records, Passing and updating](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#lexical-records).

The example and the parser share the type and factory defined in
[Reader.cod](../../compiler/grammar/reader/Reader.cod). The defining
file moved from the example to the compiler. It marks the methods
`at`, `accept`, `retain`, `missing`, `missing_token`, `advance`, `take`, `expect`,
`name`, `type_name`, `symbol_name`, `commas`, `through_close`, `round` and `squares`. Only its
[enclosing entry](../../compiler/grammar/reader/__modu__.cod)
selects the private type, both factories, `saved` and `type_name` directly. The
[grammar entry](../../compiler/grammar/__modu__.cod) forwards those names
for the parser. The [reading interface](reading/__modu__.cod) forwards
just `Reader` and `reader`. The client selects `Reader as Cursor`
through that interface alone. The factory `reader` looks at the first token once and
forwards the fresh result of `current_reader`. That constructor
borrows the token without another scan. The result has the same
defining type as `Cursor`, so the client can call those methods.
See CoD v0.8.8 [Lexical record results](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/ResultsAndCleanup.md#lexical-record-results).
Both missing-item methods use the private
`missing_site` and `start` to register a finding and leave the token
in place. The string method supplies `self.at(close)` as the observer
to the other `commas` method. Only that method supplies the comma
and the private `refresh` to pcl.
The forwarding module
itself has no local `Reader` binding from `export from`.

See CoD v0.8.8 [Visibility and family identity](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#visibility-and-family-identity).
The seed marks the method family by receiver identity and name.
The one-input `squares` forwards the element and an observer that always
answers false to the two-input method. For these fixed, required inputs
the seed can distinguish the heads by the number of written arguments.
At equal counts it can distinguish a `here` callback from a Rune or a
String loan, as in `commas`. It checks the selected signature including
the receiver and keeps every visible sibling for supply checking.
Definitions still belong in the receiver's own module in the seed.
The production reader checks selection and receiver syntax.

## Follow the defining type

The same [preparation](prepare.sh) copies four unmodified sources to their
logical project paths. The type observer reconstructs the declared array
names, axes, element types and synonym target from retained byte spans.

| File | Declaration | Observation |
| --- | --- | --- |
| [bytes/Storage.cod](../../bundled/bytes/Storage.cod) | `array Bytes[ByteOffset]:UInt8` | Original nominal type |
| [os/file/Storage.cod](../../bundled/os/file/Storage.cod) | `type FileBytes = Bytes` | Same type after selection |
| [os/path/PathStorage.cod](../../bundled/os/path/PathStorage.cod) | `array PathBytes[UInt64]:UInt8` | Independent declaration with a word axis |
| [pcl/State.cod](../../bundled/pcl/State.cod) | `type GrammarMark =: UInt64` | Distinct from [another brand](types/Brand.cod) on UInt64 |

[Forward.cod](types/Forward.cod) declares two synonyms before the selection
that supplies their target. [Expose.cod](types/Expose.cod) renames the public
one again. [Use.cod](types/Use.cod) and [Reverse.cod](types/Reverse.cod) bring
the three paths to one spelling in opposite orders. Both succeed.
[Conflict.cod](types/Conflict.cod) and [Other.cod](types/Other.cod) require
both original filenames and names in the diagnostic. [An unresolved
synonym](types/Unresolved.cod) has no identity to merge with an independent
selection of the same spelling.

[Positions.cod](types/Positions.cod) publishes `Position` and `Cursor`
for the same `ByteOffset`. Only `Cursor` has a default mark.
[SelectPosition.cod](types/SelectPosition.cod) relies on that mark
when it omits the selector and publishes the local `Cursor`. The
second path forwards `ByteOffset` directly under the same spelling.
It introduces no local name. Replacing it with `ByteLength` conflicts
at the alias even though the two brands share a representation.

[SourceIndex.cod](types/SourceIndex.cod) marks the `SourceLines`
array from [Byte positions in a revision](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Parser.md#byte-positions-in-a-revision)
for default selection. [SelectLines.cod](types/SelectLines.cod)
omits the selector and publishes that array. The `IndexFile` handle
type requires an explicit selection, and the `IndexScratch` region
schema stays private.

See CoD v0.8.8 [Values and member types](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#values-and-member-types),
[Nominal and opaque brands](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#nominal-and-opaque-brands),
[Declaration identities](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#declaration-identities)
and [Publication prefixes and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#publication-prefixes-and-module-defaults).
The [formation step](../../compiler/Formation.cod) uses the defining key
within this project. The [vocabulary](../../compiler/Vocabulary.cod)
receives only operator spellings, ranks and associativities.

### Read an applied brand backing

[Brand.cod](types/Brand.cod) keeps the public numeric brand `Cursor`.
The private `Ends` and `Bounds` declarations use the same product family.
After the run, the [declaration visitor](../declarations/Check.cod)
reads `Pair` from the backing name and follows the arguments of
`Pair[UInt64]` and `Pair[Pair[UInt64,],]`. Each application ends just
after its own closing bracket. The trailing commas belong to separate
lists. The two brands remain distinct declarations.

CoD v0.10.0 [Nominal brands of bits products](https://github.com/e-wrks/cod-lang/blob/v0.10.0/spec/Storage.md#nominal-brands-of-bits-products)
requires checking the representation after substitution. Reading the
arguments does not perform that check.

## Locate an indexing method

[Dense.cod](types/Dense.cod) declares the readonly indexing method from
CoD v0.8.8 [Short and explicit instance receivers](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#short-and-explicit-instance-receivers).
The observer reads the receiver `Dense`, the whole method name `([])`
and the input `index` separately. In `read` it sees the head `table`
and one index. Selection of the operation for this use remains open.

The declaration reader uses the inner spelling to distinguish `[]`,
`[]<-` and `[]=` from the call operator `()`. This permits a mode
binder on each indexed method even with trivia inside the outer
parentheses. The receiver needs its own extension grant. Declaring the
method gives no [free bracket family](#select-the-free-bracket-families).

## Locate a readonly accessor

[Accessor.cod](types/Accessor.cod) adds `const func ByteSpan.@empty()` to
the imported type and declares a private free function `empty()`. Only
the accessor carries the publication mark. Reading its signature checks
the receiver, the single byte `@` and the adjacent identifier separately.
The free function has neither receiver nor marker.

After an interrupted `as`, the reader keeps the readonly declaration
together. In `as const` followed by `func T.method()`, the ordinary
method still permits `const` as the alias. See CoD v0.8.8
[Short and explicit instance receivers](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#short-and-explicit-instance-receivers).

## Keep each result list in source order

[Preparation](prepare.sh) copies the complete
[SourceStorage.cod](../../bundled/pcl/SourceStorage.cod) to its logical
path. A second file appends [a caller](Receive.cod) to the same source.
Both exercise the actual `source_position` definition with its selected
operators.

The [observer](Results.cod) reads the three lists independently after
the session ends. The producer declares `line`, then `byte_column`.
Its second result converts `byte_distance(line_start, offset)` to
`UInt64` before adding one for the byte column. The caller
binds `val row:UInt64 <- line` and `val byte_column:UInt64 <-`.
Each type has its own site. The latter receiver has a marker and
omits its source label. Both belong to `source_position(1, 6:ByteOffset, 13:ByteOffset)`.
A separate empty receipt retains `source_position(0, 0:ByteOffset, 4:ByteOffset)`.
The caller declares `number` before `column`, then delivers `column`
before `number`. The syntax tree preserves that order without deciding
the correspondence between the lists.

[ReceivePosition](types/ReceivePosition.cod) instead selects the actual
`source_position` as `locate`. The very next token opens the receiving
list. The [observer](Read.cod) checks both retained requests and the
two destinations, their result labels and the three call operands.
After the path alone or a singleton selection, `} :=` after destinations
leaves the brace for the statement reader. A double opening starts a
temporary receipt or a full scope, even if a statement inside fails.
In a selector group the inner brace still belongs to its selector.
See CoD v0.8.8 [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#public-selectors)
and [Receiving destinations and overlap](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/ResultsAndCleanup.md#receiving-destinations-and-overlap).

The [positional case](../syntax/__main__.cod) reads
`Both { val lo:Int64, _ }`. The first receiver ends at the type
and the second keeps the written discard. Neither has a marker.
The current annotation covers one plain type name after `val` and
the local name.

[ResultGaps](types/ResultGaps.cod) has two damaged fields between
`line` and `byte_column`. The missing field has two empty spans at
byte 33, the second comma. The written `:` gives the next field an
empty label at byte 35 and an empty type at byte 36. [Read](Read.cod)
checks all three findings before a later initializer error. The named
return retains both values and labels. The final comma after
`byte_column` adds no field.

[ReturnGaps](types/ReturnGaps.cod) places two arrows in different
roles. In `f(-> line)` the call requests a default. In the same return,
`-> byte_column` lacks a value. That gap is empty at byte 90 and its
finding covers [90,92). The next routine starts its return with a
missing item at byte 152. It has no arrow or label. The following
item keeps its arrow at [154,156) and has an empty label at byte 171
after a comment. The reader keeps `3 -> y`, reports the later
initializer and reaches `return 42`. Each written value still requires
an arrow.

[ReturnOperand](types/ReturnOperand.cod) uses `and` twice. The first
value, `x and`, lacks its right operand at byte 67. The finding covers
the arrow at [67,69), which still delivers to `test`. The second value
is the name `and` at [76,79). In `f(x -> y) -> call` the call consumes
the inner arrow and the return keeps the outer one. [Read](Read.cod)
also checks the later initializer error and `return 42`.

[ReceiverGaps](types/ReceiverGaps.cod) adds a comma to the
[source_position reception](../../bundled/pcl/SourceStorage.cod#L37).
The gap at byte 42 leaves both `<-` markers intact. Each written
receiver omits its field label. In the `Pair` arm, two leading gaps
precede `val x <- left`. That first written receiver establishes a
labeled list. A third gap leaves `val y <- right` and the arm result
`y` intact. [The observer](../syntax/Infix.cod) shows an empty
position as `?` and a written positional discard as `_`.
The reader reports the missing initializer in the later routine and keeps
`return 42` in its body.

[ReceiverTypes](types/ReceiverTypes.cod) repeats
`visit() { val n: <- count }`. The first block supplies a callback
with a missing binding type. The second has `:= inspect()` after the
brace, so the call ends at `)` and the receiver lacks its type.
Both findings cover the two bytes of `<-` on their respective lines.

In the `Pair` arm, the positional receiver `val b:` occupies
`[149,155)` through the colon. Its missing type has an empty span at
byte 170, the comma after the comment. The reader reports the style
mismatch on the written receiver and the missing type at the comma.
The next item keeps its label and the arm still returns `c`.

[ReceiverNames](types/ReceiverNames.cod) uses `val :UInt64 <- count`
in two positions. Inside the supplier the destination is the name
`val` annotated with `UInt64`. The [observer](../syntax/Infix.cod)
shows the supplier body as written. With `:= inspect()` after the
closing brace, the list needs a declaration head or an existing simple
name. Here `val` is the mode and the local name is empty at byte 80,
the colon. In the next list `val <- count` and `ref =` use existing
names. Between them `val : <- number` has an empty name at byte 136
and an empty type at byte 138. See CoD v0.8.8 [Receiving destinations
and overlap](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/ResultsAndCleanup.md#receiving-destinations-and-overlap).

In [MixedReceivers](types/MixedReceivers.cod), `val x` establishes
positional reception. The reader reports the markers on `ref y = node`
and `val k <-`, keeping `val z` between them. In the `Pair` arm,
`val a <- left` establishes labeled reception. Both `_` and the full
`val b:UInt64` get findings. Each list retains its first written style
through the close. [Read](Read.cod) checks both lists, the arm result,
the later initializer error and `return 42`. A malformed marker or
missing separator still stops the list before a style comparison on
that item.

See CoD v0.8.8 [Structural results and receiving lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/ResultsAndCleanup.md#structural-results-and-receiving-lists)
and [Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists).
This step covers simple named field types, named return items and fresh
`val` receipts. Other modes, forwarding checks and result delivery remain
outside the syntax observation.

## Return a transferred point

[Point.cod](types/Point.cod) writes a point with one `UInt64` field
with a statement or an expression. In `update`, `return out <- input` returns a readonly
view of the written destination under CoD v0.11.0
[Transfer, Selecting the operation](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Transfer.md#selecting-the-operation).
No operator import is needed for this pure bits product. In `store`,
`out <- input` remains a separate statement before `return out`.

In `capture`, the independently declared view `Updated[D]` borrows
the same destination. The [observer](Read.cod) finds the binary
expression `out <- input` before the delivery arrow in
`return { out <- input -> target }`. The arrow and label belong to the
return item. See [Lexical record results](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#lexical-record-results).

A [prepared edit](prepare.sh) removes both return sources and damages
a later initializer. The missing operands sit at the semicolon at 5:19
and the arrow at 12:21. The observer still finds the arrow, the label,
the separate transfer in `store`, the initializer gap at 18:18 and
the final return. Checking access and executing the writes remain separate.

The prepared `WritePoint.cod` publishes a transfer that writes the
field and returns its destination with readonly access. In
`RelayPoint.cod`, `out <+> middle <- input` uses it under two names.
After selection the [observer](Read.cod) finds
`out <+> (middle <- input)` before the semicolon, then a separate
return. See CoD v0.11.0 [User-defined infix fixity](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#user-defined-infix-fixity)
and [Transfer results and chaining](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/RegionalOwnership.md#transfer-results-and-chaining).

In `ReadPoint.cod`, `first(out <- input -> value)` reads the written
destination. Removing `input` leaves a missing operand at 5:25 before
the label's arrow. The observer checks the surviving transfer and
label. By contrast, a leading arrow as in `adjust(5, -> scale, bias -> bias)`
in [Adjust.cod](types/Adjust.cod) requests the declared default.
See [CoD v0.11.0 Calls, Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults).

In `ChoosePoint.cod` the author chooses which point to copy. The
returned `if` delivers the destination from the taken branch. The
statement `case` uses the transfer in a direct arm. In the edited
file the reader reports missing operands at the first branch close
(4:31), the arm separator (8:35) and the case close (8:49).
The [visitor](Read.cod) checks all four alternatives after both reads.

The next copy of the case in `MissingChoices.cod` removes both
transfers entirely. The arrows stay on the arms. The missing bodies
at 9:28 and 9:35 leave the separator and closing brace in place.
The reader reports the next missing initializer at 10:18 as well.
Each gap has kind `MissingArmBody`. A result case would require
a value and keep `MissingArmResult`. A written `{}` is a block. See
[CoD v0.11.0 Source, Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control).

## Keep a transfer after a missing source

The observer walks `locate_source_position` in the original file and a
third copy with `result.line <- ;`. It checks the written owner binders,
the `const` targets of `source` and `lines`, and the writable target of
`result` under `const owner R`. The loop and both branches retain their
ordinary single braces. Each transfer has a destination, a marker and
a source. The marker groups right at
[rank 100](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#standard-operator-vocabulary).
The [syntax observer](../syntax/__main__.cod) checks both operand boundaries.
A right-associative operator at 100 can stay on the source side. Opposing
ties need parentheses. On the destination side a selected transfer
alias can itself take the written transfer on its right, as in
[RelayPoint](#return-a-transferred-point). Other looser statement
roots remain unsupported. An initializer has no such boundary.

In both files the observer requires the first top-level transfer in
`locate_source_position`. Its destination `result.line` occupies bytes [1373,1384) and `<-` occupies
[1385,1387). The original source `line` spans [1388,1392). The edit leaves
a missing source at [1388,1388) and a diagnostic on the semicolon at
line 38, byte column 20. The next transfer starts at 1394 and still writes
`byte_column` to `result.byte_column`. The project fails with that one
finding.

A separate [edit](prepare.sh) cuts the earlier receipt at
`source_position(low, lines[low;`. The index and call end at byte 1358.
The final bundle reports `)` and then `]` at 37:74. The statement ends
after the semicolon at byte 1359. The [observer](Results.cod) sees both
writes, now at [1364,1383) and [1388,1421). Restoring either close
leaves just one finding.

In `Midpoint.cod` the line search moves the update into
`lines[middle <- low + (high - low) / 2]`. The index contains the
transfer with the arithmetic on its right. The comparison with
`offset` remains outside the brackets. Both branches still read
`middle`. The [caller](__main__.cod) checks all five trees after their
sessions end. See CoD v0.11.0 [Indexed storage and traversal](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Collections.md#indexed-storage-and-traversal)
and [Selecting the operation](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Transfer.md#selecting-the-operation).

The call and index pass on the enclosing expression's position to
`list_boundary` in [Parser](../../compiler/Parser.cod). The host decides
whether a semicolon or a quoted block close can end that statement.
Each element still uses its own position
for operands, clauses and a nearer `)` or `]`. An explicit group or an input of a
`make` expression starts a new expression. A [direct construction](#reserve-the-slots-of-a-reference-group)
instead keeps the enclosing statement end. A callback body has its own
statements and separators.

See CoD v0.8.5 [declaration and call clauses](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#declaration-and-call-clauses)
and [loop body scope](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Iteration.md#loop-body-scope).
This covers simple named parameter types, owner binders, assertions,
braced `while` and `if` bodies and ordinary `<-` transfers. It does not
check access or establish that an expression is writable.

## Re-export the line locator

[Preparation](prepare.sh) copies all 1,787 bytes of
[IndexedSource.cod](../../bundled/pcl/IndexedSource.cod) and its unchanged
[SourceStorage.cod](../../bundled/pcl/SourceStorage.cod) dependency. The observer marks each retained export name with brackets
and compares all four in written order. Formation resolves the marks
against local heads, selections and completed synonyms.
[Locate.cod](types/Locate.cod) publishes `type` before selecting the
family under that name. The following `using` and quoted path begin the
selection. A consumer renames that contextual name to `locate`.
The [clarification after v0.8.5](https://github.com/e-wrks/cod-lang/issues/178) makes `export data default {}`
a product declaration even after binding `SourceBytes as data`. Comments
and line breaks preserve this reading. A semicolon in
`export data; default {}` publishes the alias and starts a separate
empty default group. [The consumer](types/Public.cod) selects the
product and checks that the published alias still denotes `Bytes`.
Exchanging the two publication names fails at each selector.

[Interrupted.cod](types/Interrupted.cod) drops an alias before a comma
and leaves the group open. The marked formal in `func as(ref x:T in P)`
identifies a new routine named `as`. Keep the missing alias, the empty
initializer in that routine, the empty argument and the last initializer,
in order. Opening `Live.cod` would also fail this check. The damaged
request must stay out of the dependency list.

[Direct.cod](types/Direct.cod) and [Indirect.cod](types/Indirect.cod)
select `locate_source_position` directly and through both re-exports in
opposite orders. Both paths identify the same free family.
[Unrelated.cod](types/Unrelated.cod) selects an identical definition
from a different file. Its unused alias conflicts at byte column 56,
with both original files and names in the report. [NotType.cod](types/NotType.cod)
tries to use the family as a synonym target and fails at `locate`.

See CoD v0.8.5 [publication prefixes](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#publication-prefixes-and-module-defaults)
and [visibility and family identity](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#visibility-and-family-identity).
The family binding establishes the name for publication. It carries
no applicability decision for an individual overload.

## Read both line queries

The [observer](Results.cod) reconstructs the two routine signatures and
bodies from their retained trees. The first condition in `try_locate_line`
has three comparisons. The two disjunctions group left. The selected
`==` and the fixed `!=` keep different token spans. The first unbraced
`return false` ends before the call to `locate_source_position`. Each
braced arm has its own assignment to the `ref past` parameter.

The doclet belongs to `try_line_past`. Its fixed reference `position`
names the constructed record. The field writes retain `line` before
`byte_column` and both written `<-` markers. The observer checks the
argument order at the final call. Both [selection orders](types/Direct.cod)
request the two new families as well as the re-exported names.

CoD v0.8.5 [standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#standard-operator-vocabulary)
fixes the ranks of `||`, `&&` and `!=`. Their spellings share the same
ordering as the selected families without creating public bindings.
Short-circuit evaluation and [negated equality](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Ordering.md#same-type-equality)
remain later responsibilities. See also [doclet attachment](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#module-and-definition-doclets)
and [executable initialization](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#comma-separated-lists).

## Retain both loans in a revision

The [project reader](__main__.cod) reads
[Compare.cod](../revisions/Compare.cod) with the same explicit pcl
entry as its [span reader](../../compiler/SourcePosition.cod).
The private `Revision` record has one owner parameter. Both `bytes`
and `lines` fix their reference bindings and borrow readonly targets
in `Storage`. The result `Revision[S]` supplies the owner explicitly.
Its producer delivers `lines` before `bytes`. The caller receives it
once with `view revision := borrow_revision(source, lines)`.

The retained `locate` signature distinguishes the written `view`
mode, the name `revision`, the target qualifier `const` and the
applied type `Revision[S]`. A colon immediately after `view` instead
makes it an ordinary parameter name. The caller lends one revision
before and after the intervening diagnostic. See CoD v0.8.6
[Lexical records](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Storage.md#lexical-records).
The production reader leaves access and lifetime checks to later work.
The [native example](../revisions/README.md) exercises the seed's
concrete borrow and both live inputs.

## Parse the compiler's span reader

The [project setup](prepare.sh) copies the complete
[compiler/SourcePosition.cod](../../compiler/SourcePosition.cod) into
`types/compiler/`. The project has its own [pcl entry](pcl/__modu__.cod).
It explicitly re-exports the four source declarations from the unchanged
[storage child](../../bundled/pcl/SourceStorage.cod). The compiler file
also selects `source_position` directly from that child. Both requests
share one completed publication. This smaller project exercises
re-export alongside a direct child selection. The [compiler graph](#read-the-project-driver)
uses the installed entry.

[The client](__main__.cod) compares the syntax of all six routines in
written order after the parser session ends. The input to `copy_source`
has the two arguments `UInt8`, `UInt64` under owner `B`. Its output
target has owner `S`. The [index builder](../../compiler/SourcePosition.cod)
assigns to `lines[next]` before advancing `next` with `<-:+`. In
`source_lines` the range runs from `0:ByteOffset` to `source.size`. Both
the positional construction and the readonly result name owner `B`.
The final routine uses named field writes for two position records.
The observer checks the `LineNumber` and `ByteColumn` result types and the
four explicit conversions from pcl fields. It also checks those types on
the [forwarding routine](../revisions/Compare.cod).

Replacing `0:ByteOffset .. source.size` with `0:ByteOffset .. 1 .. source.size`
introduces a second range operator in three loops. Each edit fails on the
entire second `..` at byte column 33 of lines 21, 33 and 47. See CoD v0.8.5 [ranges](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Iteration.md#range-and-slice-values)
and [standard ranks](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#standard-operator-vocabulary).
The range is nonassociative at 1400. The augmented transfer retains its
own marker and follows the same rank-100 boundary as `<-`.

## Read the fixity table implementation

[Preparation](prepare.sh) copies all 2,699 bytes of [Fixities.cod](../../bundled/pcl/Fixities.cod).
It selects the real indexed source child. The [observer](Results.cod)
walks all five routines after the parse session ends. The constructor
places the table in G before its block of writes. It binds two references
with `=` and writes the count with `<-`. In `unique_fixities` the explicit
[full scope](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Iteration.md#loop-body-scope)
of the iteration contains the two local declarations. The assignment
groups on the saved chain at rank 100, right associative. The final
[`:void`](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#standard-operator-vocabulary)
discards the entire parenthesized transfer. Changing the rank of an
adjacent operator from 99 to 101 changes which operation is outermost
in the [grouping client](../syntax/__main__.cod).

The last routine keeps its receiver `const InfixTable in G` and its
member name `infix_at`. Here the file declares its own nominal receiver.
[Free.cod](types/Free.cod) cannot select that method as a free routine.
Its finding covers the name at line 1, byte column 26. General
[module selection of method families](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#selecting-method-families)
and checking remain pending.

## Parse the compiler's syntax declarations

The project copies [Syntax.cod](../../compiler/Syntax.cod) unchanged.
Its [pcl entry](pcl/__modu__.cod) now also selects and publishes
`ByteSpan` from [IndexedSource.cod](../../bundled/pcl/IndexedSource.cod)
and `Associativity` from [Fixities.cod](../../bundled/pcl/Fixities.cod).
Both children ultimately use the same source storage. This is an
explicit project entry. The [rune selectors](#select-a-constructor-through-a-renamed-type) below add two further names. The complete bundled entry and
automatic bundled discovery remain open.

After the parser and dependency readers return, the [client](__main__.cod)
checks each published type and member in source order. The
[expected declarations](../sources/Expected.cod) also serve a separate
[outline request](../sources/README.md). Neither request resumes the
other. Changing the requested `Associativity` to `Associativit` fails
at the selected spelling in `compiler/BadSyntax.cod`, line 6, byte column 38.

[NamePosition.cod](types/NamePosition.cod) brings both compiler files
into one project request. Its routine takes a `Routine` from the
indexed revision and passes the two byte offsets of its name to
`locate_span`. The observer checks the retained call and arguments.
Executing that routine through a production backend is still pending.

## Select the text storage resource

The production lexer uses `utf8_byte` and `utf8_size`. The bounded
pcl decoder selects `try_decode_utf8`. The builder needs
`Utf8BuilderStorage` and `append_utf8`. Formation also uses
`try_append_utf8_span`. The [diagnostic renderer](../../bundled/pcl/Diagnostics.cod)
selects `utf8_slice`. The [iterator](#read-the-string-iterator) selects
`utf8_rune_at` and `utf8_width_at`. The [renderers](#read-the-string-renderers)
use two more bootstrap families. Together these ten families and the
storage type form the current [text storage](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/BuiltinModules.md#choosing-standard-receiver-members)
surface here. The resource uses its canonical name in the
[declaration key](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#stable-uuid-derivation)
and the builtin package. The separately supplied operator file keeps
its bundled package. Only formation sees this distinction.

[LastByte.cod](types/LastByte.cod) selects the same families directly
and through the renamed [public selection](types/Text.cod). Their
identities agree. The project fixture includes ordinary files under
both `std:text-storage/` and `std:text-storag/`. Only the explicit
[relative request](types/ByteConflict.cod) selects that first file.
Its `utf8_byte` conflicts with the intrinsic under the name `read` at
2:41. An [unknown name](types/ByteTypo.cod) fails at 1:26. An
[unsupported resource](types/ResourceTypo.cod) fails at 1:8 even with
a matching directory. This checks formation and located syntax only.
Further catalog declarations and intrinsic call checks remain open.

## Follow the lexer's Unicode predicates

The project reads [Characters.cod](../../bundled/pcl/Characters.cod)
and its [packed table](../../bundled/pcl/CharacterData.cod) unchanged.
A separate [table client](Read.cod) checks the three routine trees
after parsing, including the complete quoted spellings at byte ranges
`[597, 4681)` and `[4736, 20354)` in the 20,498-byte revision. It
takes the expected ranges directly from the retained bytes. The
[expression observer](../syntax/Infix.cod) takes its ranges from the
tree. Both opening and closing quotes belong to each literal.

The [reader](../../compiler/Parser.cod) retains the condition, the two
braced ranges and the expression in each arm of the final `if`.
The condition and both arms group under the same selected vocabulary.
The current subset covers ordinary quoted tokens and one expression
per arm. See CoD v0.8.5 [Delimiters and literals](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#delimiters-and-literals)
and [Expected enum members](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#expected-enum-members)
for the distinction between the subject and the result arms.

## Check escapes in runtime text

The [lexer](../../compiler/Lexer.cod) locates the closing quote or
first unescaped closing triple and checks UTF-8. Once the
[expression reader](../../compiler/Parser.cod) recognizes a closed
runtime literal, it checks escape spellings inside those delimiters.
The first invalid escape in each token gets a finding at its backslash.
The retained text still covers both delimiters and all original bytes.
Module paths and [doclets](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#module-and-definition-doclets)
have separate roles.

The [client](Read.cod) reads a multiline return with CRLF and
`\u{D800}`, a second return with `\z` after `界` and a later missing
initializer. It checks all three reports and the surviving return of
42. It reads the repair with `\u{D7FF}` and `\t` before checking both
trees. Producing decoded values and checking the single scalar required
by a Rune annotation remain separate. See CoD v0.8.5
[Numeric inference and text literals](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#numeric-inference-and-text-literals).

## Read the bounded rune decoder

[Read the actual decoder](../../bundled/pcl/RuneDecode.cod) through its
relative [source storage](../../bundled/pcl/SourceStorage.cod) dependency,
the operator file and the text resource. The [project client](__main__.cod)
checks the three alternatives of `RuneRead` in declaration order.
Only `Decoded` carries the two labeled fields `value` and `past`.
An alternative keeps its own extent and list of fields. The parser shares
the [field list rule](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#comma-separated-lists)
with products. The current sum subset covers empty or labeled payloads.

The routine observer retains the `val` result mode, the quoted Rune
initializer as written, both single-return guards and the final field
writes. The distinction between `make AtEnd`, `make AtEnd {}` and
`make AtEnd()` survives in the syntax tree. Interpreting the selected
initializer belongs to [construction](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#nominal-declarations-and-construction).
The bare form is recognized before a closing delimiter, comma or semicolon.
Positional payload fields remain open.

## Select a constructor through a renamed type

The [project entry](pcl/__modu__.cod) selects `RuneRead` with its
three public constructors from the unchanged decoder. It publishes
the type and `read_rune`. [ReadResult.cod](types/ReadResult.cod)
selects the type alone and publishes it as `Result`.
[FirstRune.cod](types/FirstRune.cod) requests `Result { Decoded }`
alongside a direct selection of the same type under the same spelling.
The two paths agree. The entry uses the same nested list as
[RuneInput.cod](../../bundled/pcl/RuneInput.cod).

Formation copies each constructor name under its original type key.
A plain type re-export retains the constructor table. A constructor
does not create a free family. See CoD v0.8.5 [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#public-selectors),
[Visibility and family identity](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#visibility-and-family-identity)
and [Stable UUID derivation](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#stable-uuid-derivation).

[An independent Result](types/ReadConflict.cod) conflicts at 2:25
despite its identically spelled `Decoded`. [A free Missing](types/ReadMissing.cod)
cannot fill a missing constructor at 1:46. A [damaged list](types/ReadBroken.cod)
reports the second comma at 1:54. Recovery consumes the inner and outer
closings and drops the entire request, so the absent file causes no
lookup error. The next selection remains available. With [both lists
left open](types/ReadOpen.cod), the separator at 1:50 ends the failed
request. The next selection independently reports the missing
constructor at 2:24. A following path also distinguishes a new
`using` request from a constructor named `using` before a comma or
closing brace. The reader also handles [wildcards](#select-all-members-of-ordering)
for these lists. Renaming sum or enum members and checking a constructor
use remain open.

## Read the installed Maybe family

The [installed declaration](../../bundled/containers/maybe/__modu__.cod)
binds a single element parameter in `Maybe[(val | ref | ptr) T]`.
The [observer](../declarations/Check.cod) checks each mode name and
each bar in order, followed by `T`, the empty arm `Nothing` and the
`value:T` field of `Just`. A repeated mode fails at the repeated token.

[ChooseMaybe.cod](types/ChooseMaybe.cod) selects `Nothing` directly
and `Just` through [Option.cod](types/Option.cod). Both selections
name the same defining type. The missing constructor in
[MissingMaybe.cod](types/MissingMaybe.cod) reports both the selected
name and `bundled/containers/maybe/__modu__.cod Maybe`.

The named sum admits a three-mode list on its one binder. The two-choice
products retain their existing narrower heads. Checking a concrete
element mode and computing a member layout remain separate. See CoD v0.8.6
[Type family specializations and callable kind](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Storage.md#type-family-specializations-and-callable-kind)
and [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#public-selectors).

## Read the installed backing declarations

[BackingClient.cod](types/BackingClient.cod) selects all three public
names from [Backing.cod](../../bundled/containers/Backing.cod) through
the bundled root. A separate [read](Read.cod) inspects that file after
the parse session ends. The array's first binder lists the element
modes. The second records `I = UInt32`. The axis `[I]` is one type.
Only the family binder list can take a trailing comma here.

The [field](../declarations/Check.cod), [formal](Results.cod) and
[case receiver](../syntax/Infix.cod) each keep the two spans of
`raw ptr`. The formal retains `const void in O`. The receiver binds
`present` without a type annotation. Each single-brace arm of the case
expression keeps its own final expression, including the field access
`present.nbytes`. A single-brace statement block inside an arm still
reads statements. A double-brace block remains a separate invocation.

This covers array families beginning with the existing `val` and
`ref` choices or all three modes, followed by plain type parameters
with optional named defaults. Family application checks and layout
remain open. See CoD v0.8.6
[Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#comma-separated-lists)
and [Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#case-heads-and-control).

## Read the vector declaration through len

[Read.cod](Read.cod) reads the installed [vector entry](../../bundled/containers/vector/__modu__.cod)
into its own syntax tree. It uses the same supplied sources as the
other containers, including `Backing.cod`, `Reuse.cod`, `cod/lang` and
the operator catalog. The observer checks all 14 bodies after the
parse run has ended.

The vector family retains the three alternatives of its element
parameter and the default `I = UInt32`. The placement owner has
its own schema, `O:VectorStore`. The public synonym `PublicStore`
keeps the identity of that private region declaration. The readonly
short receiver `vector[E, I]` on `len` supplies two arguments.

Both are type positions. A selected or re-exported spelling carries
those positions into the receiving world. In [BadIndex.cod](vector/BadIndex.cod),
`V[E,forall]` reports the second spelling under CoD v0.8.6
[Type names](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#type-names).
The failed read retains the receiver and the later initializer error
and return. A slot declared as an owner stays outside this type check.

[Formation](../../compiler/Formation.cod) records those roles in
`TypeSlots[ParameterIndex]:SlotRole`. The allocation converts the binder count
once. Both the copy into another world and the receiver check traverse
`0:ParameterIndex .. slots.size`. In a head `Pair[A, owner O]`, reading
slot one instead of slot zero would skip the type check on `Pair[ptr, val]`.
A plain integer or the source offset `arg.value.first` cannot supply the
index, even when its value fits.

Each element identifies the check that applies. `TypeSlot` requires
a type name. `ViewOwner` rejects an element mode on an owner argument
of a [lexical record](#distinguish-view-types-and-owners). Other positions
stay `Unclassified` for these checks. The seed carries the enum's
defining identity through array fill, store and load. The one-byte
stride gives no permission to use the array as UTF-8 input. See
CoD v0.8.8 [Typed enum domains](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#typed-enum-domains).

The seed keeps the axis through array synonyms and loans of record fields.
This subset admits UInt64 and numeric brands on UInt64 as named array
axes. The index type governs the size argument, the result of `.size`
and the subscript. Element stride and the runtime bounds check stay
independent of the brand. See CoD v0.8.8 [Array size and index type](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Collections.md#array-size-and-index-type)
and [Array indices in a range](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Iteration.md#array-indices-in-a-range).

The two words in `raw ref cells:VectorCells[T, I]` have separate
spans. The field is required. The [saved extent](#read-the-installed-backing-declarations)
uses a nullable `raw ptr` field. The exception selection uses the
`std:exceptions` entry for `IndexOutOfBoundsError`.

This reader keeps three-choice products with further binders separate
from two-choice specializations and single-parameter product aliases.
It leaves mode matching, layout and indexed operation checking open.
See CoD v0.8.6 [Indexed storage and traversal](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/Collections.md#indexed-storage-and-traversal),
[Type family specializations and callable kind](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Storage.md#type-family-specializations-and-callable-kind)
and [Standard exceptions and output](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/BuiltinModules.md#standard-exceptions-and-output).

## Read the vector routine binders

The [project reader](Read.cod) follows `len` with the complete
[`claim_counted`](../../bundled/containers/vector/__modu__.cod#L26),
the [four copy loops](#read-the-access-on-an-indexed-operand),
both `grow_unfilled` bodies, the three indexed bodies including
their [bounds checks](#read-a-positional-throw) and [all three appends](#distinguish-the-append-inputs).
The observer distinguishes `(val) E` calling
`reserve_values` from `(ref) E` calling `reserve_targets`, and checks
`(ptr) E` through the indexed assignment. The following `I` and
`owner O` each have their own binder.

[Pair.cod](vector/Pair.cod) takes the binder spelling from the
[indexed read](../../bundled/containers/vector/__modu__.cod#L163)
under a plain function name. `(val | ref) E` occupies one position.
The [observer](Results.cod) checks the enclosing parentheses, each word
and the bar separately. The damaged `(ptr) ref` keeps the mode, reports
the type-name error on `ref` and leaves a later initializer finding
and `return 42` intact.

The [reader](../../compiler/Parser.cod) supports a leading parenthesized
mode on ordinary named functions and procedures with a result arrow,
including named methods, and on the free bracket families below.
It accepts a single `val`, `ref` or `ptr`,
or the distinct pair `val` and `ref` in either order. Family heads
retain their own alternative counts. Neither overload resolution nor element
access is checked here. See CoD v0.8.8 [Type family specializations and callable kind](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#type-family-specializations-and-callable-kind),
[Collection operations](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Collections.md#collection-operations)
and [Indexed storage and traversal](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Collections.md#indexed-storage-and-traversal).

## Distinguish the append inputs

The [value append](../../bundled/containers/vector/__modu__.cod#L192)
has a written `val` before `item:E`. The [reference append](../../bundled/containers/vector/__modu__.cod#L205)
has an unmarked `item:E in O`. The [pointer append](../../bundled/containers/vector/__modu__.cod#L219)
has a written `ptr` before `item:E in O`. Each mode has its own span
before the label. In all three routines the element binder is separate
from the input. The [observer](Read.cod) checks the reservation call,
the `<-` transfer or `=` binding into the indexed slot and the later
length update. These observations cover the written forms. Mode checking
and overload resolution remain separate. See CoD v0.8.8
[Collection operations](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Collections.md#collection-operations).

## Read the access on an indexed operand

In [grow_filled](../../bundled/containers/vector/__modu__.cod#L66)
and [reserve_values](../../bundled/containers/vector/__modu__.cod#L91),
`replacement[offset:I] <- previous[offset:I] : ref const E in O`
annotates the source of the transfer. In
[reserve_targets](../../bundled/containers/vector/__modu__.cod#L121)
and [reserve_pointers](../../bundled/containers/vector/__modu__.cod#L146)
the right side of `=` is a group containing the indexed operand with
`: ref E in O` or `: ptr E in O`. The outer `:void` discards the result.
[Pair.cod](vector/Pair.cod) keeps the two written return expressions
from lines [169](../../bundled/containers/vector/__modu__.cod#L169) and
[179](../../bundled/containers/vector/__modu__.cod#L179) under ordinary
names. A forbidden target spelling leaves its type-name finding ahead
of the independent binder and initializer errors. In `f(x:ref, y:ptr and z)`
both modes occupy ordinary type positions. The reader reports both names,
keeps the two arguments and groups `and` with its operands.

[AccessSite](../../compiler/Syntax.cod) retains the colon, mode, optional
`const`, plain target name, `in` and owner separately. The
[raw pointer annotation](#read-the-raw-pointer-annotation) shares this
storage and records `raw` too. [Grouping](../../compiler/Grouping.cod)
attaches either suffix at rank 1900, reducing an infix of equal or
higher rank first. The two expression kinds keep their own spelling
in the [observer](../syntax/Infix.cod). Reading the syntax grants no
access or change of owner. See CoD v0.8.8 [Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#standard-operator-vocabulary).

## Select the free bracket families

The two [indexed reads](../../bundled/containers/vector/__modu__.cod#L162)
share `([])`. The transfer at line 182 introduces `([]<-)`. A reference
binding would use the separate `([]=)` family. The [client](vector/Client.cod)
selects the first two families directly and through the corresponding
selection and standalone marks from the [containers entry](../../bundled/containers/__modu__.cod#L13).
Both paths must bring in the same defining families.

The client calls `([]<-)(table, value, id)` and returns the loan from
`([])(table, id)`. The observer checks each operator name, its
parentheses and the actuals in written order. An explicit call requires
a visible free family. After formation, [Revision](../../compiler/Revision.cod)
supplies [Grouping](../../compiler/Grouping.cod) with a lookup on the current
scope for these three spellings. A publication-only forward creates no
local name. The check leaves selection of an overload and checking of
the loan to later work. See CoD v0.8.8
[Collection operations](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Collections.md#collection-operations).

[Formation](../../compiler/Formation.cod) looks up the spelling after
selection. Only an absent binding lets the first local overload create
a family. Further overloads use that binding and its extension permission.
A standalone mark publishes the family without granting permission or
installing an infix rank. The [reader](../../compiler/Families.cod)
keeps the inner bytes as the key, so trivia inside `[]`, `[]<-` or `[]=`
is still unsupported. Trivia between that key and either parenthesis works.
See CoD v0.8.8 [Declaration identities](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#declaration-identities)
and [Indexed storage and traversal](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Collections.md#indexed-storage-and-traversal).

The vector [selects](../../bundled/containers/vector/__modu__.cod#L6)
`(+)`, `(>)`, `(>=)`, `(==)` and `(*)` privately. These cover 22 uses
across the copy loops, bounds checks and appends.
[Private.cod](vector/Private.cod) fails at `+` with `published operator`.
See CoD v0.8.8 [Selecting user-defined infix operators](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-user-defined-infix-operators).

The combined client reads the full installed namespace. In either
request order it opens 19 files including itself, each once. Selecting
just the vector path opens six. Reading `bundled/containers/__modu__.cod`
as a project entry gives its relative dependencies project identities.
That read first reports `local or imported plain product` on
[`String`](../../bundled/containers/interfaces/__modu__.cod#L13).

## Keep the quoted bounds guards

In each [indexed body](../../bundled/containers/vector/__modu__.cod#L164),
`UnlessOption` holds the quoted expression and the ordinary statements.
The [observer](Results.cod) reads the first and last apostrophes from the
`OptionGuard` extent, the `unless` word from its label and the quoted
option name from its `Text` child. The statement's group is a `CodeBlock`
with its own `{'` and `'}` delimiters. Its statements end before the
indexed read or write. A code block here supplies an operand to the
type-level expression and introduces no ordinary lexical scope.

In [Guarded.cod](types/Guarded.cod) the first inner expression ends
before the comment containing `界`. Only its statement includes the
semicolon. The missing initializer, the missing right operand of
`a +` in the next guard and the missing operand of unary `-` in
`later` all have zero width. Each diagnostic covers the first
apostrophe of its own `'}`. The two returns in `first`, the later
initializer error and the final return remain available.

In `retry`, the call `f(` and its enclosing `init a(` each lack their
own `)` at 17:40. The index in the next block lacks `]` at 18:43.
At 19:42 only the opening bracket of `cache[` is present. The reader
reports a missing `]` at the quote and leaves the list empty. At 20:23
the written `]` in `cache[other[];` closes only the inner list. The
outer close is missing at the semicolon. The [readback](Read.cod)
checks all three block closes, the initializer finding at 21:18
and the final return.

The same rule leaves the enclosing `)` of `inspect(cache[)` intact.
Under CoD v0.11.0 [static array literals](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/CollectionsAndBuiltinContainers.md#L400),
`E[]` can supply an empty literal and `[]` needs independent type
evidence. The reader keeps the written head when present. A comma
without an element still gets an [argument gap](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#comma-separated-lists).
Checking the type or selecting an indexed operation comes later.

CoD v0.11.0 [selects ordinary statements](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#compile-time-selection-of-ordinary-statements)
by default when the option is absent. [An omitted block](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/TypeLevelProgramming.md#selecting-ordinary-statements-with-an-option)
must retain syntax findings without requiring ordinary names used only
inside it. This reader retains every occurrence and currently checks
visibility in all of them. It makes no option decision. The specified
bootstrap profile strips the wrapper and checks the statements at either
setting. This example reads the file as data and exercises no such seed
translation.

## Read a positional throw

Each [bounds check](../../bundled/containers/vector/__modu__.cod#L167)
compares `index >= length` before the indexed operation. The observer
checks the two arguments of `throw IndexOutOfBoundsError(index, length)`
in order. The expression starts at the exception name and ends just
after `)`. Its kind distinguishes even `throw E()` from `throw E {}`.

In [Thrown.cod](types/Thrown.cod), the first comma holds a missing
argument. The comma after `i +` holds a missing operand. Each gap has
zero width, and each diagnostic covers its comma. The nested call,
final argument, later initializer error and `return 42` survive.

Immediately after a module path, `throw E()` can already select
`throw` and then call `E`. Likewise `X as throw E()` completes an alias.
Terminate the request or close its selector group before a positional
throw. An ordinary call `throw(42)` still names its callee.
See CoD v0.8.8 [Exception construction and propagation](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#exception-construction-and-propagation).

## Read the two fixed extent requests

The [installed tree index](#read-the-installed-tree-index) and
[installed hash index](#read-the-installed-hash-index) both define
`claim_fixed`. Each reaches the original extent manager through
`./Reuse.cod`.

[Read.cod](Read.cod) checks both returns and the local request. Each
`raw ptr` retains the two words independently. The local target adds
`const`. Both targets keep their type arguments and owner. The request
starts with plain `null` while early returns write `null in O`.
The subject `available.span:TreeNode[K,V]` annotates the field access.
Its bracketed names belong to the type. The receiver `raw ptr fitted`
has no annotation.

See CoD v0.8.6 [Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#case-heads-and-control)
and [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Storage.md#binding-access-and-placement).
The design record illustrates [typed null requests](https://github.com/e-wrks/cod-lang/blob/v0.8.6/design/ConstructionAndAcquisition.md#raw-places-and-explicit-readiness-assertions)
and [fitting storage](https://github.com/e-wrks/cod-lang/blob/v0.8.6/design/RegionalOwnership.md#fitting-and-reusing-storage).
[Check.cod](../declarations/Check.cod) also reads the buckets field.
In `VectorCells[ptr Entry[K,V], UInt64]` the field type name ends at
`VectorCells`. Its bracket span includes both arguments. The first has
its own `ptr` marker, an applied head `Entry` and two arguments. Each
list consumes its own optional final comma and retains an empty argument
site for an interior gap. See CoD v0.8.6
[Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#comma-separated-lists).

These syntax observations decide no layout, fitness or allocation.
Value brackets remain distinct, and formation still accepts only flat
applied synonyms.

## Read the installed tree index

[ExtentClient.cod](types/ExtentClient.cod) selects public types and
routines from [TreeIndex.cod](../../bundled/containers/TreeIndex.cod).
The index also reaches the client's Reuse dependency by a relative
request. Its private operator selection supplies five uses of `+`,
one of `-`, three of `<`, eight of `>` and eight of `==`. A client
that selects only tree declarations must select its own infix names.
See CoD v0.8.6 [Selecting user-defined infix operators](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#selecting-user-defined-infix-operators).

[Read.cod](Read.cod) keeps both documents live across the direct
installed reads. It checks both products, the private KeyOrder enum,
all 25 routine names and the bodies of eight routines. The [observer](Results.cod)
walks the declarations once, taking the indicated ranges in source order.
They include `claim_fixed`, `attach_child`, `replace_node`, `insert_node`,
both leftmost routines, `replace_with_child` and `transplant_successor`.
The last fixes its binding of `successor` while `current` in the two
leftmost routines can be rebound.

The checks for `attach_child` and `replace_node` cover both branches.
Their `ptr child` and
`ptr replacement` inputs keep the marker, name, target and owner.
A colon immediately after `ptr` makes it the parameter name. These inputs
are distinct from the typed `ref` receivers in the case arms and from
`raw ptr` requests. The [manager examples](#keep-the-manager-with-its-construction)
also use these products.

## Read a typed local value

[ValueTypes](types/ValueTypes.cod) keeps the type of `total` at
`[44,50)` and its initializer `inspect()` at `[54,63)`. The next
statement fixes `indexed` with `const val` and supplies the type `bool`.
Both forms take one plain type name after a colon and require `<-`.
See CoD v0.8.8 [Scalar result reception](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/ResultsAndCleanup.md#scalar-result-reception)
and [declaration-leading const](https://github.com/e-wrks/cod-lang/blob/v0.8.8/design/ScalarCallResults.md#L58).

In `val missing: <- ;`, the type site is empty at byte 119.
[Read](Read.cod) checks the finding on both bytes of `<-`, then
the missing initializer at the semicolon at byte 122. The tree
retains the following `return total`. Writing `:<-` without a gap
gives one operator.

After a module path, `val x:T <- n` can select `val` and then write to
`x:T`. The reader keeps this split, also after `X as val`. Likewise,
`const val x:T <- n` can select `const` before a `val` declaration.
End the request with a semicolon or use a closed selector group to
start the declaration at its first word.

## Read a typed local reference

In the installed index, `leftmost` and `readonly_leftmost` both start
with a mutable binding named `current`. Only the second target carries
`const`. The observation checks the two type arguments and the owner
before `= start`, the typed child receiver, the assignment in its arm
and the final return. A leading `const ref` fixes the binding separately.
The optional target uses the existing flat type reader. Unannotated
references retain an absent target. After a module path,
`ref name` or `const ref name` followed by `:` or `=` begins the
binding even when the module also publishes a callable named
`ref` or `const`. The pointer heads `ptr name`, `raw ptr name`
and `const ptr name` need a colon to establish this boundary. The
fixed value head `const val name` needs the transfer marker immediately
after the name to establish this boundary. A grouped
or terminated selector remains explicit.

The two omitted ASCII selections in [LocalTypes.cod](types/LocalTypes.cod)
precede a fixed pointer and a fixed value. The pointer statement starts
at the first `const` in `const ptr first:const ASCII in here`. Its target
retains the second `const` independently. Pointer types remain required.

The same file drops four annotations from
bindings used in the tree index, leaving their colons and `=` markers.
Each missing type has an empty span at its own `=`. The reader keeps
the written mode, the producer and the later independent initializer
finding through `return 42`. An inferred reference has no target node.
A missing [view annotation](#read-an-action-parameter-with-a-local-contract)
belongs at `:=`.

Access and assignment checking remain open. See CoD v0.8.6 [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Storage.md#binding-access-and-placement).

## Read the installed hash index

[ExtentClient.cod](types/ExtentClient.cod) selects the public Entry and
HashIndex products and four routines from
[HashIndex.cod](../../bundled/containers/HashIndex.cod). It selects
`containers/interfaces` by dependency and reaches `./Backing.cod` and
`./Reuse.cod` within storage. The client, two indexes,
Reuse, Backing, the interfaces entry, cod/lang, the catalog, its
Vocabulary and ordering/Scalar make ten distinct sources.

[Read.cod](Read.cod) separately supplies those nine dependencies to
the file reader, preserving the catalog and collection roles. It
checks both products, all 21 hash routine names and seven bodies,
including the fixed extent request, the three slot routines and the
three constructions below. It checks the earlier tree index and
Reuse after reading the hash index. No project copies of the index
sources or their siblings are needed.

The hash index privately selects five uses of `%`, three of `+`,
four of `>=`, one each of `*`, `/`, `<` and `-`, and four comparisons
using `==`. The separate `Eq` selection supplies the head for five
demands. These selections give the client no short operator names.
See CoD v0.8.6 [Selecting user-defined infix operators](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#selecting-user-defined-infix-operators).

## Read the installed tree map

[Keyed.cod](types/Keyed.cod) selects `tree_map` and `KeyedStore`
from the [installed entry](../../bundled/containers/tree_map/__modu__.cod).
Two logical requests reach Store and TreeIndex. In a separate
source read, `index_sources` keeps the private `TableStore` region
and its published synonym `KeyedStore` in the Store tree. The entry
re-exports only the latter spelling.

The tree map binds `K,V,owner O:KeyedStore`. Its parent
`sorted_map[K,V]` has its own argument list. The single parent can
also end with a comma before the product body. The field
`index:TreeIndex[K,V]` has a third list. The observer checks the
declaration and all nine routines, including both lookup and visit
forms. Writable lookup returns `ptr V in O` with `const owner O`.

This reader accepts one applied parent on a named product family
starting with an ordinary type parameter. Such a declaration requires
a body. A bodyless contribution such as `data String <: Iterable[Rune];`
keeps its separate formation path. After selection, a known abstract
family identifies the written arguments as type positions for spelling
checks. This step permits unresolved or wrong-kind parents to remain
unchecked. Arity, conformance and implementation checking remain open.

In [ParentGap.cod](types/ParentGap.cod), the named product family
has written `<:` and the next token is `[`. The reader inserts an
empty parent name at that bracket. Formation skips the absent name,
leaving the argument roles unresolved. The failed read retains
`[K,,V]`, the field and the later return of 42. Its three reports
locate the missing parent, missing argument and missing initializer
in that order.

See CoD v0.8.6 [Nominal declarations and construction](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Storage.md#nominal-declarations-and-construction),
[Container interfaces and collection implementations](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/Collections.md#container-interfaces-and-collection-implementations)
and [Type names](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#type-names).

## Read all four keyed collections

[Keyed.cod](types/Keyed.cod) also selects the
[tree set](../../bundled/containers/tree_set/__modu__.cod),
[dictionary](../../bundled/containers/dict/__modu__.cod) and
[hash set](../../bundled/containers/hash_set/__modu__.cod).
The [aggregate](../../bundled/containers/__modu__.cod) publishes
`dict` from the dictionary package and selects `KeyedStore` directly.
All five routes to [Store.cod](../../bundled/containers/Store.cod)
must agree. CoD v0.11.0 [Bundled package identities](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#bundled-package-identities)
places the shared storage sources outside the aggregate and each
collection. The logical selections keep independently requested storage
reachable even when the dictionary provider changes. The reader here
checks the distributed paths without activating a replacement.
The collection entries export their product and the store alias.
They leave the index helpers and infix vocabulary private.

The separate source reads retain all four trees. The sets have one
parent argument and use `bool` for the value in the index field. The
maps retain both arguments. The two hash collections write both
`K <: Hashable` and `Eq[K]` on their same-named functions. The visitor
observations keep the single set key and the key and value of a map,
including readonly and writable value inputs. A tree traversal passes
the length when stepping. Hash traversal advances from the entry alone.

The observer checks the written signatures and bodies of all 30
routines. This leaves key-operation selection and traversal semantics
to later work. See CoD v0.8.6 [Traversal capabilities](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/Collections.md#traversal-capabilities)
and [Selecting key operations](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/Collections.md#selecting-key-operations).

## Read all four zip generators

[Zip.cod](types/Zip.cod) selects the published `zip` family from
[the installed source](../../bundled/containers/Zip.cod). The
project follows its dependency on `containers/interfaces`.
A separate source read keeps all four overloads for inspection,
with two through five inputs.

In the first overload `yields { first:A, second:B }` supplies the
handoff. The tree keeps the keyword and brace group, with the field
names and types in source order. The implicit `yield` parameter and
omitted feedback have no written nodes. The body retains both iterator
bindings, the short-circuit condition, each [labeled actual](../syntax/README.md#keep-labels-on-ordinary-call-arguments),
both advances and the final return.

`Ta <: Iterable[A]` contributes one bounded parameter. Its brackets
enclose a use of `A`. The later binder `A` has its own site. A known
abstract family in the completed world makes its arguments type
positions for spelling checks. If the name is missing before `[`, the
empty name stays at the bracket and the argument list survives.
Unknown argument roles, arity and satisfaction of the bound remain
open.

The current generator slice covers named free functions and procedures
with a nonempty group of simple labeled types and omitted feedback.
Explicit feedback, other handoff forms, traversal checking and
execution remain open. See CoD v0.8.6
[Generator and loop body](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Iteration.md#generator-and-loop-body)
and [Iterables and zipped traversal](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/Collections.md#iterables-and-zipped-traversal).

## Read the deque placement owner

[Queue.cod](types/Queue.cod) selects `QueueStore` and `deque` from the
installed [deque module](../../bundled/containers/deque/__modu__.cod).
The deque selects `containers/Reuse.cod` by dependency. Reuse reaches
`./Backing.cod` within the same storage package. A separate read in `index_sources`
retains the module syntax alongside the two index sources.

`deque_source` checks the private region `DequeStore`, its public
synonym `QueueStore`, and the fields and binders of all three products.
In `deque[T, owner O:DequeStore]`, only `T` is a type parameter. The
owner retains its own name and the spans of the colon and schema name.
An owner written without a colon has no schema. A colon immediately
before a comma or closing bracket leaves a zero-width name there with a
finding. The list reader still owns that delimiter.

The same read checks the result `ref deque[T] in R` and the three
written initializations. At collection the zero-input function with
this explicit applied reference result and owner is associated with
the same-named local general product. Both declarations survive.
The product remains the selectable name. Deciding constructor versus
factory and checking the schema remain open. The later
[manager field](#keep-the-manager-with-its-construction) belongs to the
construction in `prepare_link`. See CoD v0.8.6 [Stable UUID derivation](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#stable-uuid-derivation)
for the ordinary constructor family under its type.

See CoD v0.8.6 [Structural roots on general owners](https://github.com/e-wrks/cod-lang/blob/v0.8.6/design/RegionalOwnership.md#structural-roots-on-general-owners)
and [Element modes and placement in a family head](https://github.com/e-wrks/cod-lang/blob/v0.8.6/design/DomainLanguageDesign.md#element-modes-and-placement-in-a-family-head).

## Read the installed deque arms

The [deque observer](Read.cod) checks all ten routine names and seven
bodies. Both pushes and both pops keep the outer span of `(null)` or
`(ref first:Link[T] in O)` separate from the head, receiver name, target
and owner. In each pop, the second case tests the updated link. The
inner arms and their separators leave the following length write and
`finish_pop` call in the outer arm.

Expression and statement cases share the pattern reader. The closing
parenthesis precedes any guard. Short patterns have no outer span.
The [expression client](../syntax/__main__.cod) contrasts `(_)` with
`()` in the same case. Both accept any subject. In `(_)` the head
spans the underscore. In `()` it is empty at the closing parenthesis.
The outer span includes both delimiters and any intervening trivia,
even after a prefixed semicolon. See CoD v0.11.0 [Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control).

The module privately selects `(+)` for the two pushes and `(-)` for
the two pops. Clients must select their own infix families. See
[Selecting user-defined infix operators](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#selecting-user-defined-infix-operators).

## Read nested bucket inputs

The slot observation covers `find_slot`, `empty_slot` and `index_entry`.
The formal and typed case receiver use the same nested argument reader
as the field. Their TypeUse keeps the bracket extent through `]`
separate from the following `in O`. The formals differ in target
access. [Results.cod](Results.cod) checks both forms and the value
brackets in the case subject `buckets[slot]` and in the assignment
`(buckets[slot] = entry):void`. See CoD v0.8.6
[Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#case-heads-and-control)
and [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Storage.md#binding-access-and-placement).

## Keep the equality demand on find_slot

In `find_slot`, the `Eq` head from the operator vocabulary is needed in
`∀[K,V,const owner O,const owner S, Eq[K]]`. The distinct `(==)`
selection is needed for four comparisons in that routine. Removing
either selection leaves the other visible.

The final clause item is a demand. It keeps the written head and
argument in order alongside the earlier binders. It introduces no name.
Formation looks up the head after collecting the world, including
renamed selections. A unary type head establishes the type-name rule
for its argument. This check supplies no implementation evidence.
See CoD v0.8.6 [Knowhow constraints and operation families](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Calls.md#knowhow-constraints-and-operation-families)
and [Type names](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#type-names).

This slice covers an ordinary routine with a single named type in
each demand. Operation clauses, cap and multi-argument demands,
argument inference and knowhow resolution remain open.

## Keep the manager with its construction

The observer checks `install_first_entry`, `grow_index` and `insert_entry`
in the [hash index](#read-the-installed-hash-index) and `insert_node`
in the [tree index](#read-the-installed-tree-index).

The positional `make VectorCells` keeps `capacity` and `null in O`
inside its argument list. Placement follows the close. The two
braced constructions place `in O by manager` before their field
writes. The observer checks the owner's span and the separate
`by` and manager spans. In the [installed deque](#read-the-deque-placement-owner),
`make Link[T] in O by queue.reuser` records the dot and field name
before the four initializer writes. The following case reads
`queue.reuser` independently. A further dot, index, qualification or
call stops at that suffix. Registration, allocation and manager checking
remain open. See CoD v0.8.6 [Manager selection and field policy](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/BuiltinModules.md#manager-selection-and-field-policy).

## Read the raw pointer annotation

In `grow_index`, the right operand of `ready.span = previous : raw ptr void in O`
is the erasure of `previous`. The assignment is grouped and the outer
`:void` discards its result. The [observer](../syntax/Infix.cod)
reads the colon, `raw`, `ptr`, `void`, `in` and owner from six distinct spans.
The suffix takes the ordinary postfix rank of 1900. The reader looks
through `in` to distinguish this suffix from an ordinary annotation
`:raw` followed by a new `ptr name:T` binding.

See CoD v0.8.6 [Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#standard-operator-vocabulary)
and the design example in [Fitting and reusing storage](https://github.com/e-wrks/cod-lang/blob/v0.8.6/design/RegionalOwnership.md#fitting-and-reusing-storage).
This step covers only the written void target with an owner. It checks
no access or storage properties.

## Group the path writes

[JoinPaths.cod](types/JoinPaths.cod) selects the installed
[PathComposition.cod](../../bundled/os/path/PathComposition.cod).
Its relative request still finds the installed PathBytes declaration.
The defining file privately selects five infix families for 37 sites.
Without that selection the reader reports 11 uses of `-`, ten of
`==`, seven of `+`, six of `>` and three of `>=`.
The grammar fixes `!=` for grouping. Checking the corresponding equality
call remains later work.

The [separate retained read](Read.cod) uses the same installed files
and catalog. The [observer](./__main__.cod) checks the three writing
routines, including the subtraction in the prefix destination,
the explicit group in `prefix + (at - start)`, both transfers from
indexed sources, and the early return for an empty tail.
This example reads the routines without executing path operations.
See CoD v0.8.6 [Selecting user-defined infix operators](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#selecting-user-defined-infix-operators)
and [Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#standard-operator-vocabulary).

## Group the extent manager in its own vocabulary

[ExtentClient.cod](types/ExtentClient.cod) selects the installed
[extent manager](../../bundled/containers/Reuse.cod). The project
reader follows its logical requests for `cod/lang` and `cod/operators`
and its relative request for `./Backing.cod`. The extent manager
selects `==`, `+`, `>=` and `<` for its own use. A downstream caller
still needs its own selection.

A separate [observer](Read.cod) reads the four installed sources in
dependency order and checks the retained bodies through `select_class`.
Across six expressions it checks nine selected operator occurrences.
The equalities and comparisons group inside the short-circuit operands.
Both range expressions retain `..`. The two `raw ptr present` arms in
`classify_release` and `stage_retirement` retain their statement blocks.

See CoD v0.8.6
[Selecting user-defined infix operators](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#selecting-user-defined-infix-operators)
and [Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#standard-operator-vocabulary).
This checks selection and grouping. Storage management and callable
behavior still require later consumers.

## Read the ASCII member table

The [client](Read.cod) reads the unchanged [ASCII entry](../../bundled/ASCII/__modu__.cod).
It compares all 128 names and written codes and the five names in
`default { ASCII { HT, LF, CR, SPACE, HASH } }`. A separate [enum](types/Status.cod)
places the default group first. It preserves a negative code,
an alias, an omitted code and a later explicit code in that order.
The tree keeps the equals sign and operand as separate spans.
`Error` and its alias `Legacy` have separate doclets. Both remain in
the default group.
A missing operand at a comma or close has a zero-width span.

[BrokenStatus.cod](types/BrokenStatus.cod) leaves two empty positions
before `Ready`. The second one has a doclet. Each keeps its own insertion
site at the comma. Formation skips both positions, so the earlier default
group can still find `Ready`. The three findings cover the missing member,
the missing name after the doclet and the later initializer. The revision
retains `return 42` and cannot supply a client with a usable module.

[Nameless.cod](types/Nameless.cod) has two enum entries without names.
The first keeps the written `=` and has a second gap at the comma for
the missing code. The other keeps the alias operand `Ready`. Each
description stays with its own entry. In `Flags`, the first field keeps
its `UInt64` type and the second has the contextual name `val`. The
reader requires the complete marker and preserves longer operators
such as `=-` and `:=` in the unexpected token.

The [scanner](types/Scanner.cod) explicitly selects two names from
the installed entry and another through [a renamed type](types/Characters.cod).
Both paths lead to the same original enum. Formation checks named
defaults against the completed public bindings. A matching name on
[a different enum](types/WrongMember.cod) cannot supply the member.
The group itself publishes nothing.

### Select the default ASCII names

[Guide.cod](types/Guide.cod) starts with `using "ASCII"` and uses
the [byte scanner](https://github.com/e-wrks/cod-lang/blob/v0.8.5/docs/IdiomaticCoD.md#ascii-members-in-a-byte-scanner).
The client compares the grouped transfer and the typed `ESC:ASCII`
after reading two more files. The omitted selection brings in the
type and the five short names. The type keeps its entire table,
including ESC.

[DefaultControl.cod](types/DefaultControl.cod) selects the defaults
of Characters with `export import`. The original request keeps its
path and has no written selectors. The adapter receives Control,
LF and HASH. Its own publication of Control carries the same type
and all 128 members. Its own default set is empty.
[Paths.cod](types/Paths.cod) selects ESC through that type and the
same original head through Guide. The two bindings agree.

Formation unions the named groups per public spelling. It records
which members a receiver selected, independently of the receiver's
own defaults and extension permission. A module with an empty union
requires an explicit selector. Omission is supported at a terminator,
end of input or a recognized next item. General statement boundaries,
checking ordinary name uses,
alias targets, inferred codes, range and value uniqueness remain open.
See CoD v0.8.5 [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#public-selectors),
[Typed enum domains](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#typed-enum-domains),
[Publication prefixes and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#publication-prefixes-and-module-defaults)
and [Byte-oriented ASCII names](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/String.md#byte-oriented-ascii-names).

### Select all members of Ordering

[Scalar](../../bundled/ordering/Scalar.cod) puts its default group
before the enum. The reader keeps the `default export`
span on the declaration and the `..` span in the group. The prefix
alone selects the type. The group adds LT, EQ and GT to the same
selection after resolving the public spelling. A nested wildcard stands
alone and only the enclosing list has a trailing comma here.

[OrderNames](types/OrderNames.cod) publishes the type as Relation and
defaults only EQ among its members. [OrderClient](types/OrderClient.cod)
selects both defaults and also brings all members through the renamed
path back to Ordering. Each binding still carries the original type and
its three members. This expansion covers enum members and sum constructors.
It does not check expression uses of short names or select abstract methods.
See CoD v0.8.6 [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#public-selectors)
and [Publication prefixes and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#publication-prefixes-and-module-defaults).

## Read the rune predicate loop

The [unchanged RuneInput child](../../bundled/pcl/RuneInput.cod)
selects the decoder and publishes its type and reader separately.
The [routine observer](Results.cod) checks both written
`func(Rune) -> bool` parameters of `rune_end`, the loop and the
single subject call. The first arm receives `value` and `past`
with omitted source labels and a trailing comma. The second arm
matches `_`. The retained tree keeps the head, receiving list when
present, arrow and block in source order. It also preserves the
conditional choosing the predicate and the grouped cursor update.

See CoD v0.8.5 [case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#case-heads-and-control)
and [comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#comma-separated-lists).
The supported case statement starts its subject with a name and uses
direct named or wildcard heads. This path handles labeled `val`
receipts. The [subpath caller](#read-the-installed-subpath-arms)
also exercises value-producing cases and reference receipts.
General patterns and exhaustiveness checking remain open. Function types here have one
simple named input and a named result.

## Read the compiler lexer

The same project now reads [Lexer.cod](../../compiler/Lexer.cod)
unchanged. The [return-site observer](Returns.cod) walks the retained
blocks and case arms of all 13 routines, including the `byte_length`
getter, after the parse sessions end. It reports the byte offset of each
return and adds `+` for an operand. The 10,554-byte revision has eleven
bare returns, two in `quoted` and nine in `scan`. The other 24 returns
have operands. The walk reaches the final `return token.past` at byte
10534 in `invalid_escape`.

A [separate syntax input](types/Returns.cod) keeps a semicolon on the
return before an alternative and on a return followed by an independent
call. A comment and a newline before `value()` leave the call attached
to its return. Only a closing brace or semicolon immediately after the
keyword and trivia admits a bare return here. A malformed expression
still produces a finding. The reader leaves result checking to the
[callable result rules](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/ResultsAndCleanup.md#establishing-a-callable-result).

## Which braces enclose the first delivery?

In [Returns.cod](types/Returns.cod), `pair` starts its list with
`{ k } -> x`. The [result observer](Results.cod) checks the arrow
and label after the group and then follows the second item. In
`nested` the same label follows `{{ k }}`, an immediate invocation.
Both follow the CoD v0.11.0
[lexical record result syntax](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#lexical-record-results).

In `invoke` the arrow in `return {{ f(g -> n) }}.field` labels the
argument to `f`. The [shared block](../../compiler/Inventory.md#the-first-braced-return-item)
uses both opening and closing pairs and the field selection belongs
to the returned expression. These syntax examples leave the result
types and labels for checking.

## Follow the session's saved diagnostic

[DiagnosticStorage.cod](../../bundled/pcl/DiagnosticStorage.cod) and
[Session.cod](../../bundled/pcl/Session.cod) enter the same file-backed
project unchanged. The observer checks the snapshot body, the names of
`retain_diagnostic` and its three copy helpers, all five session routines
and the session's standalone exports. The [failure client](../failures/README.md)
checks the copied lists after the run ends. In registration,
`const ref entry = make …` declares a binding, `self.history = entry`
assigns a reference and `(self.state.registered <- count):void`
transfers bits. The grouped `(session.continuation = null):void`
keeps the assignment inside the group. The exact marker spans remain
available to later checking.

The [edit](prepare.sh) removes the source of the history assignment.
The retained node has an empty source at byte 2254. Its semicolon
produces the only finding at line 64, column 20. The transfer at
2260 survives. See CoD v0.8.5 [reference assignment and swap](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#reference-assignment-and-swap)
and [standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#standard-operator-vocabulary).
The supported standalone and parenthesized assignments share the
right-associative rank 100 with transfers. General unparenthesized
assignment chains and swaps remain open.

## Read the builder's output contract

The [1,000-byte builder](../../bundled/string/Builder.cod) enters
the project unchanged. A single request supplies both the declaration
and routine observers. The first checks the nominal abstraction
`Utf8StreamOut` and the written parent in `StringBuilder <: Utf8StreamOut`.
The second follows the two `writeUtf8` requirements through their
terminating semicolons. Neither has a block. The four concrete methods
retain their blocks, including calls to the local name `append_piece`.
[A separate pair](types/OutputContract.cod) contrasts the requirement
with a written empty block.

The current syntax covers an abstract type terminated by a semicolon,
a product naming one parent and a named receiver method ending in
a semicolon or block. See CoD v0.8.5 [nominal declarations and construction](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#nominal-declarations-and-construction)
and [building and rendering](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/String.md#building-and-rendering).
The project uses the intrinsic type identity of `Utf8BuilderStorage`.
Conformance checks, overload resolution and general inheritance remain open.

## Select the complete string entry

[AllString.cod](types/AllString.cod) selects the installed string
entry with `using "string" {..}`. The [request visitor](../declarations/Check.cod)
reads the two dots at [27,29) after the UTF-8 comment. The client can
publish both `StringBuilder` and `Utf8StreamOut`.

[DefaultString.cod](types/DefaultString.cod) omits the selector. It
gets `str`, `repr` and `(++)`. Its attempt to publish `StringBuilder`
fails on line 2 at byte column 8. Both requests survive in their own
trees. See CoD v0.8.8 [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#public-selectors).

## Read the string renderers

The [string entry](../../bundled/string/__modu__.cod) is read in full.
The retained read supplies the installed operator catalog, collection
interfaces, builder and output library in dependency order. It keeps
the original names, including the relative requests in the entry. The
[observer](Read.cod) retains all five `(++)` declarations, the three
`emit_concat_piece` routines and both collectors. It checks the written
bound in each of `T <: DisplayRenderable` and `T <: DiagnosticRenderable`.
The marker and target have separate spans. Only a plain named bound
on a routine type parameter is covered. A family parameter default
such as `D = T` stays a different field. Conformance and invocation
checks remain open.

[Format.cod](writers/Format.cod) starts a fresh project and discovers
the same installed files through `using "string"`. It re-exports the
default names `str` and `repr` and uses the third default, `++`, between
the two calls. An explicit selection supplies the two bounds for its
readonly inputs and the builder type for its result in `D`. A default
group resolves against the completed public bindings. A receiver
method alone cannot supply a free family. See CoD v0.8.6
[Publication prefixes and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#publication-prefixes-and-module-defaults)
and [Building and rendering](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/String.md#building-and-rendering).

The [bootstrap catalog](https://github.com/e-wrks/cod-seed/blob/37994a028fd8b160ecd1f94876e296a98bb81a90/booter/shared/lang_intrinsic_catalog.h#L22-L26)
identifies `result_in_scope` and `prepare_display_operands` as text linkage
14 and 18. The compiler recognizes those private selections under
`std:text-storage` during formation. They add no public string operations
or implementation dependency on the bootstrap compiler.

## Keep the marker of a missing bound

[Preparation](prepare.sh) edits [Format.pair](writers/Format.cod) to
leave one `<:` before a comma and another before the closing bracket.
The [reader](../../compiler/Parser.cod) keeps each marker and inserts
an empty target span at the delimiter. The binder list still owns both
delimiters. A parameter with no bound has no such marker or target.
This recovery covers simple routine bounds used for
[rendering](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/String.md#building-and-rendering)
under CoD v0.8.6. It leaves type defaults and other bound forms separate.

The damaged read fails with both findings followed by the missing
initializer in the body. After a fresh read of the original file,
[the observer](Results.cod) checks both sets of binders, including the
owners between the damaged bounds, and the original grouped return.

## Read the string iterator

The [installed string entry](../../bundled/string/__modu__.cod) imports
`String` from its output library and selects `Iterable` from the collection
interfaces. They re-export the declaration from [cod/lang](../../bundled/cod/lang/__modu__.cod).
Formation checks the grant on that spelling of String and resolves
the parent by its original builtin declaration, including
through a [transparent synonym](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Storage.md#values-and-member-types).
A local synonym for `String` gains no import grant. Only the
installed string entry can add this [traversal capability](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Collections.md#iterables-and-zipped-traversal) in this reader.
The parent key includes the builtin `Rune` argument. Aliases and re-exports
keep that application alongside the two rendering parents and, when also
selected, `Hashable`. This step admits only this applied builtin parent.
General parent applications and checking the implementation remain open.

[The observer](Read.cod) checks the owner of the stored source and the
explicit receiver on `iter`. Both `has_current` and `current` have a
leading `const`. The writable short receiver on `advance` has none. Its
body updates `self.offset` and ends with a bare return. For all three,
`RuneIter[O]` carries an owner argument. The spelling may be `val`, which
cannot be a type argument of an abstract receiver such as `map[K,V]`.
Formation checks the extension grant at the receiver spelling. Argument
matching and access checking remain for later.

See CoD v0.8.6 [Short and explicit instance receivers](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Calls.md#short-and-explicit-instance-receivers)
and [Lexical records](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Storage.md#lexical-records).

## Read the collection interfaces

[Read.cod](Read.cod) reads all of the installed
[containers/interfaces](../../bundled/containers/interfaces/__modu__.cod)
with the catalog and its actual library role. It compares the module
[doclet](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#module-and-definition-doclets)
separately from the doclet on `Hashable`, checks the three builtin
contributions and follows all eighteen methods. The library selects
`(*)`, `(+)` and `(%)` privately for the four operations in `String.hash`.

[Interfaces.cod](writers/Interfaces.cod) selects `Iterable` directly
and through the interfaces entry. Under `Traversal` it combines the
aggregate and direct routes. Each pair needs the same [builtin
definition](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#intrinsic-dependencies).
Withdrawing the interfaces re-export still invalidates that selection.
A lookalike declaration there also fails the String parent check.

This exercises the production two-root reader. Stable package identity,
checking the required `.iter()` member and direct array iteration remain
separate. The native [projects entry](__main__.cod) now reads the
full catalog through Policy, including [the unary abstract head](../../design/LeanSeed.md#select-an-unapplied-abstract-type)
and [the empty family](../../design/LeanSeed.md#select-an-empty-procedure-family).
The [dictionary exercise](../../design/Packages.md#what-the-dictionary-exercise-established)
uses in-memory package facts separately from this two-root caller.

The same client selects the installed interfaces and the [output library](../../bundled/string/Output.cod)
under different spellings of the same builtins. The two public spellings
`Key` and `Count` carry their combined type views. Only the installed
interfaces entry can contribute `Hashable` to `String`, `UInt32` and
`UInt64` in this reader. The two rendering capabilities belong to
`string/Output.cod`. Each capability must be a public local abstract
declaration. The copied parent keys include the package, original
filename and name. Repeated paths add each key once and keep
the rendering library's order. On the first contribution to a spelling,
formation looks for an existing list under the same original key in that
world. This also covers a canonical builtin first introduced after a
renamed selection. Aliases share the resulting list while extension
permission stays with the binding. Selecting only an
unrelated export leaves private type selections behind.
See CoD v0.8.6 [named library capabilities](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Storage.md#named-library-capabilities)
and [visibility and family identity](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#visibility-and-family-identity).

The [declaration observer](../declarations/Check.cod) reads each head's
parameters independently of its written `<:`, parent and parent arguments.
The [method observer](Results.cod) checks both `lookup` results and both
`map.visit` callbacks. The key stays readonly. The value is readonly
through a readonly receiver and writable through the other receiver.
See CoD v0.8.6 [container interfaces](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/Collections.md#container-interfaces-and-collection-implementations)
and [nominal declarations](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Storage.md#nominal-declarations-and-construction).

This slice admits plain type parameters and a single abstract parent.
The parameter, parent argument and parent lists each accept one trailing
comma. Formation uses the written receiver's extension permission. A known
abstract family establishes type-name positions in the receiver and parent
arguments. It cannot supply a product application for a flat synonym.
For denied receivers and product applications, a renamed type keeps the
[written name and its defining origin](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#declaration-identities)
even when the client introduces another synonym.
General parent resolution, binder uniqueness, arity, subtyping, method
coverage and method dispatch remain open.

## Check the written contract before copying it

The [formation entry](../../compiler/formation/__modu__.cod) selects
`unsupported_cap_input`, `complete_inputs` and `plain_signature` through [contracts](../../compiler/formation/contracts/__modu__.cod).
Only that inner entry selects the private definitions from
[Inputs.cod](../../compiler/formation/contracts/Inputs.cod).
[Caps](../../compiler/grammar/Caps.cod) checks the shape of each written cap input during collection.
Formation also needs to know whether any position is empty. For a
free symbol it checks the written result and clauses too. Both use the original syntax and
spelling while the declaring revision is live. Neither needs the
destination bindings or a copy of the parameters.

The prepared `PrivateInputs.cod` selects the two completeness checks
through formation, then tries to select `plain_target` at each
interface and `complete_inputs`
directly from the implementation. All three bypasses fail under CoD
v0.8.8 [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#public-selectors).
The spelling `plain_target` stays internal even to clients of contracts.

## Follow a binding through lookup

[Preparation](prepare.sh) copies [Formation](../../compiler/Formation.cod),
[Discovery](../../compiler/Discovery.cod) and [Spelling](../../compiler/Spelling.cod)
unchanged to their original logical paths. The file-backed read follows
the selections of the compiler syntax, builder and pcl dependencies.
The project entry explicitly re-exports the session, diagnostic and
expectation declarations from their production children.

The observer uses the [same source-line convention](#read-the-compilers-parser)
for every routine. It checks the supplier signatures of `obtain` and
`discover`, then `deliver` in Discovery and `form` in Formation. It selects five bodies
from `bindings` through `fixed` in Formation and checks `text_bytes`,
`matches` and `same` in Spelling. A new helper can take a callback in any
position without changing these expectations.
In `lookup` it checks the nullable
result in `N`, the cursor's declared target and source, the `null` arm,
the `ref item:const Binding in N` receiver, and the advance to the next
entry. On exhaustion `return null in N` carries the written owner span.
A bare `null` in the earlier constructors has no placement.

See CoD v0.8.5 [case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#case-heads-and-control)
and [reference identity](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#reference-identity).
This slice accepts a named `ptr` local with an explicit target and
initializer, a named `ptr` result and a typed direct `ref` case head.
Type checking, refinements and access checks remain open.

## Assemble a parent namespace

The [grammar interface](graph/grammar/__modu__.cod) selects `identify`,
the lexical record `Signature`, the enum `ActionSite` and the plain
product `Draft` through [the signatures interface](graph/grammar/signatures/__modu__.cod)
and directly from [Leaf.cod](graph/grammar/signatures/Leaf.cod). The
project observer checks both requests and their shared spellings.
The [entry](graph/__main__.cod) receives `Head` and a fresh record
through the interface. It compares `head.read()` with an independent
call to `identify()`. The marked method `head.fork()` supplies a fresh
`Head` with the same code. Setting the copy’s code to 13 leaves the
original at 42, as required by CoD v0.8.8
[Lexical record results](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/ResultsAndCleanup.md#lexical-record-results).
The spelling `Place` arrives through `Site` and
directly from the leaf. Both denote the type of the input to `describe`.
Passing `Formal:Place` returns 42 and `Field:Place` returns 13 without
exposing the helper `detail`.

Both selections of `Draft` arrive as `Nodes`, one through `Chain`.
The entry links two nodes with codes 13 and 42. The marked method
`next_code` follows the first link to 42 and returns zero at the end.
This checks the stored target and method through the shared spelling.
The [native check](../positions/check.sh) expects
42. Marking `read` keeps its helper `raw` private to the defining file.
[Private.cod](graph/Private.cod) loads the interface first, then fails
at its own direct request for the private name.

For named ordinary families, enums, lexical records and plain products,
[discovery](../../compiler/Discovery.cod)
checks the written `./`, the actual selecting `__modu__.cod` and the
resolved package and directory. A climb can leave that directory.
[Formation](../../compiler/Formation.cod) checks the public spelling
first. Only a miss on an eligible named selection can use the separate
copy of the child's private binding. This includes an alias selected
privately by the child. The receiving verb determines extension permission.
Omission, wildcards and direct `export from` still see only public entries.
Other private types, operators, methods and symbols are outside this step.
A product with an owner binder or an applied schema remains outside
this private selection subset even if its fields have the same layout.
This is a compiler limit on the v0.8.8 [parent rule](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#public-selectors).
The seed keeps a private call operator on an enum or plain product in
the defining body environment. It filters the operator by declaration
link on every outgoing spelling, including a synonym. An importing
client can contribute a different operator there under
[Visibility and family identity](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#visibility-and-family-identity).
A publication-only path can forward a public enum or plain product
under an alias without adding a local binding.
The production reader checks the name and declaration key. It keeps a
zero-role lexical record distinct from both an ordinary product and a
view with owner arguments. The seed checks method calls on the selected
type and leaves its private methods in the defining world.

See [the two-route example](../../design/CompilerModules.md) and CoD
v0.8.8 Modules, [Selecting a module](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-a-module)
and [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#public-selectors).

## Read the supplier contract

The [observer](Results.cod) compares two distinct fixture trees.

* In [Discovery](../../compiler/Discovery.cod), `obtain` and `discover`
  take `here request_file(ref query:const FileRequest in N) -> void`.
  The project driver answers the query with a read or presence check.
  `discover` returns the recorded file route in D, or null for a resource.
  [Revision](../../compiler/Revision.cod) updates the
  [current module's progress](../../design/Parsing.md#keep-progress-for-one-module)
  before the next item. It retains only the written requests in N to
  explain names lost to a conflict or failed provider. No lookup
  diagnostic enters the parser history during acquisition.
* In [Formation](../../compiler/Formation.cod), `form` takes
  `here from_file(ref dest:Bindings in N, ref request:Request in N) -> void`.
  It supplies the receiving bindings and written request. [Revision](../../compiler/Revision.cod)
  shares the selecting filename between `discover` during collection and
  `form` afterward. Discovery's `deliver` retrieves the answer recorded at
  this request's path offset. It supplies the resolved entries and this
  request's parent access together through
  `here found(ref entries:const Bindings in D, parent:bool) -> void`.
  Revision invokes Formation's `select_group` with those facts and `dest`.
  Discovery has no access to that destination.

The observer checks each signature in its own parameter order. The nested
parameter list uses the ordinary parameter reader, including reference
mode, target access and owner. A parameter named `here` with a colon
remains an ordinary input.

In [BracketMark.cod](types/BracketMark.cod) the standalone `export func`
marks the routine named `func`. The following `func ([])(` starts its own
private declaration. The [publication probe](../../compiler/grammar/heads/publication/Publication.cod)
requires the complete bracket spelling,
closing parenthesis and parameter opening here. A first parameter can
also start with `[`, as in the [argument binder](types/ArgumentScope.cod).
The observer keeps the export name separate from both routine heads.
See CoD v0.8.8 [Publication prefixes and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#publication-prefixes-and-module-defaults).

[FirstCallback.cod](types/FirstCallback.cod) starts both public
signatures with a callback parameter. The routine names are `func`
and `proc`. The opening `here name(` lets the reader keep the prefix on
that routine. A receiver such as `(here).name` can still follow a
standalone export. Only `func` carries the combined prefix for
[default selection](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#publication-prefixes-and-module-defaults).

[HereGaps](types/HereGaps.cod) drops the name and result from a
formal like `here trivia() -> void` in
[parenthesized_expression](../../bundled/pcl/Expressions.cod#L212).
The name has an empty span at `(` and the result has one at the comma.
The visitor follows the next callback's signature and the final
callback's two inputs. Its missing result is at the outer `)`.
[Read](Read.cod) checks those three findings before a later initializer
error and the retained return of `42`. A missing arrow still stops the
signature.

See CoD v0.8.8 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#direct-lexical-access).

[HereResults](types/HereResults.cod) gives `produce` a supplier for a
required reference. The visitor reads `Request` once from the result
span. The `ref` marker, target access, `in` and owner have their own
sites. The nested supplier writes `ref const Request in N` while its
enclosing callback returns a writable target in M. A bare result such
as `ref` can still name a view binder later in the signature. A target
following the marker is checked as a type immediately.

In `ref in M` the target is missing at `in`. In `ref in in M` the
first `in` names the target. After a written introducer without an
owner, the comma or close supplies the empty site. The independent
initializer finding and later return survive. This reader covers plain
target names. Owner matching and delivery belong to later stages.
See CoD v0.8.8 Calls, [Declaration and call clauses](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaration-and-call-clauses).

## Locate the callbacks and deferred work in Choice

The [control observer](Returns.cod) reads the unchanged
[Checkpoint](../../bundled/pcl/Checkpoint.cod) and [Choice](../../bundled/pcl/Choice.cod)
children through their real dependencies. It lists return offsets for
each routine, adding `+` for a value and `;` for the written terminator
of a bare return. It also visits deferred blocks and inline arguments
of statement calls.

In `choice_of_three`, `c1(15650)15652=>15653{{15656-15712` identifies
the second argument. Its empty parameter list occupies bytes
[15650, 15652), the arrow begins at 15653 and the full block occupies
[15656, 15712). The callback in `repeat_until_step` is argument zero.
The three `d` entries give each deferred statement's start and block
extent in source order. A single opening brace in this report denotes
a group. Two denote a full scope.

[Suffix.cod](types/Suffix.cod) uses the same Choice operations. The
observer follows both `:void` operands to their calls. It finds the
trailing full scope of `continue_with` at [489, 607) and the trailing
group of `optional` at [525, 595). Each block ends before the discard.
A trailing block has no written parameter list or arrow. The reader
attaches it to the call after any labeled clause. Empty and named
receipts still start separate statements.

The reader retains both [written callback headers](#locate-the-bindings-in-callback-headers)
and trailing blocks without a header. It recognizes a deferred block
separately from a call to a routine named `defer`. It also locates
[prepared calls](#locate-the-final-deferred-call). Execution remains separate. See CoD
v0.8.5 [Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#standard-operator-vocabulary)
and
[Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#direct-lexical-access)
and [Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/ResultsAndCleanup.md#deferred-registration-and-execution).

## Follow the installed writer

The [supplied read](Read.cod) retains the complete installed
[Output.cod](../../bundled/string/Output.cod), with its 15 routines and
four declaration-only relations. A separate project discovers the same
file through [Field.cod](../output/Field.cod) and [Relay.cod](../output/Relay.cod). The retained tree distinguishes
the published `ref symbol` and owner binder, the grouped `(@sout)` receiver
and the installation in `during`. [Writers.cod](writers/Writers.cod) selects
one identity through both the declaration and the re-export. The ordinary
`log` and the alias `@log` coexist. [WriterConflict.cod](writers/WriterConflict.cod)
selects a different declaration under the same symbolic name and fails
even without a use.

This stage accepts a semicolon-terminated reference symbol, `var` selectors,
single-name `symbol from`, standalone publication and direct installations.
It retains uses for later checks. The [native client](../output/README.md)
exercises execution. See CoD
v0.8.5 [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#public-selectors)
and [Symbol declarations and installations](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#symbol-declarations-and-installations).

## Borrow the string cursor

[Cursor.cod](writers/Cursor.cod) selects the installed
[RuneIter](../../bundled/string/__modu__.cod). Its source is a readonly
string in `O`. Its `advance` method updates the separate `offset` slot.
In `view symbol @cursor:const RuneIter[O] ∀[const owner O]` the first
`const` applies to the record. Removing it leaves the owner binder
unchanged. [Results.cod](Results.cod) reads both sites separately.

[CursorConflict.cod](writers/CursorConflict.cod) selects `@cursor` as
`@current` by identity and then through `var`. Only the third request
conflicts. It selects [a published cap member](writers/SelectedLine.cod)
whose defining name is `Line.cod Writing::@line`. The reader keeps the
free symbol's mode and target in the declaration tree. Formation compares
the bindings without installing or checking a borrow.

See CoD v0.8.8 [Borrowing a lexical record](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#borrowing-a-lexical-record)
and [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#public-selectors).

## Read a nullable limit

[Limit.cod](writers/Limit.cod) declares
`export ptr symbol @limit:const UInt64 in O ∀[owner O];`.
[Results.cod](Results.cod) checks the pointer mode separately from
the reference mode on `@sout` and the unmarked `@fs_root_parent` below.
The target keeps `const`, `UInt64` and the occurrence of `O` independently
of the `owner O` binder. A later checker needs the mode to distinguish
an absent target from one that contains zero.

[LimitKind.cod](writers/LimitKind.cod) selects the symbol as `@bound`
through both `var` and `symbol from`. They agree on the defining key.
The procedure mark fails at `@bound` and identifies `Limit.cod @limit`.
See CoD v0.8.8 [Declaring a symbol by kind or by type](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type),
[Symbolic storage categories](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#symbolic-storage-categories)
and [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#public-selectors).

## Declare a borrowed target on a cap

[Cells](writers/Cells.cod) declares `ref @cell:UInt64 in O` and
`ptr @limit:const UInt64 in O`. Both bind `owner O`. The first needs
a target. The second is nullable and has a readonly target. A
`const owner` restriction would be an independent part of the binder.
See CoD v0.8.8 [Cap declarations and binders](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#cap-declarations-and-binders)
and [Symbolic storage categories](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#symbolic-storage-categories).

[Handles](writers/Handles.cod) inherits both declarations.
[Limits](writers/Limits.cod) forwards the pointer as `@bound`.
[BoundKind](writers/BoundKind.cod) requests a procedure there. The
diagnostic identifies the pointer and `Cells::@limit`. A `var`
selector can take the short name with its original cap key. The free
`@limit` in [Limit.cod](writers/Limit.cod) has a separate identity.

The reader admits one plain target name with a lexical owner and one
matching binder. It reports richer targets and region-symbol owners
even on an unused declaration. A missing type or unusable owner list
prevents a requirement and leaves the name available for a complete
member. An empty binder list still stops at the closing bracket.
Installation, type resolution and checking access remain open.

## Include a borrowed target in a cap

[Bounds.cod](writers/Bounds.cod) includes three free variables. Its
`ref symbol @cell` requires a target even though that target holds a plain
`UInt64`. The nullable [pointer](writers/Limit.cod) `@limit` can be
null. It has a readonly target and a separate `owner O` binder.
The [stream](../../bundled/string/Output.cod) `@sout` requires a
`Utf8StreamOut` target and reaches Bounds through `string`.

[Borrow.cod](writers/Borrow.cod) selects all three through `Bounds {..}`
and takes `@sout` and `@limit` directly from their defining files too.
The short names agree on the original symbols. Their contracts keep
the target name, nullability, target access and declared owner role
after the provider worlds have been released. Installation still needs
to supply the actual owner and satisfy the access rules.

See CoD v0.8.8 [Declaring a symbol by kind or by type](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type)
and [Symbolic storage categories](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#symbolic-storage-categories).

## Keep an owning handle on a symbol

In [Delivery.cod](writers/Delivery.cod), one provider session covers
`deliver()` and the final checked flush. The private declaration
`symbol @destination:own handle StandardError;` has no leading mode.
The reader records `ByOwnedHandle` and the individual sites of the colon,
`own` and `handle` on the variable symbol. The target names just
`StandardError`. Deleting that name leaves a missing handle type at the
semicolon. In [MissingHandle.cod](writers/MissingHandle.cod) the
semicolon immediately follows `handle`. The empty target starts there,
and the reader reports the independent initializer in `later`. Either
word alone can still name an ordinary type.

[NativeLLVM.cod](writers/NativeLLVM.cod) has the published spelling from
[CoD v0.11.0 NativeInterop](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/NativeInterop.md#L222-L242).
An independent `export var @llvmSession` after a private declaration also
publishes that variable. Selecting the symbol supplies no live instance.
See [Declaring a symbol by kind or by type](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type)
and [Symbolic storage categories](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#symbolic-storage-categories).

The projects client reads the installation and acquisition as well as
the declaration. These are syntax excerpts. The reader supplies no plain
value contract for cap inclusion. Execution still needs the provider,
checked departures and restoration of the previous binding. For the
[delivery caller](../../design/Diagnostics.md#delivery), disposing the
session ends the borrow without closing stderr or retrying output.

## Read the region symbol on a borrowed target

[Cell.cod](writers/Cell.cod) and [ArenaLimit.cod](writers/ArenaLimit.cod)
spell the owner as `in @arena` on a free reference and a nullable pointer.
The target's `owner_name` covers the entire `@arena` token and
`symbolic_owner` is true. Neither symbol has lexical owner binders.
[Limit.cod](writers/Limit.cod) keeps the occurrence of `O` and its binder
separately. This reader refuses a further owner clause after `in @arena`.

In [ArenaEdge.cod](writers/ArenaEdge.cod), `const in in @arena` names
the readonly target `in` before its owner clause. The first `in` has
its own type span. With only `const in @arena` on a committed borrow,
the clause still names the owner and `const` gets a type-name finding.
The words `throws`, `throwing` and `from` can also name targets before
`in @arena`. A direct cap member keeps the symbol but formation currently
requires a lexical owner there.

[ArenaKind.cod](writers/ArenaKind.cod) selects the two limits as
`@lexical` and `@regional`. Its wrong procedure mark identifies
`ArenaLimit.cod @limit`. [LimitConflict.cod](writers/LimitConflict.cod)
selects them both as `@bound`. The defining files distinguish them.

After `export ptr symbol @limit:const UInt64`, the reader recognizes
`in @arena` as part of the pointer declaration. With `in O;` the reader
marks the name `ptr` for publication and reads
`symbol @limit:const UInt64 in O;`
as a separate private variable. The existing selector and
alias boundaries also remain. End a preceding request with a semicolon
or close its selector group to start a separate pointer declaration.

The examples exercise syntax and the published variable identities.
They leave `@arena` unresolved. Whole-region resource declarations,
installation and lifetime checking remain open. See CoD v0.8.8
[Declaring a symbol by kind or by type](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type)
and [Symbolic storage categories](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#symbolic-storage-categories).

## Read a direct bits installation

[Progress.cod](writers/Progress.cod) makes `read_parent` callable in
the [released parser example](https://github.com/e-wrks/cod-lang/blob/v0.8.9/design/SymbolicDynamicScope.md#keeping-diagnostic-progress-across-parser-calls).
[Read.progress](Read.cod) opens the project with the bundled pcl.
[Results](Results.cod) checks the retained routines after the read.
The constructor's header uses `failed` and `local`. Its arm reads
`has_failure` and `is_origin`. The parent installation owns a block
with two transfers. The child installation keeps the parentheses
and the two Boolean arguments in order. Both keep the written
`init` and the qualified target. The writes in `report_failure`
use ordinary field destinations.

After checking [syntax and location](../../design/GrammarRules.md#direct-symbol-initialization),
the same client invokes `read_parent` from that file. The helper sets
both flags. The child observes only the first set. On return the parent
sees both again. [Restoration.cod](writers/Restoration.cod) adds a second
installation that edits a different slot, cleanup on normal return and
rejection, and a failed constructor argument after an earlier edit.
On success the supplied body receives the open progress snapshot in
`saved` and sees the actual module closed by the time it resumes.
Rejection runs the same cleanup without reaching the next assertion.
It also installs an [independent copy](../../design/LeanSeed.md#transfer-a-snapshot-into-a-new-binding)
of an earlier item under the cap literally named `init`.
The item helper and cleanup also edit a [private free checkpoint](../../design/LeanSeed.md#reach-free-and-qualified-bits-through-the-same-operation).
After either exit the caller sees both edits. Leaving that caller
restores the enclosing checkpoint.
[Level.cod](writers/Level.cod) checks a [scalar transfer](../../design/LeanSeed.md#read-a-scalar-at-its-evaluation).
The caller observes 10 after rejection whether or not the nested scope
publishes 20. The separate product first receives 99 from the changed
byte source. A single call to `mark` sets its flag and supplies 17
for the [field write](../../design/LeanSeed.md#transfer-into-a-selected-destination).
Both edits survive either departure.
A nested installation also takes the byte as a [constructor argument](../../design/LeanSeed.md#prepare-a-selected-value-input).
The procedure call there records 17 only on the inner note. On leaving
that scope the outer note still has its initial 99 and clear flag.
See the [seed execution boundary](../../design/LeanSeed.md#install-progress-for-one-read)
and CoD v0.8.9 [Initializing a bits symbol](https://github.com/e-wrks/cod-lang/blob/v0.8.9/spec/Calls.md#initializing-a-bits-symbol).

[Completions.cod](writers/Completions.cod) checks [a call in a void return](../../design/LeanSeed.md#complete-a-return-through-a-call).
Both the outward return and rejection advance through the callee,
relay and caller cleanups to step 4. After rejection, a direct full
scope discards the result of `note()` and checks step 5. After a reset
and the outward return, the full callback discards the same Boolean
in a return. Resuming the relay advances from 5 to 6.

[Flags.cod](writers/Flags.cod) runs the [scalar field loan](../../design/LeanSeed.md#lend-a-scalar-field-before-a-later-argument-grows-its-owner)
with two region widths. A later argument grows the owner before the
nested callbacks set the flag and write 35 to the original word.

[Prior.cod](writers/Prior.cod) keeps [two aliases of installed fields](../../design/LeanSeed.md#keep-a-loan-on-its-selected-installation).
A forwarded callback edits the hidden pair. The deferred write through
an alias reaches the earlier installation while the direct write follows
the current binding, including on rejection.

[Scoped.cod](writers/Scoped.cod) lends a [full scope's local](../../design/LeanSeed.md#lend-a-local-from-its-declaring-full-scope)
to an allocating helper. One word is declared under an `if` in a full
callback. Two grouping callbacks pass on a second word. The calls
to `take` allocate through null pointers carrying two distinct earlier
owners across a full callback and a grouping callback. In another
scope the only word comes from a case arm inside the inner callback.
Each write reaches the original slot. Two calls to `take(null in here)`
need backing without any scalar local. The first uses the full callback's
own scope. The second reaches the surrounding full block through two
grouping callbacks. The call on `store.root.n` also returns a null
pointer to `take`. The inner callback needs the regional controller for
that allocation as well as the captured root for the increment to 21.

[CheckReference.cod](writers/CheckReference.cod) installs a
[scalar reference](../../design/LeanSeed.md#rebind-a-scalar-reference-in-a-cap)
in `Cells`. The helper allocates through the incoming owner even
when `empty` returns null. It writes 21 to the inner word through the temporary
binding. After restoration a direct transfer writes 11 to the outer word.
A separate `@bump` handler retains the first target through an edit to 12.
Two `perform` calls increment it to 13 and 14 while the second word
remains 20. Then `behave` increments the second to 21.
[FreeReference.cod](writers/FreeReference.cod) keeps both words in the
outer scope. The snapshot of `(@cell)` stays at 10 after both writes.
The [independent check](../positions/check.sh) changes only the first
installation from `first` to `(first)`. Those bits cannot supply the
original place.
These are execution checks in the projects client.

## Keep the invocation mode on a symbol call

[Replay.cod](writers/Replay.cod) exercises the [lexical call](../../design/LeanSeed.md#call-a-procedure-symbol-lexically)
in the executable projects client. The [entry](./__main__.cod) also
selects `proc @initial_level` for [startup](../../design/LeanSeed.md#install-eligible-entry-families).
Its method supplies its own level, so both dynamic modes give 7 before
the caller installs anything. The body of `@read` calls `current()`.
The bare calls observe 10, 20 and 10 as the inner binding of `@level`
comes and goes. The first needs no handler. Install `@read` at 10 and
[replay it](../../design/LeanSeed.md#replay-an-installed-procedure)
twice under 20. Both `perform` calls observe 10, the intervening
`behave` observes 20, and `current()` still gives 20. The following
client checks all three spellings in retained syntax.

[ReplayBits.cod](writers/ReplayBits.cod) captures a counter at 10
and a reference to its total. Change the original total to 40, then
install a second counter at 20 and a different target at 80. Both
`perform` calls give 11 from fresh copies of the saved fields. Their
reference edits reach the original, now 41 then 42. The current
`behave` changes the second counter to 21 and its reference target
to 81. On exit the original flag and tag retain their post-capture
values and both paths to its total give 42.

[Quote.cod](writers/Quote.cod) binds three values and returns the
fourth call. The first binding calls `@quote()` directly. The second
uses `perform` and the third uses `behave`. The return uses `behave`
again. The reader used to finish the binding or return at the verb
and put the symbol call in a new statement. A semicolon still allows
that split when the word names a value.

[Infix.cod](../syntax/Infix.cod) reads the verb from the label of
`PerformCall` or `BehaveCall`. The child is the original `SymbolRead`,
including any qualification. The argument list, optional `where` clause
and supplier belong to this first call. Further postfixes apply to its
result. A standalone `behave` statement keeps its `Behavior` kind.
[Results.cod](Results.cod) renders the verb once through the expression,
including in [the compiler's own rejection path](../../compiler/TokenReader.cod).

The reader commits a value call at the verb, a symbol (possibly
qualified) and the opening parenthesis. Comments and line breaks
leave that decision unchanged. After a file path, `perform` can still
be a selector before an ordinary symbol call. A path before
`behave @quote()` still takes the defaults. Either word can finish an
alias. End a request with a semicolon to force a separate invocation.
Standalone `behave` admits a labeled call clause. It also keeps a
positional `where [T]` before a [supplier with a written arrow or
the statement terminator](#keep-each-clause-on-its-call).

At rank 1899, `a ⊗ perform @quote(x)` calls the symbol on the right.
At 1900 or 1901, the infix would take the symbol away from the
invocation. The reader requests parentheses at `perform`. Write
`a ⊗ (perform @quote(x))` to keep the call together. A direct
`a ⊗ @quote(x)` still groups as `(a ⊗ @quote)(x)` at those two ranks.

See CoD v0.8.8 [Procedure call forms](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#procedure-call-forms)
and [User-defined infix fixity](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#user-defined-infix-fixity).
The [saved and current rate example](https://github.com/e-wrks/cod-lang/blob/v0.8.8/design/SymbolicDynamicScope.md#L463-L482)
explains why a checker needs this distinction. This example covers
reading and grouping. It leaves handler installation, selection and
execution to later work.

## Match the installed level

[Preparation](prepare.sh) keeps the `@level` and `@read` declarations,
the ordinary `current()` read and the method of `@read` from
[Replay.cod](writers/Replay.cod). In the prepared `ReplayLevel.cod`,
`at_start()` matches `@level` directly with `10 -> true`. The statement
in `next_level()` matches the result of `@read()` against
`(10:UInt64) | at_start()` before updating the same slot. [Read.cod](Read.cod) visits both after the
parse session ends. The executable client still calls the original
`replay()`. The Lean seed's native case readers do not yet implement
integer patterns.

Under CoD v0.11.0 [Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control)
and [Numeric inference and text literals](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#numeric-inference-and-text-literals),
a minus must touch the first digit. The [visitor](../syntax/Infix.cod)
checks the digits within the head, a written type annotation before
the guard or closing parenthesis, and the absence of a receiver or
field receipt.

## Keep a missing function input at the comma

[InputGap](types/InputGap.cod) writes `func @score(,) -> UInt64`.
A lone comma needs a preceding input under CoD v0.8.8
[Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists).
The input site is empty at the comma, inside the actual parentheses.
The following `func @score() -> UInt64` has no input link. Only the
second declaration contributes a requirement. A trailing comma in
`func(T,)` leaves the written input `T` intact.

The structural field in `carry` lacks both an input and an output.
Its comma and the result list's closing brace locate separate errors.
The `Saved` field keeps its owner after an input gap. The final
routine retains an initializer error and `return 42`. This recovery
requires a closing parenthesis right after the comma apart from
trivia. A leading gap before another input, two commas and a missing
close remain outside this path.

## Keep the function result gap at the terminator

[ScoreResult](writers/ScoreResult.cod) lacks an input at the comma
and a result after the arrow. The arrow ends before the comment.
The empty output points at the semicolon, which still ends the
declaration. The next routine retains both the initializer error
and `return 42`.

The same result recovery applies to `symbol @score:func()->;`.
In both spellings the incomplete declaration supplies no contract
for inclusion. A word such as `in` in `func()->in;` still occupies
the result site. This recovery requires the exact arrow followed
by the semicolon apart from trivia. See CoD v0.8.8
[Declaring a symbol by kind or by type](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type).

## Keep the function result gap in a parameter list

The [pcl predicates](../../bundled/pcl/Parsing.cod) take the form
`head:func(Rune) -> bool, tail:func(Rune) -> bool`. Removing the first
`bool` leaves the comma between two parameters. The empty output
points there and the parameter list consumes the comma. See CoD v0.8.8
[Rune predicates and lexemes](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Parser.md#rune-predicates-and-lexemes)
and [Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists).

[FormalResult](types/FormalResult.cod) has a second comma, which
locates a missing parameter. Inside `here step` the closing parenthesis
locates another missing function result. The callback keeps its own
arrow and `void` result, and the next input remains `count:UInt64`.
A written output can still refer to a later view binder as in
[ResultNames](types/ResultNames.cod).

## Keep the owner after a missing function result

[OwnerResult](types/OwnerResult.cod) keeps `in O` on both the
`inner` field and the `f` input. The empty output is at `in`.
The following field and parameter remain independent. Compare
CoD v0.8.8 [Callable selection and storage](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#callable-selection-and-storage)
and [Function and procedure layouts of composition](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Monad.md#function-and-procedure-layouts-of-composition).

After the arrow this recovery requires `in`, an owner name and the
enclosing comma or close. In `->in in O` and `->in throwing X in O`,
the first `in` is the result. The second word still introduces its
own clause when that clause is incomplete. A written result permits
an owner called `throwing` or `in`. No access check follows from the
presence of these sites.

## Keep the receiver after a missing functor result

[AdjustResult](writers/AdjustResult.cod) removes the second `UInt64`
from [Adjust](writers/Adjust.cod). The missing output points at
`in`. The type ends after the receiver owner `O`. Its binder
`owner O` and the semicolon still belong to the declaration.
Restoring the result alone cannot supply an inclusion contract
when the matching owner binder is also missing.

Only the type-oriented variable spelling admits this receiver.
Recovery requires `in`, an owner name and either the semicolon or
a quantifier followed by `[`. The binder reader handles any damage
inside that clause. This signature has no inner summary, so
`throwing` can name the owner here. In `->in;` and `->in in O` the
first `in` remains the output. See CoD v0.8.8
[Declaring a symbol by kind or by type](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type).

## Keep the summary after a missing function result

Remove just `A` after the arrow in the `inner` field of the
[installed composition](../../bundled/monad/__modu__.cod). The next
two words, `throwing X1`, still start its summary. The missing output
has an empty site at `throwing`. In the input to `apply` in
[SummaryResult](types/SummaryResult.cod), a bar also introduces a
missing second term at `in`. The owner, next input and body survive.

This recovery applies to function signatures on fields and formal
parameters. The first term must be a name other than `in` or
`throwing`. In `->throwing in O` and `->throwing throwing X in O`
the first `throwing` remains the result. See CoD v0.8.8
[Function and procedure layouts of composition](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Monad.md#function-and-procedure-layouts-of-composition).

## Retain a missing field owner

[FieldOwners](types/FieldOwners.cod) drops the owner name from the
[installed iterator](../../bundled/string/__modu__.cod) source field.
Its `const ref` binding and `const String` target remain distinct.
The comma locates the empty owner, and `val offset` still follows.
The nullable component places its gap at the closing brace.

The same rule retains a missing owner on the first function in
`Compose` and the actual owner of the second. It requires a written
`in`. Ordinary `ref` and `ptr` fields of a product have no such
clause. See CoD v0.8.8
[Stored fields](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#stored-fields)
and [Lexical records](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#lexical-records).

## Keep an incomplete owner on a parameter

[ParameterOwners](types/ParameterOwners.cod) keeps the owner link
on `plain:T in ,`. The empty name and the end of the type use are
both at the comma. This also keeps the damaged type outside the
plain input subset used for free procedure contracts. In a nested
callback the same omission before `)` leaves the close to the
callback. Compare the `label:const String in T` argument to
[token](../../bundled/pcl/Parsing.cod) under CoD v0.8.8
[Rune predicates and lexemes](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Parser.md#rune-predicates-and-lexemes).

A function input written `next:func(T)->in in ,` has a real result
named `in` and an empty owner after the second `in`. With only the
first word, the result remains and there is no owner link.
This recovery is limited to formal parameters with a written `in`.

## Keep an incomplete owner on a cap member

In [CapOwners](writers/CapOwners.cod) the first `@cell` ends at
`in`, before a comment. Its empty owner points at the next comma.
The readonly target on `@bound` is named `throws`. The following `in`
introduces a missing owner. The type ends at `in`, and the empty owner
points at `forall`. The member continues through the closing bracket
of its binder list. The target's `const` and the owner's `const`
remain separate.

[Owners](../../compiler/formation/contracts/Owners.cod) requires a
nonempty use and a nonempty binder name before comparing their bytes.
Two empty sites spell no owner. After a failed match, the cap check
can still report a conflict established by the complete names alone.
A single written binder matching the use beside an empty slot gives
only the syntax finding for that slot.

This recovery needs a comma, a closing brace or a complete `∀[`
or `forall[` introducer apart from trivia. A name such as `forall`
followed by a separate quantifier still names the owner. Neither
incomplete member contributes a requirement. Only the later complete
`@cell` can support `Cells::@cell`. See CoD v0.8.8
[Cap declarations and binders](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#cap-declarations-and-binders)
and [Symbolic storage categories](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#symbolic-storage-categories).

## Reject two empty owner names

[CellOwners](writers/CellOwners.cod) lacks both the actual owner
after `in` and the name after `owner`. The first gap points at the
quantifier and the second at the closing bracket. Comparing the two
empty byte sequences would let `Bounds` include a borrowed target.
Formation requires two real names before comparing their spelling.
Both syntax errors, the refused inclusion and a later initializer
error appear in order.

On an established `ref` or `ptr` symbol declaration, a missing owner
can also precede the semicolon. A written `@arena` is a region symbol.
The existing standalone `export ptr` split still applies when the
pointer declaration lacks its full witness. See CoD v0.8.8
[Symbolic storage categories](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#symbolic-storage-categories).

## Keep an incomplete receiver

[AdjustOwner](writers/AdjustOwner.cod) retains the receiver's empty
name at `forall` and the binder's empty name at `]`. The written
type ends after `in`. Neither partial repair lets `Rating` include
`@adjust`. A real owner must agree with the one written binder.
The independent initializer error and final return remain visible.

A type-oriented `func` signature can have this receiver. A result
named `in` in `func()->in;` still has no receiver. In `func()->in in ;`
the second `in` introduces a missing owner. See CoD v0.8.8
[Declaring a symbol by kind or by type](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type).
The reader does not establish which actual owner can be installed.

## Read past a missing output on a returned function

[ForwardResult](types/ForwardResult.cod) removes the last `val`
before the binder clause of [forward](types/ResultNames.cod).
The inner arrow retains its own end. Both the empty output and
the end of the outer result are at the quantifier. The later
`view val` binder still supplies the result contract on `h`.
The body and the next routine's initializer error survive.

The reader also recognizes the missing output immediately before
`{`. It needs the opening bracket to recognize either generic
introducer here. A bare `forall` remains a result name. As in
`func(UInt64)->forall ∀[view val, view forall]`, the enclosing
binders determine whether it names a result contract. Without that
binder the reader reports a type-name error. A procedure symbol
can use the binder boundary before its terminator. A bare semicolon
after this inner arrow still stops the reader. See CoD v0.8.8
[Generic clause introducers](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#generic-clause-introducers),
[View and argument contract binders](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#view-and-argument-contract-binders)
and [Establishing a callable result](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/ResultsAndCleanup.md#establishing-a-callable-result).

## Select a function value declared on a cap

[Evaluators](writers/Evaluators.cod) declares `func @score() -> UInt64`
and `func @scale(UInt64,) -> UInt64`. These are variable symbols.
The cap also declares a procedure family `@reset`. See CoD v0.8.8
[Cap declarations and binders](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#cap-declarations-and-binders)
and [Declaring a symbol by kind or by type](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type).

[Evaluation](writers/Evaluation.cod) forwards `@score` as `@points`.
[EvaluationMethod](writers/EvaluationMethod.cod) imports just this
variable. Its attempted procedure method fails on the kind of the
symbol and identifies the original `Evaluators::@score`. The free
variable in [Score](writers/Score.cod) has a separate identity.

The reader requires both parentheses, an arrow and a plain output
name. If the arrow is followed by a comma or closing brace, the
member ends at the arrow and the output site is at the delimiter.
That declaration supplies no requirement. A complete member may
still use its spelling. This path leaves receiver-bound values,
richer signatures and installation open.

## Read a function-valued variable symbol

[Score.cod](writers/Score.cod) declares `export symbol @score:func() -> UInt64;`.
The variable's type keeps both parentheses in `FunctionType.inputs`
and has no input link. With one input the link covers its type name.
The parentheses still include any internal comments and trailing comma.
A comma alone cannot stand for an input.

[ScoreKind.cod](writers/ScoreKind.cod) selects the variable as
`@points` through `var` and `symbol from`. The procedure mark fails at
`@points` with defining origin `Score.cod @score`. The binding records
the variable kind and identity. Installation and function contract
checking remain separate. See CoD v0.8.8
[Declaring a symbol by kind or by type](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type)
and [Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists).

[OtherScore.cod](writers/OtherScore.cod) uses the other spelling,
`export func symbol @score() -> UInt64;`. The same written `func`
locates both the mode and the type name. The input list follows
`@score` directly. [ScoreConflict.cod](writers/ScoreConflict.cod)
selects both variables. Their distinct defining files make this a
conflict even though the contracts agree.

The reader looks through `func symbol @name (` before treating the
leading word as the variable's mode. This leaves `func symbol = isEmpty`
on the local function path. After a selector ending in `as func`, a
separate `symbol @q:UInt64;` can still begin a private declaration.
A [definition doclet](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#module-and-definition-doclets)
can precede either variable spelling, including its publication prefix.

## Select a function variable through a cap

[Rating.cod](writers/Rating.cod) includes the function variable
`@score`, the functor variable `@adjust`, the procedure family
`@quote` and the exit `@reject`. It inherits `@now` from Clock.
[Rated.cod](writers/Rated.cod) receives all five with `Rating {..}`
and selects the free symbols again. Each path reaches the original
identity.

[ScoreOnly.cod](writers/ScoreOnly.cod) selects just the short variable
through Rating. It publishes `@points` with `var`. This needs the copy
of the function returning `UInt64` even though its input list is empty.
If copying drops that alternative, no direct selection from Score can
supply it here. See the [formed requirement](../../design/LeanSeed.md#represent-a-formed-requirement).

[ScoreMethod.cod](writers/ScoreMethod.cod) imports `@score` as
`@points`. The grant on that spelling cannot turn a variable into
a procedure family. The rejected method identifies `Score.cod @score`.
See CoD v0.8.8 [Procedure call forms](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#procedure-call-forms)
and [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#public-selectors).

## Keep the result on a function variable

In the [prepared](prepare.sh) `score-results` project, change the result
in [Score](writers/Score.cod) and [OtherScore](writers/OtherScore.cod) to
`exception :SaveError[Batch[UInt64]]`. Both
[variable spellings](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type)
retain the [owning mode](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#L485-L487)
and the nested type. [ScoreOnly](writers/ScoreOnly.cod) still receives
`@score` through [Rating](writers/Rating.cod) alone and publishes
`@points`. The copied output runs from `exception` through the last
bracket. In the edited [Adjust](writers/Adjust.cod), `const` qualifies
`SaveError`. The following `in O` belongs to the functor variable.

Compare [ScoreResult](writers/ScoreResult.cod) and
[AdjustResult](writers/AdjustResult.cod) with their prepared variants.
Inserting `exception :` still leaves a missing target at the semicolon
or the receiver's `in`. [Results](Results.cod) visits that empty head
separately from the written mode. The later initializer still has its
own finding. No complete function contract can be copied from a mode
alone. These reads exercise the written contract. They do not check
whether a function returns an exception or install one.

## Trace a failed symbol selection through Rating

Delete the target after `exception :` in the [prepared](prepare.sh)
`score-gap` project. [Rating](writers/Rating.cod) explicitly selects
`var @score`. Its [inclusion](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#cap-declarations-and-parameters)
at 8:11 cannot find that symbol because Score failed. [ScoreOnly](writers/ScoreOnly.cod)
reports the path through Rating to Score, where 1:43 identifies the
missing function result. No membership or contract follows from a failed
request. Restoring the target lets the same cap supply `@points`.

In `Typo.cod` the cap includes `@scorx`. The selection of `@score`
cannot explain this spelling, so 8:11 and the independent initializer
at 13:14 remain visible. Only an explicit request for the receiving
name counts here. A path selecting defaults, `{..}` or a publication
without a local binding supplies no such evidence.

## Keep the receiver owner on a functor-valued variable

[Adjust.cod](writers/Adjust.cod) declares
`export symbol @adjust:func(UInt64) -> UInt64 in O ∀[owner O];`.
The first `O` ends the target after its function signature. The second
belongs to the written `owner O` binder. [Results.cod](Results.cod)
visits the two sites separately. For a type-oriented variable, the
reader takes an owner clause only after a function signature with a
written receiver owner. The existing unquantified form still reads.

[AdjustRelay.cod](writers/AdjustRelay.cod) forwards the variable as
`@scale`. [AdjustKind.cod](writers/AdjustKind.cod) selects it as
`@step` and selects the original through `symbol from` under the same
name. The two paths agree. The procedure mark fails at `@step` and
identifies `Adjust.cod @adjust`.

[Rated.cod](writers/Rated.cod) receives both `@adjust` and a second
spelling `@step` through Rating. Selecting `@scale` as `@step` from
AdjustRelay reaches the same variable. The copied contract records
the declared receiver role O and its restriction. Installation would
supply the receiver and the actual owner. The reader does not check
either.
See CoD v0.8.8 [Declaring a symbol by kind or by type](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type).

## Retain the path policy symbol

[prepare.sh](prepare.sh) keeps the OS resource request, RootParentMode
declaration, policy symbol and installation from the installed
[os/path entry](../../bundled/os/path/__modu__.cod). It puts the
original read of `@fs_root_parent` inside a small function. A second
function asks whether the policy follows the host. [Read.cod](Read.cod)
checks the direct symbol subject and both results of the case after
the read, under CoD v0.11.0 [Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control).
This excerpt
stops short of the rest of path lookup. The bootstrap names
`raise_lookup_io` and `raise_lookup_oom` have their own keys under
`std:os-storage`. They are implementation linkage only. See the
[bootstrap catalog](https://github.com/e-wrks/cod-seed/blob/37994a028fd8b160ecd1f94876e296a98bb81a90/booter/shared/lang_intrinsic_catalog.h#L16-L18)
linked by CoD v0.8.6 [BuiltinModules](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/BuiltinModules.md).

The public `symbol @fs_root_parent:RootParentMode` uses the bare
type-based form. The syntax distinguishes it from explicit `val symbol`
and `ref symbol`. [Traversal.cod](writers/Traversal.cod) selects the
variable directly and through [PolicyName.cod](writers/PolicyName.cod).
The two paths retain one identity under `@policy`. The separate
installation keeps the written `<-` and grouped enumeration operand.
The writer examples retain their `=` installations.

CoD v0.8.6 [Root traversal](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/Paths.md#root-traversal)
uses a bits value here. See [Declaring a symbol by kind or by type](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type)
and [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#public-selectors).
General type-based classification, installation checking, restoration
and execution remain open.

## Read the installed subpath arms

[PathGraph.cod](types/PathGraph.cod) selects the same installed entry
through `os/path` and `os/path/__modu__.cod`. A separate [source
read](Read.cod) supplies its actual children and retains all twelve
routines. The [observer](Results.cod) reads both matches in `subpath`
after the session ends. The first computes the byte count. The second
has statement blocks, including a loop using the received name and an
empty block for the invalid component with no receipt.

In the value arm for `InvalidPathComponent`, `const ref text = spelling`
precedes `val why <- reason` and `val offset <- byte_offset`. The
[shared observer](../syntax/Infix.cod) reads each mode word, local
name, marker and source label at its own span. A positional name or
`_` has no marker. A written marker with no label records the shorthand.
A final comma adds no item. See CoD v0.8.6 [Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#case-heads-and-control),
[Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#comma-separated-lists)
and [Structural results and receiving lists](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/ResultsAndCleanup.md#structural-results-and-receiving-lists).

[ReferenceReceivers](types/ReferenceReceivers.cod) introduces
`ref selected = node` and then receives `ref next =` beside
`val total <- count`. Both references keep their mode and `=`.
Only the first has an explicit source label. A declaration-leading `const` fixes the
binding independently of access to the target. The reader records the
written qualifier and leaves those checks to later stages.
See CoD v0.8.8 [Structural results and receiving lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/ResultsAndCleanup.md#structural-results-and-receiving-lists).

In `visit() { total <- count }`, the braces supply a callback.
In `visit() { total <- count } := read()`, the call ends at `)`.
The braces start a statement that writes to the existing `total`.
The next list pairs that write with `selected =`, which omits its
field name. Each existing name has a marker and no declaration mode.
This also holds for a name like `val` immediately followed by `<-`
or `=`. A positional `_` has no marker. The final `selected = next`
is an ordinary assignment outside the list.

The installed path entry privately selects seven ordinary families from
the operator catalog. Removing them exposes 18 uses of `==`, ten of `+`, five of
`-`, four of `<` and one each of `<=`, `>` and `>=`. The grammar
handles `!=`, Boolean operators and the two range spellings separately.
Wider receiving destinations, payload checks and execution remain open.

## Publish the selected path operator

The [path entry](../../bundled/os/path/__modu__.cod) imports `(/)`
and contributes three bodies. Formation checks the grant on the
written spelling after collecting selections. Each prefix mark publishes
the existing catalog family, as does a separate `export (/)`. Repeating
the mark leaves one family. A different alias with a grant cannot
authorize a body on a spelling selected only by `using`.

[PathJoin.cod](types/PathJoin.cod) selects `(/)` through the entry and
directly from the catalog. It also selects the path spelling as `(⊘)`.
The two operators in `root ⊘ a / b` retain their own spans. Both use
the original left rank 1600, so the first operation takes `root` and
`a`. Selecting just `SubPath` leaves both operators unavailable.

See CoD v0.8.6 [Publication prefixes and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#publication-prefixes-and-module-defaults),
[Selecting user-defined infix operators](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#selecting-user-defined-infix-operators)
and [Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#standard-operator-vocabulary).
With neither a local fixity nor a selected family, the reader can retain
a symbolic routine but cannot supply an infix to a consumer. Individual
method identity, overload checking and execution remain open.

## Publish two symbols without binding them

[Symbols.cod](writers/Symbols.cod) publishes the installed writer and
reuse procedure under short names.

```cod
export from "string" var @sout as @output
export from "cod/lang" proc @reuse as @offer
```

In the same file, a private procedure symbol is named `@output` and a
private variable symbol is named `@offer`. Neither declaration changes
the public entries. [SameSymbols](writers/SameSymbols.cod) selects both
public names and their original definitions under the same aliases.

[HiddenSymbols](writers/HiddenSymbols.cod) asks for the private kinds.
The findings at byte columns 30 and 43 name the public variable from
`string/Output.cod` and the public procedure from `cod/lang/__modu__.cod`.
No active writer or reuse handler is required for these selections.
See CoD v0.8.8 [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#public-selectors).

## Forward the complete symbol table

[AllSymbols](writers/AllSymbols.cod) forwards the public entries of
[Symbols](writers/Symbols.cod) with `export from "./Symbols.cod" {..}`.
[SameSymbols](writers/SameSymbols.cod) receives the same variable
and procedure through this path, by name from Symbols and from their
original providers. The private declarations stay in Symbols.

[OfferConflict](writers/OfferConflict.cod) also forwards the table,
then publishes its own `@offer` procedure. The [request visitor](../declarations/Check.cod)
retains `..` at [40,42) after the comment. The conflict at line 2,
byte column 5 names the local procedure and the original `@reuse`.
Forwarding supplies no local binding. The forwarding file may choose
its own [defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#publication-prefixes-and-module-defaults).

## Distinguish a free exit from a cap member

[Exits.cod](writers/Exits.cod) declares `here symbol @quitApp() -> ⊥;`
and `symbol @reject:here (site:UInt64) -> ⊥;`. [Read.cod](Read.cod)
checks both declarations with the original keyword order, the optional
colon, the written input and the bottom result. Each `SymbolHead` records
the `HereExit` kind. Neither routine sets the procedure flag.

The cap Early includes both free exits. [EarlyExit.cod](writers/EarlyExit.cod)
takes `@reject` directly and through `Early {..}`. Both paths retain
the same free symbol with the input `site:UInt64`. The call
`behave Early::@reject(site)` uses the qualified spelling.

[ExitConflict.cod](writers/ExitConflict.cod) first selects the free
`@reject` with `symbol from`. Selecting `Stops { @reject }` then reports
two origins in the same file. The declaring cap distinguishes the member
even when the spellings match. Formation uses the symbol kind and identity.
The syntax tree retains the signature for later checking. This example
does not install or invoke a handler.

See CoD v0.8.8 [Bottom-returning here symbols](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#bottom-returning-here-symbols)
and [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#public-selectors).

## Preserve positional types on a free exit

[Report.cod](types/Report.cod) selects `Status` as `Signal`, then
includes a free exit in Reports. The declaration
`symbol @report:here (UInt64, Signal) -> ⊥;` supplies two type
spellings in that order. [ReportRelay.cod](types/ReportRelay.cod)
publishes the exit through the cap as `@reportAt`.
[ReportAt.cod](types/ReportAt.cod) selects that short name and
the original symbol under the same alias. Both paths reach
`Report.cod @report`. Each copied input carries its type spelling
and has no label.

The first written item determines the style of a type-oriented
`here` list. In `(,T)` the leading gap has no target and the type
starts at the empty name site. In `(:T)` the missing label is at
the earlier colon. In `(T,x:U,T)` the named input conflicts with
the first type. The reader keeps all three items. An incomplete
or mixed list cannot supply a contract for inclusion.

This positional subset accepts plain names. The leading
`here symbol` form and ordinary callback formals retain their
named grammar. See CoD v0.8.8 [Bottom-returning here symbols](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#bottom-returning-here-symbols)
and [Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists).

## Keep a missing procedure result at the terminator

[QuoteResult.cod](writers/QuoteResult.cod) asks for `@quote` in
`Pricing` before declaring the family. Its arrow occupies [73,75).
The result and its plain type name have the empty site [76,76).
The reader consumes the semicolon once and ends the declaration at
byte 77. The later routine keeps its initializer gap and `return 42`.

In either spelling of the free procedure, the missing result prevents
forming a contract for inclusion. The observer checks the three
reports in source order, starting with the inclusion even though
formation discovers that error later. See CoD v0.8.8
[Declaring a symbol by kind or by type](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type).

## Keep the terminator after a missing bottom result

[ExitResult.cod](types/ExitResult.cod) writes `->` at [44,46) before
a comment. The free exit still requires `⊥`. The reader reports it
missing at the semicolon and keeps the result and its type name at
[57,57). The declaration ends at byte 58. The following routine
retains the initializer gap and `return 42`.

Both free spellings support this recovery. Even with empty parentheses,
a declaration missing its bottom result cannot supply a cap inclusion.
A missing terminator, a wrong result or a missing arrow still stops
this path. See CoD v0.8.8 [Bottom-returning here symbols](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#bottom-returning-here-symbols).

## Select an exit with a site

[Sites.cod](writers/Sites.cod) declares `export here @reject(site:UInt64) -> ⊥`
directly in Sites. This introduces a fresh member. [Failures.cod](writers/Failures.cod)
forwards it as `@fail` without installing anything.
[FailKind.cod](writers/FailKind.cod) tries to select `proc @fail`.
The diagnostic gives the original `Sites::@reject`, spells out the
`site:UInt64` input and points to `symbol from` for selection.

A complete direct exit retains its own keyword, parentheses, inputs,
arrow and bottom result. The reader checks plain named inputs on the
same path as [direct procedures](#extend-a-procedure-selected-from-a-cap).
A missing input or result leaves no usable contract. Ordinary `here`
formals keep their own input grammar and result.

See CoD v0.8.8 [Cap declarations and binders](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#cap-declarations-and-binders)
and [Bottom-returning here symbols](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#bottom-returning-here-symbols).

## Read the installed reuse policy

[Read.cod](Read.cod) reads [cod/lang](../../bundled/cod/lang/__modu__.cod)
under its installed name and retains the public abstract `Reuse` and
the complete bodyless `proc symbol @reuse` declaration. In
[OtherPolicy.cod](writers/OtherPolicy.cod) a standalone `export proc @reuse`
precedes `symbol @reuse:proc(...)`. Both routines retain the name, inputs
in `O`, result, binders and terminating semicolon. `SymbolHead` locates
both keywords and the optional colon. [Results.cod](Results.cod) renders
them in written order. The `(` after `proc` distinguishes a procedure
contract from a variable whose type is spelled `proc` or `proc[T]`.
A procedure family starts with zero methods.

A separate project read follows [Policy.cod](writers/Policy.cod) through
[Offer.cod](writers/Offer.cod) and directly to the installed file. The
grouped re-export names the procedure `@offer`. Its local alias `@reuse`
and the direct `symbol from` selection have one defining key. The standalone
`export proc @reuse` publishes that binding. The ordinary call `symbol()`
retains its own name. The native [projects entry](__main__.cod) also
selects the empty family from the original file. The seed checks the
[open declaration](../../design/LeanSeed.md#select-an-empty-procedure-family)
and runs that [ordinary initializer](../../design/LeanSeed.md#run-calls-in-a-dependency-prefix)
before the entry body. No policy handler is installed.

[PolicyConflict.cod](writers/PolicyConflict.cod)
also selects the independent definition in OtherPolicy.cod with the
same name and signature. Formation reports both origins even without
an invocation.

[WrongPolicy.cod](writers/WrongPolicy.cod) selects the renamed procedure
as a variable. Its finding points at the written `@offer` and identifies
`bundled/cod/lang/__modu__.cod @reuse`. The same check applies to a
standalone publication mark.

Changing the declaration form at one definition site preserves its
identity. Contract checking, grouped declarations, method definitions
and handler installation are outside this example. See CoD v0.8.8
[Declaring a symbol by kind or by type](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type),
[Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#public-selectors)
and [Intrinsic storage reuse](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/BuiltinModules.md#intrinsic-storage-reuse).

## Keep the builtin under the rendering view

In the installed `string/Output.cod`, each declaration such as
`data UInt64 <: DisplayRenderable;` names an existing builtin and
a public abstract type declared in this library. The relation retains
both names, the marker and the semicolon. The builtin key uses its
original type name in the builtin package with no source filename.
The ordered parent keys belong to the selected view. Neither the
parent's name nor the file defining it replaces the builtin key.

[Read](writers/Read.cod) and [Reverse](writers/Reverse.cod) select the
same types directly and through a [renaming adapter](writers/Display.cod)
in opposite orders. The two requirements retain their semicolons and
have no blocks. The concrete implementations retain their receivers.
No member becomes a free name. Other libraries, general merging of
parent orders, implementation checks and method dispatch remain separate.
See CoD v0.8.5 [Named library capabilities](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#named-library-capabilities)
and [Building and rendering](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/String.md#building-and-rendering).

## Read the byte-count diagnostic

[Stream.cod](writers/Stream.cod) selects the installed
[ByteStream.cod](../../bundled/pcl/ByteStream.cod) and the same
`take_bounded_bytes` through its defining child. A separate project
puts the unchanged pcl files under `streams/pcl` so the entry tree for
`pcl/ByteStream.cod` stays available. Only the requested children are
read. Both requests select the installed string library and operator
catalog. Neither exercises the entire pcl entry.

The observer checks nine routines and the body of `byte_limit`. The
semicolon after `text.append(" exceeds ")` separates the call from the
full scope installing `@sout`. The call to `maximum.emitStr()` stays
inside both delimiters. The branch and frozen message follow the scope.
The tree also distinguishes the fixed `const val` binding in
`line_bytes_after` from a mutable `val`.

Opening triples such as `return { {{ v }} -> x }` remain unsupported.
See CoD v0.8.8 [Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#standard-operator-vocabulary).

## Recognize a temporary reception

[TemporaryReceipt](types/TemporaryReceipt.cod) reads the existing
reference `total` after receiving `count` in a temporary full scope.
In `{{ val count <-, total <- count }} := inspect()`, the statement
starts at the outer brace. `Receipt.outer` covers both brace pairs.
The list keeps its inner braces and the marker covers only `:=`.
The producer belongs to the same statement.

Compare the next three calls.

* `visit() {{ total <- count }}` supplies a full scope.
* With `:= inspect()` after both closes, the call ends at `)` and the
  separate reception has a temporary scope.
* In `visit() {{ val count <-, total <- count } := inspect() }` the
  marker follows the first close. The call has a group supplier whose
  first statement is an ordinary reception.

The full scope of `prepare` puts `where [N]` on each call to `prep`.
The following brace rules out a final indexed value. In the first
call the clause ends at `]`, before the empty temporary reception
`{{}} := take()`. In the second, `:=` follows the inner close and
the ordinary reception belongs to the group supplier. The last call
takes a full-scope supplier containing `visit()`.

The reader looks across flat receiver tokens to find the two closes
and marker. It leaves nested blocks to the ordinary grammar. A comma
cannot decide between these uses. Both forms use the same receiver
list reader, including for an empty list. The temporary scope covers
the producer, reception and cleanup under CoD v0.8.8
[Receiving destinations and overlap](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/ResultsAndCleanup.md#receiving-destinations-and-overlap).
The reader retains the distinction for later capture and lifetime checks.

## Receive a function value

[Holder](types/Holder.cod) passes `test:func(UInt64)->bool` to
`carry` and reads two successive receiving statements.

* `{ func action = callback } := carry(test)` declares a lexical
  function holder. The mode covers `func` and the marker covers `=`.
* `{ action <- callback } := carry(test)` writes an existing holder.
  The destination has no mode. The routine then calls `action(42)`.

A name such as `func` immediately before `=` or `<-` remains an existing
destination. Both single and double braces admit a fresh function
holder with a plain name and `=`. Its field label can be omitted.
See CoD v0.8.8 [Structural results and receiving lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/ResultsAndCleanup.md#structural-results-and-receiving-lists).

`carry` returns `{ callback:func(UInt64)->bool }`. The field keeps
`callback`, the type name `func` and a `FunctionType` with the input,
arrow and output at their own sites. The named return supplies
`test -> callback`. A bare type named `func` has no signature.

The input must be a type name. The output can name a view contract
declared later in the signature. This reader supports no inputs or one
input with an optional trailing comma. A `throwing` clause after the result's
closing brace belongs to the routine. Inner throwing summaries, other
arities, owner clauses on the field and callable delivery checks
remain separate.

In [OutputGap](types/OutputGap.cod), the arrow after `func(UInt64)`
has no result name. The empty `FunctionType.output` is at the first
comma after the comment. The next comma marks an absent result field.
The tree retains `count:UInt64`, both named return items and the later
routine with its own initializer error. A closing brace can also mark
the missing function result. The structural result list owns both
delimiters.

[Holder](types/Holder.cod) also declares the plain `functor isEmpty`. In `empty`,
`func test = isEmpty` initializes a local function holder directly.
The `FunctionBinding` has a name and an initializer. The next statement
returns `test(0)`. See CoD v0.8.8 [Owned callables](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#owned-callables).

In `invoke`, the parameter `test:func() -> UInt64` supplies the function
value for `test()`. Its type has the same empty input list as
[the score symbol](#read-a-function-valued-variable-symbol).

The reader recognizes a local holder by the exact `func`, identifier
and `=` sequence. It preserves a selector alias ending in `as func`.
A following `test = isEmpty` then has an existing destination. Typed holders,
capture and eligibility of a particular callable remain open.

## Retain a borrowed region field

[NestedRegions.cod](types/NestedRegions.cod) begins with the complete example
from [assembling a package](https://github.com/e-wrks/cod-lang/blob/v0.10.0/design/NestedRegions.md).
After the run, the [declaration visitor](../declarations/Check.cod)
reads `region tree:const Module` followed by `ptr next:Entry`. It uses
the actual mode and target qualifier spans. The preview fixes its child
slot with a separate leading `const`. Its ordinary `region:UInt64`
field keeps the name. The snapshot alternative and the stored field
with an explicit container exercise the other declaration sites.

The same read keeps `transfer Entry { tree, next }` and
`transfer Edition { package }` in order. The observer reads the keyword,
product and each field from their own spans. A policy has no separate
selection name under CoD v0.10.0 [Source, Transfer declarations](https://github.com/e-wrks/cod-lang/blob/v0.10.0/spec/Source.md#transfer-declarations).
The [prepared edit](prepare.sh) replaces the first closing brace with
a trailing comma and removes the initializer of `y`. The reader leaves
`region Package` at 6:1 for its declaration and reports the missing
initializer at 15:16 too.

In a [second edit](Read.cod), `transfer Entry { next.tree, tree, Entry::tree }`
contains only one field name. The other entries remain rejected paths
with the message “A transfer policy requires an unqualified field name.”
at the first `.` and `::`. The visitor prefixes their
complete spellings with `!` and checks the later policy and the damaged
initializer in `assemble`. Only a written comma or closing brace ends
this recovery. An incomplete path or a semicolon between fields can
still stop the read.

The [statement visitor](Results.cod) reads the body of `assemble`.
Each `region x = pkg <- source` retains the keyword, name and binding
marker. The transfer is the initializer. In `store`, the annotation on
`child` preserves both the target qualifier and the container. The
entry is made in that same container before rebinding its field. The
assignment `entry.tree = pkg <- source` and the initializer inside
`make Entry` each retain `pkg <- source` as one expression. The next
field still binds `next = null`. Reading `entry.tree` into `alias`
has no transfer at all.

CoD v0.10.0 [Source, Borrowed nested regions](https://github.com/e-wrks/cod-lang/blob/v0.10.0/spec/Source.md#borrowed-nested-regions)
gives these markers right grouping. [Transfer into a borrowed region](https://github.com/e-wrks/cod-lang/blob/v0.10.0/spec/Transfer.md#transfer-into-a-borrowed-region)
requires the evaluated destination mode to tell embedding from ownership
assignment. The syntax tree leaves that decision open.

See also CoD v0.10.0
[Storage, Borrowed region fields](https://github.com/e-wrks/cod-lang/blob/v0.10.0/spec/Storage.md#borrowed-region-fields).
The reader retains the container spelling. Checking containment and
building a compacted package remain separate work.

## Receive a nullable root

[Roots](types/Roots.cod) declares `State`, constructs a region with
`next = null` and allocates a node in that region. Its receiving statement
has a simple name on the right.

```cod
{ ref n = count, ptr p = next, val old <- count } := state
```

Both `n` and `old` select `count`. Their modes and markers distinguish
a reference to the bits place from an independent value. The new
pointer `p` receives the nullable selection from `next`. Omitting the
field name still requires `=`, as in `ptr next =`. An existing name
such as `ptr` immediately before `=` has no declaration mode.

The observer checks `n <- 10` and `state.count <- 11` as transfers.
It also checks the local destination in `p = other` and `p = null`
and the field destination in `state.next = other`. See CoD v0.8.8
[Root access and owner roles](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Regions.md#root-access-and-owner-roles)
and [Named root access and receiving specifications](https://github.com/e-wrks/cod-lang/blob/v0.8.8/design/GraphGrainedMemoryManagement.md#named-root-access-and-receiving-specifications).

The example uses a local `own region` binding. The reader records the
selections and destinations. Access, owner and nullability checks
remain open.

## Borrow a region by name

The two following routines in [Roots](types/Roots.cod) receive a region
explicitly. In `root_count(region s:const State)`, `region` marks the
parameter and `const` qualifies the written schema. In
`rebind(region state:State, other:Node in state)`, the second `state`
is the owner name on the type of `other`. A parameter written
`region:State` simply has the name `region` and no mode.

The same named input rule reaches nested `here` parameters, requirements,
constructor arms and procedure symbols. It accepts the ordinary type
syntax after the colon, including an extra owner suffix in
`region s:State in O`. The reader makes no judgment about such a
combination, schema compatibility or allocation authority. The separate
action contract grammar and `own region` as a formal remain outside
this change. See CoD v0.8.8
[Root access and owner roles](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Regions.md#root-access-and-owner-roles).

## Read the last expression of a function

[StockRoots](types/StockRoots.cod) uses the written
[`root_count` body](https://github.com/e-wrks/cod-lang/blob/v0.8.8/design/GraphGrainedMemoryManagement.md#L75).
Its final `s.available` is a field expression on the last
`ExpressionStatement`. The final `42;` in `answer` takes the same
path for a single atom. Only the statement includes the semicolon.
The third function writes `return` and keeps a `Return` node.

The reader admits this tail directly in a single-brace body of an
ordinary named `func` with `->`. A following declaration or deferred
block prevents the earlier field from being a tail. Assignments and
transfers keep their own destinations. A call still keeps its clause
in `visit() where [N]`. In `visit(); where[N]` the semicolon ends
the call and the index expression is the tail.

[Available](types/Available.cod) selects `+` but leaves out its right
operand. The binary expression ends at the empty operand just before
`;`. The statement includes that separator. The comment before the
closing brace leaves this the final item. The reader reports the
missing operand, then the independent initializer error in `later`,
and keeps `return 42`.

The distinction is syntactic. Establishing a result, including discard
under an independently void contract, belongs to checking. See CoD
v0.8.8 [Normal tails in a void context](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context)
and [Callable result inference](https://github.com/e-wrks/cod-lang/blob/v0.8.8/design/CallableResultInference.md#L132-L156).
This step leaves ordinary procedures, methods and nested control bodies
on their previous paths. In a full scope, `{{ visit() where [N] }}`
keeps the [clause on the call](#keep-each-clause-on-its-call), as do
`{{ return visit() where [N] }}` and `{{ x <- visit() where [N] }}`.
Three opening braces with an immediate invocation first in a group
remain unsupported.

## Which body does the discard follow?

The [Standalone.cod fixture](prepare.sh) uses the conditional from
CoD v0.11.0 [Symbolic dynamic scope](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/SymbolicDynamicScope.md#L1394).
The [postfix](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#standard-operator-vocabulary)
belongs to a different operand in each spelling.

| Source with the conditional abbreviated | Operand in the [saved tree](Returns.cod) |
| --- | --- |
| `act(); { … }:void` | `BlockValue` with a group at [46,87) |
| `act() { … }:void` | Call at [98,145) with a trailing group at [104,145) |
| `act(); {{ … }}:void` | `Immediate` with a full scope at [163,206) |

The first group keeps the enclosing control destinations. The full
scope has its own invocation. On the call, the selected parameter
determines the callback result. [Normal tails in a void context](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context)
explains why each arm can end in a value. The reader retains the arms
and makes no judgment about which value will be used.

The [workload](__main__.cod) also checks that `{ work() }` ends at
234, before a comment containing 界 and CRLF. The discard reaches
251. `{ x <- y }:void` keeps an assignment in a group. With `:= fetch()`
the same braces hold receiving destinations. The second pair of
braces on the temporary receipt stays visible. The unsuffixed
`{ return; }` keeps one return at 338 in a group before `done()`.
The [three-opening case](../../compiler/Inventory.md#a-group-starting-with-a-full-scope)
remains separate.

## Which path can end in a value?

[NormalTails.cod](prepare.sh) puts an `if` and a `try` inside separate
braced arms. In the protected block `x` is a possible result. The
handler has `17:UInt64`, and the finalizer calls `close()`. A second
routine supplies a group to `consume` with a name at the end of
each normal path. See CoD v0.11.0 [Normal tails in a void context](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context).

The [observer](Returns.cod) follows the saved arms and handlers in
the 279-byte file. The protected group spans [132,137), the catch
body [156,169) and the finalizer [178,189). The trailing group
spans [237,276). A separate inspection of the returned tree checked
the two values at [134,135) and [158,167).

[Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control)
distinguishes a double-braced arm from a full invocation nested
inside an arm. In a separate comparison the direct arm kept
`fallthrough` as a control statement. So did an ordinary nested branch,
protected block and handler. With a new full invocation inside each,
the same spelling was a name. A missing direct statement arm still
kept `MissingArmBody`. A returned case kept `MissingArmResult` at
the corresponding gap. Both reported the later bad initializer.

## Keep the current parse session private

The [project observer](__main__.cod) reads the routines of
[Parsing.cod](../../bundled/pcl/Parsing.cod) from the same `streams`
layout. It checks the private `view @active`, public `here @reject`,
the `var cuts -> Parsing::@active.run.cuts` alias and the qualified read
in `offset`. It also checks both required reference producers on
`choose`, their common target T and the nonallocating role O.
The tree retains each qualification's name, separator and
symbol spans. An installation retains its target separately from its
supplied expression.

In a fresh project, [Rule.cod](writers/Rule.cod) selects the installed
cap as `P` directly and through [Grammar.cod](writers/Grammar.cod).
Both paths also select its public `@reject` member. The two bodies
use `behave P :: @reject()` and `behave @reject()` separately.

A bare call alone would parse even without the short binding.
[PublishReject.cod](writers/PublishReject.cod) tries to publish it
as a procedure. The report at line 2, byte column 13 identifies
`here () -> ⊥` from `bundled/pcl/Parsing.cod Parsing::@reject`.
Removing the member list leaves the mark without a bound export name.
[Private.cod](writers/Private.cod) cannot select `@active` through
`Grammar` or read `P :: @active`. Both findings give the canonical location
`Parsing::@active defined at bundled/pcl/Parsing.cod:33:10.`
[PrivateInput.cod](writers/PrivateInput.cod) points to the free
`@ctx` at Counting.cod:13:13. [PrivateSequence.cod](writers/PrivateSequence.cod)
uses `Monitor::@sequence`, but the declaration belongs to
`Service::@sequence` at Monitor.cod:8:9.
After the run, [private_sites](Read.cod) checks both written names
against their own revision. Each denial records the name span of
`Parsing::@active` in [Parsing.cod](../../bundled/pcl/Parsing.cod).
The failed selection still leaves `P` unbound. A second read prepends
a UTF-8 comment and CRLF to the bundled declaration. After reading a
repaired client using `@reject`, the two earlier documents locate
`@active` at 33:10 and 34:10 in their respective texts.

The [prepared two-client read](prepare.sh) selects Private twice and
OtherReader once, with a legal use of the public member between them.
The two failing clients use different qualifiers at identical offsets.
Their runs end before the visitor follows `Document.conflicts` from
the single declaration back to four sites. The repeated request for
Private adds none. Both clients keep the selection before the qualified
use. For each site the visitor checks that the denial belongs to the
requesting text and follows both requests through `Grammar.cod` to
the same provider. This works after the separate formation regions
have retired. The [replay](#replay-a-completed-read) checks the same
client, denial and provider by identity from each finding. Two renders
of the combined document leave four requests on the single declaration.
After the newer documents retire, the first still locates the declaration
at 33:10. The repaired document has no such errors.
See CoD v0.11.0 [Selecting cap members](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#selecting-cap-members)
and [Bottom-returning here symbols](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#bottom-returning-here-symbols).

[RenameReject.cod](writers/RenameReject.cod) selects the same member
as `@stop` through both paths. Qualification still uses `P::@reject`.
The first finding denies `P::@stop`. The second identifies the
original `Parsing::@reject` contract under the short spelling `@stop`.
The third shows that the client has no short binding for `@reject`.

[DefaultCap.cod](writers/DefaultCap.cod) publishes `Parsing` as
`default`. [CapAlias.cod](writers/CapAlias.cod) selects
`default { @reject as @stop }` after the path and gives `Parsing` the
same alias inside a second request group. Both paths supply one
`@stop`. The qualified call uses `default::@reject` and the only
finding identifies the original contract at the attempted procedure
mark. A bare `@reject` starts a cap member list in these selector
positions. At the start of a module item, including after a request
terminator, a defaults group still requires a kind such as `proc`
or `var` before a symbol name.

[Requirements.cod](writers/Requirements.cod) extends the installed
cap with a private `@reject` and a new public `@cancel`.
[Inherited.cod](writers/Inherited.cod) selects `Fallback {..}`. Its
first mark finds the inherited public `Parsing::@reject`. Its second
mark finds no short name for the private `@active`.

[Competing.cod](writers/Competing.cod) selects `Parallel {..}`.
Another public `@reject` makes that name ambiguous. The report on
the two dots at [37,39) names both declaring caps. The later mark on
`@cancel` still identifies `Fallback::@cancel`.

[Short.cod](writers/Short.cod) selects `Grammar as P { @reject as @stop }`
with `using`, then publishes the same selection with `export import`.
[ShortOnly.cod](writers/ShortOnly.cod) selects just `@stop` with
`symbol from`. Its first procedure mark finds the original
`Parsing::@reject` contract. Its second finds no short `@reject`.
[ShortAgain.cod](writers/ShortAgain.cod) brings the same symbol in
through pcl under `@stop`. Both paths agree.
[WrongShort.cod](writers/WrongShort.cod) requests a procedure family
instead. The diagnostic at `@stop` identifies the declaring cap and
the `here` contract.

[Retry.cod](writers/Retry.cod) marks the cap itself for default
selection. Its [definition doclet](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#module-and-definition-doclets)
ends before `default export`. A short declaration such as
`cap Ordinary;` can also carry its own doclet.
The description on `@cancel` belongs to that direct member. Its
declaration starts at `export`. The inherited `@reject` still belongs
to `Parsing`.
[RetryOnly.cod](writers/RetryOnly.cod) uses the inherited
`Retry::@reject` and the new `Retry::@cancel`. Its two publication
attempts find neither bare name. They check the short bindings
independently of reading the calls. See CoD v0.8.8
[Publication prefixes and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#publication-prefixes-and-module-defaults)
and [Selecting cap members](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-cap-members).

[CapGaps.cod](writers/CapGaps.cod) has two missing members between
`@quit` and `@cancel`. Only the second gap has a doclet. Each gap
has an empty name at its comma and contributes no requirement. Both
real members remain available to the local default group. The reader
also reports the later initializer error and keeps the qualified
call. The damaged source cannot supply a public table to a client.
See CoD v0.8.8 [Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists).

[CapNames.cod](writers/CapNames.cod) keeps a view type and owner
binder after a missing symbol name at `:`. The next member has an
empty name at `(` and retains the callback through `⊥`. Each starts
at its own `export`. Neither supplies a requirement. The intact
`@active` and `@reject` members keep their own contracts, and the
local default group can still name `@reject`. See CoD v0.8.8
[Cap declarations and binders](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#cap-declarations-and-binders).

[CapResults.cod](writers/CapResults.cod) omits `⊥` after the arrow
on `@quit`. Its member ends at the arrow. The result has an empty
span at the comma after the comment. The missing result prevents
formation of that requirement, so the qualified call to `Stop::@quit`
also fails. The intact `Stop::@cancel` remains available.
See CoD v0.8.8 [Bottom-returning here symbols](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#bottom-returning-here-symbols).

[DefaultParsing.cod](writers/DefaultParsing.cod) publishes three spellings
of the same cap. Its `default { P { @reject }, Q, R {..} }` selects
the symbol through P and R. [Omitted.cod](writers/Omitted.cod)
omits the selector. Its attempted procedure export identifies the
short binding as the `here` symbol declared in Parsing.
[NamedCap.cod](writers/NamedCap.cod) selects P alone. Its identical
export finds no short name. [DefaultConflict.cod](writers/DefaultConflict.cod)
already has a local `@reject`. The two paths to the public symbol
give one conflict at the path.

[Choices.cod](writers/Choices.cod) publishes Fallback as P and Q.
Its `default { P { @reject }, Q }` selects both caps and one short
name. [PublishDefaults.cod](writers/PublishDefaults.cod) uses
`export import` without a selector.
[SelectedDefaults.cod](writers/SelectedDefaults.cod) receives
`@reject` and Q but cannot select a short `@cancel`.

[PublishAll.cod](writers/PublishAll.cod) writes `P {..}` instead.
[SelectedAll.cod](writers/SelectedAll.cod) receives both short names
through `symbol from`. Selecting the original members of Fallback
in the same client confirms that the two paths agree.

[ForwardMembers.cod](writers/ForwardMembers.cod) uses `export from`
twice. P supplies `@reject as @stop` while `Q {..}` supplies both
public members under their original names. The file keeps a private
`@stop` of its own. [SameMembers.cod](writers/SameMembers.cod)
selects all three public symbols, then selects the same identities
through Parsing and Fallback. In
[MemberConflicts.cod](writers/MemberConflicts.cod) the local
`@stop` and `@cancel` are public. The findings at the alias and
the dots each identify the two competing declarations.

[Line.cod](writers/Line.cod) gives Writing a public view symbol.
Its `Line[S, B]` keeps a readonly string in S and a writable builder
in B. [SelectedLine.cod](writers/SelectedLine.cod) marks only
`@current` for publication before selecting `@line` under that name.
[SameLine.cod](writers/SameLine.cod) selects it through `var`,
`symbol from` and the declaring cap. [LineKind.cod](writers/LineKind.cod)
tries a procedure mark and then requests Writing from SelectedLine.
The first finding identifies the view symbol. The second reports
that the cap itself is absent from this public table.

Writing also includes the free `@preview`. SameLine selects it as
`@saved` both directly and through Writing. The two paths retain
`Line.cod @preview`. The other binding keeps `Line.cod Writing::@line`.
Each view names a record declared in the file defining its symbol.

Both use `Line[S, B]` with binders in order B, S. Their arguments
map to positions `[1, 0]`. The writable `@line` restricts S, giving
owner flags `[0, 1]`. The readonly `@preview` has both flags set and
records `const` on Line separately. Even an empty owner list can
describe a readonly record. Formation preserves what was written.
Checking whether a component supports allocation in an owner
is separate. See CoD v0.8.8 [Borrowing a lexical record](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#borrowing-a-lexical-record)
and [Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#owner-qualified-construction).

Each view argument refers to a position in the member's owner list.
For `Context[P, S, P] ∀[const owner S, owner P]`, the three parameter
positions map to owner positions `[1, 0, 1]`. The two readonly flags are
`[1, 0]`. Storing the parameter position itself would let an unknown
`Z` in `Context[S, Z]` pass as owner 1. The lookup returns the owner
count on a miss and formation rejects it before copying the contract.
`Roles[ParameterIndex]:OwnerIndex` keeps that distinction on both sides
of the copy. See CoD v0.8.8 [Numeric brands](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#numeric-brands).

A cap can also declare a [`here` exit](#select-an-exit-with-a-site) returning `⊥`, a
`val` with a plain type name or a [procedure](#extend-a-procedure-selected-from-a-cap).
When a client qualifies a name, formation considers the visible
declarations at each level. A private parent member still contributes to
the ceiling even if the child publishes a different member of the same
name. Further signatures and production supply and invocation checks
remain open.
See CoD v0.8.8 [Selecting cap members](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-cap-members),
[Cap declarations and binders](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#cap-declarations-and-binders)
and [Borrowing a lexical record](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#borrowing-a-lexical-record).

## Combine Parsing and Tracing

[TextParser.cod](writers/TextParser.cod) extends the installed
[Parsing](../../bundled/pcl/Parsing.cod) and [Tracing](writers/Tracing.cod).
Its default group selects `TextParser` and the inherited `@trace`.
[Trace.cod](writers/Trace.cod) omits the selector on `import`, contributes
a method to that procedure and calls `TextParser::@reject()`. The
`@reject` name is available through the cap. The group gives it no
short binding. Parsing's private `@active` still belongs to the ceiling.

The [project reader](Results.cod) visits both parent names in source
order. [Formation](../../compiler/Inventory.md) retains their separate
identities and checks the grant on `@trace`. This comparison stops
before matching a method, supplying the environment or invoking a handler.
See CoD v0.8.8 [Cap declarations and parameters](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#cap-declarations-and-parameters)
and [Selecting cap members](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-cap-members).

[CapParents.cod](writers/CapParents.cod) drops the first and third
parents. Each missing name has zero width at the comma, including
the comma immediately after `extends`. [The caller](Read.cod) checks
both reports and the later initializer error. Both real parents remain
available for the qualified calls. A single trailing comma is legal.
An empty `extends {}` still lacks its required first item. See CoD v0.8.8
[Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists).

## Include a qualified symbol in a cap

[Monitor.cod](writers/Monitor.cod) uses the two caps from CoD v0.8.8
[Cap declarations and binders](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#cap-declarations-and-binders).
It selects the existing [Clock](writers/Clock.cod) and [Logging](writers/Logging.cod)
and declares the free value symbol `@requestId`. Both caps include
that symbol. Service extends both parents. Monitor includes four
more individual symbols and has no super-cap. The [visitor](Results.cod)
reads the free inclusions and each written qualification separately.

Within the file, Monitor can include Service's private `@sequence`
and the local routine can read `Monitor::@sequence`. The symbol stays
private. [PrivateSequence.cod](writers/PrivateSequence.cod) fails at
that same qualified use outside the file. [Watch.cod](writers/Watch.cod)
can use `Monitor::@abort`. It selects `var @requestId` directly and
also through Monitor. Both routes bind one free variable. It selects
Logging's `@log` as `@write` by
two paths. The import through Monitor grants the method on the same
spelling previously selected with `using`. See [Selecting cap members](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-cap-members).

[CapIncludes.cod](writers/CapIncludes.cod) leaves two names out, one
before a comma and one before the close. Each entry ends at its written
`::`. Its empty name and the finding point past the comment to the
delimiter. The two complete entries still supply the later call and
read. The initializer error is independent.

The reader currently refuses an inclusion through a local target with
pending qualified inclusions of its own or on its ancestors. A completed
imported target can supply an included member. Free value inclusions cover
the original name of a symbol with a single type name.
For example, selecting `var @requestId as @id` and writing `using @id`
inside the cap still gives a limitation at `@id`. A client can rename
the symbol after inclusion. Type checking, installation, satisfaction
of requirements and execution remain separate.

[Level.cod](types/Level.cod) selects the Status enum as Signal and
declares `symbol @level:Signal;`. The reader keeps that spelling, with
no written `val`. [ReadLevel.cod](types/ReadLevel.cod) selects the
same free variable through Progress and directly. Interpreting Signal
belongs to the defining file. The reader retains the name and origin
without deciding bits eligibility. See CoD v0.8.8
[Declaring a symbol by kind or by type](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type).

## Include a free exit in a cap

[Counting.cod](writers/Counting.cod) selects Ordinary from monad and
`@reject` from [Reject.cod](writers/Reject.cod). The latter uses the
[declaration](https://github.com/e-wrks/cod-seed/blob/34726dbf8e810cca4fa4061b77fb146054331e06/workloads/level-3/transfer-manifest/authoring/reject/Reject.cod#L7)
selected by the Mapping example linked from CoD v0.8.8
[Migration from v0.6.0](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Monad.md#migration-from-v060).
[StopCounting.cod](writers/StopCounting.cod) receives the free exit
directly and through Counting. Neither var nor proc can select it.

The written `() -> ⊥` permits a detached exit contract even with no
input or value payload. [Early](writers/Exits.cod) also includes an exit
with a plain named input. The contract preserves each label and type
in order and records that the signature belongs to a `here` symbol.
A direct `proc` member with no written result remains a procedure.
The type-oriented form can also supply [plain positional types](#preserve-positional-types-on-a-free-exit).
Richer exit contracts remain outside this reader subset.
The examples observe the qualified and short calls. They do not check
installation or inherited evidence. See [Bottom-returning here symbols](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#bottom-returning-here-symbols)
and [Selecting cap members](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-cap-members).

## Keep the borrowed input private

[Counting.cod](writers/Counting.cod) also takes the
[Input declaration](https://github.com/e-wrks/cod-seed/blob/34726dbf8e810cca4fa4061b77fb146054331e06/workloads/level-2/callback-transfers/Mapping.cod#L9-L25)
from Mapping. Its free `@ctx` supplies the record to the cap. The first
two fields borrow from S and the next three from P. The symbol binds S
as a const owner and P as an owner. Those restrictions follow the
symbol's binders even if the record arguments come in another order.

A client receives the private requirement in Counting's ceiling.
[PrivateInput.cod](writers/PrivateInput.cod) cannot select it as a
short name. StopCounting can still select the public exit. This reads
the contracts without installing the view or checking access. See CoD
v0.8.8 [Borrowing a lexical record](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#borrowing-a-lexical-record).

## Follow a value symbol through a derived cap

[Clock.cod](writers/Clock.cod) declares `export val @now:UInt64`.
[Service.cod](writers/Service.cod) extends Clock and adds private
`val @sequence:UInt64`. Each declaration retains the written `val`
and type name separately. Both symbols contribute to the ceiling.

[Tick.cod](writers/Tick.cod) forwards Service as Meter and its
inherited `@now` as `@tick`. [TickKind.cod](writers/TickKind.cod)
selects only `var @tick`. Its attempted procedure mark identifies a
`val` symbol from `Clock.cod Clock::@now`. The short binding carries
the type spelling in the context of that declaring cap. Resolving
the type, checking its storage category and installing the symbol
remain separate. See CoD v0.8.8 [Declaring a symbol by kind or by type](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type).

[CapTypes.cod](writers/CapTypes.cod) leaves the types of `@now`
and `@active` empty at two commas. The first member ends at its
colon before the comment. Each missing type has an empty span
at its own delimiter. Only the later complete declarations supply
requirements, so the local default group can select both names
without a duplicate. The later initializer error and qualified
`Service::@now` survive both gaps. See CoD v0.8.8 [Cap declarations
and binders](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#cap-declarations-and-binders).

## Include a free procedure in a cap

[Pricing.cod](writers/Pricing.cod) includes the free `@quote` declared
later in the same file. Both `symbol @quote:proc(n:UInt64) -> UInt64;`
and `proc symbol @quote(n:UInt64) -> UInt64;` give that spelling the
same contract. The reader retains the result alongside the ordered
labels and type names, even for a client selecting only the symbol.
An explicit `void` stays distinct from a procedure member with no
written result.

[Price.cod](writers/Price.cod) selects the original as `@estimate`
with `using` and imports it through Pricing under the same spelling.
Both routes reach `Pricing.cod @quote`. The import permits a lexical
method at `@estimate`. Moving the import to another spelling leaves
this method without permission. See CoD v0.8.8 [Declaring a symbol by kind or by type](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type)
and [Selecting cap members](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-cap-members).

## Distinguish a withheld free symbol from a cap member

The [prepared](prepare.sh) `PricingMiss.cod` requests
`{ Pricing { @quote }, Unknown }`. The provider is available. The
unknown name prevents the entire group from taking effect. The
[Pricing](writers/Pricing.cod) candidate for `@quote` is a free symbol,
so correcting `Unknown` will also fix `cap Local { using @quote }`.
The reader reports the failed selection once. The call to
`Local::@quote` still has no visible member at 3:46 and the later
initializer still fails at 4:14.

Repeat with [Quotes](writers/Quotes.cod). That cap declares its own
member. Even after repairing the group, the author needs
`using Quotes::@quote` for that inclusion. `QuotesMiss.cod` keeps the
independent finding at 2:26. See CoD v0.11.0
[Cap declarations and binders](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#cap-declarations-and-binders).

## Keep the written result of a cap procedure

[Quotes](writers/Quotes.cod) declares four members. The observer
reads `@quote(n:UInt64) -> UInt64` and `@flush() -> void` through their
written result names. The `@trace` procedure ends at its closing
parenthesis. The `here` member `@reject` requires the bottom result
`⊥`. See CoD v0.8.8 [Cap declarations and binders](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#cap-declarations-and-binders)
and [Declaring a symbol by kind or by type](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type).

A written arrow commits to a result. At a comma or close after the
arrow, the member ends at the arrow and the empty name is at the
delimiter. This damaged item contributes no requirement. A complete
declaration with that spelling can still supply one.

A short selection carries the procedure kind, written result if
present and original declaring cap. For example, `Quotes::@quote`
and the [free procedure](writers/Pricing.cod) selected through
`Pricing` have independent identities. The reader admits a plain
result name here. Determining an implicit result and checking a
method against the contract remain open.

## Extend a procedure selected from a cap

[Logging](writers/Logging.cod) declares `proc @log(message:String)`.
[Tracing](writers/Tracing.cod) declares `proc @trace(offset:UInt64)`.
These two CoD v0.8.8 examples have no written result. The reader
locates `proc`, the symbol, both parentheses and each input. It
admits an empty list or plain `name:T` inputs, including a trailing
comma. See [Cap declarations and binders](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#cap-declarations-and-binders)
and [Cap declarations and parameters](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#cap-declarations-and-parameters).

[Recorder](writers/Recorder.cod) extends Logging. Its private
`proc @finish()` contributes a procedure with an empty input list
to the ceiling. [Write](writers/Write.cod) forwards Recorder with
the inherited `@log` renamed to `@write`. The procedure's ordered
labels and type spellings travel with its original declaring key.

[Record](writers/Record.cod) imports just `proc @write` and contributes
a method. [RecordDenied](writers/RecordDenied.cod) uses that spelling
and imports the same procedure under `@log`. The method at `@write`
lacks permission to extend `Logging::@log`. See [Selecting cap members](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-cap-members).
Result semantics, type resolution, signature matching and installation
remain open.

[CapInputs](writers/CapInputs.cod) omits a whole input at the first
comma. The next input lacks a name at the colon and a type at the
comma after the comment. The following `message:String` and trailing
comma stay on the damaged declaration. Its gaps alone produce no
complaint about the supported input forms. The second declaration
starts with a gap too, then writes both `ref` and `val`. The reader
retains both inputs and reports the restriction once at the opening
parenthesis. Only the third declaration can supply the default group
and the later qualified use. The later initializer still fails.

An empty list `()` declares a procedure. A single gap in `(,)` prevents
that declaration from contributing a requirement. This recovery
applies to direct cap procedures and exits. Both read
[one input list](../../design/GrammarRules.md#one-input-list-per-committed-callable)
and check the retained parameters even for an outline. The lookahead that
distinguishes a method or constructor from a call still needs intact
inputs. See CoD v0.8.8 [Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists).

## Read the compiler's parser

[Prepare three projects](prepare.sh) with the same logical entry
[compiler/Parser.cod](../../compiler/Parser.cod). Parser selects Lexer,
[TokenReader](../../compiler/TokenReader.cod),
[Families](../../compiler/Families.cod), Syntax, Spelling and Grouping.
These files and Parser all select the [installed pcl entry](../../bundled/pcl/__modu__.cod).
None of the three project roots supplies a local pcl file.

Parser also selects [grammar](../../compiler/grammar/__modu__.cod),
[contextual probes](../../compiler/grammar/heads/__modu__.cod),
[callable probes](../../compiler/grammar/heads/callables/__modu__.cod),
[binding probes](../../compiler/grammar/heads/bindings/__modu__.cod),
[publication probes](../../compiler/grammar/heads/publication/__modu__.cod),
[type readers](../../compiler/grammar/types/__modu__.cod),
[named targets](../../compiler/grammar/targets/__modu__.cod),
[action contracts](../../compiler/grammar/signatures/actions/__modu__.cod),
[delayed spelling checks](../../compiler/grammar/signatures/names/__modu__.cod),
[formal lists](../../compiler/grammar/signatures/__modu__.cod),
[qualified names](../../compiler/grammar/qualifications/__modu__.cod),
[binders](../../compiler/grammar/binders/__modu__.cod) and
[knowhow names](../../compiler/grammar/binders/knowhow/__modu__.cod).
[Caps](../../compiler/grammar/Caps.cod) selects the written input
predicate through [formation](../../compiler/formation/__modu__.cod).
The same grammar entry assembles its private cap reader and the three
readers from [Selections](../../compiler/grammar/Selections.cod).

[Read.reader_source](Read.cod) retains three revisions each of Parser,
Selections and TokenReader. Of the three original files, only TokenReader
selects `Parsing`. The [reader implementation](../../compiler/grammar/reader/Reader.cod)
selects it separately for `reject_span`.
In the two edited projects Selections and TokenReader each select
`Parsing as not` and declare their own `cap Grammar extends not {}`.
These are distinct caps with the same parent. The edited Selections file selects
`offset` from `pcl/Parsing.cod`. At entry to `member_list` it compares
`r.token.first` with `cursor()` through the local
`Grammar::functor cursor() -> ByteOffset { return offset() }` rule.
In TokenReader, `fail_at` uses `not::@reject` directly and `reject`
uses `Grammar::@reject` twice. Both names identify the parent's symbol.
The seed can now translate the repaired reader with both aliases in place.
The [native scope caller](writers/Restoration.cod) installs the exit on
an alias and invokes it through the child. See the [two cap tables](../../design/LeanSeed.md#reach-one-installation-through-several-cap-names).

Only TokenReader changes between damage and repair. Replacing the
three references with `@active` cannot make this private name visible
through either qualification. The dependency reports all three uses
in source order. Parser reaches TokenReader directly, through Families
and through both the reader and head probes. The report contains the
three private uses once, then one [dependency path](../../design/Parsing.md#report-a-failed-dependency)
per affected file, starting with Families.
The reader entry loses its selection, including the
[leading doclet reader](../../compiler/grammar/reader/Reader.cod),
`reject_span` and `default_mark`.
Each publication mark lacks a binding. The [standalone mark
check](../../design/Parsing.md#report-a-failed-dependency) omits these
consequential missing-name findings throughout this graph. The grammar
entry cannot forward the names. In heads, [Heads.cod](../../compiler/grammar/heads/Heads.cod) loses
TokenReader and [Names.cod](../../compiler/grammar/heads/Names.cod)
loses both TokenReader and Families. The heads entry loses both
selections. All its publication marks lack a binding.
[Summaries](../../compiler/grammar/types/Summaries.cod) and
[Applications](../../compiler/grammar/types/Applications.cod) each need
TokenReader, heads and the reader entry. All three requests fail in each
file. The types entry loses both selections and all seven names. The
reader entry supplies `saved` to both files and the grammar entry.
[Targets](../../compiler/grammar/targets/Targets.cod) loses TokenReader,
Families, heads, reader and types. Its entry loses the selection and
all four names.
[Action](../../compiler/grammar/signatures/actions/Action.cod) loses
TokenReader, reader, heads, types and targets. Its entry cannot select
or publish `action_contract`. [Names](../../compiler/grammar/signatures/names/Names.cod)
loses the targets entry, so the names entry cannot assemble its four checks.
[Parameters](../../compiler/grammar/signatures/Parameters.cod)
loses the five dependencies of Action and both the actions and names
entries. The signatures entry loses its selection and all five names.
[Qualifications](../../compiler/grammar/qualifications/Qualifications.cod)
loses Families, reader and heads. Its entry loses the reader and its
site type. The [knowhow names reader](../../compiler/grammar/binders/knowhow/Names.cod)
loses TokenReader and the reader entry. Its interface loses the selection
and all three names. [Binders](../../compiler/grammar/binders/Binders.cod)
loses TokenReader and the reader, heads, types and knowhow entries.
Its entry loses the selection and all four names.
Caps loses TokenReader and the reader, heads, types, targets, signatures,
qualifications and binders entries.
[Callables](../../compiler/grammar/heads/callables/Callables.cod)
loses TokenReader and the heads entry. Its own entry loses
the selection. Each publication mark lacks a binding.
[Bindings](../../compiler/grammar/heads/bindings/Bindings.cod) loses
TokenReader and the heads and callables entries. Its interface loses
the selection. All its publication marks lack a binding.
[Publication](../../compiler/grammar/heads/publication/Publication.cod)
loses TokenReader, Families, heads, callables and bindings. Its entry
loses the selection and all twelve names.
Selections loses TokenReader, Families, reader, bindings and publication.
The grammar entry loses its reader forwarding and cannot select or
publish the operations from Caps and Selections. Its separate selection
from [Progress](../../compiler/grammar/Progress.cod) still succeeds.
Revision needs both Parser and the grammar entry. Its single file-top
report follows the shorter route through Parser to TokenReader. Project
reaches Revision through Files first, then selects Revision directly.
It retains the direct route. The full read reports three private uses
and one path in each of 36 dependents. Then a single definition error
at Parsing.cod:33:10 points back to all three sites in TokenReader.
The 40 reports include a session conflict on a valid provider. Each entry read counts
only its own findings on the retained revision. The damaged TokenReader
has three. Selections and Parser each have one. Restoring
`@reject` repairs all paths and keeps the aliases and inheritance. See CoD v0.8.8
[Cap identity across modules](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#cap-identity-across-modules)
and [Selecting cap members](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-cap-members).

After all nine reads finish, [fixture_routines](Results.cod) walks
each revision's line starts and routine chain together, newest tree
first. For this fixture, routine headers start in column one with
`func `, `proc `, `functor ` or `Cap::functor `, optionally preceded by `export `. The name abuts
the opening parenthesis. A multiline body ends at its first column-one
closing brace. A one-line body can close on the same line as its opening
brace. These conventions apply to the Parser, Selections, TokenReader, Formation, Discovery and Spelling fixtures in this client.

The observer checks each header start including any `export`, both name
endpoints, the cap, separator and keyword of [the stateless rule](../../compiler/Inventory.md#call-a-stateless-rule),
result and body bounds, and the end of the chain. Intervening
declarations such as `Outline` have separate extents. Inserting or renaming
a private helper needs no matching name list. The explicit expectations
cover the selected names and paths for `Parsing` and `offset`, the parent
of `Grammar`, the `cursor` rule and its return, and the first condition in
`member_list`. The original condition reads `r.run.state.offset`. Both edited
trees must call `cursor()` there in Selections. The checks also cover
the `comma_list` signature in Parser, the grouped body and changed symbol in `fail_at`, and the span
saved before `advance` in `take`. Moving a reported error still changes its
expected site.
This is a syntax and formation check. The native reader is still built
with the Lean seed.

## Read the run and retained revision constructors

The installed pcl entry also selects the
[DiagnosticBundle](../../bundled/pcl/DiagnosticBundles.cod) and
[ParseRun](../../bundled/pcl/Run.cod) declarations.
[Revision.cod](../../compiler/Revision.cod) reaches the parser through
the same graph and shares the entry with SourcePosition and Parser.
The [module progress installation](../../design/Parsing.md#keep-progress-for-one-module)
surrounds the read through publication. Its `parse_source` receives
each linked request during collection. Once the parser returns the
saved chains, it forms the world and groups those chains. It shares diagnostic scratch with
the default check, leaving a pending syntax failure intact. The
[observer](Read.cod) checks this input and the request callback on
`parse_source`, and the callback on `supply`. It reads the unchanged
Run and DiagnosticBundles children as entries in the streams project
to retain those trees separately.

The `region ParseRun` declaration has two roots and a separate
publication mark. The SyntaxTree declaration itself publishes the
single-root schema. The observer checks the root fields, owned result
heads, `width -> ptr_bits` and the complete initializers including their
nested writes. The two reads have independent lifetimes.

The reader keeps the `own region :` span separate from the schema name.
On a braced region construction, written option parentheses have their
own extent and ordered entries. Each carries the expression, arrow and
label. An omitted list has no such node. The root writes follow in their
own list. Label and width checks and actual acquisition belong to later stages. See CoD v0.8.5
[Region construction options](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#region-construction-options)
and [Root access and owner roles](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Regions.md#root-access-and-owner-roles).

## Follow file reads into the shared library

The [observer](Read.cod) reads [Files.cod](../../compiler/Files.cod)
through the installed pcl entry and the shared
[Input.cod](../../bundled/os/file/Input.cod). A separate request uses
Input as its entry alongside its relative Storage child. This keeps both
trees available without exposing a dependency's private world.

The Input tree keeps the handle type, its zero-input constructor, four
bodyless C procedures and both CoD wrappers. The observer checks the
written linkage and parameter lists, handle loans, acquisitions and
simple `throws IOException` clauses. The production reader supplies all
22 public names from CoD v0.11.0 [Standard exceptions and output](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#standard-exceptions-and-output)
as distinct builtin types. The string entry selects `Error` for
`Utf8WriteError`. The [relay](#forward-a-caught-failure) selects
`NullPointerException`. Neither selection opens a dependency file.

Formation attaches the private constructor only to the matching local
handle after collecting type heads. Its name is scoped under that type.
The handle declaration alone contributes no constructor. See CoD v0.8.5
[Native handles](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/NativeInterop.md#native-handles),
[Declarations and scalar results](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/NativeInterop.md#declarations-and-scalar-results)
and [Stable UUID derivation](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#stable-uuid-derivation).
Other native functions, public constructors and constructors with
arguments remain unsupported. Checking loan, cleanup and exception
obligations and preparing native calls are separate from this read.

### Read an initialization destination

[LinkTarget.cod](types/LinkTarget.cod) keeps the signature and first
write from the v0.11.0 [handwritten transfer](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/GraphTransfer.md#tying-a-required-cycle).
It isolates the reader from the unavailable session and the later
construction group. It does not initialize a complete cyclic list.

In `init dst:Link in D` the reader keeps the `init` keyword, name,
type and owner. It leaves the mode absent. Writing `init ref dst`
adds an ordinary `ref` site. Neither spelling has a caller-slot
marker. Under [Init destinations and declared place aliasing](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ConstructionAndAcquisition.md#init-destinations-and-declared-place-aliasing)
the duty concerns the original target. In `init ref var dst` the
written `var` identifies the slot. Compare the nullable slot in
`clear` and the direct text place below.

The declaration probe must see the first formal of `export proc proc`.
The second parameter `init:UInt64` is an ordinary input. A colon
also ends the name in `init ref var:Link in D`, where the parameter
is called `var`. The observer reads these sites from the returned
signature. Checking which writes satisfy each obligation is separate.

### Reserve the slots of a reference group

In [LinkTarget.cod](types/LinkTarget.cod), `connect` keeps the
miss arm's `ref fresh:Link, {` and the four following statements.
The comma commits the typed slot to the group. In contrast,
`ref fresh:Link = child` binds a reference and `ref fresh:Link ->`
can start a case arm. A [standalone slot](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/DomainLanguageDesign.md#sum-object-construction-and-reference-storage)
can end at the type without an initializer.

[CreateNode.cod](types/CreateNode.cod) takes the v0.11.0
[caller of create](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ConstructionAndAcquisition.md#L221-L231)
with `UInt64` and [current literal spellings](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/NumericLiterals.md#L28).
In `ref node:Node in arena; create(node);` the first statement
declares a slot with no reference identity. The reader retains its
name, target type and owner with no value expression. A written
`= current` supplies an initializer. In the [prepared](prepare.sh)
`UnfinishedNode.cod`, `= ;` keeps a missing initializer at 9:26 and
the same following call. The read fails. Checking what the call
establishes through `init ref var n` is separate.

[AdjacentNode.cod](prepare.sh) places the call on the same line and
removes the first semicolon. Under v0.11.0 [Source § Delimiters and literals](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#delimiters-and-literals),
the target still includes `in arena`. After that type a comma starts
the group and `=` introduces a binding initializer. Otherwise the
enclosing list reads the next item. Thus in
`ref node:Node in arena node = make Node in arena` the second
`node` begins a separate assignment. An immediate `<-` cannot
initialize the slot and fails at the next expression. Directly
among case heads, `ref node:Node;` still reports a missing arm arrow.

In `fresh = make Link in D`
the right side ends at `D`. The symbol in `@transfer.register(child, fresh)`
starts the next statement. The recursive transfer and final assignment
follow in that order. No statement separator or line break is needed
before the symbol. This isolated routine exercises syntax only.

[LinkGraph.cod](types/LinkGraph.cod) reads the complete v0.11.0
[cycle example](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/GraphTransfer.md#tying-a-required-cycle)
through the installed catalog. Its explicit selection of the
[intrinsic session](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#transfer-session-access)
now succeeds. The installed builtin reading of `cod/lang/__modu__.cod`
(`ReadBundled` then `LanguageCatalog`) contributes the public variable
symbol `@transfer`. It has no default mark. A written
declaration of the same name collides during formation. A failed catalog
publishes nothing. [MissingLink.cod](prepare.sh) adds an empty argument
at 12:42 in the registration and a separate empty initializer at 19:14.
Both findings survive.

The reader compares the builtin package, catalog file and original
lookup spelling through renames. For [stable UUID derivation](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#stable-uuid-derivation)
the original identifier is `transfer` without the marker. That derivation,
checking `lookup` and `register`, and enforcing that only the checked
transfer entry supplies the session remain separate work.

The same installed catalog publishes the nominal `SourceLocation` and
the callable family `source_location` for CoD v0.11.0 [Source locations](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#source-locations).
[ReportSite.cod](types/ReportSite.cod) takes the helper from
[Source locations in helpers](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ModuleWorlds.md#source-locations-in-helpers).
It selects both names for the caller-context default.
[Inference.cod](types/Inference.cod) selects only the renamed helper
and the equality operator. It omits the argument and explicitly
requests its default. [ForwardSite.cod](prepare.sh) supplies a value
through a renamed intrinsic selected both directly and through a
forwarder. The reader forms those selections. These inputs do not
check the helper’s body, evaluate a default or assign a position
to the [compiler's log](../../design/Diagnostics.md#which-source-location).

The two reservations in `reserve` adapt the opening of v0.11.0
[In-place construction in a ref group](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ConstructionAndAcquisition.md#in-place-construction-in-a-ref-group)
with an explicit owner on each target. Each slot retains its name,
colon, target and comma. The opening brace starts the shared body.
Deleting the second comma before that brace leaves a zero-width
comma site and a finding. The example stops before the initializing
calls. Both reservations together establish no evidence of readiness.

[Peer.cod](types/Peer.cod) reads the constructor from the same example
with current `UInt64` and literal spellings. Its second input records
`not`, `init`, `ref` and `peer` separately. In `not init ref var:Node in O`
the name is `var`. Compare `init ref var n:Node in O`, which names a
caller slot. The peer supplies an established identity. Its formal
confers neither permission to read the payload nor a duty to initialize
it. The observer checks the written contract and the edge assignment.
The same file now includes both reservations and the two in-place
constructions. The [observer](Results.cod) reads the destination `a`
in `init a(1:UInt64, b)` and `b` in `init b(2:UInt64, a)`. Inserting
a comma between the first two arguments gives a missing input at
13:21 in [MissingPeerInput.cod](prepare.sh). Both calls and an
independent missing initializer at 16:14 remain in the returned tree.

[AdjacentPeer.cod](prepare.sh) joins both reservations and the first
construction on one line, removing the two intervening semicolons.
The same observer checks all four statements in order. Under v0.11.0
[Source § Delimiters and literals](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#delimiters-and-literals)
a line break has no role in that decision. After `make Link in graph`
a named manager such as `by self.reuser` extends the placement, while
`by()` can start a separate call. A following `is` can continue an
identity comparison.

Use `Statement.kind` to interpret the `init` marker and argument sites.
`InPlaceConstruction` names a reserved destination in `binding`.
`DirectInstallation` selects a symbol as in `effect init @pair(3, 7)`
and also allows a block. Only the former starts at the marker itself.
`init(a, b)` is an ordinary call. Reading these sites establishes no
authority to install a symbol, matching constructor or payload readiness.

At a selection boundary `log as init a(x)` still selects the alias
before a call of `a`. A terminator after the alias allows a subsequent
`init a(x)` statement.

[WordPeer.cod](prepare.sh) renames the first slot to `and`. The returned
group contains `init and(1:UInt64, b)` and then `init b(2:UInt64, and)`.
At a statement start, `and`, `or` and `is` could also continue the name
`init`. Under CoD v0.11.0 [Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#comma-separated-lists)
an empty pair or an outer comma rules out a grouped operand. Thus
`init and()` and `init and(x,)` take constructor inputs. A following
`=>` keeps the callback as the right operand, even after a comment.
The [callable head reader](../../compiler/grammar/heads/callables/Callables.cod)
looks through the matching pair on scratch. A comma in `f(x,y)`
inside `init or(f(x,y))` belongs to the inner call.

[RequestedKey.cod](types/RequestedKey.cod) declares a default for
`k`. The first constructor `init and(-> k)` requests it. The request
starts at the arrow and ends with the name. In `init is(2:UInt64 -> k,)`
the comma identifies the list and the supplied value ends before the
arrow. The observer checks the default and both deliveries. The reader
does not evaluate a default. See CoD v0.11.0
[Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults).

A single possible operand retains the infix reading in `init and(b)`
and `init is(b) <- value`. A leading request cannot supply a grouped
value. An arrow after a name can occur in an
[owner projection](../../design/Parsing.md#an-owner-projection-or-a-labelled-argument).
The reader still stops at the arrow in `init is(cb -> state)`.
An unmatched pair also lacks the evidence used here.

[NotPeer.cod](prepare.sh) renames the first slot to `not`. In
`init b(2:UInt64, not)`, the second argument is the peer's name.
The argument reader also keeps that name before a comma or a delivery
arrow, as in `f(not -> k)`. In `f(not(x) -> k)` the value is a
negation with a grouped operand. A [reference identity comparison](#recognize-a-saved-diagnosis)
has a separate probe for the second word of `is not`. See CoD v0.11.0
[Delimiters and literals](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#delimiters-and-literals).

In [UnclosedPeer.cod](prepare.sh) the first invocation ends in
`init a(f(;`. Both lists end at the semicolon with missing `)` at
13:14. The semicolon ends the statement. Its sibling `init b` survives,
followed by the independent initializer finding at 16:14. The same
rule applies to `effect init @checkpoint(f(;`. The [observer](Results.cod)
compares the last argument end with the list end. In `init a(f();`
they coincide, so the final written `)` belongs to `f`. In `init a(f());`
the list extends past the last argument. Only the second list has a
written close of its own.

A direct list and a nested ordinary call can also end at a block close
or the [closing delimiter of a quoted block](#keep-the-quoted-bounds-guards).
[An unfinished delivery](#keep-the-supplied-value-and-arrow) can leave
both its label and the list close at that boundary.

[Preparation](prepare.sh) also removes the first target and the
second owner. The [readback](Read.cod) of `MissingSlots.cod` keeps
the two comma sites at 2:11 and 2:23, both reservations and the
independent initializer at 6:18. In a local reference annotation
`throws`, `throwing` and `from` can name the target after `const`
even when the owner is missing. Compare `ref a:const in , {`,
where `in` names the type. In `ref a:const in in , {` the reader
still takes the last `in` as the owner and diagnoses the forbidden
type name `const`. These are observations of the written forms.

### Read a path component and its rejection

[PathClient.cod](types/PathClient.cod) selects the public functions, types
and members of the installed [PathComponents.cod](../../bundled/os/path/PathComponents.cod).
A second read retains the four routines, including the private `(<-)`
family. Under CoD v0.8.6 [Transfer § Selecting the operation](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Transfer.md#selecting-the-operation)
the declaration has ordinary family visibility. [Source § Standard
operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#standard-operator-vocabulary)
fixes right grouping at 100. The family contributes no rank.
The first parameter retains the three sites in `init val var` on the
direct place. The body assigns `make String(input) in D` with `=`.

[Preparation](prepare.sh) also reads the same inputs, owner clause
and body under `export func func(...)`. The first input begins
`init val var out:`, so the second `func` names the exported routine.
Reading the first `func` as a standalone publication would leave a
spurious receiver starting with `(init`. A genuine receiver after
`export func` still starts a separate declaration. See CoD v0.8.8
[Publication prefixes and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#publication-prefixes-and-module-defaults).

Under [Calls § Exception construction and propagation](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Calls.md#exception-construction-and-propagation)
the reader keeps `throw`, the exception name and its three executable
field writes in source order. The observer also checks the independent
`⊥` result and checked departure. Removing the private operator selection
gives eight missing `==` sites and one missing `<` site. Clients must
select their own comparison families.

In the [prepared adapter](prepare.sh), changing that one declaration
to `default export func (<-)` lets a client omit the selector and then
publish `(<-)`. The mark selects the family without changing the fixed
rank. In `copy_spelling`, the explicit call `(<-)(out, input)` keeps
the operator's parentheses and its inner token separately, even with
a comment before the arrow. The [observer](Read.cod) checks both
arguments in order after the read. See CoD v0.11.0 [Publication prefixes and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#publication-prefixes-and-module-defaults)
and [Selecting the operation](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Transfer.md#selecting-the-operation).

The same adapter adds a transfer for `PathText` by importing the
published family. `Both.cod` selects the result and the original
together. Both reach the family defined in `Published.cod`. Changing
only `import` to `using` leaves the name visible but denies the new
overload at `Denied.cod:3:14`. See CoD v0.11.0
[Visibility and family identity](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#visibility-and-family-identity).

In `Reported.cod`, `copy_and_emit` writes `out <+> input` before calling
`emit(out)`. The spelling comes both from `Forward.cod` and directly
from the published transfer. The [observer](Read.cod) reads the binary
operation and the following call after the parse. Under CoD v0.11.0
[Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#standard-operator-vocabulary)
and [Visibility and family identity](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#visibility-and-family-identity),
the selected alias groups right at 100. The original transfer spelling
keeps its fixed rank even in a world without this selection.

In `Unfinished.cod`, removing the source at `out <+> ;` leaves an
operand gap at the semicolon. The [read](Read.cod) still reports the
broken initializer after `emit(out)`. After the run, the visitor sees
the operator with its missing right operand, the complete call and the
initializer gap in order. A missing source after the separate statement
marker in `out <- ;` keeps its [own role](#keep-a-transfer-after-a-missing-source).
See CoD v0.11.0 [Delimiters and literals](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#delimiters-and-literals).

This slice also covers direct selection of `(<-)`, a separate publication
mark and the braced throw without a cause. Other exception operands,
checking and overload resolution for transfer remain open. [Graph policy declarations](#retain-a-borrowed-region-field) have separate
syntax coverage.

### Add the path diagnostic to a selected product

[PathViews.cod](types/PathViews.cod) selects the same exception from
[PathComponents.cod](../../bundled/os/path/PathComponents.cod) and
[the diagnostics adapter](../../bundled/os/path/diagnostics/__modu__.cod).
The product retains its written `<: Exception`. The adapter imports
the product, selects `DiagnosticRenderable` through `string` and adds
that parent to the product's view. A separate read retains the adapter's
declaration and the body of the readonly `.emitRepr()`. The adapter
selects `(==)` privately for its two comparisons.

The first contribution reaches earlier aliases in this world, and a later
selection of the original sees the same list. A re-export under just one
alias carries the combined view. The source world stays unchanged. Parent
keys include the original package, filename, name and any supported
argument. An import grant stays on the spelling that received it.

In the [prepared adapter edit](prepare.sh), ask the same import for
`InvalidPathComponentReason { EmptyComponen }` and remove the initializer
of `reason` in `emitRepr`. The author needs the missing enum member
at 1:96 and the missing initializer at 11:19. The refused import already
explains why the exception cannot be exported, extended or used to
declare the method. Repair just the spelling to `EmptyComponent`. Only
11:19 remains.

In the other edit, leave both mistakes in place and write
`DiagnosticRenderabl` as the parent. The separate selection from
`string` still provides `DiagnosticRenderable`. The reader can report
the typo at 7:39 between the two earlier findings. It checks the parent
independently and adds a conformance only when both names resolve
and the product has the required extension grant.

The [receiving world](../../design/CoDIR.md#commit-the-selected-group-together)
retains this evidence for the imported plain product at its receiving
spelling. It cannot confer an extension right. In particular, a real
`using` binding still gets its own refusal, and a local synonym retains
its own checks. See CoD v0.10.0 Modules,
[A type in the receiving module world](https://github.com/e-wrks/cod-lang/blob/v0.10.0/spec/Modules.md#a-type-in-the-receiving-module-world).

Here the product is imported. Its [defining file](#keep-constructor-labels-separate-from-arm-names)
can also contribute a plain abstract parent. Ordering multiple inherited
parents, identifying methods and checking the implementation remain
open. See CoD v0.8.6
[Standard path diagnostic](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/Paths.md#standard-path-diagnostic),
[Named library capabilities](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Storage.md#named-library-capabilities)
and [A type in the receiving module world](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#a-type-in-the-receiving-module-world).

### Read a native handle constructor with a checked departure

[PathProbe.cod](types/PathProbe.cod) selects the installed
[PathPrimitives.cod](../../bundled/os/path/PathPrimitives.cod) and
renames the exception root. A separate read keeps all eleven native
procedure signatures and the private HostPathLookup constructor.
The observer checks the written `<: Exception` on HostPathLookupFailure,
the empty input list, the empty result span and the two sites in
`throws HostPathLookupFailure`. Constructors with and without the
clause occupy the same slot on a local handle.

This path covers the single written throws name. Classification,
propagation and execution remain open. See CoD v0.8.6
[Native handles](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/NativeInterop.md#native-handles)
and [Exception construction and propagation](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Calls.md#exception-construction-and-propagation).

## Read the project driver

The [integrated comparison](../../compiler/Inventory.md#cost-on-fixed-inputs) measures the original, damaged and repaired reads.
On [3bd04c3](../../compiler/Inventory.md#what-survives-an-edit),
[Project.cod](../../compiler/Project.cod) reached 81 files, including 49
compiler files. Reading [Read.cod](Read.cod) as a project also
exercises the namespace entry. The clean read expects no findings. It obtains `render_diagnostic` from the installed
[pcl entry](../../bundled/pcl/__modu__.cod). Removing just that
publication in a disposable copy leaves the definition in its child
but fails the selection at `compiler/Project.cod:9:79`.

This graph reaches 24 pcl files, including the entry. The separate
[Rules](../../bundled/pcl/Rules.cod) child is outside these selections.
The eight other dependencies are the operator catalog, both files in
`bytes`, path and file storage, Input, Builder and Output. Each dependency
has its own parser. Selection uses copied publication facts. For diagnostics,
[the caller](../../compiler/Project.cod) also keeps one text and line index
for each reached file, including the failed TokenReader. After repair the
observer follows all three denied uses back to the one reached Parsing text.
From the [retained child revision](../../design/CompilerState.md#keep-full-syntax-for-each-project-read)
the same visitor that checks a standalone TokenReader now reads
`fail_at` and `take` in all three graphs. It distinguishes the original
`Parsing::@reject`, edited `not::@active` and repaired `not::@reject`.

The client repeats the entry read after the [TokenReader edit](#read-the-compilers-parser)
and its repair. Three private-member findings precede the failed
requests in Families, the reader and grammar files, Parser, Revision,
Files and Project. Project reaches Revision both
directly and through Files. Both paths see the failure and the three
original diagnostics appear once. The client then compares all three
retained entry trees. The [reader inventory](../../compiler/Inventory.md)
records source sizes, time, peak memory and the limits of these reads.

After reading the other file clients, the [observer](Read.cod) checks
all thirteen project routines and the body of `analyze`. The local
`own region run:ParseRun` retains its binding and initializer. The
`(query) =>` argument is inside the `read_module` list. The
`(error) =>` supplier belongs to the completed `reports.visit()` call.
Both keep their own parameter and arrow spans and their written block.
The following case remains a separate statement.

In a second copy, remove the initializers for `run` and `rendered` and
leave the two semicolons in place. The read fails at 105:32 and 109:21.
The retained tree keeps both zero-width initializer sites, the region
type, the two suppliers and the following case after the clean read.

A trailing supplier may have an empty or nonempty header before its
arrow. A nonempty list permits [one trailing comma](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#comma-separated-lists).
Without the arrow, another pair of parentheses remains a postfix call.
See CoD v0.8.5 [Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#standard-operator-vocabulary)
and [Region construction options](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#region-construction-options).
This observation covers grouping and written ownership. It leaves
invocation and lifetime checking to later consumers.

## Whose throws clause is it?

[RetryOnce](writers/RetryOnce.cod) starts with the CoD v0.11.0
[retry example](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/CallableStorageAndHereAccess.md#single-brace-bodies-for-a-here-callable).
Both clauses name `RetryableException`. Keeping just the outer one
could still print the right spelling twice. The [observer](Results.cod#L449-L475)
requires the inner type to end within its own input list and before
the next parameter. It checks the [outer clause](Results.cod#L615-L635)
after the routine result. A second pair uses distinct names and a
readonly reference result. The nested case keeps an owner named
`throws`. These checks inspect syntax after the parse run ends.

In [CheckedDelivery](writers/CheckedDelivery.cod) the callback returns
a Boolean and can fail independently of the receiver's flush. Delete
just its exception name before `)` or a trailing comma. The [reader
client](Read.cod#L2819-L2835) expects missing type names at 5:47 and
10:38, two intact outer clauses and the independent bad initializer at
13:40. The damaged read fails. The repaired file reads cleanly.

The [production grammar](../../compiler/grammar/signatures/Parameters.cod#L79-L118)
uses the same named clause as a routine. At a formal delimiter it
registers the missing type without advancing past that delimiter.
The cap member reader continues to retain its own result form. These
checks leave [callback execution](../../compiler/Inventory.md#what-still-fails-when-building-the-reader)
to the seed and subsequent compiler stages. See CoD v0.11.0
[direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#direct-lexical-access)
and [checked departures](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#incoming-bindings-and-checked-departures).

## Locate the bindings in callback headers

The [control observer](Returns.cod) follows the calls in four unchanged
files through the installed library. Each `c` gives the zero-based
argument position. Between the offsets of the opening parenthesis and
the end of the closing parenthesis, each `:first-past` gives a binding's
half-open byte range. The arrow and the block have separate sites.
A trailing supplier has no argument index.

* In [Group](../groups/Group.cod), two nested full scopes enclose
  `grouped`. Its first callback binds `child`, `first`, `past` and
  `result` in that order. The list occupies [1734, 1762).
* [Recursive](../expressions/Recursive.cod) binds `slot` and `exit`
  inside a condition. [Iterative](../expressions/Iterative.cod) binds
  `at` and `draft` in the first argument to `build_terms`.
* [Parse](../runs/Parse.cod) supplies `finding` after `visit()`, then
  uses two distinct two-name headers in the call to `run_in`.

[CallbackGaps](types/CallbackGaps.cod) has an inline header at [38,42)
and a trailing one at [88,94) after `where [Item]`. The missing names
occupy [39,39) and [91,91). The [visitor](../syntax/Infix.cod) checks
the comma at each insertion, the remaining names, both arrows and
both bodies. [Read](Read.cod) checks that both findings precede the
later initializer error and that the final return survives. A single
trailing comma still adds no binding. See CoD v0.8.8 Source
[Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists).

Only bare binding names are covered. The reader can distinguish
`f()(x,)` from `f()(x,) => { use(x) }` without grouping the body or
looking up a call signature. A grouped name or a nested call in the
header fails at the offending expression. Matching these bindings
against formal inputs belongs to checking. See CoD v0.8.5
[Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#direct-lexical-access).

## Distinguish the return from the scope it invokes

In [Setting](../results/Setting.cod), the two arms of `feature` and
the continuation in `assignment` each contain `return {{ … value }}`.
The [observer](Returns.cod) finds the three written returns at bytes
1031, 1177 and 1823. Each operand is an immediate invocation with its
own full scope. The last items are name expressions at [1134, 1139),
[1279, 1284) and [1916, 1921). A terminating semicolon belongs to
the statement span. It leaves the expression span unchanged.

The final statement distinguishes a possible normal tail from an
explicit return, a declaration or a deferred block. A final call
keeps its arguments. In `visit() {{ x }}:void` the discard applies
to the call with its supplier. In `{{ x }}:void` it applies directly
to the immediate invocation. Result inference, transfer of control
and cleanup belong to later stages. See CoD v0.8.5
[Callable result inference](https://github.com/e-wrks/cod-lang/blob/v0.8.5/design/CallableResultInference.md#L152-L156)
and [Normal tails in a void context](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context).

One remaining opening-brace limit is `return { {{ v }} -> x }`. The
reader stops at the third brace. A grouped first operand or an
immediate invocation after a preceding field is supported. Double-brace
receipt syntax remains separate.

## Read the stored frame actions

The [frame reader](../actions/Frame.cod) selects `Parsing`
from the installed pcl entry. After the read session closes,
[frame_source](Read.cod) checks the five data and region declarations
and eleven routines. It checks the owned `frame_length` rule, including
its `ByteLength` parameter and result and the call to `byte_count`.
The payload reader receives that length and compares it with `span.byte_length`. The two `(())` names
stay on `Fixed` and `Body`. They contribute no free operator or infix rank.

The action inputs and stored fields retain a nullary or unary
signature, the cap spelling and the owner. The two fields of
`Readers[owner G]` both use G. An owner binder cannot supply a type
parameter for a type application. In `Readers[owner]` the
single word instead names a type parameter.

In `prepare`, the tree for `action length in G = frame_length $ settings.limit`
keeps the member selection inside the right operand. The other factory
retains the explicit `Parsing::action length = make Fixed in G …`.
Both keep `Parsing::action body = …`. The observer checks the direct return of
`make Readers in G` with `first = length` followed by `next = body`.
Formation resolves the cap at the complete local declaration. Qualified
symbols require member lookup. A call written `T::action()` instead
asks for a named operation on a knowhow head. Packs, throwing contracts,
invocation and checking remain open for these action bindings.
See CoD v0.8.6 [Cap-qualified local actions](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#cap-qualified-local-actions),
[Asserting and forwarding a cap](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Calls.md#asserting-and-forwarding-a-cap)
and [Stored fields](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Storage.md#stored-fields).

[CursorQualifier.cod](writers/CursorQualifier.cod) selects ByteOffset
as Cursor through the bytes entry. Both the local action and the
qualified symbol need a cap. Each report points to Cursor and names
the definition in bundled/bytes/Storage.cod. An unknown qualifier
has no such origin to report. See CoD v0.8.8
[Declaration identities](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#declaration-identities).

## Group a default in the declaring world

[Adjust.cod](types/Adjust.cod) declares two defaults. The caller supplies
the first and last values and [requests the middle default](../syntax/README.md#visit-the-operands-around-a-default-request).

```cod
func adjust(value:UInt64, scale:UInt64 { 2 }, bias:UInt64 { 0 }) -> UInt64 {
    return value * scale + bias
}

proc adjusted(bias:UInt64 { 2 ⊗ 3 + 4 }) -> UInt64 {
    return adjust(5, -> scale, bias -> bias)
}
```

The default on `adjusted` uses an operator declared later in the file.
[prepare.sh](prepare.sh) changes only its rank in a second copy.
[Read.cod](Read.cod) keeps both results alive. The first default tree
groups as `2 ⊗ (3 + 4)` at rank 1400. The second groups as `(2 ⊗ 3) + 4`
at rank 1600. The selected `+` has rank 1500 in both worlds.

[Results.cod](Results.cod) checks both brace bytes in
`Parameter.default_value.braces` and visits the interior expression
separately. Its chains and qualified uses belong to the enclosing routine.
The single braces give the expression no extra lexical scope.

The reader accepts defaults on unmarked `name:T` and
[`name:const T in O`](#keep-the-owner-on-a-readonly-default) in an ordinary
named `func` or `proc`. It declines defaults on marked inputs, variadic
formals, applications and function types, in nested signatures and on
constructors. The `of` after a function header settles the constructor case.

## Locate a return in a caller default

[Caller.cod](types/Caller.cod) uses a symbol and an ordinary name in two
separate defaults.

```cod
proc next(n:UInt64 {{ return @step; }}) -> UInt64 { return n + 1 }

func local(n:UInt64 { # caller 界
    { return { amount } } # close
}) -> UInt64 { return n }

func use(amount:UInt64) -> UInt64 { return local() }
```

[CoD v0.11.0 Calls § Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults)
gives a requested caller default its own niladic invocation.
Its return is local to that invocation. An ordinary free name such as
`amount` uses the caller’s live slots. The symbol `@step` keeps its
defining identity and reads its active binding at use.

A second opening brace after trivia marks this form. In
`{ ({{ return x; }}) }` the parenthesis starts an expression in a
definition-context default. [Results.cod](Results.cod) uses the
`FormalDefault.caller` edge to distinguish these cases. The outer span
covers the whole default. On a caller default the edge retains the
inner brace pair, the `return` keyword and the optional semicolon.
In either case `value` points directly to the expression.
In `local` that expression is the [group](../syntax/Infix.cod) `{ amount }`.
The braces around `return` belong to the invocation. The
[project comparisons](../../compiler/Inventory.md#groups-in-caller-defaults) also
exercise the optional terminator and an omitted operand.

The current caller form requires a single explicit return with one
expression on the same two forms of parameter. Missing return keywords,
extra statements and incomplete closes stop this reader. Neither
`return.x` nor `return::f()` starts a return statement. Binding names,
choosing an overload and evaluating defaults remain separate.

## Keep the owner on a readonly default

[Reading.cod](types/Reading.cod) uses one owner `O` for both inputs
to each function. The definition-context default names `first`. The
caller-context one returns `other`. [TwoReadings.cod](types/TwoReadings.cod)
selects `Reading as Sample` and writes the same owner `C` on its two inputs.
It omits the second argument of `baseline` and requests `-> sample` on
`selected`.

[Read.cod](Read.cod) reads the provider and the client through the file
API. [Results.cod](Results.cod) visits the readonly qualifier, target name
and owner at their own byte sites before rendering the default. This
checks syntax and grouping. Checking borrow authority or owner equality
and evaluating the requested defaults remain separate.

The [v0.8.8 report helper](https://github.com/e-wrks/cod-lang/blob/v0.8.8/design/ModuleWorlds.md#source-locations-in-helpers)
uses `site:const SourceLocation in static {{ return source_location() }}`.
The reader retains the routine and reaches EOF. The actual
[`cod/lang` entry](../../bundled/cod/lang/__modu__.cod) still lacks both
`SourceLocation` and `source_location`. Selecting them gives two
publication findings with either default or without one. The
[released intrinsic](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/BuiltinModules.md#source-locations)
returns `ref const SourceLocation in static`. These reads establish
neither its defining identity nor which source location it delivers.

## Keep an empty default in the signature

[EmptyDefault.cod](types/EmptyDefault.cod) contains four damaged defaults.
Each finding covers one unexpected delimiter. The missing node has zero
width at that byte. The formal reader still consumes the delimiter and
keeps both the following parameter and the routine body.

| Default | Missing node | Unexpected byte | Expected |
| --- | --- | --- | --- |
| `{ }` | `MissingDefault` | `}` | default expression |
| `{{ return; }}` | `MissingDefault` | `;` | return value |
| `{ value + }` | `MissingOperand` after `+` | `}` | operand |
| `{{ return }}` | `MissingDefault` | inner `}` | return value |

The semicolon can terminate a caller's return. It cannot end a
definition-context expression. A bare return elsewhere retains its
ordinary meaning. [Read.cod](Read.cod) checks all four findings and
the later initializer error, then observes the retained trees after
three other reads. The damaged file cannot publish `adjust`.

## Keep the action owner before an operation binder

[ActionTerms](types/ActionTerms.cod) omits the first term of
`throwing` on the result of `(>>=)`. The following `in O` still names
the owner. Looking past O must recognize a complete `forall [` just
as it recognizes `∀[`. Otherwise the reader takes `in` for the term,
stops at O and loses the later initializer finding.

In the next operation, `join`, the incoming term and owner are both
absent. The written `in` locates the term gap and `∀` locates the owner
gap. The observer checks all four findings, both operations, their
binders and the later return.
In `throwing in in O`, the first `in` really does name a term.
See CoD v0.8.8
[Generic clause introducers](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#generic-clause-introducers).

## Locate a missing action owner

[ActionOwners](types/ActionOwners.cod) omits two names after written
`in` clauses. The first belongs to the nested action. Its comma still
separates that input from `R...`. The outer action retains its own O.
The second gap is on the right parenthesis of the formal list.

The signature reader takes its boundary from its caller. A field ends
at a comma or closing brace, a formal at a comma or closing parenthesis.
A nested input can end at a comma or the complete outer arrow, a
nested output at the outer closing bracket. An operation result can
leave a quantifier followed by `[` for the operation. In
`in forall ∀[owner forall]`, the first `forall` names the owner.
A missing `in` still stops the rule. See CoD v0.8.8
[Capability contracts for actions](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#capability-contracts-for-actions)
and [Generic clause introducers](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#generic-clause-introducers).

## Locate a missing action input

[ActionInputs](types/ActionInputs.cod) keeps two empty type sites
on either side of a written `ref T in O`, then the final pack,
the independent output gap and the next formal. Each missing input
ends at its comma without taking the separator from the enclosing list.

In `[-> A]` the input list is empty. In `[, -> A]` the comma
locates one missing input. In `[T, -> A]` the single trailing
comma adds no position. The existing pack rule still requires
the exact arrow after `R...` and its optional comma.
See CoD v0.8.8 [Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists).

## Retain a nested action result gap

[ActionResult](types/ActionResult.cod) uses the target and value
parameters of [the binding operators](../../bundled/monad/__modu__.cod).
The inner action has lost its output `I`. Its closing bracket
locates the gap. The inner `throwing XI from FI in O`, the pack
`R...`, the enclosing output `A` and its own summary still follow.
The initializer in the next routine has its own error.

The same reader handles stored actions and operation results.
When an action returns another action, the outer `action` remains
the written result word even when the nested result is missing.
This recovery requires the exact arrow and closing bracket.
It makes no decision about admissible capabilities or invocation.
See CoD v0.8.8 [Capability contracts for actions](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#capability-contracts-for-actions)
and [Binding one argument](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Monad.md#binding-one-argument).

## Read an action parameter with a local contract

[Apply.cod](types/Apply.cod) is the `apply` procedure from
[CoD v0.8.6 Source](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#view-and-argument-contract-binders).
The retained tree places `∃[arg P, A -> P]` on the second action input.
It preserves the arrow and both names in the requirement, the cap
parameter `M`, the result contracts `A` and `B` and the owner `G`.
The body contains one call to `x` in `view a:A := x()` and a return
of `k(a)`.

[ArgumentScope.cod](types/ArgumentScope.cod) uses the shorter prefix
and calls its argument contract `val`. This spelling is available in
the input of `k`. The next action has no such binder. Its `val` is
reported at the type position.

The [prepared edit](prepare.sh) compares three receptions in the same
body. In `view a: := x()` the colon commits to an annotation. Its
missing name has an empty span at `:=` and the call stays in place.
In `view b: := ;` the missing name and missing initializer produce
separate findings at `:=` and `;`. In `view c := x()` the annotation
is absent. The routine keeps its final `return k(a)` and the edited
read fails.

The bare `A` in `view a:A := x()` names a view result parameter. See
CoD v0.8.8 [Lexical record results](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/ResultsAndCleanup.md#lexical-record-results).
Checking the result contract, passability and cap supply remains open.

## Receive an applied view

[Iterate.cod](types/Iterate.cod) selects the installed
[RuneIter](../../bundled/string/__modu__.cod) and writes
`view it:RuneIter[O] := text.iter()`. The reader keeps the name,
brackets and arguments on the binding's type. It consumes the exact
`:=` token and keeps the producer and the next call `it.advance()`
as separate expressions.

[ViewGaps.cod](types/ViewGaps.cod) selects the same declaration as
`Cursor`. In `Cursor[,O,]` the first comma locates a missing argument.
The last comma ends the list after `O`. In `view empty:Cursor[] := ;`
the missing argument at `]` and missing initializer at `;` give two
more findings. The read fails and the tree retains `symbol.advance()`.

This covers flat applications under CoD v0.8.8 [Lexical records, Named reception](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#lexical-records).
The applied head follows the [type name rule](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#type-names).
Distinguishing type and owner arguments requires the declaration.
Checking the nominal result and its owner bindings remains open.

## Select a knowhow operation for grouping

[Operations.cod](../../bundled/monad/Operations.cod) declares two
bodyless requirements. The [observer](Results.cod) reads the retained
heads, publication marks, action inputs and results. For bind it
checks the private parameter in `∃[arg P, A -> P]`, both view binders
and the written exit union `X | Y`. The owner remains a separate binder.

[MemberAliases.cod](types/MemberAliases.cod) renames two operations in
the same request. The [request visitor](../declarations/Check.cod)
reads each `as` and its alias from separate spans across the comment.
The expression visitor checks `M::(>>=)(x,k) ⊗ (y ⊙ z)` because
`⊗` keeps rank 500 and `⊙` keeps rank 600. The operation on M still
has its original name. See also [two operations named cross_cmp](../worlds/README.md#select-distinct-aliases-for-two-operations)
and CoD v0.8.8 [Selecting method families](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-method-families).

[Combine.cod](types/Combine.cod) documents the knowhow and its operation
separately. [Results](Results.cod) reads each doclet before the associated
`export`. The head starts at its own prefix and ends at the closing brace.
See CoD v0.8.8 [Module and definition doclets](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#module-and-definition-doclets).

[Overload.cod](types/Overload.cod) imports the operation declared by
`Combine`. That spelling grants a standalone
overload. Its publication still names `Combine::(<+>)`.
[CombineValues.cod](types/CombineValues.cod) selects both paths as
`(⊕)`. The family retains rank 1500, so `a ⊕ b * c` groups as
`a ⊕ (b * c)`. Selecting only the head gives no bare operator.
Selecting only the operation gives no head or implementation evidence.
See CoD v0.8.6 [Selecting knowhow implementations](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#selecting-knowhow-implementations).
Signature compatibility and knowhow resolution remain open.

[Compose.cod](types/Compose.cod) is a syntax example. It selects the
operators directly from the installed child. The precedence of 600
for choice and 500 for bind give `(a <|> b) >>= k` and
`a >>= (b <|> k)` on the two unparenthesized inputs.

[Sequence.cod](types/Sequence.cod) publishes just the operation with
`export from "monad" (>>=) as (⊗)`. [SequenceUse](types/SequenceUse.cod)
gets `⊗` only from that façade. The tree for `p ⊗ q <|> r ⊗ k` is
`((p ⊗ (q <|> r)) ⊗ k)` because `⊗` keeps left rank 500 and `<|>`
has left rank 600. [SequenceAgain](types/SequenceAgain.cod) selects the
same family through both paths under one spelling. The request for
`Monad` in [SequenceHead](types/SequenceHead.cod) fails at the head
name. See CoD v0.8.8 [Capabilities for composition](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Monad.md#capabilities-for-composition).

[ForwardOperators.cod](types/ForwardOperators.cod) lists both
operators and the alias `(⊞)` in a default group before re-exporting
them. [DefaultOperators.cod](types/DefaultOperators.cod) omits the
selector and also requests `(>>=)` directly. The two paths agree on
one family. The observer checks both groupings again, including the
alias at the original rank. A group can include only a public spelling.
See CoD v0.8.6 [Selecting user-defined infix operators](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#selecting-user-defined-infix-operators).

The declaring head is part of the operation key before publication.
Selecting just a head carries its operation keys and fixities without
installing any bare spelling. Selecting a published operation under a
short name puts its fixity in the vocabulary. This works even when
the head itself is private. An ambiguous unqualified fixity or short
selection fails at the operator.

This example reads one cap parameter per head and symbolic procedure
requirements with an action result. It retains the syntax in the
source revision. Formation copies the keys, visibility and fixity
facts needed for selection and grouping. It does not yet convey
checked signatures or implementation evidence. The shared operator case
below has separate coverage. The [qualified calls](#keep-each-clause-on-its-call)
use these same operation keys. See CoD v0.8.8
[Knowhow operation identity and calls](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#knowhow-operation-identity-and-calls),
[Selecting knowhow implementations](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-knowhow-implementations)
and [Selecting user-defined infix operators](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-user-defined-infix-operators).

### Select the Scalar head and operation

The [project reader](Read.cod) reads the complete installed
[Scalar.cod](../../bundled/ordering/Scalar.cod). Its group names
`Ordering {..}`, `Comparable` and `cmp`. Each has a separate
`default export` prefix. The reader retains the head's single type
parameter and the bodyless procedure with two readonly inputs,
the result name Ordering and both owner binders. The signature ends
at the generic clause without a semicolon.

[OrderNames](types/OrderNames.cod) publishes Comparable as Ordered and
cmp as compare. It defaults compare, leaving Ordered for explicit
selection. [OrderClient](types/OrderClient.cod) combines these paths
with the installed defaults. The same spelling for cmp on another
head would give a different family key even with an identical signature.

The Scalar example uses a single type parameter with
`proc` signatures, a simple result name or an action contract, and
a written generic clause. It distinguishes a list of signatures from
a block supplying bodies. The latter still needs an authorized head and
a cap or a type argument according to that head. It does not establish implementation
evidence, compare signatures or resolve calls.
See CoD v0.8.6 [Knowhow operation identity and calls](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Calls.md#knowhow-operation-identity-and-calls)
and [Selecting knowhow implementations](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#selecting-knowhow-implementations).

### Keep constructor labels separate from arm names

The [reader](Read.cod) inspects the product and its public constructor
in the installed [builtin catalog](../../bundled/cod/lang/__modu__.cod)
alongside the [reuse policy](#read-the-installed-reuse-policy).
It checks that the catalog makes no selections. Constructing an ID
directly needs no rendering, randomness or equality dependency.
It opens the complete [UUID library](../../bundled/uuid/__modu__.cod)
as a project file to inspect its contributions. Separately,
[RequestId.cod](types/RequestId.cod) selects the installed `uuid`
namespace. Both routes to the type depend on `cod/lang`.

The library imports and re-exports the product. The import gives it
permission to contribute `Hashable` and `DisplayRenderable` in its
world. Each parent needs only a `using` selection. The observer checks
both contributions independently of the product. See CoD v0.11.0
[Named library capabilities](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#named-library-capabilities)
and [A type in the receiving module world](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#a-type-in-the-receiving-module-world).

In `export func UUID(high:UInt64, low:UInt64) of`, the public argument
labels are `high` and `low`. The arm binds `hi` and `lo`. The two
transfers write the fields from those local names.

The [observer](Results.cod) compares each complete parenthesized list
and its individual parameters. It reads `of`, the outer braces and
`=>` at their own sites. The inner block holds both transfers. The
routine ends at the outer close and has no explicit result marker.
Formation associates this shape with a plain product in the same file,
including a product declared later. It adds no free family.

The UUID source imports `Eq { (==) }` from the
[vocabulary](../../bundled/cod/operators/Vocabulary.cod) to extend
the existing equality family. Its private selection from the operator
catalog makes the other eight infixes available in this file. The
consumer gets equality from the default group. Selecting just `UUID`
or just `Eq` leaves bare `==` unavailable.

The consumer starts with the released request ID example. Its second
routine compares `make UUID(7 -> low, 3 -> high)` and `make UUID(3, 7)`.
The observer reads both complete operands of `==`, preserving the
written values, arrows and labels in source order. This exercises the
reader and grouping. Separately, [Issued.cod](types/Issued.cod) selects
the builtin product directly, executes both constructor orders and
checks each high word is 3 and each low word is 7. It also constructs
[the compiler's TypeId](../../compiler/Identities.cod) by the same labels.
Its `first_word` takes a TypeId by value. Passing the ordinary UUID or a
SymbolId there would confuse two meanings with identical storage.
The [short product pattern](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control)
receives low before high. After the arm changes the original high word
to 12, the two received values are still 7 and 3. Matching checks the
selected TypeId itself. A SymbolId can reach this pattern only after
an explicit conversion through UUID. The seed supports one unguarded
statement arm with named `val` fields on a flat word product.
The caller edits the original high or low word after conversion in
each direction. The saved UUID and TypeId keep their original words.
It then [updates the existing key](../../design/LeanSeed.md#replace-a-product-through-a-live-reference)
with `key <- typed`. After `val copy <- typed`, writing `typed.high` into
`typed.low` gives 11 there. The copy retains 13 and the original UUID
retains 5. Replacing `typed` from the edited UUID gives that local a
low word of 5 while the key still holds 11 and 13.
An explicit path from SymbolId to TypeId goes through UUID.
[Read.cod](Read.cod)
selects its helper and the `@request_id` symbol. Without a local `UUID`
name it installs the same pair through the symbol's public constructor
and reads back both words. The native client does not yet run the
library's generation, parsing or equality operations.

This example covers one typed arm with a braced body. Production checking
of matching, labels, initialization and overload resolution remains open. See CoD v0.11.0
[UUID public module](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/UUID.md#public-module),
[Stable UUID derivation](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#stable-uuid-derivation)
and [Constructor labels that match field names](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/DomainLanguageDesign.md#constructor-labels-that-match-field-names).

### Share the existing equality family

[Equal.cod](types/Equal.cod) selects the complete installed
[operator vocabulary](../../bundled/cod/operators/Vocabulary.cod).
For a separate retained entry tree, [preparation](prepare.sh) copies
the unchanged file to the same logical path under an otherwise empty
project root. Both reads use the installed operator catalog and
Scalar declarations. The reader keeps the
`using` site in `export using proc (==)` and the written minimum
signature. Formation waits for the completed free bindings before
resolving that occurrence. A fresh operation in another head cannot
supply it. The head records the selected spelling with the original
family identity and rank. This step grants no extension permission.

The client selects `==` only through `Eq { (==) }`. It also binds
`⊜` through a flat selection from Vocabulary and directly from the
catalog. Both paths to that alias contribute the same family.
The observer sees `a == (b + c)` and `(a + b) ⊜ c` at the installed
ranks of 1200 for equality and 1500 for addition. It retains the fixed
syntax of `(a + b) != c` for the later equality check.

Equal publishes `Eq` and `(==)` and lists the pair in a default group.
[DefaultEqual.cod](types/DefaultEqual.cod) omits the selector and takes
only addition from the catalog. Its tree retains `(a + b) == c`. Losing
the selected equality family would leave the infix use unresolved.

In this checkout the catalog defines `==` in a different file from
`Eq`. Implementing that shared operation needs permission on the
operator too. Importing the pair supplies both grants. The
[released example](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-knowhow-implementations)
defines the free family alongside the head, where the head's grant
already covers the in-block definition.

The observer reads the `defaults via Comparable[T] ∀[T]` clause,
its procedure and the three function bodies for UInt32, UInt64 and
String. Formation attaches the prerequisite's original key to the
locally declared Eq head. This example uses a unary rule with
the same explicit binder on both sides. It recognizes a selected or
local nominal argument and the three builtin names used here.

For a body contributing to a foreign free family, the implementation
needs an independent grant on that family. Another spelling of the
same family can supply it. A family defined alongside the head retains
the head's in-block permission. Publishing a body offers the slot to
downstream selectors. It does not add the written operation to the
implementing module's bare vocabulary.

The prerequisite on the head suffices for formation here. Carrying
the relation as evidence on an operation-only selection remains open,
along with fallback applicability, signature comparison and knowhow resolution.
See CoD v0.8.6
[Knowhow relations](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Calls.md#knowhow-relations),
[Publishing knowhow relations](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#publishing-knowhow-relations),
[Sharing an operation by using](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Calls.md#sharing-an-operation-by-using),
[Selecting knowhow implementations](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#selecting-knowhow-implementations)
and [Same-type equality](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/Ordering.md#same-type-equality).

### Resolve the two ordering mappings

[CrossOrder.cod](types/CrossOrder.cod) selects the defaults of the
[installed vocabulary](../../bundled/ordering/Vocabulary.cod) and
repeats explicit selections through both ordering children. The
[retained entry](Read.cod) uses a separate project root with a copy of
Vocabulary. Both this entry and the installed Eq dependency select
`ordering/Scalar.cod` by logical name. Scalar belongs to the builtin
package, so the ordinary ordering library cannot reach it by a
relative request or replace it with a project copy.

In the prepared `ordering-edit` project, the author adds a file at
`ordering/Scalar.cod` containing `export data Ordering { value:UInt64 }`.
With `using "ordering" Ordering`, both vocabulary files report the
builtin conflict at 4:8. Four file-top findings show the dependency
paths. The entry's path ends at `ordering/Vocabulary.cod`, which has
its own conflict even though it also depends on the equality fallback.
A separate `val later <- ;` still reports the missing initializer at
2:14. Removing the project Scalar leaves just that initializer to fix.

A failed selection alone cannot explain a missing default. The reader
also needs the publication at the same receiving name and role, such as
`export Ordering` in Vocabulary. In RuneOrder, the implementation's
`default export knowhow Comparable[Rune]` and its operation's
`default export func cmp` explain separate defaults. Dropping the
operation's publication leaves a real error on `cmp`. These sites stay
in the local read. A present public entry still gets its member checks.
See CoD v0.11.0 [Publication prefixes and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#publication-prefixes-and-module-defaults).

In `Withheld.cod`, the provider is healthy. Removing `Absent` from
the import restores both publications. The reader reports 3:48 and
the unrelated initializer at 18:14. For a checked but withheld head
the operation must actually match. The head's own requirements can
be private. A shared family needs its extension grant. These checks
explain a missing default without adding an implementation or making
a private requirement callable. For a separate export mark, the
withheld candidate must pass the same kind check as an admitted name.

In `EnumDefault.cod`, the rejected Scalar selection still identifies
a single Ordering declaration. Its complete list includes `LT` and
excludes `Bad`. Fixing `Absent` leaves that typo, so the reader reports
2:26 even before the 4:63 selection error and retains the 35:14
initializer. An absent provider or competing definitions give no
such evidence. A later admitted definition supplies its own list.
These checks read the withheld enum without exposing or defaulting a member.

The [equality fallback](../../bundled/cod/operators/Vocabulary.cod)
and the reductions above need visible right heads. An explicit request
for the missing head under its receiving spelling explains that absence.
The [Rune implementation](../../bundled/ordering/RuneOrder.cod) needs
an import of Comparable. A failed `using` alone cannot explain the
missing grant. An actual binding takes precedence, even if it has the
wrong kind or lacks permission. A relation still requires a local left
head. In the prepared `Imported.cod`, fixing `Absent` in the import
of `{ Eq, Absent }` cannot make Eq local. The reader reports the
selector at 3:45, the fallback at 4:9 and the initializer at 11:14.
In `Prerequisite.cod`, Eq is local and the rejected group contains
a checked unary type knowhow Comparable. Fixing `Absent` would restore
that prerequisite. The reader keeps 4:58 and 19:14. A different alias,
two competing definitions or the binary CrossComparable under that
name still leave the author a separate problem at 12:28. A withheld
head supplies no relation or operation mapping.
See CoD v0.11.0 [Selecting knowhow implementations](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#selecting-knowhow-implementations)
and [Publishing knowhow relations](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#publishing-knowhow-relations).

The two parameters of a binary head declaration must be distinct.
The reader retains repeated uses in applications and keeps the outer
binder order. Each reduction has one written mapping with separate left,
equals and right sites. Formation looks up each side on its own head,
even without a short binding. CrossComparable maps to the fresh
`Comparable::cmp` family. CrossEq maps to the shared catalog `(==)`
through Eq. The infix in the fallback body needs its own private
catalog selection. Selecting the ordering defaults cannot supply that
spelling to a client.

A binary head can carry both a diagonal reduction from `[T,T]` to
`[T]` and a fallback with matching ordered arguments `[A,B]`. The
outer binder order is independent. The former records the right head
and its mapped family, including the declaring head for a fresh
operation. The latter records its own prerequisite. A selected head
receives copies of these keys with its slots.

This covers one left requirement per reduction and one explicit
binder per distinct name. Closed rules, larger applications, general
patterns, evidence on operation-only selections, substitution,
signature coverage and knowhow resolution remain open. See CoD v0.8.6
[Knowhow relations](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Calls.md#knowhow-relations)
and [Publishing knowhow relations](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#publishing-knowhow-relations).

### Recover either side of a mapping

[Preparation](prepare.sh) deletes the left name in the first ordering
reduction and the right name in the second. It leaves the written
`=` and adds a later routine with a missing initializer. The [observer](Read.cod)
checks three ordered findings, completion through the return of 42 and
the failed read. It inspects the damaged tree after reading the original.

A missing left name has an empty span at `=`. A missing right name
has an empty span at the closing brace or its preceding final comma.
Formation still checks a written name on the other side. Neither gap
can supply a reduction. An absent equals sign, a malformed symbolic
name or a second mapping remains outside this recovery path.

### Keep the Rune comparison doclets separate

[RuneComparison.cod](types/RuneComparison.cod) selects the installed
[ordering entry](../../bundled/ordering/__modu__.cod) and repeats
Comparable and cmp through the two original paths. The entry and its
relative children use the same builtin Scalar. For the retained
[RuneOrder](../../bundled/ordering/RuneOrder.cod) tree the observer
uses the separate project root above and checks a clean read.

The leading doclet precedes the defaults group. The second doclet
belongs only to the following cmp operation, before its publication
prefix. Comments and whitespace can intervene. A separator or damaged
operation ends this path with a finding. A triple-quoted operand after
return remains a text expression.

The observer checks the written Rune actual, both UInt32 annotations,
the two guarded returns and the final return. The defining source
selects `(<)` and `(==)` privately. Neither spelling comes with the
ordering entry. Checking the implementation against the signature and
executing the comparison remain separate work. See CoD v0.8.6
[Module and definition doclets](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#module-and-definition-doclets),
[Type literals](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#type-literals)
and [Selecting user-defined infix operators](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#selecting-user-defined-infix-operators).

## Bind the two parser implementations

[Rules.cod](../../bundled/pcl/Rules.cod) imports the two heads and
implements them for `Parsing`. The [reader](Read.cod) retains the
2,609-byte child as a project entry in the prepared `streams` tree,
with its relative pcl dependencies. Its logical request for
`monad/Operations.cod` reaches the installed child. In a separate project
[RuleNames](types/RuleNames.cod) selects the installed Rules and Operations
children together. Both paths bind `>>=` as `⊞`. The resulting tree groups
`(on <|> off) ⊞ amount`.

An implementation needs the grant on the written head. Formation resolves
the actual cap and finds each operation by original name within that head.
An individually published operation keeps its original family and rank.
Publishing just the head leaves both operators out of the bare vocabulary.
Checking signatures, proving coverage and selecting an implementation
for invocation remain separate work.

The observer checks the pack marker on the binder and the stored action
input, one bare `K` in the applied type, both receiver methods and all
three immediate scopes returned inside callbacks. The parser keeps the
implementation bodies alongside their signatures. In this slice, a
same-named procedure returning an explicit `ref` to a local product
can coexist with the product head, including one declared later.
The association preserves the written procedure. It does not decide
factory versus constructor, compare layouts or validate type arguments. See CoD v0.8.5
[Formal parameter packs](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#formal-parameter-packs)
and [Stable UUID derivation](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#stable-uuid-derivation).

## Select an owned callable by default

[Punctuation.cod](writers/Punctuation.cod) starts with a doclet and
`default::functor question`. The later request selects `Parsing` as
both `default` and `export`. [Read](Read.cod) checks that the module has
no doclet, each private rule has its own doclet and cap spelling, and
`"""?"""` remains runtime text in the first call. An initial doclet
before `default {}` documents the module under CoD v0.8.8
[Module and definition doclets](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#module-and-definition-doclets).

[OwnedDefaults.cod](writers/OwnedDefaults.cod) marks `keep` and
`readBang` with `default export`. [Results](Results.cod) reads the
prefix from each head, then checks the separate `P::` on the procedure.
The later import supplies `Parsing` as `P` and publishes both `P` and
`token`. The free function `extra` is also public.

[UseOwned.cod](writers/UseOwned.cod) omits its selector. The two
receivers require the imported nominal types. The three unbound export
marks show that `P`, `token` and `extra` stayed out of this import.
The reader checks publication and cap identity. Preparing a receiver
and running a rule are separate operations.
See CoD v0.8.8 [Owned callable declarations](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#owned-callable-declarations)
and [Publication prefixes and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#publication-prefixes-and-module-defaults).

## Read the field rules

[Inside.cod](../rules/Inside.cod) declares a plain `functor` that takes a
checked quoted token by value. The [observer](Results.cod) checks the
exported name, keyword, function kind, absent cap prefix and both byte
offsets in its returned span. This reads the body without executing it.

[Fields.cod](../rules/Fields.cod) uses `Ordinary` outside the parser and
`Parsing` for the two parsing choices. The [observer](Read.cod) checks
the location and spelling of each qualified action binding in `quota`.
For `Parsing::functor on` and `off` it checks the cap, separator, keyword
and body, including the conditional cut, the retry position and the
successful `false` result.
It also checks the `in` and `here` sites on `action modern in here = …`
and the absence of placement on `action rule = …`. The owner belongs
to the binding of the whole initializer. The three retained trees
are `initial >>= cap_value`, `((on $ commit) <|> off) >>= amount` and
`(modern <|> legacy) >>= check`. A call named `action` still takes the
ordinary call path. An empty cap written with a semicolon retains that
form separately from a braced declaration.

The Fields source selects the [installed monad entry](../../bundled/monad/__modu__.cod).
The entry re-exports the operator families from its relative sibling
`./Operations.cod`. [Rules.cod](../../bundled/pcl/Rules.cod) reaches
the same child through the logical path `monad/Operations.cod`.
In a fresh read with the repository root and `bundled` as the two roots,
34 files opened once each, including both byte files and one Operations file. The project
needs no local monad entry.

See CoD v0.8.5 [Cap declarations and binders](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#cap-declarations-and-binders)
and [Cap-qualified local actions](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#cap-qualified-local-actions).

## Keep the element modes of pure

The entry includes the full `pure[(val | ref) A]` head.
[ModeChoices](../../compiler/Syntax.cod) retains the whole parenthesized
span and the first word. Each further word carries the preceding bar.
The [declaration observer](../declarations/Check.cod) checks both
delimiters, the individual spellings and the field in each narrower
declaration. The [routine observer](Read.cod) checks both functions
returning an applied `pure` and three call operators. For the two `pure[ref A]` receivers the
readonly qualifier on the receiver and the result remains explicit.
The `bits A` binder on the value path retains its own prefix.

Only the defining world can attach a narrower declaration to the
local full head. Collection admits either order. The second declaration
for a mode fails at the repeated mode even if it renames the parameter.
Publishing a valid narrower declaration publishes the same family.
[ModeDefault.cod](types/ModeDefault.cod) takes the three heads from
[monad](../../bundled/monad/__modu__.cod) and adds `default export`
only to `pure[val A]`. [SelectMode.cod](types/SelectMode.cod) omits
the selector and can publish `pure`. Formation adds the mark only
after accepting the alternative. See CoD v0.8.8 [Publication prefixes
and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#publication-prefixes-and-module-defaults).

The make and catch lookahead recognize these argument modes. An
explicit mode in `forall[val T]` rules out an ordinary list of binders.
[Formation](../../compiler/Formation.cod) keeps local specialization
slots for exactly two written choices. A third word, as in the
[vector head](../../bundled/containers/vector/__modu__.cod#L17),
leaves those slots unavailable. A flat product synonym cannot consume this
family or discard a written argument mode. Actual member selection and
mode inference remain open. See CoD v0.8.8 [Type family specializations
and callable kind](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#type-family-specializations-and-callable-kind).

## Retain the action selected by join

In `join` the outer action returns a second action. Each bracket pair
has its own result, checked ceiling, incoming requirements and owner.
The [observer](Results.cod) follows both contracts and checks the
written terms and bars in `throwing X1 | X2 from F1 | F2` on the call
operator. An omitted clause stays absent. The [same read](Read.cod)
keeps the three factory declarations and distinguishes the short-circuit
expressions in `both` and `either`.

This records syntax. Associating a procedure with the local product
keeps its name available during formation. Determining constructor and
factory roles, checking calls and inferring requirements remain open.
See CoD v0.8.5 [Operation families](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Monad.md#operation-families)
and [Incoming bindings and checked departures](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#incoming-bindings-and-checked-departures).

## Report each unavailable operator

The [prepared input](prepare.sh) `Operators.cod` uses three arguments.
In the first, an unavailable `⊗` prevents grouping. The reader can
still identify another unavailable `⊗` at its own byte span. It cannot
decide a precedence disagreement across the missing operation. In the
third argument a visible tie between left and right operators at 1500
precedes the unavailable `>=`, so both findings stand.

The [observer](Read.cod) checks the two ungrouped spans, the grouped
middle call `g(x + y)`, all four operator findings and a later missing
initializer before `return 42`. [Grouping](../../compiler/Grouping.cod)
visits each saved spelling once. Once grouping fails it only looks up
remaining binary spellings on that chain. Other chains keep their own
results. See CoD v0.8.6
[Selecting user-defined infix operators](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#selecting-user-defined-infix-operators)
and [User-defined infix fixity](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#user-defined-infix-fixity).

## Keep the missing argument in its slot

In `f(a,,g(x,y),,z)` the [reader](Read.cod) sees all five argument
positions. The second and fourth point to empty expressions at the
offending commas. The third retains its own two arguments. In
`f(a,g(x,,y,),z,)` the gap belongs to the inner call. Both trailing
commas are legal under the [ordinary call rule](https://github.com/e-wrks/cod-lang/pull/175).
Each list holds its own gaps until its role is clear. An ordinary
call reports them even if a later operand fails. A callback header
or a conditional reports its own error. A genuine argument gap in
a nested call such as `if(g(a,,b),,c){x}else{y}` remains visible.
The observer checks the trees after reading another file and compares
the ordered reports and the later return of 42. All damaged reads fail.
See [Recovering a missing argument](https://github.com/e-wrks/cod-lang/blob/main/design/ParserCombinatorLibSupport.md#recovering-a-missing-argument).

In [Construct.cod](types/Construct.cod), `make UUID(3 -> high, , 7 -> low,)`
keeps both labeled values around the empty second argument. The gap
has zero width at the second comma. The error covers that comma and
precedes the later initializer error. The [trailing comma](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists)
adds no argument. A constructor can report the gap immediately because
its closing parenthesis cannot introduce a callback. For a type named
`region`, a positional first argument establishes ordinary construction.
A leading gap leaves the choice between construction and options open.

The second routine reverses the [UUID](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/UUID.md#public-module)
labels. In `make UUID(7 and -> low, f(-> n) -> high)` the operand
finding covers both bytes of the arrow before `low`. The constructor
keeps that label and the next argument. Only the nested call requests
a default. [Read.cod](Read.cod) checks the two damaged constructions
and the later routine together.

[RegionGaps.cod](types/RegionGaps.cod) puts a gap before the first
[region option](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#region-construction-options)
and another after it. Both belong to the written options list before
the roots. Neither has an arrow or a label. The first written value in
`make region(,n,)` instead establishes a positional list. The observer
checks both trees after subsequent reads and all three comma findings
before the missing initializer. An empty list and a trailing comma after
a written option add no missing entry.

In `f(-,g(a + ),z)` both operators have an empty operand. The first
insertion is at the outer comma and the second at the inner close.
The outer call keeps three arguments. Its first still has the prefix
and its second retains the selected `+` inside `g`. The two later
initializer errors and `return 42` survive. The observer compares this
tree with a live repair containing `-1` and `a + 2`.

In `source[at + ,g(i),token.first + ]` the two missing operands
leave the first comma and the closing bracket for the list. The middle
call, a later initializer finding and `return 42` survive. Between them
the same retained revision has `for (word in String[]) {}`. Its
`Brackets` node keeps the `String` child and ends after the real `]`.
It has no argument. A comma at the first position still needs an
expression. See CoD v0.8.8 [Array iteration](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Collections.md#array-iteration)
and [Direct iteration over an iterable](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Iteration.md#direct-iteration-over-an-iterable).

The following routine visits `["Jo", "Lin"]` directly. The visitor
renders the literal as `<array>["Jo","Lin"]` and checks both bracket
bytes and the absence of a head. In `m[[r, c,],]` the outer brackets
have a head and just one argument, the literal with two elements.
Neither trailing comma adds an element. See CoD v0.8.8
[Indexed storage and traversal](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Collections.md#indexed-storage-and-traversal).
An empty `[]` is also a literal. Its element type must come from
independent evidence during checking.

In `m[[,],i,,j,]` both lists have a missing expression. The literal
contains one empty argument at its comma. The outer list contains that
literal, `i`, an empty argument at the second comma after `i` and `j`.
The final comma adds nothing. Each finding covers the actual comma,
while the corresponding `MissingArgument` is empty at its start.
The later initializer still has its own finding. See CoD v0.8.8
[Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists).

In `cut` the final `]` is absent. The comma still belongs to the
list. After it the current token is the enclosing `}`. The reader
reports the missing `]` there and leaves the brace for the routine.
The tree keeps both gaps and `j`, and the next routine is available.
In `[[x]}` the inner literal ends at the same byte as the insertion.
The [visitor](../syntax/Infix.cod) requires a written close to extend
past the last argument. It renders the missing outer close as
`<missing ]>`. In `m[[x}` both lists end at that insertion and both
have a finding. A brace immediately after `[` still leaves a missing
expression and stops this read.

An operator can lack its operand at a list separator or close, at the
close of an explicit group or at a token where an ordinary call or
value bracket list can insert its own close.
A rejected callback header reports its binding name. A conditional
keeps the operand finding for a single condition. A nested call
keeps its own findings in either case.
An empty slot still belongs to the list.

In `names`, removing the closing bracket from the loop over
`["Jo", "Lin"]` leaves the parenthesis for `for`. The visitor still
sees both elements and the loop body. In `input` the trailing comma of
`f(m[x,)` stays with the index. In `add`, the literal in `f(x + [y)`
is the right operand of the selected operator. Each missing bracket
ends at the parenthesis and the enclosing call or loop consumes it.
In `matrix`, the literal and index in `f(m[[x)` each end at the
parenthesis and report their own missing `]`. The call ends one byte
later. With an intervening closer as in `f(m[g(x])`, the inner call
leaves the written `]` for the index and the outer call still takes
the written `)`. In `return f(x)[y)` the call has already closed, so the unexpected
parenthesis still stops the read.

The [postfix reader](../../compiler/Parser.cod) also uses `value_list`
for ordinary calls. In `proc test() { factory(a())(b()); }`, the first
list occupies [21,26) and the second [26,31). Each call has its own
list span on `label`, apart from its callee, arguments, optional
`where` clause and supplier. With the last close deleted, both `b()`
and the outer list end at byte 30. The [visitor](../syntax/Infix.cod)
checks for a close beyond the last argument, so the inner close stays
with `b()`. In `init(res_var) # 界` followed by CRLF, one space and
`()` in the same wrapper, the final empty list is [36,38). See the
[CoD v0.11.0 call operands](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#L775).

In `index`, `m[g(x,]` keeps one argument on `g`.
The missing `)` is at the start of the `]` and the index ends after it.
In `tied`, `g([x,}` leaves both lists at the start of the routine's
closing brace. The inner list registers its missing `]` first. At
equal offsets the later registration comes first in the finished
bundle, so the observer expects `)` then `]` and still reaches the
later initializer. In `nested`, both ordinary calls in `m[f(g(x]`
end at the same insertion site. Only the index consumes the `]`.
A completed bracket in an earlier argument of `f(m[x],g(x]` gives
the second argument no such boundary. In `g(}` the call keeps an
empty input list and leaves the brace for the enclosing group.

In `missing_right`, the operand after `+` and the close of `g` in
`m[k,g(x + ]` both end at the start of the written `]`. The call
waits to report its operand gap until it can rule out a callback
header. It registers the missing `)` first, so the finished bundle
shows the operand before `)`. In `missing_prefix`, the bracket in
`g(y,m[- )` owns the operand after `-` immediately. It registers the
operand gap first, so the bundle shows `]` before the operand. In
each case the enclosing list consumes its own close and the reader
reaches the initializer in `later`.

The same boundary applies at a routine brace in `g(x + }` and at a
return separator in `return m[x + ;`. A direct constructor input in
`make T(x + }` still needs an expression. In `make T(g(x + }` the
inner call recovers both gaps, but the constructor still requires
its own `)`.

In `stopped`, the semicolon in `g(x,; return m[x;` ends the call
statement after its trailing comma. The second semicolon ends the
return. Each expression ends at the start of its own semicolon.
The two missing closers have separate findings. The statement reader
still consumes each separator. In `g(x; y)`, the reader tries `y` as a
new statement. It cannot become a second argument.
A caller default with `{{ return g(x; }}` has a return separator.
A single expression default `{ g(x; }` has no such boundary.

The two direct statement arms in `arms` have the same missing
closers before semicolons. Each arm stores the expression itself.
The [visitor](Results.cod) checks the missing closes and the
order of the arms, including the next head and the final block containing
`h()`. The case subject and the guard have their own delimiters.

In `tests`, each of `if (! )`, `while (x + )` and `for (n in - )`
keeps a zero-width operand at the written `)`. The statement reader
consumes that token and reads the body. The first guard retains
`return;` as a single return and the braced `else` as its alternative.
The loop bodies and the initializer error in `later` remain visible.
An empty test has no pending operator. A comma cannot close a test.
The conditional in an expression still [distinguishes a condition
from a callback header](#keep-the-supplied-value-and-arrow).
See CoD v0.8.8 [Conditional loops](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Iteration.md#conditional-loops)
and [Direct iteration over an iterable](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Iteration.md#direct-iteration-over-an-iterable).

A closing brace after a local initializer marker, transfer or reference
assignment stays with its enclosing block. The missing value retains
its role and empty span before the brace. The [syntax caller](../syntax/README.md#preserve-argument-order-and-explicit-grouping)
compares the same unclosed calls before a routine brace and at EOF.
Only the former finish the routine. Both reads fail.

## Separate a projected owner from a delivery label

[Projection.cod](types/Projection.cod) starts with the three
[H-457 calls](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/SymbolicDynamicScope.md#L1770-L1778).
The [observer](../syntax/Infix.cod) prints square brackets around a
written group. The [client](Read.cod) compares the results after the
original and a damaged edit have both returned.

| Source | Observed argument | Parameter label |
| --- | --- | --- |
| `use((cb -> state))` | `[cb->state]` | absent |
| `use((cb -> state) -> arena)` | `[cb->state]` | `arena` |
| `use(cb -> state)` | `cb` | `state` |

The grouped child is an `OwnerProjection`. The arrow and owner name
have separate spans. Deleting only the second call's `state` leaves
the empty name at 2:12 on the inner close. Its real outer arrow and
`arena` survive, as do the third call and the independent initializer
finding at 8:14. A mismatch with a parameter name cannot change the
reading. The final routine also keeps the inner arrow separate from
the [result field label](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ConstructionAndAcquisition.md#L331).

[GroupedOwner.cod](prepare.sh) puts another pair around both projections
with outer labels. The second call now supplies `((not -> state))` to
`arena`. Both groups survive. The inner arrow identifies `not` as the
holder name. In `(not x)` it still introduces negation. In `(not)` the
reader still reports a missing operand at the close. This leaves the
[statement-head ambiguity](../../design/Parsing.md#an-owner-projection-or-a-labelled-argument)
open.

This is syntax for a simple name in an explicitly grouped delivery.
A [functor](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/CallableViewsAndCaptures.md#owner-projection)
can carry the owner of its bound receiver. The reader neither gives a
function value a hidden owner nor permits arbitrary extraction from a
`here` body. It establishes no allocation right or meaning for `state`.

## Keep the supplied value and arrow

In [Labels.cod](types/Labels.cod), the outer call and the inner construction
both have missing labels.

```cod
return f(x -> , make UUID(3 -> high, 7 -> ), z -> ,)
```

Each arrow keeps its two bytes. Each missing label has zero width at the
following comma or close. The identifier finding covers that delimiter.
The last comma is a legal trailing comma and adds no argument.
[Read.cod](Read.cod) checks all three findings in source order, then the
later initializer error. It renders both routines after further reads.

The construction reports its own gap immediately. The outer call waits for
the suffix. In `f(x -> ,y) => body` the arrow is the first invalid callback
binding. In `if(x -> ){a}else{b}` the reader expects one condition at the
opening brace. Both keep any independent findings inside nested calls.

[CallOperand.cod](types/CallOperand.cod) starts with a request for
`n`. In the next argument, `x and ->`, the operand is missing at byte
53. The finding covers the whole arrow at [53,55). The missing label
is at the comma at byte 70 after a UTF-8 comment. [Read.cod](Read.cod)
checks both findings, the following `and -> flag` with a bare name
as its value, the last argument `t` and the later routine.

In [PeerLabels.cod](prepare.sh), `init a(f(b ->;` keeps the supplied
`b`, the arrow and an empty label at 13:18. The missing close of `f`,
the identifier finding and the missing close of `init a` share that
semicolon in the report. In `init b(->` the request ends at the arrow.
Its empty label and missing close are at 15:1 on the group brace.
The observer checks both statements, the group and the independent
initializer at 16:14 after the read. See CoD v0.11.0
[Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults).

The list's own boundary also leaves the `]` of `cache[f(x -> ]` for
the index. In a procedure, `f(a + -> ok, b and -> ;` retains both
operand findings at the arrows, then the identifier and close findings
at the semicolon. An extra `)` after that semicolon still stops the
next statement. If a label rejects before its item is linked, as in
`f(a + -> ok, b and -> @bad)`, the reader still reports both missing
operands before the identifier finding.

A call can also [request a default](../syntax/README.md#visit-the-operands-around-a-default-request)
without supplying a value. In `RequestGap.cod`, [prepare.sh](prepare.sh)
writes a CRLF after the comment.

```cod
adjust(5, -> # 界
, 3)
```

The incomplete request and marker both cover [10,12). The empty label
sits at [20,20), beyond the intervening trivia. The identifier finding
covers the comma at [20,21). The next value starts at byte 22.
[Read.cod](Read.cod) checks the call, the independent initializer
finding in the following routine and its final `return 42`.

## Preserve the installation marker

[prepare.sh](prepare.sh) removes the payload from both the path
policy installation and a borrowed output installation. A written
`effect @fs_root_parent <- ;` keeps the transfer marker. The semicolon
ends the statement. In `effect @sout = }` the brace belongs to the
surrounding procedure. Each missing expression has an empty span at
the delimiter and its own installation finding.

The [caller](Read.cod) reads the repair before inspecting the older
tree. The damaged input fails with both installation findings and
a later initializer finding. It keeps the final return of 42. A bare
module-level closing brace cannot finish an installation. Trivia
before a real payload does not imply an omission. See CoD v0.8.6
[Installing a declared symbol](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Calls.md#installing-a-declared-symbol)
and [Delimiters and literals](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#delimiters-and-literals).

## Keep a list's close before trivia

[Reader.round](../../compiler/grammar/reader/Reader.cod) accepts an empty
list and returns the span from the opening through the closing parenthesis.
In `make Box[T](x,)` one reader visits the type arguments and then
the positional inputs. An option like `width -> ptr_bits` on a region
belongs to the element reader. A type named `region` can still take
ordinary inputs. Handle acquisition requires exactly `()` and keeps
`empty_parentheses`. In an ordinary call, `value_list` owns the parentheses
and the element reader keeps a gap until the suffix decides which rule should report it.

The [grammar](../../compiler/Parser.cod) shares
[Reader.squares](../../compiler/grammar/reader/Reader.cod) across binder
lists, type arguments and call clauses. Each caller borrows the current
`[` without another scan. The [type argument reader](../../compiler/grammar/types/Applications.cod)
receives that borrow and passes it on at each nested application.

```cod
return r.squares(() => {{ return input_close(r, site) }}) {{
    name_argument(r, site, args)
}}
```

The rule owns both brackets. After the opening, `Reader.through_close`
passes a closing token observer and `RequireFirst` to `Reader.commas`.
Both internal entries, `grammar/reader` and `grammar`, supply
`through_close` on `Reader`.
The one-input `squares` for binders and call clauses requires the
written `]`. Once a caller enters either form, the element reader
sees even an immediate close. The earlier decision about whether a
`where` starts a clause stays with the call reader.
For example, `Box[]` in a type requires an argument.
The element reader places its missing argument at `]` and leaves that
token for `squares`.

Value brackets accept an empty list both at the start of
a literal and after a head. Their reader checks for an immediate `]`
and otherwise calls `through_close`. Its observer tests for the written
`]` or a delimiter owned by the
[enclosing rule](#keep-the-missing-argument-in-its-slot) after a separator.
[pcl's separated rule](../../bundled/pcl/Parsing.cod)
consumes a comma and leaves the close for the grammar. A trailing comma
adds no item. The element decides how to handle a gap. The list makes
no cut. Its returned `ByteSpan` ends just after the written `]`, even
when the next token is several lines away. A binder needs only the end.
A field retains the full span in the tree. A value bracket uses
the expression reader. Its suffix joins the chain at the written end
or at an insertion before `}`, an enclosing `)` or a statement semicolon.

[NestedGaps.cod](types/NestedGaps.cod) puts a gap, a trailing comma
and a comment at each depth. The [client](Read.cod) checks both comma
diagnostics and the later initializer finding. The retained declaration
keeps both missing nodes, the following arguments and the next field.
The routine still ends in `return 42`.

## Keep a missing argument on an applied type

Once a name is known to introduce a type application, a missing
entry has its own zero-width `MissingTypeArgument` at the comma or the
closing bracket of an empty list. The [reader](../../compiler/grammar/types/Applications.cod)
leaves that delimiter for the list. A final comma after an actual name
adds no slot. See CoD v0.8.8 [Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists).

The [receiver pair](prepare.sh) has a view with three owner roles.
The [client](Read.cod) keeps `V[O,,P].step` live through the repair to
`V[O,A,P,].step`. It checks all three positions, the missing argument
finding and two later initializer findings, including the surviving
`return 42`. The damaged revision fails. A gap cannot supply a product
argument or an owner in a cap contract. Value brackets keep their own
recovery. A missing closing bracket or a malformed nonempty entry
can still stop collection. At module level `proc (V[O,,P] in S).step()`
can still enter expression parsing before the reader commits to a
declaration. The `export proc` and `proc (const V[O,,P] in S)` forms have
already committed and retain the gap.

In [FormalCloses.cod](types/FormalCloses.cod) the sole written `]` in
`Parcel[Box[UInt64])` closes only `Box`. The end of the last argument
equals the insertion site for the outer list. In the named `here`
input both closes are missing at 2:46. The observer checks both
findings, both expression ends, the `ptr` mode, the callback result,
the following parameter and the later initializer. Neither application
consumes the parameter list's `)`. A trailing comma before it adds no
argument. In `recover_batch`, the application `BatchError[Batch[)`
keeps one zero-width `MissingTypeArgument` inside `Batch`. Both missing
closes sort before the argument finding at 3:47. The input still owns
the written `)` and the body retains `report(exception)`. See CoD v0.11.0
[Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#comma-separated-lists).
The caller has already committed to a formal. Tentative declaration
probes still require matching delimiters.

## Locate a type doclet

The [declaration renderer](../declarations/Check.cod) reads the text
and both delimiters of a doclet from the original revision. In
[Cursors.cod](types/Cursors.cod) the declaration starts at `default`
after the doclet. In [FieldNames.cod](types/FieldNames.cod) the
description of `Reply` appears once before the sum. The reader takes a
constructor doclet after `=` or `|` and keeps the name and payload end
separate. `Absent` and `Some` each have their own description. `Done`
has none.

A field doclet precedes the field's first written token. In `Flags`,
`val` is the field label. In `Some`, `val` introduces a field named
`ref`, and the description of `previous` precedes its `const ref` mode.
[Enum members](#read-the-ascii-member-table) use the same attachment
point before the name.

[Contribution.cod](types/Contribution.cod) starts with a module doclet
before `default {}`. The later `data Buffer <: Sequence;` adds a
conformance to an existing type. The reader reports the attempted
definition doclet at the semicolon and retains the contribution without
attaching it. The following view named `default` has its own doclet.
See CoD v0.8.8 [Module and definition doclets](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#module-and-definition-doclets).

## Distinguish view types and owners

[Cursors.cod](types/Cursors.cod) publishes `Cursor[C, owner O]` and
`Reverse[owner O, C]`. Both views contain a reference to `C` in `O`.
[CursorRoles.cod](types/CursorRoles.cod) imports the two declarations
under aliases. The receivers `Forward[String,val]` and `Back[val,String]`
both use `val` as an owner name. The type positions travel with the
declarations through selection. Permission to add a method belongs to
the selected spelling.

In [ReceiverApplications.cod](types/ReceiverApplications.cod), the
short and explicit receivers both apply `Parcel` to `Box[UInt64]`.
The observer checks the inner type head, both closing brackets and
the explicit receiver's `const` and owner `O`. The application reader
keeps the inner end separate from the receiver's end after `O`.
The extension check still uses the selected spelling of `Parcel`.
The free function `same` returns its input by readonly reference.
Both uses have the same nested application and owner. Each retains
its own head and closing brackets. The result also keeps its `ref`.
A nested argument can carry an element mode, as in `Parcel[ptr Box[T]]`.
The reader leaves the permitted modes of the actual family to checking.
See CoD v0.8.8 [Values and member types](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#values-and-member-types).
This exercise checks syntax and the receiver grant. It does not
resolve member uses in the bodies. See CoD v0.8.8 [Short and explicit
instance receivers](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#short-and-explicit-instance-receivers).

Only `Cursor` carries the `default export` prefix.
[DefaultCursor.cod](types/DefaultCursor.cod) omits the selector.
The import permits the receiver `Cursor[String,O]` and leaves
`export Reverse` unbound. [CursorAlias.cod](types/CursorAlias.cod)
forwards both views under new names. Its own `default { Scan }` lets
[ReadCursor.cod](types/ReadCursor.cod) import `Scan` by omission and
declare `copy`. Without that group the forwarding module has no defaults.
The rendering also checks the named reception `view it:Scan[String,O]`.
Checking the returned record and its loans remains separate.
See CoD v0.8.8 [Publication prefixes and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#publication-prefixes-and-module-defaults).

[StandaloneDefault.cod](types/StandaloneDefault.cod) marks a
function named `view` for publication with `export view`, followed by the separate
group `default { X }`. Neither item is a definition. The reader reports
the extra `default` before `export` and retains the export at its own
keyword. The same distinction applies to `export enum default { X }`.
A definition such as `default export view default {}` can carry the
prefix directly.

[SelectCursor.cod](types/SelectCursor.cod) requests the same provider
twice, once by name and once by omission. [Preparation](prepare.sh)
removes the last `}` from a copy of `default { Scan }` in CursorAlias.
The reader must report the missing close at EOF and refuse both
requests. The client receives one path to CursorAlias for both requests.
A fresh read against the original file admits both.

[BadCursors.cod](types/BadCursors.cod) puts `ptr` in the type position
of each receiver. The gap before `ptr` in `Back[,ptr]` must occupy the
owner position for both errors to surface. In `Back[ref O,String]`
the diagnostic points to `ref` in the owner position. The grant on
`Forward` permits extension, but `Forward.fourth` omits the application.
The diagnostic names both `Forward` and its defining `Cursors.cod Cursor`.

The reader admits plain type parameters and owner roles in view heads.
In `Cell[owner]` the single name is a type parameter. A pack such as
`Cell[T...]` remains outside this subset. For a view with only owner
roles, formation needs no type slot table.

[CursorCap.cod](types/CursorCap.cod) tests the limit on cap contracts.
Mapping both arguments of `Cursor[O,O]` to the same owner would lose
the first argument's type role. Formation refuses the application
before building that map. General arity, component and loan checks
remain open. See CoD v0.8.8 [Lexical records, Owner roles](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#lexical-records)
and [Type names](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#type-names).

## Keep a gap in a view head

[GapHeads.cod](types/GapHeads.cod) writes `Cell[owner L,,owner R]` and
`Item[owner L,,C]`. Each second comma locates an empty `MissingBinder`.
The list reader still consumes that comma. Both declarations need a
slot table so the middle argument `ref X` stays unclassified. The final
`ptr` names an owner on `Cell` and gives a type-name error on `Item`.
Both routines remain in the tree, along with a later initializer
finding and `return 42`. See CoD v0.8.8 [Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists).

In [GapCap.cod](types/GapCap.cod), neither use of `Cell` can supply an
owner map. The declaration gap accounts for the failure on `Cell[O,X,O]`.
In `Cell[O,O,X]`, the last position requires an owner and `X` is unbound.
That application gets its own finding. Both qualified uses report a
missing member and `Read::@cancel` remains visible. The syntax tree
retains all three written members. The failed file supplies no public
table to a client.

[UnnamedOwner.cod](types/UnnamedOwner.cod) writes `const owner` at
`[10,21)` before a comment. Its missing name sits at `[32,32)`, at
the closing bracket. The written prefix establishes an owner position,
so the mode in `Cell[ref X]` gets its own finding. The cap member
supplies a bound `O`, but the record declaration lacks the name
needed for its owner map. The qualified use of `Read::@one` still fails.

## Keep the routine after an unfinished alias

[ExportAfterAs.cod](types/ExportAfterAs.cod) first selects `Missing` as
`export` from [ReadResult.cod](types/ReadResult.cod). The following
`default { X }` stands on its own. The next `as` lacks an alias before
`export H { do_it, }`. The [publication probe](../../compiler/grammar/heads/publication/Publication.cod)
leaves that mark for its reader. The project reports the missing alias
at `export` and the later missing initializer, without requesting
AbsentFile. After the session ends, the observer checks both requests
from ReadResult in order, the tail at the second path, and the spans
of the mark, its head and its one operation.

In [RoutineAfterAs.cod](types/RoutineAfterAs.cod), `Missing as func`
can finish before the annotated call `f():void`. The arrow
in `X as proc f() -> T` establishes a new declaration. After a singleton
`as`, [the reader](../../compiler/grammar/heads/callables/Callables.cod)
looks past the name and the matching input list. The exact `->` after `keep(x:T)` and `hold(y:T,)` leaves both
declarations for the routine reader. It also preserves the later
initializer finding. Neither interrupted request opens AbsentFile.
In `nested`, the arrow of `here pick(x:T) -> T` is inside the list.
The semicolon in `{{ return keep(f()); }}` belongs to the caller default.
The observer checks both inputs, the returned name and the later
initializer error. The missing alias keeps this request out of the graph.
See CoD v0.8.8 [Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#argument-binding-and-defaults).
An arrow immediately after the name leaves the missing list for the
routine reader to diagnose. A longer operator such as `->>` cannot
supply this evidence.

In [EmptyActual.cod](types/EmptyActual.cod), `func as proc` completes
the request for [the marked routine](types/BracketMark.cod). The next
statement calls `visit(x)` on the grouped expression `([][i])`. The
following `proc([])` calls the selected name with one empty array.
The observer checks the request, both trees and the later initializer
finding. It makes no claim about applicability or element types.

At either decision a bracket declaration can start with `func ([])(`.
The opening after the name distinguishes it from a call taking an
empty array. The result arrow preserves a missing parameter-list
diagnostic. An exact `<-` or `=` after `[]` starts a writer spelling
even on an incomplete declaration. A publication `export ([])` needs
no parameter list. In `export([],)` the comma rules out that mark.
See CoD v0.8.8 [Type literals](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#type-literals)
and [Publication prefixes and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#publication-prefixes-and-module-defaults).

After `X as proc`, the parenthesized call `(T).mark()` can follow
the completed alias. The exact arrow in `proc (T).mark() -> void`
instead starts a receiver declaration at `proc`. The same decision
applies to `func` and an applied receiver such as `Parcel[Box[I]]`. The observer
also checks the short receiver in `T.get(x:T)` and the explicit one
in `(T).([])(index:UInt64)`. Both routines keep their inputs and
bodies. Only the first request in the file survives.

The probe looks for the arrow after the entire method list. The
committed reader still diagnoses `[ ]` or `[] <-` inside a method
name and checks the result and body. Distinguishing a
[module statement](#read-a-command-entry-as-source) from a declaration
at the start of an item is a separate decision. See CoD v0.8.8
[Short and explicit instance receivers](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#short-and-explicit-instance-receivers).

The constructor header `func T(n:UInt64)` could end the alias at
`func` and start a call with an annotated argument. Even `of()` could
follow as another call. Only `of { (` establishes the start of an arm.
The reader matches the header delimiters before testing this
continuation. It leaves the arm,
including any missing `=>`, to the constructor reader.

After `V as`, the complete `var @count` inside `default {` starts a
default group. A `proc @name` selector or a head followed by its own
member list gives the same boundary. A list containing
just `var`, `proc`, `@stop`, `(==)` or `..` can still select members
under an alias named `default`.

The reader rejects an interrupted alias before linking the request.
The [client](Read.cod) checks that only the first request survives.
It observes the default on `@count` and the following public variable.
It reads both ordinary routines, including `g` with a missing list,
the constructor with its transfer, the method on `T` and the final
routine returning 42. The five alias findings, missing list and later
initializer appear in source order. None of the abandoned requests
needs a file lookup.

This check is specific to a singleton alias. It does not decide bare
selectors or look through nested parameter types. See CoD v0.8.8
[Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#public-selectors)
and [Transactional parsing state](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Parser.md#transactional-parsing-state).

## Read declaration binders after a misplaced where

[Misplaced.cod](types/Misplaced.cod) writes
`export func identity(x:T) -> T where` and starts the next line with
`[T]`. The [project reader](Read.cod) requires a finding over the five
bytes of `where` at 1:32 with the suggested spelling `forall`. The
retained routine still has its binder T and returns x. The next
routine has an initializer error at 3:30 and returns 42. Both
findings prevent publication.

Removing `-> T` in the prepared `Implicit.cod` moves the first finding
to 1:27. The same binder, body and later initializer survive. In an
ordinary named `func` or `proc`, this recovery applies at the binder
position after any arrow result and supported contracts. The next
significant token must be `[`. In `-> where[T] forall [T]`, the result
type already owns `where[T]`. The introducers `forall` and `∀` still
take the ordinary declaration path. See CoD v0.11.0
[Declaration and call clauses](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#declaration-and-call-clauses).

## Keep routine binders after empty entries

[BinderGaps.cod](types/BinderGaps.cod) declares
`pick(x:E) -> E forall [,, (val) E, I,, Eq[I],]`. The two leading
commas and the second comma after I each get one finding. At each
comma the [observer](Results.cod) checks the empty extent and name
of a `MissingBinder` and renders `?`. The separator stays with
[pcl](../../bundled/pcl/Parsing.cod). The single trailing comma
after the demand adds no entry.

The first written binder is still `(val) E`. A real T in
`[T,, (val) E]` would prevent a mode group there. The [project
reader](Read.cod) checks the retained demand `Eq[I]` against the
selected [Eq](../../bundled/cod/operators/Vocabulary.cod), the
return of x, the initializer finding in `later` and its return of 42. The damaged source cannot publish `pick`.

In the same file, `next` has a closed `(ptr)` group and a written
`const owner`. Each lacks its name. The [binder](../../compiler/Syntax.cod)
retains its kind and ends immediately after `)` or `owner`. Its empty
name follows the multibyte comment at the next significant delimiter.
The first comma at 4:5 and the close at 5:1 each get one identifier
finding. The second comma at 4:6 has a separate `MissingBinder`.
The written mode group still occupies the first position. A second
mode group there would fail even with the first name missing.

Recovery of a missing name requires a complete prefix. In
`[const owner, owner, bits, cap, view]` only the first entry needs a
name. The other four words remain ordinary names.

In `empty`, the first significant token after `[` is `]`. The
[declaration clause](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaration-and-call-clauses)
must have an item. To declare no binders or requirements, omit the
clause. The reader reports “declaration binder” at the close and keeps
one zero-width `MissingBinder` there, followed by the body returning 19.
In `forall[,]` that gap sits at the comma instead. In `forall[T,]` the
list has one written binder and no gap. In both cases pcl observes
the close after the separator without requesting another binder.

See CoD v0.8.8 [comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists)
and [declaration and call clauses](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaration-and-call-clauses).

## Keep owner gaps on a free symbol

In [SymbolGaps.cod](types/SymbolGaps.cod) the owner clause on
`@cursor` starts with a written `owner` followed by a comment.
The binder ends before that comment. Its empty name is at 3:5.
The next comma at 3:7 has a separate `MissingBinder`. Each has
one finding. A real `const owner O` follows, then a trailing comma.

[Read.cod](Read.cod) checks the three positions, the independent
initializer finding in `later` and the return of 42. The damaged
provider cannot publish `@cursor`. This recovery applies to owner
clauses on free `ref`, `ptr` and `view` symbols. It introduces no
owner for either gap. In a routine clause `owner` alone can still
name a type parameter. An empty list `[]` still stops the read.

See CoD v0.8.8 [Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists)
and [Declaring a symbol by kind or by type](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type).

## Keep the result arrow after a missing parameter list

In the [damaged input](prepare.sh), `export func first` is followed by a
comment, then `-> T { return 1 }`. The [reader](../../compiler/Parser.cod)
reports the two bytes of `->` as unexpected and records a zero-width
`Routine.inputs` at the start of that token. The ordinary result reader
takes the arrow. The [observer](Results.cod) shows `first (?) -> T` and
checks the written marker, result and body. The repaired list `()`
occupies two bytes. Both forms have an empty parameter chain.

The [client](Read.cod) retains the damaged and repaired trees together.
It checks a later initializer gap and `return 42` in the damaged tree.
A separate selection fails even when the missing list is the dependency's
only finding. Restoring the parentheses makes the same selection usable.

This recovery needs a named ordinary `func` or `proc` and an intact arrow.
An input name after a missing opening parenthesis can still stop the
read. See CoD v0.8.8 [Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists)
and [Transactional parsing state](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Parser.md#transactional-parsing-state).

## Keep the next axis after a step

[Steps.cod](prepare.sh) imports arithmetic from `cod/operators`.
In `m[lo + 1 .. hi - 1 /+ k * 2, j]` three arithmetic operations
supply the first axis. [Read.selector_steps](Read.cod) checks the
ten routines after the project read. In `lo .. /- -1 * 2` the marker
precedes a product with a signed literal. In `lo .. by -1 /+ 2`
subtraction supplies the stop. The two selectors in `slash` distinguish
division in `hi / -x` from the marker and name in `hi /- x`.
See the [saved syntax](../syntax/README.md#choose-the-step-in-a-selector)
and CoD v0.11.1 [Symbolic tokens and operations](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Source.md#symbolic-tokens-and-operations).

At 5:37 the comma after `hi /+` gets an operand finding. The retained
selector has a missing operand followed by the next axis. At 6:33
the independent initializer also fails.

## Keep the next argument after a step

[SavedSteps.cod](prepare.sh) puts three ranges inside calls.
In `f(lo .. by(k,), j)` the call supplies the stop.
In `f(lo .. hi /+ (k), j)` the step groups `k`.
In `f(lo .. hi /-, j)` the missing operand is at the comma, 3:37.
[Read.saved_steps](Read.cod) checks the failed read, the surviving
`j`, the independent broken initializer at 4:28 and the subsequent
loop over `1 ..= 5 /+ 2`. See [Choosing the step marker](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Iteration.md#choosing-the-step-marker).

## Keep the representation and unit together

[Quantities.cod](prepare.sh) declares
`array Rates[UInt32(Neuron)]:Float32(Value)`. The
[declaration observer](../declarations/Check.cod) reads the two
representation names and each unit between its own parentheses.
The axis ends after `(Neuron)`. The element ends after `(Value)`.
The same observer visits a brand backing and two record fields.

[Read.quantities](Read.cod) reads the three formals of `measure` from the same
revision. Under CoD v0.11.0 [Units and nominal scalar domains](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#units-and-nominal-scalar-domains),
`Float64(m)` names an exact unit. In `Float64(s*)` the star permits
conversion. In `Float64(m* <- cm <- mm)` the arrows describe a route
from `mm` through `cm` to `m`. The [visitor](../syntax/Infix.cod)
reads the retained names in written order, starting with `m`. It
uses the individual arrow and star spans. Reading only the endpoint
units would lose the intermediate choice. The compact observer output
omits spaces between tokens. In source, keep a space between `*` and
`<-` so they remain separate [symbolic tokens](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#symbolic-tokens-and-operations).

The [same reader](../../compiler/grammar/targets/Targets.cod) retains
the unit in the result, the typed local and the ordinary and
[mirrored](#keep-the-guard-after-a-slice-pattern) case bindings.
`func(T)->T` still selects a callable signature and `Cell[Row]`
in a parameter still has a type argument. The fixture supplies
names for reading. Resolving a unit and checking any conversions
remain separate work.

## Which argument names the unit?

In [Quantities.cod](prepare.sh), `Grid.rows` has type
`Rows[Cell[UInt32(Row)],Float64(m)]`. The [field visitor](../declarations/Check.cod)
descends through the first argument to find `Row`, then visits the
sibling carrying `m`. In the formal of `read`, a comment
separates the representation from its unit. The [routine visitor](../syntax/Infix.cod)
checks the representation span, both delimiters and
the end of the argument after the parse session has ended.
The result uses `Col`. In the body, `rows[UInt32(Row)]` indexes
with a call. Only the formal itself can carry the conversion
permission described in [Units and nominal scalar domains](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#units-and-nominal-scalar-domains).

[ProductAlias.cod and QuantityArgument.cod](prepare.sh) differ by
`(m)` in `type One = Box[Rep(m)]`. A known product `Rep` makes
dropping the suffix observable. In the plain file both `One`
and `Copy` resolve. In the edited file [the reader](Read.cod)
reports its limitation at 3:16 on the argument and fails to
resolve `One` at 4:13 in `type Copy = One`. This probes lost
syntax. It establishes no permission to use a product as the
representation of a quantity.

## Which argument needs an owner name?

In [OwnerArgument.cod](prepare.sh), `V` has one owner slot.
`Pair` has a type slot then an owner slot. The same
[formation check](../../compiler/Formation.cod) reports
`Cell[Rep]` in `V[Cell[Rep]]` and the entire `Cell[UInt32(Row)]` in
`Pair[Rep,Cell[UInt32(Row)]]`. In `Pair[Cell[UInt32(Row)],O]`
the application occupies the type slot. Only the first two receivers
contribute findings before the later broken initializer.

In 88 disposable reads across LF and CRLF, both direct selections
and renamed re-exports retained the defining slots. An `import`
allowed the receiver check. With only `using`, the reader first
reported missing permission to extend the receiver. Both selection
forms supplied the ordinary type names used in the alias controls.

In [NestedAlias.cod](prepare.sh) the deliberately plain product
`Rep` would let `Box[Rep]` resolve if the reader dropped the inner
application. The [observer](Read.cod) instead expects a reader
limitation at `Rep[UInt32(Row),]` and a failed use of `One` in
`type Copy = One`. This follows the identity requirement for
[transparent synonyms](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#nominal-and-opaque-brands).
After the session ends the declaration visitor follows the inner
unit and the later parent in `type Child <: Parent[Cell[UInt32(Row),],],;`.
The inner list, the outer list and the parent each have a trailing comma.

## Does make start the returned value?

The [Applications.cod fixture](prepare.sh) and [saved routine check](Read.cod)
compare two returns. In `return make Rows[UInt32(Row)]()` the unit
belongs to the application in the positional construction. The
statement list ends there. With a semicolon after `make`, the return
contains only a name and the next statement calls the indexed value.
Inside `pass(make Rows[Cell[UInt32(Row)]]())` there is no slot for
a second statement. With `val x <- make table[UInt32(Row)] <- x`
the transfer requires an indexed destination after the initializer.

The typed locals include the function input of
[byte_run_end](../../bundled/pcl/ByteInput.cod) and an exact unit
on a representation spelled `func`. A result arrow follows the first
parenthesized list, while the initializer follows the second.
[Type names](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#type-names)
allow this spelling. Reading it makes no claim about its numeric domain.

In [BetweenArms.cod](prepare.sh), the initializer arrow identifies
a misplaced binding. The reader reports it at 1:34, retains the
following arm and also reports the missing initializer at 2:30.
The matching short receiver in Applications.cod takes the arm arrow
under [Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control).

## When can func name the representation?

[FuncType.cod](prepare.sh) declares a type named `func` and
a unit `m`. Its two plain record fields put `func(m)` beside
`func(A)->B in O`. The [declaration check](../declarations/Check.cod)
reads the unit from the first and the function and owner from
the second. The existing [monad caller](../../bundled/monad/__modu__.cod)
also has two function fields, with different throwing summaries.

In `scale`, the formal `func(m* <- cm)` names the permission
and route. The result `func(m)` has only the unit. In `choose`,
[the arm visitor](../syntax/Infix.cod) checks the inner arrow,
output and owner before the guard and separate arm arrow.
The adjacent single-arrow case calls `apply(x)` in the body.
The final mirrored pattern uses `by` as a unit after a comment.
Its step marker `/+` precedes the binding `val d`.
See CoD v0.11.0 [Type names](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#type-names)
and [Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control).
The fixture checks grammar and retained syntax only.

## Which type belongs to the result field?

In [ResultTypes.cod](prepare.sh) the three labels have different types.

```cod
func position() -> { line:Rows[Cell[UInt32(Row)]], byte_column:func(m), apply:func(A)->val } ∀[view val] {
    return { rows -> line, column -> byte_column, f -> apply }
}
```

The [visitor](Results.cod) follows each saved type after the parse run
ends. The first keeps `Row` inside both applications. The second has a
unit named `m`. Only the third has a signature. Its output names the
later view binder. Removing that binder in a separate read produces
a type name finding at `val`.

CoD v0.11.0 [Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#comma-separated-lists)
leaves the separator with its list. In `ResultUnitGap.cod`,
`UInt32()` lacks the unit at 1:44. The [reader client](Read.cod)
still finds `byte_column:UInt64` and reports the independent missing
initializer at 4:30. The read fails. The earlier
[output gap](#keep-each-result-list-in-source-order) checks the
comma after an incomplete function output.

## Where does the element type end?

[QuantityBases.cod](prepare.sh) puts a possible statement
right after an array element type.

```cod
array A[UInt32]:Float32; (Value)(read)()
array B[UInt32]:Float32(Value); (read)()
array C[UInt32]:Float32(Value)(read)()
array D[UInt32]:Float32(Value)[1].next()
```

The first call starts at `(Value)`. The second starts at `(read)`.
In the third line both readings fit. CoD v0.11.0
[Delimiters and literals](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#delimiters-and-literals)
discusses a single grouping in an executable block. For this module
boundary the [reader](../../compiler/Parser.cod) reports its own
limit at `(Value)` and asks for a separator on either side. It
keeps the bare element for recovery and reaches the later missing
initializer. This does not establish a general separator requirement.

The fourth line also admits two readings. With a semicolon before
`(Value)`, the receiver indexes `(Value)` at 1. With a semicolon
after it, the receiver is the array literal `[1]`. Both use
the same bracket list. The local limitation applies to this pair
too, even with a transfer such as `[1] <- x` in place of the method
call. Whether the destination can be written is a later question.

In `Float32(Value)(read,)()` the comma prevents grouping `read`.
The first statement therefore starts at `(Value)`. In
`Float32(Value)(read)` there would be no call or transfer after
a grouped `read`. The same statement start wins. The reader checks
the [actual input list](../../compiler/Grouping.cod) and the next
operation without looking up either name.

[UnitAlias.cod](prepare.sh) chooses a known representation, so a
lost unit could make a subsequent synonym resolve successfully.
Under [Nominal and opaque brands](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#nominal-and-opaque-brands),
`type Length = Rep(m)` must denote the whole right-hand type.
[Formation](../../compiler/Formation.cod) copies the unit sites into
the receiving world. Until it can resolve that identity, it reports
a limitation on `Rep(m)` before binding the alias. `Next = Length`
cannot acquire `Rep` through it. The [caller](Read.cod) replays
both findings and reads the retained declarations.

## Where can a unit declaration recover?

CoD v0.11.0 [H-260](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ScalarUnitsAndIndexTypes.md#L28)
uses `unit m;`. The [project setup](prepare.sh) gives the word
`unit` three roles across two files.

```cod
# PublishUnit.cod
unit unit; export unit unit func;
# SelectUnit.cod
using "./PublishUnit.cod" unit unit proc;
export unit ;
```

The provider publishes a unit named `unit`. The client selects and
publishes it. The next declarations name units `func` and `proc`.
Neither starts a routine. Treating either word alone as the start
of a routine loses the preceding publication or selection.

In `MeasureGaps.cod`, [measure_gaps](Read.cod) follows the four
declarations after the run ends. The first two have empty names at
bytes 5 and 12. The third lacks a terminator at byte 21, also the
start of the fourth. Only the complete `unit x;` supplies a binding
for `export x`. The read fails with three local findings and the
independent initializer error on line six.

## Select units once in each world

[Prepare](prepare.sh) the measurement files with the other writers.
In [Read.cod](Read.cod), `measure_sites` inspects the retained declarations
after the read. In `Measures.cod`, the doclet occupies [0,15), the default
export [16,30), the export keyword [24,30), `unit` [31,35) and the first
semicolon [37,38). The second unit `cm` ends at 47 and has a separate
publication. Only `Plain` contributes a brand to the declaration report.

`measure_choices` distinguishes three consequences of the
[one-shot rule](../../compiler/Inventory.md#selecting-a-measurement-unit).

- `MeasureUse` gets `m` and `cm` via different providers and another
  module's independent `m` as `scale`. The defining file alone would
  wrongly reject the first two. Name equality alone would lose the third.
- `MeasureBatch` requests two different units from `Lengths` separately.
  They come from different definitions. The second request still reopens
  one provider and fails.
- In `MeasureErrors`, `{ m, missing }` fails. The next request for `m`
  succeeds. The spelling without `./` at 3:22 reopens the provider.
  At 4:23 `Lengths.distance` reaches the original `m` again. This
  refusal leaves `Lengths.other` available. A later request for the
  brand `Plain` also succeeds. Using the selected unit as a type and
  omitting an initializer give the last two of five replayed errors.

## Which name starts the next statement?

[RequestTie and RequestCall](prepare.sh) differ by one comma.

```cod
using "./Measures.cod" unit(k)()
using "./Measures.cod" cm
using "./Another.cod" m as other
func later()->T { val bad <- ; return 1 }
```

In the first line, a separator before `unit` would leave an omitted
selector followed by a call chain. A separator after `unit` would
request that name and leave `(k)()`. The grammar cannot use the
provider's exports to settle this. [Read.cod](Read.cod) checks the
unresolved word at [23,27) and the [reader limitation](../../compiler/Inventory.md#a-call-after-a-module-path)
at 1:24. The next request for `cm` succeeds.

Change the first call to `unit(k,)()`. Under [CoD v0.11.0 comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#comma-separated-lists)
`(k,)` cannot group an expression. Now the first request selects the
default `m` and the statement spans [23,33). The second request reopens
the same unit source, giving a finding at 2:24. Both reads still reach
the other provider and the initializer at 4:30. Both fail. Replaying
the retained findings reproduces the original messages after the
parse run has ended.

## Keep the guard after a slice pattern

[Mirror.cod](prepare.sh) imports equality for
`(.. /- val d:Int64) | d == -1`. The [case reader](../../compiler/Parser.cod)
keeps the annotation on the [step binding](../syntax/README.md#read-the-fields-of-a-mirrored-pattern)
and the guard outside the pair. An initial `val lo` or `_` becomes
the start field only when followed by a range separator inside the
parentheses. This lets the ordinary heads keep their own bindings.

[Read.mirrored_heads](Read.cod) checks all fourteen arms after the read
fails. At 8:11, `(.. /-)` has a written marker and an empty field
site at the close. At 9:12 the second endpoint of `(_ ..= val hi)`
violates the requirement that at least one bound be blank. The reader
reports `val` and retains both fields.

The next three arms leave one hole each. The missing name in
`(val ..)` sits at 10:10 on the separator. In `(val lo: ..= /- _)`
the colon survives and the missing type ends at 11:14, where the
inclusive separator starts. In `(.. /+ val :T)` the name is missing
at 12:16 and the annotation still belongs to the step. The
[visitor](../syntax/Infix.cod) prints `?` for these zero-width sites.
In `(val by .. /+ val by)` the first and last `by` name bindings.
The final arms, the initializer finding at 18:28 in the next routine
and its following return all survive.

## Resume an open list at the result arrow

In [InputClose.cod](prepare.sh#L358-L367) the callback in
`proc check(here body() -> void throws Inner-> void throws Outer`
owns the first arrow. The [ordinary routine](../../compiler/Parser.cod#L4468-L4490)
calls [through_close](../../compiler/grammar/reader/Reader.cod#L158-L174)
after consuming the opener. The list uses the enclosing arrow as a
boundary at the start, after an item or after a comma. The item itself
still consumes any arrow inside a callback or function type. This
keeps a trailing comma from requesting a spurious parameter. See
CoD v0.11.0 [comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#comma-separated-lists).

The [observer](Results.cod#L762-L784) checks that a written close ends
the input span. With no close, the nonempty span ends at the result
arrow and `Routine.missing_input_close` records the insertion there,
even after a comment and line break. The observer prints `<)>` for
that insertion and `(?)` for a wholly absent list.

Deleting `Inner` as well leaves a missing exception type at the same
arrow. In `relay` the [project client](Read.cod#L2836-L2852) expects
both findings at 3:39. The outer `throws Outer` survives. The project
fails and reports the bad initializer at 7:10. Its retained syntax
still includes the last routine returning 42.

## Keep a missing parameter in its list

[ParameterGaps](types/ParameterGaps.cod) leaves a position between
`a:UInt64` and `b:UInt64{2}` and another at the start of the nested
`here accept` signature. Each missing parameter has a zero-width name
at the comma. The [visitor](Results.cod) checks that the position has
no type, callback or action contract. The list reader consumes the
comma and continues. The single trailing comma after the default
adds no position.

[Read](Read.cod) checks the two parameter findings, the initializer
finding in the next routine and the retained `return 42`. The project
fails. A parameter after a final pack still stops the signature.
See CoD v0.8.8 Source [Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists).

## Keep the delimiter after a missing parameter type

In `proc first(a:, here visit(ref x:, y:T, z:) -> void) -> T` each
colon requires a type. The reader retains an empty type name at the
following comma or close and leaves the delimiter for its own list.
The [observer](Results.cod) checks that the type is present, has zero
width and points at the delimiter. It sees the written `ref` on `x`,
the intact `y:T` and the rest of the signature.

The [client](Read.cod) compares the three findings followed by the
two missing initializers in the next routine. It checks both bodies,
including `return 42`, after reading the repair. The damaged read
fails.

In [ParameterNames](types/ParameterNames.cod) an initial `:` leaves a
zero-width name at the colon. The first parameter keeps `UInt64` and
its default `{2}`. The nested `here step` input and the final parameter
each lack both name and type. Read checks an identifier finding at each
colon and a separate type finding at the inner comma and outer close.
The tree retains the return of `42`. Missing colons, incomplete marked
prefixes and unfinished type applications can still stop the routine.
See CoD v0.8.8 [Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists)
and [Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#argument-binding-and-defaults).

## Recover a missing requirement after a bar

The [prepared input](prepare.sh) ends the first requirement list at
the opening brace of the routine body.

```cod
proc first() -> A from X | {return x}
proc later() -> UInt64 { val a <- ; val b <- ; return 42 }
```

The [reader](Read.cod) checks three findings in order at (1, 28),
(2, 35) and (2, 46). The second term has the empty span [27, 27)
at the brace. A list without a bar has no second term. Both missing
initializers and the return of 42 survive. Supplying the term removes
the first finding. Only the fully repaired revision succeeds. The
observer also reads a fourth revision with both terms missing. In
`from | {return x}` it finds [23, 23) before the bar and [25, 25) at
the brace, followed by the same two initializer findings. All four
trees remain live through the final read.

A missing first term leaves a written bar for the list. Either
term can leave the next clause, owner, binder list or
body opener for its reader. A native head or a method requirement can
end at a semicolon. An ownerless function parameter can end at a comma
or closing parenthesis. A stored function still needs its owner.
A complete reading with a term named `from` or `in` takes precedence.
Damage without a recognized boundary can still stop the declaration
read. This covers the written clauses in CoD v0.8.5
[Incoming bindings and checked departures](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#incoming-bindings-and-checked-departures).

## Two operators return one mapped receiver

The two factories take the mapper and the source in opposite orders.
The mapper's written function type retains the checked ceiling and
the owner. Both results and both constructions use the same symbolic
product `(<$>)`. Formation keeps a separate local table for symbolic
products, so the call method can resolve its receiver independently
of the two infix declarations. The product's written publication mark
stays in the syntax. Selecting a symbolic product as a type in another
world and resolving constructors remain open.

[SymbolicReceivers.cod](types/SymbolicReceivers.cod) declares two
local products. The standalone `export func` marks the preceding
routine named `func`. The next line starts `proc ((·)[I]).(())`.
The second opening parenthesis starts a symbolic type head followed
by an application bracket. Treating `proc` as the name in a header
`export func proc(` would lose both the mark and the method.
The observer checks the mark, all three bodies, the call operator
on `((·)[I])` and the named method on `(const (<$>)[UInt64] in O)`. The opening
bracket after the symbolic name distinguishes the type from a call
such as `(+)(x)`. The receiver keeps the inner operator spelling,
arguments and any written owner. See CoD v0.8.8
[Short and explicit instance receivers](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#short-and-explicit-instance-receivers).

With only `export data (·)[I]` in a provider, selecting `(·)` still
reports a missing published operator. Adding a ranked free family of
that name permits its selection and infix use. Neither route grants
the consumer permission to add a method to the symbolic product.

[Mapping.cod](types/Mapping.cod) selects the two operator families.
In both orders `<$>` at 700 binds more tightly than `<&>` at 500.
Only the selected family supplies an infix spelling. See CoD v0.8.5
[One mapped receiver family](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Monad.md#one-mapped-receiver-family)
and [Selecting user-defined infix operators](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#selecting-user-defined-infix-operators).

## Composition by function or procedure

The full `(·)` head gives `K` two alternatives, `func` and `proc`.
The [declaration observer](../declarations/Check.cod) retains the
choice, both narrower heads and their fields. In the first position
of a symbolic product, a bare word uses the ordinary parameter syntax.
Formation relates it to the full head after collecting callable-kind
parameters. Without such a head, a binder named `proc` stays a binder.
With one, a narrower head must name a declared alternative once and
match the number of non-owner slots. The placement owner is inherited.

The [reader](Read.cod) checks all four same-spelled callables and
the two call operators separately. The stored functions retain their
checked ceilings and owners. In [Mapping.cod](types/Mapping.cod)
`f · g · h <$> input` groups as `(f · (g · h)) <$> input`.
This slice handles a leading callable-kind choice on symbolic products.
Determining operand kinds and selecting constructors remain open.
See CoD v0.8.5 [Type family specializations and callable kind](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#type-family-specializations-and-callable-kind)
and [Function and procedure layouts of composition](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Monad.md#function-and-procedure-layouts-of-composition).

A [prepared edit](prepare.sh) removes the publication from the `proc`
overload and puts `default export` on the `func` overload alone. The
[client](__main__.cod) uses the default selection for composition
and selects only `(<$>)` explicitly. The retained return in `chain`
still groups as `(f · (g · h)) <$> input`. With only a mark on the
symbolic product, no default supplies the infix family. A product
declaration can retain its own prefix on the full or narrower head.
Cross-file selection of the symbolic type remains open. See CoD v0.11.0
[Publication prefixes and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#publication-prefixes-and-module-defaults)
and [Selecting user-defined infix operators](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#selecting-user-defined-infix-operators).

## Read all three binding receivers

In a separate request the [reader](Read.cod) takes the unmodified
8,846-byte monad entry as its root, with `bundled` as the source
directory. It checks the published import and its four selectors,
including the relative spelling `./Operations.cod`. Only the entry
and this 658-byte sibling open. The retained tree covers 31 routine
declarations and the `Monad[Ordinary]` implementation.

`BoundValue`, `BoundReference` and `BoundAction` keep distinct leading
inputs. The reference retains its mode, target access and owner. The
nested action retains its own result, checked ceiling, requirements
and owner. After each leading input comes `R...`. The binder `R...`,
this signature occurrence, the formal `rest:R...` and the forwarded
argument `rest...` have separate spans. A bare `R` in an application
occupies one argument position. The reader leaves interpretation of
the formal as a bound pack or a homogeneous variadic to the binder's
consumer.

[Mapping.cod](types/Mapping.cod) selects the five operator families
from the installed entry. At right 800, right 900 and left 1700,
`f $ g · h \ i \ j $ k` groups as `f $ ((g · ((h \ i) \ j)) $ k)`.
These reads exercise formation and grouping. They do not match pack
components, check a call or run the binding operations. See CoD v0.8.5
[Formal parameter packs](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#formal-parameter-packs)
and [Binding one argument](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Monad.md#binding-one-argument).

## Forward a caught failure

The [prepared upload](prepare.sh) compares two cases inside the same
typed catch. In the status check, reaching `() -> throw;` requests a
fresh `UnexpectedCaseError`. In the retry decision, `() -> { throw; }`
forwards the incoming failure unchanged. The [visitor](Returns.cod)
finds the direct fallback at bytes [214,219) and the bare statement,
including its terminator, at [315,321).

The prepared `Tip.cod` uses the [relay's explicit selection](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#L599-L607)
and wraps the [catch that reports the incoming tip](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#L625-L629)
in `relay`. After `report(e.tip)`, the visitor finds `throw e;` at
[161,169) and its name `e` at [167,168). This statement supplies
an existing value. The reader keeps that operand even inside a catch.
When it identifies the object matched by the nearest active catch,
propagation uses the incoming tip. Another object keeps its own identity.
The reader cannot decide this from the spelling of the binding.

The upload uses an explicit `-> void` and `UInt64` for the job ID.
The reader retains the propagation request. Later checking must
establish that the catch still owns the incoming exception.
See CoD v0.11.0 [Exception construction and propagation](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#exception-construction-and-propagation).

## Wrap an exception

In the released [relay and retry layer](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#L599-L607),
`relay` can ask for a wrapper outside a catch because it supplies
`e` explicitly. In the prepared `Wrapper.cod`, the [visitor](Returns.cod)
finds the statement at [133,148), `from` at [141,145) and the operand
at [146,147). Inside the catch, `retry_layer` supplies `caught` at
[323,329). In `Incoming.cod` the same handler uses `rethrow;` at
[310,318). It requests a new wrapper around the incoming tip.

The [cause clause](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/SymbolicDynamicScope.md#L2183)
in `rethrow from(caught);` keeps its grouped operand even with a
callable or type named `from` in scope. Deleting just the operand
leaves a written clause and a finding at the semicolon. The reader
does not determine whether a supplied object identifies the matched
exception, or whether the wrapper is `RethrownException` or
`RethrownError`. See CoD v0.11.0
[Exception construction and propagation](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#exception-construction-and-propagation).

After an unfinished `using "./Actions.cod" log as`, the separate
name in `rethrow from failure;` leaves the alias missing at `rethrow`.
The statement keeps its cause. A symbol such as `@cause` or the
call `@load()` also starts an operand here. Deleting `failure` leaves
a second finding at the semicolon. In contrast, `log as rethrow` can finish
before a separate `from(failure)` call or `from <- value` transfer.
To start a grouped-cause statement beside such a selector, close
the selection first. Line breaks alone have no effect.

## Construct an exception with a cause

In `Domain.cod`, change the wrapper in `retry_layer` to
`rethrow DomainError() from echo(caught);`, adapting the
[identity example](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#L645)
to the existing catch binding. After the read, the [visitor](Returns.cod)
finds the statement at [310,350), the constructor at [318,331), the
keyword at [332,336) and the call at [337,349). The constructor ends
at its own closing parenthesis even when the cause needs repair.

The verb matters when the clause is absent. In a catch,
`rethrow DomainError(details);` requests the incoming tip as its
cause. `throw DomainError(details);` asks for no cause. In
`throw from(caught);`, `from` is the constructor name. With
`rethrow from(caught);` the parentheses instead group the cause
of a standard wrapper. These are [CoD v0.11.0 construction and
propagation](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#exception-construction-and-propagation)
examples for the reader. The edit supplies neither the implementation
of `echo` nor a definition of `DomainError`.

In `Save.cod`, the [published wrap helper](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/SymbolicDynamicScope.md#L2188-L2190)
uses `from` both as the keyword at [87,91) and as the supplied
exception at [92,96). The example uses `7:UInt64` in place of the
[retired suffix](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/NumericLiterals.md#L28)
in `7u64`. The [retry example](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#L105-L107)
sits inside a procedure so the same visitor can follow both statements.
The call `take_failure()` ends at 185. The field list occupies [186,254)
and the statement ends at 255, after its semicolon.

Deleting the cause leaves an empty operand at the opening brace and
keeps the fields. A full scope such as `{{ return take_failure() }}`
can itself supply the cause. A call inside an argument can still
take a trailing body in `take_failure(read() { supply() })`.
At the outer call the reader takes a single brace as the start of
the fields. It can read `(take_failure() { supply() })` before the
fields, but cannot yet separate two successive single-brace lists
there without the grouping.

After a defaulted selection, `throw SaveException from original`
begins a statement. After an unfinished alias it leaves a missing
name at `throw`. A selector can still finish in `throw as from` or
`log as throw` before `rethrow from failure;` or `val from <- 3`.
In `log as throw` followed by `assert from()`, the assertion owns the
call. The reader uses the ordinary statement and prefix probes here.
End the selection explicitly if a contextual type name can start
a separate item there.

## Locate a fresh exception budget

In [CoD v0.11.0's fresh construction examples](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#capacity-at-a-fresh-construction-site),
both the constructor and the allocator take an argument named
`capacity`. In the prepared `Cost.cod`, the visitor follows two lists
after the read. The first arrow at [62,64) delivers `requested` to
`QuotaError`. The constructor ends at 74. The second arrow at [102,104)
delivers `50000000:UInt64` to the allocator. The reader retains the
`in` and `region` tokens and the parentheses at [85,114) separately.
The example puts the throw inside `quota` and updates the
[retired spelling](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/NumericLiterals.md#L28)
`50000000u64`. The original spelling gets a migration diagnostic.

In `fail_job`, the budget `diagnostic_bytes` occupies [234,250) before
the fields at [264,281). Delete ` -> capacity` after that budget and
one finding at the close accounts for both missing sites. Delete only
the budget and a missing expression remains at the arrow. Only the
constructor can request a default with `-> capacity`. A leading comma
leaves a gap, and only a second supplied value triggers the count error.

These are syntax observations. Checking must reject a fresh budget
on a rethrow or a construction with a cause. Execution must prepare
ordinary arguments before acquiring the region and field initializers
after acquisition. The visitor does neither.

## Which block owns the next word?

In [ReturnNumber.cod](prepare.sh), `return 10u64;` ends a function
body. The caller needs the [retired suffix finding](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/NumericLiterals.md#L28)
on `10u64`, with the suggestion `10:UInt64`. The standalone full scope
inside `return {{ return 1.5f32; }}` needs its own finding on
`1.5f32`. A rule allowing a final bare word in every value block
would silently turn each suffix into another statement.

Now compare three bodies from the [retained tree](Read.cod).

```cod
{ if (flag) return 10u64; }
{ if (flag) return 10; u64 }
{ if (flag) { return 10u64; } u64 }
```

In the first two, the [guard](../../compiler/Parser.cod) owns a
`SingleReturn` block containing just `return 10`. The enclosing function
can reach the separate `u64` result on the false path. The final
semicolon in the first body extends that sibling. In the third body,
the return ends a braced group. Its adjacent suffix is damaged.
The outer `u64` survives in its own slot. See CoD v0.11.0
[Establishing a callable result](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#establishing-a-callable-result)
and [Delimiters and literals](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#delimiters-and-literals).

The [visitor](Results.cod) also sees a separate call in
`return 10u64();`. The opening parenthesis lets the word start
a call. The reader reports the three suffixes and a later broken
initializer, reaches EOF and fails the read.

## Keep an omitted routine result

In `Upload.cod`, the [published upload example](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#L450-L461)
goes straight from `send_job(id:u64)` to `throws UploadInterrupted`.
The [signature visitor](Results.cod) checks the empty marker and result
at the end of the inputs and the absence of a written result type.
The procedure can finish normally after the upload. Checking must establish
its void result and determine whether the written name `u64` resolves.

The next definition, `func pick(u64:UInt64) { val n <- 10u64; }`, also
omits its result. The visitor sees the initializer `10` and the separate
tail `u64`. The absence of an arrow cannot decide that this function
returns void or turn the tail into a retired suffix. See CoD v0.11.0
[Establishing a callable result](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#establishing-a-callable-result).

## Pass an exception to an audit helper

The prepared `Audit.cod` keeps [the two upload routines](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#L521-L531)
together. The helper first receives `id:u64`, then
`exception failure:UploadInterrupted`. The [signature visitor](Results.cod)
reads the mode, name and target separately and finds `audit_id(id)`
before `throw failure`. In `exception:UInt64` the colon follows the
name directly, so the parameter has no written mode.

The helper must propagate the supplied object. It has no lexical
access to the incoming tip of the caller's catch. The transfer of
responsibility at entry and cleanup if auditing fails belong to
checking and execution. See v0.11.0 [Exception ownership across control flow](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#exception-ownership-across-control-flow).

## Return an exception holder

The prepared `Take.cod` reads [CoD v0.11.0's take_tip](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#L485-L487).
The caller supplies the selected exception to the helper. A visitor
can follow the owning parameter, the result mode `exception :`, the
separate `Exception` type and the returned name `x` after the read.

Only the colon after `exception` selects this result mode. A result
spelled `exception` or `exception[Problem]` remains a type. Deleting
only `Exception` from the written result leaves a missing type at the
opening brace and keeps the body. Determining which object the caller
hands over and when the helper relinquishes ownership requires checking
and execution.

## Construct an exception for return

The prepared sources keep three [CoD v0.11.0 factory bodies](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#exception-construction-and-propagation).
The visitor reads the owning result and follows the return expression
after the parser finishes.

* [Diagnostic.cod](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#L125-L131)
  supplies a fresh budget before the field initializer. The target
  occupies [140,153), the budget expression [165,171) and the braced
  fields [185,214).
* [Translate.cod](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#L147-L154)
  selects `original` as the cause before the fields. The cause ends
  at 229. The braced list starts at 230.
* [Failure.cod](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#L239-L243)
  uses the default placement. The field list follows the type directly.

An extra routine in `Translate.cod` calls
`record(make exception SaveException(f()) from g(), audit)`.
The inner constructor ends before `from`. Deleting `g()` leaves an
empty cause at the comma while `audit` remains a separate argument.
Deleting the constructor list as well leaves both gaps at that comma.
A written `()` or `{}` still has its own pair of delimiters in the tree.

The reader keeps `make exception(x)` available for an ordinary type
named `exception`. To construct an exception of type `from`, write
[`make exception from(x)`](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/SymbolicDynamicScope.md#L2183).
These are syntax examples. They do not supply implementations of
`record`, `f` and `g` or verify placement, transfer or cleanup.

## Receive an exception holder

The [translate_for_job helper](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#L168-L175)
in `Translate.cod` borrows `detail` in `original`, receives the result
of `make exception` in `wrapped` and returns it. In
[submit](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#L239-L251)
in `Failure.cod`, `exception d:SaveError <- diagnostic(id)` precedes
a call to `inspect(d)` and a separate `throw d`. The `retry` variation
first copies a parameter named `make` to `id`. In
`val id <- make exception d:SaveError <- diagnostic(id)`, the colon
keeps `make` as the first initializer and starts the annotation of
`d` in the next statement. The `failed_batch` syntax example uses the
long spelling and keeps the same nested application
`BatchError[Batch[UInt64]]` on the result, the local and the factory.

Both [declaration spellings](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#L234)
give an `OwnedException` statement. The visitor follows the binding,
receiving type and initializer on that statement. Its `holder` records
the optional `own`, the `exception` keyword, the colon and the transfer
marker. Deleting just the receiving type leaves an empty type at
`<-`. Deleting the initializer before a semicolon keeps a separate
initializer gap.

The [selector boundary](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ModuleWorlds.md#L730)
matters when the declaration follows a path. Compare these two edits.

```cod
using "./Actions.cod" own
exception d:SaveError <- diagnostic(id)
```

```cod
using "./Actions.cod";
own exception d:SaveError <- diagnostic(id)
```

In the first, a provider exporting only a default `log` lacks the
requested `own`. In the second the semicolon ends the directive and
the declaration retains `own`. Removing the line breaks changes neither
reading. A complete `log as own` also leaves a short declaration.
After just `log as`, the short declaration still starts at `exception`
and the alias is missing.

## Throw a factory result

In `Propagate.cod`, `fail_job` changes the return in `translate` to
a [direct throw](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#L138).
The expression still constructs one object. The [visitor](Returns.cod)
follows the statement's value to its `ExceptionMake` detail. In
`fail_job` the cause precedes the fields. In `retry` the cause follows
the argument list. Each cause belongs to the factory expression.
The statement has no second cause, budget or field list.

Compare [the named construction forms](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#exception-construction-and-propagation).
In `throw make()` or `throw make from caught {}`, the type is named
`make`. In `throw make exception from(caught)`, the type is named
`from`. In the latter case `caught` is an argument. The reader records
these sites for checking. It does not construct a trace or propagate
an exception at runtime.

In `ThrowReceiver.cod` a call to `.report()` follows the outer field
list. The preceding `log as throw` completes the selection. In the
second request the call to `.wrap()` supplies the cause **before**
the outer fields. The path selects defaults and `throw` starts a
statement. Both requests reach the same `Actions.cod`. The provider
has no exported name `throw`.

After an ambiguous path or alias, a damaged argument such as
`E(id,,x).report()` still leaves the receiver visible. The missing
argument is diagnosed once. With `E(f(],,b).report()` the unmatched
delimiter stops the factory reader before the dot. An unterminated
`log as throw` then gets a missing alias too. Writing the semicolon
after `throw` fixes the selector boundary independently.

## Follow an exception batch through a loop

The [prepared](prepare.sh) `Drain.cod` wraps the
[released sequence](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#L301-L310)
in `proc consume() -> void`. The three operations have different
[collection contracts](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Collections.md#L142-L146).
The callback on `visit()` borrows the current item. The local
`exception selected:Error` receives the holder removed by `take_at(i)`.
In `for exception e:Error <- batch.exceptions.drain()` each handoff
delivers one holder to the body.

[Results](Results.cod) visits the callback on the first call, the
separate local receipt, and then the receipt and generator on the
iteration. Either a single-brace body or a full scope stays on the loop.
A call inside a generator argument still takes its own trailing body.
In `DrainGaps.cod` the missing type is at 2:22 on `<-`. The generator
is missing at 2:25 on the first brace. The body and the later initializer
at 3:18 survive.

After a module path, `for` can still complete the selection before a
short exception declaration. Terminate the path with `;` to select
defaults before this loop. Reading the header leaves validation of the
handoff and [loop scope](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Iteration.md#loop-body-scope)
to checking.

## Annotate a failed batch

The [prepared](prepare.sh) `RelayBatch.cod` passes a batch failure
to `inspect`. The first argument in
`inspect(failure:BatchError[Batch[UInt64]] -> problem, audit)` keeps
the applied `Batch[UInt64]` inside the annotation. The call keeps
the label and its second argument. In the next call, `[slot]` after
the completed application indexes the annotated value. In the last
call `ptr` belongs to the argument of `BatchError` and `.tip` selects
a field on the value. The [visitor](../syntax/Infix.cod) uses angle
brackets around an annotation's arguments so that a following indexed
read remains visible. See CoD v0.11.0
[Source, Delimiters and literals](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#delimiters-and-literals).

In `inspect(failure:BatchError[Batch[UInt64)`, both lists end at
the insertion site before the call's closing parenthesis. The same
input close survives in `cache[inspect(failure:BatchError[Batch[UInt64)]`.
In `inspect(cache[failure:BatchError[Batch[UInt64)` the index needs
its own missing close too. Outside parentheses a stray `)` does
not supply that boundary.

## Locate a typed catch

The [file observer](../files/Read.cod) returns from both the protected
group and its handler. In the [source observer](../sources/Read.cod),
the return at byte 2502 in `check_edits` follows the entire `try` statement. The
[retained sites](Returns.cod) show the protected block, the `catch`
keyword, the input including its parentheses, the binding and type
spans and the handler block. In `catch (failure:const IOException)`,
`const` has its own site. In `catch (e:T)` that site is absent. The
[project observer](Read.cod) is also a clean entry through the
installed library.

In the [prepared](prepare.sh) `Catch.cod`, the rejected batch is a
`BatchError[Batch[UInt64]]`. The word `exception` names the binding in
`catch (exception:const BatchError[Batch[UInt64]])`. The visitor finds
the outer list at [92,107), its applied argument at [93,106), the
input through byte 108 and the handler starting at 109. See CoD v0.11.0
[ExceptionControl](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#L431).

In `CatchGap.cod` deleting the type after the colon leaves its empty
site on `)` at 4:9. The body and the initializer error at 5:18 survive.
Deleting only the final `]` from `Catch.cod` leaves the missing close
at 3:52, before the input's own `)`. Each nested list needs its own
close. Deleting the first argument and the close together gives
`BatchError[)`. The missing close and argument are both at 3:39.
A forbidden owner clause can still stop the reader.

In `Attempt.cod`, `catch (exception)` keeps its input at [51,62)
and its binding at [52,61). The body starts at byte 63. A handler
and a case binding use the same optional `TypeAnnotation` for a written
colon and target. The omitted annotation has no colon or type site.
CoD v0.11.0 [Exception declarations and catch bindings](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#exception-declarations-and-catch-bindings)
gives that binding type `Exception` during checking. The source tree
retains the omission.

After `log as export try { return }`, a following
`catch(e) { report(e) }` keeps `export` as the alias. If a receiving
list follows the call instead, as in `catch(e) {{ result <- value }} := f()`,
the alias is interrupted. That request never opens the provider.

## Follow a second handler and finally

[AttemptHandlers.cod](prepare.sh) places the complete
[CoD v0.11.0 E2 example](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#L1313-L1330)
inside `proc retry()`. The [visitor](Returns.cod) reads the protected
group at [19,36), a readonly target at the first catch, and the binding
with omitted annotation in the next. The finalizer keyword starts at
142 and its block ends at 172. The same list can hold only a finalizer.
A try requires at least one catch or a finalizer. The clause span runs
from the first keyword through the last body. A trailing semicolon
belongs to the statement.

[MissingHandler.cod](prepare.sh) removes every clause. The protected
group still ends at byte 46. The empty list at [47,47) identifies the
insertion site on the enclosing brace at 3:1. The read fails there
and also reports the unrelated initializer at 4:14. With a semicolon
immediately after the group the gap moves to 2:24. In a quoted code
block it can fall at the apostrophe of the closing pair. These are
statement ends. A written handler keyword without its body remains a
separate error.

In the original excerpt without the procedure wrapper, change only
the second header to `catch (error:BatchError[Batch[)`. The two missing
closes and the empty argument are at 5:33. The second body and
`finish_attempt()` remain reachable. Appending `val later <- ;` on
its own line still gives 10:14. A header without a following block
or before a real receipt can instead be a call. A semicolon before
`catch(e) { touch() }` keeps a separate call with a supplier. A call
to `finally()` stays independent after a handler too.

This covers statements. Value-producing try expressions, category
checks, exception matching and cleanup remain open.

## Follow a deferred block through its own handlers

[DeferredGroup.cod](prepare.sh) wraps the first handler form from
[CoD v0.11.0 ResultsAndCleanup, Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#deferred-registration-and-execution)
in `proc attempt()`. The [visitor](Returns.cod) finds the deferred
block at [27,38), the catch at 39 and the finalizer at 73. The list
ends with the finalizer body at 95. A finalizer can also appear alone.
A semicolon after the deferred block leaves a following `catch(e)`
with a supplier as a separate call. A receipt after the call stays
separate too.

A deferred block and its clauses cannot use an outer case arm's
fallthrough destination. Moving a bare `fallthrough` there in
[`add_sheet`](#receive-a-tally-slot-and-a-byte) still stops at the
closing brace expecting a transfer marker and loses the later
initializer. At the module boundary, write a terminator
after a path-only directive before `defer { body() }`. Otherwise
the reader can take `defer` as a selector with a member list and
stop at the call's opening parenthesis.

## Visit deferred failures without a delayed block

[DeferredVisit.cod](prepare.sh) wraps the [CoD v0.11.0 H-541
example](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#L893-L900)
in `proc drain()`. The [visitor](Returns.cod) follows the three
registrations in written order. H starts at byte 104 and has no
delayed group. Its catch and optional finalizer share the clause list
at [110,186). D1 and D2 start at 187 and 238, each with its own
block. Even `defer {}` retains a group. The distinction matters when
checking which failures can reach a handler.

At a statement start, `defer catch(e) { report(e) }` supplies a catch
binding with omitted annotation. After `using "./Actions.cod" log as`,
`defer` instead completes the alias and the following call has a
supplier. The same choice holds after the path alone and for
`catch(e:E)`. A terminator immediately after the path leaves the whole
registration for the statement reader. With `catch(e:const E)` and a
handler body, the readonly type rules out an ordinary call. An
unfinished alias then gets its own finding without loading Actions.

The handler form requires a catch. A call such as `defer catch(e);`
has no handler block. Failure coverage and execution remain separate.
See [Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#deferred-registration-and-execution).

## Locate the final deferred call

[DeferredCalls.cod](prepare.sh) uses the native cleanup form from
[CoD v0.11.0 NativeInterop](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/NativeInterop.md#L111)
and the [nested factory](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#L775).
In `defer init(res_var)()`, the [visitor](Returns.cod) finds the
acquisition list at [31,40) and the empty final list at [55,57),
after the comment. In `defer factory(a())(b())` the outer call
has the factory call as its callee and the call to `b` as its argument.
The eventual executor must prepare both argument calls and the
factory at registration. Only the final invocation waits.

A named or dotted callee followed by a call opener starts this form.
The [grouping step](../../compiler/Grouping.cod) checks the outer
operation using the completed vocabulary. Appending `.field`,
`:void` or `+ other` with visible addition fails at the operand.
An unresolved operator or missing right operand keeps its own
finding. The enclosing statement retains later errors.

A handler body distinguishes a deferred visit from `defer catch(e);`.
The name `defer` can itself be called or used as a receiver or an
infix operand. After a path or `log as`, `defer` can complete the
selection before a separate call. A path terminator starts a new
statement. Wider callee forms and execution remain open.

In [EmptyCalls.cod](prepare.sh), deleting the final `)` of
`defer init(res_var)()` leaves an empty list at [40,59), including
the intervening UTF-8 comment and CRLF. Its missing close is at 3:9.
The semicolon ends the statement at byte 60. In `defer f(g(;` the
outer list at [72,75) contains the call to `g`. Its empty inner list
at [74,75) needs a close at the same 4:15. The [observer](Read.cod)
checks both findings, the statement end at 76 and the independent
initializer at 6:14. In `cache[init(res_var)(]` the enclosing index
alone consumes the bracket. An unmatched `]` outside an index or
an opener at end of input can still stop the read.

The same final call can take a [positional clause and a trailing
supplier](#keep-each-clause-on-its-call). Its argument list still
ends before `where`, even when the whole call ends after the body.

## Read the generic expression drafts

[TakeNode.cod](reader/TakeNode.cod) selects the same `ResultSlot` through
the two installed children. Its ASCII `forall` clause declares a type
followed by a read-only owner. The [observer](Read.cod) also retains
separate trees from the unchanged [slot](../../bundled/pcl/ExpressionSlots.cod)
and [expression](../../bundled/pcl/Expressions.cod) files as entries
in the streams project. It checks the seven type declarations across
the pair, all 66 routine names and extents, the twelve signatures
starting with a callback and the signature and body of `create_frame`.

The reader keeps the order of type and owner parameters. The
`ExpressionDrafts` head retains the default `D = T` with its written
marker and name. The fields, constructor and case receiver keep
`Pending[T,D]` separate from its initializer writes and placement.
See CoD v0.8.5 [Declaration and call clauses](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#declaration-and-call-clauses),
[Generic clause introducers](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#generic-clause-introducers)
and [Values and member types](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#values-and-member-types).

[Leaves](../slots/Leaves.cod) selects the same `ResultSlot` through the
installed entry and the slot child. The retained synonym
`NameSlot = ResultSlot[Name]` keeps the written family and argument
separate. Its `parse` caller uses `NameSlot` beside `ResultSlot[Decimal]`.
The two leaf declarations have identical fields.

For this synonym the [formation step](../../compiler/Formation.cod)
resolves both names in the defining world. The original package, file
and name of the argument travel with the corresponding family key when
published. Two paths to the same application merge. Selecting the
unapplied family or a different member under the same name conflicts.
The permission to extend a selected type stays at the imported
spelling. A local argument confers no permission on a selected family.

This step forms applied synonyms only for a one-parameter product and
one plain named product argument, including aliases of either. It
does not fill defaults. The syntax admits simple names as arguments
and defaults.
Cap members and reference symbols still accept only owner binders.
[Lexical records](#distinguish-view-types-and-owners) can mix type
parameters and owner roles. Constraints, nested applications,
substitution and checking remain open.

## Distinguish type names from contracts

Under [CoD v0.8.6 Source, Type names](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#type-names),
`val`, `ref`, `ptr`, `const` and `forall` cannot name a type.
[FieldNames.cod](types/FieldNames.cod) uses all five as fields.
[ResultNames.cod](types/ResultNames.cod) keeps an owner named `val`,
a function named `forall` and a result supplied by an action.
In the signature of `relay`, the [view binder](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#view-and-argument-contract-binders)
identifies the two bare occurrences of `val` as a result contract.
The same rule applies to the output of `func(UInt64)->val` in both the
parameter and result of `forward`. Its input still names a type.
An argument binder on one action parameter applies only to that parameter.

[BadNames.cod](types/BadNames.cod) follows a valid signature with
`-> val forall[T]`. The earlier binder cannot supply this result.
The reader reports the result at 2:16, the synonym target at 3:14,
an unrelated unresolved type at 4:14 and a missing initializer at 5:35.
The project fails even though the later routine closes.

Selection checks a local alias when the original declaration identifies
a type. A written argument mode establishes a type operand. A bare
argument can instead name an owner or a pack. Such arguments stay
unclassified unless formation already knows the corresponding slot,
as in a synonym of a single-parameter product. General application and
contract checking remain open.

## Read the diagnostic renderer

The [file-backed observer](__main__.cod) reads all 13 routines of
[Diagnostics.cod](../../bundled/pcl/Diagnostics.cod) in order. It checks
the recursive decimal call, the two digit alphabets including their
quotes and both `utf8_slice` calls nested under `out.append`. Each
upper bound retains its addition and type annotation. The separate
[rendering client](../render/README.md) checks the rendered bytes.

## Keep a misplaced call between real arms

In [DirectItems.cod](types/DirectItems.cod) the reader returns both
arms of `case flag of { audit(); true -> 1; false -> 0 }`. The
[case collection](../../compiler/Syntax.cod) also retains the call
as a separate statement through its first semicolon. The first arm
has no prefix. In `score`, a second semicolon prefixes `true`.
In `visit`, the arrow in `audit(flag -> item)` labels the argument.
The call between arms breaks any sharing of a terminator with the
next arm. Both [result](../syntax/Infix.cod) and [statement](Results.cod)
visitors interleave the items by position, copying the misplaced span
verbatim. A case containing only `audit()` has a misplaced item and
no arm.

[Collection](../declarations/Check.cod) accepts a well-formed call.
[Local checking](../../compiler/Revision.cod) reports its placement
at the start of the statement even after an exhaustive match. The
[project reader](Read.cod) keeps all three call findings and the later
independent errors. A missing argument or an unknown operator has its own
finding. A misplaced `audit().amount` or `audit() and enabled` still
groups as an expression without a second demand for a discard.
See CoD v0.11.0 [Direct case items](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/DomainLanguageDesign.md#case-body-items).

The next two cases in `visit` contrast a declaration with a
[receiving head](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control).
The `=` after `ref item:const Node in O` introduces a misplaced
binding. The following `ref var ->` receives a name in a real arm.
In the value case, `val n:UInt8 <- ;` has both a placement error and
an empty initializer at the semicolon. The second `val n:UInt8`
instead leads into an arm arrow. Only that arm receives its subject.

The reader recognizes named and dotted calls and ordinary local
`val` and `ref` bindings here, including a leading `const`. It looks
for the initializer marker beyond a simple target or a reference
target with flat arguments and an optional owner. The ordinary
statement reader retains the name, target and initializer.

In `update`, the same two writes as in `stock` are misplaced. The
reader keeps `selected = reserved;` before the first arm and
`selected <- 4;` between the two arms. A call, field, index or
write after a name rules out a short head. In the result case the
transfer inside `choose(mid <- input)` belongs to the argument.
The following `=` assigns to the indexed slot. Its missing source
is at the first semicolon. The second prefixes the wildcard arm.
The later initializer still has its own error.

In `pending`, the slot alias `if` appears alone before a semicolon.
The reference `assert` appears alone after both Boolean arms. Each
is a misplaced expression. Neither word introduces a complete
control statement there. The last case has just the expression
`42` and no arms. Its case list keeps that one misplaced item.
By contrast, in `true -> selected; false -> 1` the name supplies
the first arm's result.

The ordinary statement reader still distinguishes `throw;` from
the name `throw` before a closing brace. Both are misplaced here.
Only the direct catch-all body in `_ -> throw;` supplies the
[explicit throwing fallback](../syntax/README.md#distinguish-an-explicit-throwing-fallback).
A receiving head, guard bar or wildcard stays on the arm path
even when the arrow is missing.

Two consecutive calls can each end with a semicolon. In
`audit(); ; job.finish(); false -> 0` the extra separator precedes
another misplaced item instead of an arm. This edit can still stop at
the dot. Other expression starts, function-valued targets and further
declaration forms remain open.

## Distinguish a slot alias from a receiving arm

In [stock](types/DirectItems.cod), `ref retained = current` selects
the current target. The next line `ref var selected -> current`
names the slot itself. The following `selected = reserved` and
`selected <- 4` are a rebinding and a transfer respectively. See
[the stock example](https://github.com/e-wrks/cod-lang/blob/v0.11.0/docs/IdiomaticCoD.md#choose-independent-state-a-borrowed-target-or-an-existing-place)
and CoD v0.11.0 [Declared place aliases](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#declared-place-aliases).

Later in `stock`, `ref var if -> current` names the same slot.
The immediate `=` in `if = available` identifies a write to it.
The transfers `return <- 6` and `assert <- 7` likewise start with
names. The final `return` still ends the procedure. The same test
keeps `else = reserved` after a completed branch separate from an
`else` block. See CoD v0.11.0 [Delimiters and literals](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#delimiters-and-literals).
This test requires an identifier. The reserved words `while` and
`knowhow` remain unavailable as names.

The [visitor](Results.cod) reads the optional leading `const`,
optional `val`, `ref` or `ptr`, `var` and arrow from the alias sites.
The name and source expression stay on the statement. In
[Parsing.cut](../../bundled/pcl/Parsing.cod) the field alias has no
explicit mode. In `visit` the same statement grammar keeps the
misplaced `ref var selected -> current;` separate from the following
arm, which binds a name spelled `var`.

In the prepared `SelectPlace.cod`, `using "./Actions.cod"` before
`var cuts -> current` selects defaults. The written arrow needs
`var` to start the statement. After `log as` at the same boundary,
the missing receiving name instead leaves the request incomplete.
In `log as var` before `var other -> current`, the first `var`
is the receiving name and the final `var()` calls it.
See CoD v0.11.0 [Module worlds](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ModuleWorlds.md#L730).

After a path, `ref` can itself be the selector or the receiving name
in `log as ref`. In either reading a following `var selected -> current`
has an inferred mode. A terminator immediately after the path allows
the next statement to begin at `ref`.

In `slots`, `var a in O -> p` claims that the binding slot of `p`
belongs to O. The target annotation on the formal `ref p:Node in O`
alone cannot prove that. In `const ref var item:const Node in O -> box.item`
the field's owner matters. The leading `const` restricts changes
through the slot alias. The second restricts access to the target.
The [two owner roles](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/CallableViewsAndCaptures.md#L156)
must remain available to checking.

The [reader](../../compiler/Parser.cod) keeps each `const` separately.
In `var in:const in O -> box.item`, the first `in` names the alias.
Only the second introduces a slot owner. Here the writer restricted
target access without specifying a type. In `var a:const in -> p`
the complete type name is `in`. In `:const in in ->` the last
word names the owner. A result clause cannot follow the target
here, so `:const throws in ->` keeps the type `throws` and diagnoses
the missing owner. A bare colon or a written owner
clause with no name before the arrow gives an empty type or owner
at that arrow. Both edits in `slots` leave the later initializer
visible. The probe recognizes named types including nested arguments.
Checking slot kind, access and lifetime remains separate.

In `visit`, deleting the place from `var cuts ->` before a semicolon
leaves an empty `MissingOperand` at the semicolon. The reader keeps
the actual arrow, the update of `cuts` and the later initializer
error. The same gap at a group or code block end leaves that close
with the enclosing block. A damaged arrow can still stop the read.

## Keep the byte reader's guard with its case arm

The file-backed client reads [ByteInput.cod](../../bundled/pcl/ByteInput.cod)
with the actual Choice, RuneInput and Characters dependencies. It checks
the 18 routines in order, including the two `take_byte_run` declarations.
In `match_word`, the `Decoded` arm receives `value` and renames `past`
to `end`. Its receipt ends at the closing brace. The guard has a single
`|` and the expression `following(value)`, followed by the arm's own
`->`. The ordinary expression reader keeps `||` as one operator. See
CoD v0.11.0 [Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control)
and [Case expressions and branch-local variables](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/DomainLanguageDesign.md#case-expressions-and-branch-local-variables).

[Preparation](prepare.sh) removes just the predicate in `BareBar.cod`.
The [reader](Read.cod) accepts the edit. The arm keeps the bar, has
no predicate and still enters the same body for a matching pattern.
The fallback has no bar. A second edit in `UnfinishedGuard.cod` leaves
`following(value) && ->`. The right operand is missing at the arrow,
76:74. The next routine has an independent missing operand at 100:25.
Both findings survive in order, along with the original arm body,
fallback, cursor update and later routines.

## Distinguish bare bars from incomplete guards and results

[Preparation](prepare.sh) takes the original `is_custom` routine from
[WorkingDiagnostics.cod](../../bundled/pcl/WorkingDiagnostics.cod) and
adds guard, transfer and policy cases. The [observer](Read.cod) keeps
the damaged and repaired trees live. Removing `diagnostic.custom`
from `is_custom` leaves a missing subject at `of`, at 2:17. Both
arms survive. Removing the first pattern `null` leaves its empty span
at the arrow at 2:22. The result `false` still belongs to that arm.
Removing `true` from the last arm leaves a missing result at the closing
brace at 2:37. The wildcard still belongs to this second arm.
In the next case, `null | ready && -> ;` has a missing operand at
the arrow and a missing result at the semicolon. The arm
`_ | -> ! }` has a bare bar and a missing operand at the brace.
Each gap has zero width.

The final `inspect` routine reuses the `Decoded` receipt from
`match_word`. In the edited statement, `following(value) &&;`
lacks both an operand and the rest of the arm. The missing arrow
and operand are reported at 36:73. The receipt marker and the
arrow are both empty there, and the arm has a missing body.
In the result case, `val n:UInt8 |;` has a bare bar. Only the
arrow is reported at 39:46, with an empty result at that same
position. Both wildcard arms and the later 40:18 initializer
remain visible. See CoD v0.11.0 [Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control).

In `update`, `case active <- of of { ... }` copies the parameter
named `of` and tests the new value. Delete just the first `of`.
At 6:27 the remaining `of` and the next significant token `{` introduce
the arms. The [visitor](Read.cod) finds the missing operand at that
word and both Boolean alternatives.

In `decide`, the author tests a parameter named `case`. The expression
`case case case of { ... } and ... of { ... }` uses two lists. The
innermost word names the parameter. Deleting it leaves one list
more than a reading with an ordinary name can use. The reader reports
the missing subject at 9:22. The stock check in parentheses has
its own deletion at 10:20, with `and not locked` before its outer list.
The observer checks every arm and both grouped conditions in each
read. The later initializer still gets its own finding at 13:30, and
`return 42` survives.

The arrow and delimiters remain available to the enclosing case.
Only a direct result of a case expression receives a missing result
at a semicolon or closing brace. A written block keeps its own
statements. A statement case implies no required result here. See
CoD v0.11.0 [Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control).

## Receive a tally slot and a byte

On a hit in the [tally example](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/CollectionsAndBuiltinContainers.md#L113-L120),
`ref count -> { count <-:+ 1 }` receives the slot to update. The
[prepared cases](prepare.sh) include the [audit before the lookup arms](https://github.com/e-wrks/cod-lang/blob/v0.11.0/docs/IdiomaticCoD.md#L1888-L1892).
The wildcard first calls `audit_lookup(sheet)`. Its `fallthrough`
requests that matching continue with the miss and hit arms. The
visitor prints `resume` before the written control statement to check
its classification. In `level`, the result arm `val n:UInt8 -> n` names a byte.
The [visitor](Read.cod) checks both uses after the reads return.

Deleting just `UInt8` leaves the written colon and an empty type site
at the arrow, 21:58. The name and the result survive. The unannotated
`ref count` has no colon and needs no repair. See CoD v0.11.0
[Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control).

The last routine is [`merge_custom_messages`](../../bundled/pcl/WorkingDiagnostics.cod).
Its inner hit receives `ref messages:const CustomMessage in P`.
Deleting only `P` leaves a type ending at the written `in` and an empty
owner name at the arrow, 29:53. The outer receiver still names `P`.
The visitor checks both cases and the call to `union_messages` in the
innermost arm after the repair.

## Group Boolean words at the operator site

[Logic.cod](types/Logic.cod) declares a function named `and`. The
[client](__main__.cod) runs its verdict and separately reads the file.
The initializer `true and (false)` yields false. A split at `and` would
leave the flag true and call the function. A written semicolon makes
that split explicit. A line break alone does not.

The retained return groups `flag or (true && not(true))`. Each binary
node carries the written operator's byte range. The grouping table
gives `or` and `||` rank 1000, and `and` and `&&` rank 1100. Prefix
`not` keeps its spelling at the same rank as `!`. The Lean seed
executes this caller. Production grouping leaves evaluation to later
stages. See CoD v0.8.6 [Symbolic tokens and operations](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#symbolic-tokens-and-operations)
and [Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#standard-operator-vocabulary).

## Recognize a saved diagnosis

[Snapshots.cod](../bundles/Snapshots.cod) asks whether a visitor received
the saved diagnosis and whether a separate registration is distinct.
The project client reads this file with no comparison family selected.
The retained return groups as `(saved is current) and (saved is not copy)`.
Both comparisons associate left at 1200. The second operation spans
`is` through `not`, including intervening comments if present, and retains
the second word's own range. The right operand starts after it.
In `saved is not::@reject`, the qualified name instead begins at `not`.

This establishes syntax. A checker must distinguish reference identity,
which needs proof of a shared owner, from a comparison of the owners
themselves. See CoD v0.10.0 [Reference identity](https://github.com/e-wrks/cod-lang/blob/v0.10.0/spec/Source.md#reference-identity)
and [Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.10.0/spec/Source.md#standard-operator-vocabulary).

## Keep the rest of a routine after an incomplete expression

The [project client](Read.cod) reads a [two-site edit](prepare.sh)
of `match_keyword`, then the complete original [ByteInput.cod](../../bundled/pcl/ByteInput.cod)
in a second region. The older tree still has `val past <- first + ;`
and `session.error.offset <- past + ;`. Both additions keep their left
operand, operation and zero-width right operand. The cursor stays
at the semicolon for the statement reader. Both findings prevent
acceptance. The observer compares the remaining statements, all three
returns and all 18 routine names in both trees.

A closing brace also works for an ordinary enclosed statement. A
[quoted code block](#keep-the-quoted-bounds-guards) needs its adjacent
`'}` instead. The reader leaves that pair for the block and still
groups transfer sources at the usual [rank 100](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#standard-operator-vocabulary).
At module level only the semicolon serves this purpose. A missing initializer or
transfer source with no expression remains a different finding.
A bare return has no expression. An explicit group still needs its
own close. The reader makes no insertion from a line
break alone. See CoD v0.8.6 [Delimiters and literals](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#delimiters-and-literals)
and [Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#standard-operator-vocabulary).

## Read the routines that group expressions

The [project entry](pcl/__modu__.cod) also re-exports `Fixity`,
`Fixities`, `InfixTable` and `infix_table` from the real Fixities child.
[Preparation](prepare.sh) copies [Vocabulary.cod](../../compiler/Vocabulary.cod)
and [Grouping.cod](../../compiler/Grouping.cod) unchanged. Reading Vocabulary
selects `Ranks` and `RankOrdinal` from Grouping and the operators from Formation.

The [visitor](Results.cod) follows the [selected bodies](Read.cod) and compares four routine names in Vocabulary and 41 in Grouping
in source order. In `Arguments.append` it checks both insertion paths
and the common tail update. A prepared argument already contains its
mode, ellipsis or written label and marker. Linking it needs only
`const owner N`. The parser uses `append_value` with `owner N` to
allocate an unmarked node for an expression, including an empty site
prepared by the element reader. See CoD v0.8.8
[Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#owner-qualified-construction).

The observer reads the multiplication, addition and grouped
subtraction in `below`. In `rank_of` it checks the indexed rank read and
the conversion to `RankOrdinal`. In `fits` it checks the source edge,
grouped Boolean conditions and indexed associativity read. These are syntax observations under the selected
operators. The [worlds client](../worlds/README.md) exercises the
grouping operations themselves.

## Read working diagnostics

The [project](prepare.sh) reads [WorkingDiagnostics.cod](../../bundled/pcl/WorkingDiagnostics.cod)
and its actual [byte comparator](../../bundled/pcl/DiagnosticByteOrder.cod).
The [observer](__main__.cod) compares all 31 routine names and inspects
the return from `contains_token_span` and the condition in
`expect_token_span`. Each `case` retains its subject once. Closed arms
carry the written block or the direct expression, in order, with the
head, binding and arrow spans. Ordinary `ref bytes` and `const ref`
remain distinct. See CoD v0.8.5 [Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#case-heads-and-control).

[Formation](../../compiler/Formation.cod) checks the receiver once
selections are complete. `import` grants permission on the written
name. Another binding for that same type can still lack the grant.
Repeated selections of one binding accumulate permission in either
order. A transparent synonym keeps a local nominal declaration's
permission through any number of aliases. A synonym of a selected
type cannot copy the import grant from its original spelling. The declaration of `expect_token_span` stays with its receiver.
Selecting it as a free routine fails. See CoD v0.8.5
[Visibility and family identity](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#visibility-and-family-identity).
The reader also admits the applied product receivers used by Rules.
Overload resolution at a use site remains separate.

## Keep each clause on its call

[OperatorCall.cod](types/OperatorCall.cod) selects `(<|>)` from the
[installed monad entry](../../bundled/monad/__modu__.cod). In
`p <|> q() where [T]` the clause belongs to the call to q. In
`(<|>)(p, q) where [T]` it belongs to the call to the operator.
The [visitor](../syntax/Infix.cod) checks the outer parentheses and
renders the inner symbol alone between them, omitting the comment.
Choosing a method and matching T to a binder require signature checking.

In [OperatorErrors.cod](types/OperatorErrors.cod) the two operators in
`p ⊗ q ⊕ (⊙)(x)` have equal rank and opposite directions. The reader must
report the need for parentheses at `⊕` even though the callee `⊙` is
unavailable. Expect both findings and the later missing initializer, in
that order.

[QualifiedOperator.cod](types/QualifiedOperator.cod) selects only the
two heads. The observer reads `M::(>>=)(x,k)` and
`Alternative::(<|>)(p,q) where [T -> A]` as module statements, then
checks the two qualified names again in source order. The expression
ends at the operator's closing parenthesis before the arguments.
The qualification's suffix covers just the operator token, even across
the comment. The [private operation](../worlds/README.md#publish-one-operation-through-a-head)
checks the same distinction in a diagnostic.

The formation code calls `text_bytes` and `bindings` with labeled
actuals. The [placement input](types/Placements.cod) passes several names
to an inner invocation and to successive calls. Each invocation keeps
one `CallClause` from `where` through the closing bracket. Walk `items`
and each `Argument.next` in source order. An actual keeps its own
mode, operand and optional marker and label. A plain name such as
`here` need not yet have a type or owner role. An applied type keeps
its inner arguments. A quantity keeps the unit and its parentheses.
The [syntax observer](../syntax/__main__.cod) checks those sites and
both occurrences in `chosen(two) where [n2 -> N, n2 -> N]`.
Checking a repeated binding needs the selected signature.

### A clause before the next call

CoD v0.11.1 [Calls](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Calls.md#declaration-and-call-clauses)
gives each invocation one clause before any supplier. The subsequent
[working clarification](https://github.com/e-wrks/cod-lang/blob/48011b87a5f6477387987d75bd3f91efad4307d3/spec/Source.md#a-call-clause-or-an-indexed-read)
chooses the first legal `where` clause when an indexed statement would also fit.
In `return build() where [N](x) where [T]` the factory takes N, and
the invocation of its result takes T. Both calls belong to the return.

At `17c5dd7f` the reader stopped at `where` before a second pair.
A first correction at `190477ec` silently split `f() where[Cell[T]]()`
into `f()` and an indexed call. A list of simple names missed both
`Cell[T]` and `g(i)`, which can spell a quantity just like `UInt32(Row)`.
At [the corrected pin](../../compiler/Inventory.md#a-clause-before-the-next-call)
the first clause keeps those arguments. The extra parentheses in
`f() where[g((i))]()` force an independent indexed call.
A semicolon in `f(); where[Cell[T]]()` does the same.

Compare the following sites in [Placements.cod](types/Placements.cod).

* In `place`, `where(placed)` follows a labelled clause. The call
  `where(next)` follows the positional `where [N]` on `outer(placed)`.
  Both start a separate statement. The semicolon after `where(next)`
  leaves `where[i] <- first` as an indexed transfer. Without it the
  transfer would target the result of `where(next) where[i]`. Under CoD v0.11.0
  [Source § Delimiters and literals](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#delimiters-and-literals)
  both readings survive a horizontal join. The word must not continue
  the expression. In `outer() where [N] and(y) <- 1` the reader keeps
  `where[N] and(y)` together as a provisional destination. The example
  makes no claim that the result can be written.
* The [prepared](prepare.sh) `ReservedLink.cod` changes the reservation
  in [connect](types/LinkTarget.cod) to `fresh = reserve() where [D]`.
  The clause ends at the bracket. The next symbol starts the independent
  call `@transfer.register(child, fresh)`, even on the same line. The
  transfer and final assignment follow in the same group. This checks
  syntax only. It supplies no transfer session.
* In `place`, `outer(next) where [N]` precedes the field write
  `init::@module.changed <- true` from [change](writers/Restoration.cod).
  Only an identifier, `::` and a complete symbol establish this
  qualified start. The qualifier, separator and member remain on the
  second statement. A direct call such as `Log::@record()` has the
  same boundary. The next `outer(next) where [N]` precedes the
  `behave init::@reject()` from [item](writers/Restoration.cod).
  The ordinary operand rule recognizes `behave` or `perform` with
  a free or qualified symbol and its opening parenthesis. The verb
  alone cannot establish that boundary.
* In `place`, `if[i] <- first` writes to an indexed destination.
  The next `if (ok) {}` ends at its own closing brace. The following
  `else[i] = placed` is a separate assignment. Neither branch word
  can introduce an array operand here. See the separate
  [return and assertion question](../../design/Parsing.md#an-indexed-destination-beside-a-return-or-assertion).
* In the `if` test, `visit(items)` takes both `where [Item]` and
  `(item) => { observe(item) }`. The call `outer(placed) where [N]`
  ends before the [reserved word `while`](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#L125)
  and its test opener. In that test, `ready()` takes its own
  `where [N]` immediately before the closing parenthesis. The source
  of the `for` loop invokes `pick` with `where [g]`, then calls its
  result with `(two) where [n2, s2]`. Each test requires one expression.
  An independent indexed statement cannot begin there. These are
  syntax checks on the [invocations](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaration-and-call-clauses).
  The reader does not check the result types.
* In `select`, both case subjects keep their own clauses up to the
  written `]` before `of`. Each result of the conditional keeps a
  clause before its own closing brace. The single unnamed input in
  `make T { fallback() where [B], }` ends before the optional comma.
  Each of these five sites requires a single expression. A
  callback header requires names. In `(a,g() where [T]) => {}` the
  binding error still covers `g()` alone.
* In `guarded`, `test(x) where [T]` and `valid() where [B]` end
  before their respective case arrows. The named return delivers
  `pair(y) where [T]` to `first`. In `next() where [N -> O] -> second`
  the first arrow labels a clause actual and the second delivers
  the result. A missing label before `]` leaves the delivery arrow
  available. Removing the delivery arrow itself still fails.
* In `choose`, the first default contains a single expression.
  The second retains a caller's `return` and its semicolon inside
  the two brace pairs. Both calls keep their positional clauses.
  The direct statement arm ends before `;` and the next arm has
  the name `where`. The direct result in the second case ends at
  the bracket in `next() where [T]`. The following `forall | ok`
  starts a guarded arm without a separator.
* In `build() where [N] { val total:UInt64 <- count } := inspect()`,
  the brace cannot continue an indexed destination. The call ends at
  `]` and a separate statement receives `count`. Without `:=` the
  same braces enclose a trailing supplier with a local value binding.
* `build() where [N] where[i,j].p <- first` retains the first clause
  and a separate write through the two indices.
* `build(); where[i].p <- second` explicitly ends the call.
* `(build() where [N]).p <- third` takes the field of the invocation.
* In the initializer for `branch`, `where [Request, B]` belongs to
  `maybe`. The next statement begins with `case branch`. That pair
  cannot continue an indexed destination, and the index cannot be
  the final value with another statement following it. The same
  distinction applies at module level, in a full scope and in a
  CodeBlock. A call spelled `case(x)` supplies no such evidence.

In [Suppliers.cod](types/Suppliers.cod), the module statement gives
`visit(items)` both `where [Item]` and `(item) => { observe(item) }`.
The trailing `:void` discards the result of the whole call. The return
in the full scope of `fetch` gives `build()` a clause and a niladic
supplier with a full body. The written `=>` rules out an independent
indexed destination, even across line breaks. The same decision
applies to a written `where` inside a CodeBlock. See CoD v0.8.8
[Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#standard-operator-vocabulary).

A following brace also rules out an indexed destination. In
`init(res_var)() where [Item] { log() }` the final call owns the clause
and the supplier. In `prepare(items) where [Item] {{}}` it owns the
empty full scope. With `{{}} := receive()` instead, the call ends at
`]` and a separate statement receives the results. The [call suffix](../../compiler/Parser.cod)
already distinguishes those braces. The same decision works at module
level, in a CodeBlock, in the value of a full-scope statement and after
standalone `behave`. See CoD v0.11.0
[Declaration and call clauses](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#declaration-and-call-clauses).

In `init(res_var)() where [Item] where[i].p <- next` the first
`where` belongs to the final invocation. The second starts an indexed
destination. Replacing the write with `where [N -> W]` instead gives
a second clause on that same invocation, so the reader stops at the
second `where`. In `init(res_var) where [N -> W]() where [Item];` each
invocation has one clause. Reversing these clauses works in the
argument of `inspect(init(res_var) where [Item]() where [N -> W])`.
A separate `where(x)` or `where[i]()` can follow a consumed clause.
In a delimited argument such as `pass(f() where [X] where [Y])`,
there is no second statement position. A second clause fails there.

The same project keeps `where [Item]` on `prepare(items)` before
the semicolon. The next statement writes through the independent
destination `where[i]`. Inside `fetch`, the adjacent `'}` closes the
CodeBlock after `behave @visit(items) where [Item]`. An ordinary
group closes with `}`. At module level, the last clause belongs to
`finish(items)` even with trivia before EOF. In each case the reader
leaves the terminator for the enclosing rule.

Line breaks have the same effect as spaces under CoD v0.8.8
[delimiters and literals](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#delimiters-and-literals).
In `build() where[i].p <- second` the destination is the field of
the call result. To write to the field of an indexed value instead,
end the first call with a semicolon.

In a full callback, [read_request](../../compiler/grammar/Selections.cod)
returns `selection(r, published, level) where [N]` from its producer.
The first slot of `selection` is `owner N`. The call keeps its positional
clause before the close, a semicolon, a brace or another `where [`. The same
applies to a final call and to a transfer source. A second clause
on the same call is an error. After a consumed clause, a separate write through
`where[i].p` still owns its index. Compare `build() where [i]` with `build(); where[i]`.
Only the second ends in an independent indexed value. A variable named
`forall` can still supply the indexed tail in `build() forall[i]`.
Matching these actuals against a selected signature remains open.

Likewise a positional construction and a bare `null` take a placement
only when `in` is followed by an owner name. This leaves `in(1)` and
`in[1] <- 42` available to the next statement.

### Suggest where at a call

In [QuantifiedCall.cod](types/QuantifiedCall.cod) the first call
writes `forall [Item]` before a trailing callback. The second writes
`∀[N, T -> ]`. The [reader](Read.cod) checks the original six-byte
word and three-byte glyph in the findings. Each expects `where` under
CoD v0.8.8 [generic clause introducers](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#generic-clause-introducers).
The missing label at the second close and the later initializer
still have independent findings. The structural rendering uses
`where` for both clauses and retains the callback and empty label.

This recovery applies only at the first clause position on an
invocation. The glyph `∀` cannot name a table. A declined
`forall` can start an independent indexed call. In
[Placements.cod](types/Placements.cod), `build() forall[i](placed)`
keeps two calls. The first call has no generic arguments.
An ordinary `forall(42) where [UInt64]` also keeps its callee.

### Recover a name after the call clause is certain

In [UnclosedClause.cod](types/UnclosedClause.cod), the reader sees
`return g() where [T;` without a complete positional list or an arrow.
It tries an indexed destination and finds no transfer. The first
finding expects a “call clause or indexed transfer” at `where`. The
second expects `]` at the semicolon. Adding just the bracket gives
`return g() where [T];`, a positional clause under CoD v0.8.8
[Declaration and call clauses](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaration-and-call-clauses).
The failed read retains the call without a clause, then the provisional
brackets as a separate expression. The missing `]` belongs to that first
bracket after `where`. In `retry` the written `]` in
`g() where [items[i]; audit()` belongs to `items[i]`. The outer gap
is at 2:43 before the semicolon. In `end` the bracket and statement
both end at the closing brace. The observer visits the recovered
expressions, `audit()`, and the independent initializer gap at 4:30.

The distinction comes from the closing span returned by
`Reader.through_close`. A closed `where [items[i]];` without a transfer
still stops. So does `where[i](cache[);`, where only an inner bracket
is unclosed. Neither edit authorizes a choice of call clause or indexed
operation. A labelled clause such as `where [N -> A;` already belongs
to the call under [CoD v0.11.0 Calls § Declaration and call clauses](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#declaration-and-call-clauses).
The missing bracket leaves the clause on that call.

In [ClauseGaps.cod](types/ClauseGaps.cod), the arrow in
`g() where [X -> , , Y]` settles the role of the brackets. The first
comma has a missing label at its start. X keeps its arrow and an empty
label. At the second comma a whole generic argument is missing. That
item has an empty name and no binding. Both findings cover one byte.
The [observer](Read.cod) requires the two independent findings in order
and renders the items as `X->?,?,Y`.

The outer invocation keeps `[N, T -> ,]` and its trailing callback.
The one trailing comma ends the list after T's missing label.
[The list reader](../../bundled/pcl/Parsing.cod) consumes each separator.
The clause reader reports the missing name without advancing.

In `apply` a final label or actual can end at the semicolon where
`]` is missing. A trailing comma adds no argument. At 12:21 the
missing bracket and missing label share the semicolon. At 13:30
the missing `)` of `inspect` and the missing `]` of the inner clause
share another semicolon. The inner `g()` keeps both parentheses.

At 14:29 the written `)` belongs to `inspect`. The inner clause ends
just before it with an empty label and a missing bracket. At 15:36
both the clause and the surrounding index need a closing bracket.
The read retains `audit()`, the missing initializer at 18:30 and
`return 42`. A right parenthesis outside a round context and a bare
EOF still cannot supply that boundary.

Compare the two arrows without a preceding value on the same invocation.

```cod
f(-> S, t) where [N -> A, -> S,]
```

The first ordinary argument [requests a default](../syntax/README.md#visit-the-operands-around-a-default-request).
In the [generic clause](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaration-and-call-clauses)
the second item requires an actual. The finding covers both bytes of its
arrow. The empty actual sits at the start of that arrow and keeps the
binding to S. The visitor renders `f(->S,t) where [N->A,?->S]`.
With `[N -> A, -> , T]` the next comma also needs an identifier finding
for the missing label. T remains the last item.

CoD v0.8.8 [comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists)
require a finding for an empty item. Recovery here needs a committed
clause. Both `where [N,,M]` and `where [-> S]` retain a missing
actual. In `pass(f() where [])` the empty clause also needs an actual.
At a statement boundary `where[]` can instead be an indexed value.

## Separate nested construction from an indexed destination

[Placements.cod](types/Placements.cod) uses the positional part of
[install_first_entry](../../bundled/containers/HashIndex.cod) through
`in O`. The constructor owns the two outer type arguments, both
arguments of `Entry`, and the two values `capacity` and `null in O`.
The following `val mark <- make` ends before the indexed field write
`table[slots[i]].n <- mark`. The token after the outer bracket rules
out a constructor in that statement.

The lookahead reads name lists and their delimiters. It leaves any
empty slots for the type reader once construction is established.
A missing closing bracket can still stop collection. The excerpt
stops before `by manager`. The [complete construction](#keep-the-manager-with-its-construction)
is checked separately.
See CoD v0.8.6 [Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Storage.md#owner-qualified-construction)
and [Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#comma-separated-lists).

## Select the launch arguments in a dependency

[RequireOperand.cod](types/RequireOperand.cod) reads the v0.11.0
[command dependency](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ModuleWorlds.md#command-body-and-host-modules)
with an explicit selection for `>` and `<=`. The [prepared project](prepare.sh)
also forwards `argv` and `exit` from that dependency as `arguments`
and `stop`. Its client selects both names again from `os/__modu__.cod`.
Both routes reach the same original definitions.

After a bundled read resolves that exact builtin file, [formation](../../compiler/Formation.cod)
offers the global `argv` and the procedure family `exit` as public names
without default marks. The caller needs no symbolic installation.
A project copy conflicts even if the installed file is absent. A damaged
catalog publishes neither name. The ordinary files in `os/path` and
`os/file` have no such privilege.

This read checks selection. Supplying the [host values](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#host-modules),
checking use of each global and executing the initializer are separate.
The [seed caller](../../design/LeanSeed.md#terminate-only-after-preparing-the-status)
also runs this dependency with and without an empty operand.
The compiler process receives its own host arguments. With an explicit
source selector, the launched program sees that written spelling at
index zero when present. A deployed program receives its own host vector.

## Replay a completed read

After `read_project` returns with an entry revision, visit
`Document.findings` through the [compiler namespace](../../compiler/__modu__.cod).
Each `ProjectFinding` keeps one selected pcl diagnostic and the reached
text for its byte offsets. Follow `next` for dependency completion order
and the bundle order within each file. Follow `note`, when present, to
the private declaration and the corresponding denial in the client.
The [conflict list](#keep-the-current-parse-session-private) gives the
declaration-side reports after the file findings.

For [one checked write per record](../delivery/README.md#two-requesting-sites-and-one-declaration),
use `render_finding(messages, finding)` on each finding, then
`render_conflict(messages, row)` on each declaration conflict. Each
client record includes its own declaration note where present.
Each declaration record includes all its requesting sites.

To append the entire report again use `render_findings(messages, doc)`.
This needs neither the original builder nor any open file. The
[observer](Read.cod) compares the two renderings with the expected
bytes, including the installed path prefix. The project still fails
on any error. The links grant no access to a rejected declaration.

In the [Tied.cod edit](prepare.sh), `g([x,}` stands alone at module
level. The brace belongs to no enclosing block. At 1:6 the terminal
declaration error comes first, then the missing `)`, then the missing
`]`. The [bundle](../../bundled/pcl/DiagnosticBundles.cod) orders
terminal failure ahead of registrations and equal registrations newest
first. Copying in reverse order or sorting again by byte could change
that result. Compare the [same expression inside a block](#keep-the-missing-argument-in-its-slot)
where the block consumes the brace.

## Distinguish read failures

The [project reader](../../compiler/Project.cod) has three outcomes for
a fresh tree and message builder. The [examples](Read.cod) inspect the
result while both are live.

| Outcome | What the caller can use |
| --- | --- |
| `true` | A complete entry and usable dependencies. Checking can begin. |
| `false` | Stop before checking. A damaged source may retain a complete or partial tree. A missing entry produces a message and leaves the document without a revision. |
| `IOException` | The read departed through the checked handler. A directory at the dependency path stops the read even when a bundled fallback exists. |

In [Pending.cod](prepare.sh), `First.cod` contains a missing initializer.
The entry has its own initializer gap and then selects an operator.
With the catalog available, the example checks the provider's finding,
the entry's file-top path to First and its initializer finding in order. The
entry's own error count covers the last two. The messages also include
the provider's error.

The same entry under `unreadable` encounters a directory in the project
slot for the catalog. At this revision the provider's message has
already been rendered. Both entry findings are still pending and the
entry has no retained revision. The observer checks the exception,
absent revision and exact earlier message, with no published finding
or conflict list. It leaves open how a
future reader should deliver pending findings on interruption.

The planned `cod` and `cfe` commands share this need. The current
[Lean entry](../../Main.lean) runs the seed. These examples inspect
messages in memory. [Command diagnostic delivery](../../design/Diagnostics.md#delivery)
also requires handling failed writes and final flushes before launch
or publication.

## Read a command entry as source

The [billing program](../../design/Building.md) selects `rate` and the
procedure symbol `@print`. The [project observer](Read.cod) reads
`__main__.cod` against two independent project roots and also requests
each revision of `billing/__modu__.cod` directly. The first return
still holds 42 after the second read gives 43. A compilation request
retains its own entry tree. A dependency contributes copied formation
facts. The retained text links also let observers read its syntax.
Those links confer no access to private names.

In the revised provider a separate method precedes `rate`. The
[body check](../../compiler/checking/Bodies.cod) follows the selected
definition to ordinal 1 and byte 58 there. Both the old client and
the client selecting `rate as amount` still reach ordinal 0 and byte
12 after the later read.

[Entry resolution](../../compiler/Inventory.md#free-names-in-a-command-entry)
keeps the procedure symbol at `@print` and the free family at `rate`.
In `rates/renamed/__main__.cod`, the observer reads `amount` at the
use site and still finds `rate` in the defining key. The two spellings
would diverge if the reader used the local alias as a new family.
Both carry the [same nullary header](../../compiler/Inventory.md#free-method-headers-for-command-entries)
returning `UInt64`. The [command check](../launch/commands.py) adds a
second `rate` with a scalar input outside the current header subset.
Both commands report its definition at `billing/__modu__.cod:2:13`
even when the use of `amount()` has no arguments.

The [launch operand check](../../compiler/Inventory.md#launch-operands-in-the-command-entries)
reads `rates/arguments/__main__.cod` with `argv` renamed to `words`.
When `words.size == 2`, the first read at position one has a proof.
Position two, position one in the alternative and position zero after
the branch all retain a runtime bounds obligation. The first
[checked call](../../compiler/Inventory.md#calls-in-the-command-entries)
also retains the launch input through its readonly `String` formal.

[Unit](../../compiler/Syntax.cod) keeps the written top-level statements
and qualified uses in order. A statement contributes its chains and
qualifications only when it closes. The observer checks the two
`behave @print(rate())` trees, a damaged initializer followed by an
intact `behave` (also after an unfinished selection), contextual calls
named `data`, `proc`, `func` and `export` beside declarations and an
unfinished call after a complete qualified use. In `Incomplete.cod`
both `behave Log::@stop()` and `behave Log::@discard(;` survive.
The second call closes by recovery before the semicolon. Its
qualification still needs checking. Only `@stop` is declared, so
the missing member at 3:13 precedes the missing `)` at 3:22.
Changing just the member leaves the close finding at 3:19.
Restoring just the close leaves the member finding. Either issue
fails the read even though the cursor reaches the end and a
following damaged initializer still reports at 4:14.

[Mismatched.cod](prepare.sh) replaces that semicolon with `]`.
No enclosing index owns it. The read stops at byte 80 expecting
an expression, with the bracket and newline still unread. Only the
first call and its qualification survive. The cursor remains
available after the project reader releases its run.

In the same example
`not::cmp("a":Rune, "b":Rune)` calls the operation through the renamed
`Comparable` head from `ordering`. Only the head was selected. The
observer checks the named qualification in source order alongside
the symbol uses, and both arguments on the ordinary call.
It also compares the
`requests()` call, five initializers and five symbol invocations in the
[Rules entry](../rules/__main__.cod). Selection from `std:io` here
covers `symbol from "std:io" @print`. A typo and a `var` selection
both fail. This records the procedure symbol separately from a
reference symbol. Supply and invocation checking, other procedure
symbol forms, initialization scheduling, execution and command
delivery remain open.

[Chained.cod](types/Chained.cod) calls functions named `proc` and
`func`. The observer checks `mark()` on each result, the annotated
argument in `proc(n).mark(n:UInt64)` and the literal in
`func(n).mark(4)`. It also checks both following `(Box).mark`
declarations with and without an input.

The [member dot](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#dot-tokens)
alone cannot decide between these readings. The reader matches the
whole list before checking for an exact `->`. With that arrow the
[receiver declaration](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#short-and-explicit-instance-receivers)
owns the parameters, result and body, including any damage there.
An unmatched list also stays on that diagnostic path.

The field `value` has no argument list. The observer checks its
[explicit discard](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context)
on `proc(n)`. The other overload of `func` returns a reference to the
Box passed to it. The observer checks the transfer to
`func(box).value` and the following read of `box.value`. A bare
`proc(n).value` still fails as a statement at the expression. An
arrow in `proc (Box).mark -> void` preserves the missing-list error.
The observer checks syntax, without deciding whether the transfer
has a writable destination.

See CoD v0.8.5 [Entry and lifetime](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#entry-and-lifetime),
[Project roots and entry files](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#project-roots-and-entry-files)
and [Builtin modules](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/BuiltinModules.md).

### Entry coverage

The [CoD v0.11.0 survey](../../compiler/Inventory.md#reader-survey-for-cod-v0110)
reads 158 compiler and example entries and separates 67 installed
publication probes from opening the same files as project entries.
It records the four project-side failures and follows a compiler edit
through damage and repair.

With the repository as project root and `bundled` as library root,
the [3bd04c3 survey](../../compiler/Inventory.md#entry-and-installed-reads)
and the [025a5d6 repeat](../../compiler/Inventory.md#integrated-reader-after-list-recovery)
each read all 41 example entries, including the nested predicate entry,
all 62 other modules at `examples/*/*.cod` and all 50 compiler files
cleanly as separate entries, 153 sources in each survey.
The [frontend run](../verify.py) translates and runs the reader clients.
Its roots client enumerates workload entries, direct workload modules
matching `workloads/*/*.cod` and all compiler sources in the candidate,
including [Progress.cod](../../compiler/grammar/Progress.cod). It reads
these files without executing the programs they contain.

The [common comma rule](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#comma-separated-lists)
allows a single final comma in a nonempty list without adding a slot.
The seven sites below were present in the [earlier sample](../../compiler/Inventory.md#coverage-samples-at-the-same-revision).
The four projects now read with their original bytes, including all
four literals in the manifest. Locations identify the closing brackets.

| Entry | Source locations |
| --- | --- |
| [bytes](../bytes/__main__.cod) | 9:1 |
| [manifest](../manifest/__main__.cod) | 16:1, 24:1, 32:1 and 40:1 |
| [render](../render/__main__.cod) | [Report.cod](../render/Report.cod) at 60:5 |
| [stream](../stream/__main__.cod) | 11:1 |

A trailing comma may also end the action inputs before `->`, including
a final pack expansion, or the two-part argument contract before `]`.
The contract retains its written quantifier when present. Both spellings
follow [View and argument contract binders](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#view-and-argument-contract-binders)
in the supported operation signatures. A single array axis, a condition
and a catch binding each remain one item without a separator.

## Limits

This is synchronous discovery under one project root and one bundled root. Supply a normalized entry filename and a fresh document.
The package and original path distinguish absent, present, active and
completed files for that request only. A failed file has no available entries. Errors are rendered
per file in dependency completion order. Discovery keeps copied publications for this read. They retire before
`read_project` returns. The caller owns the entry document and the builder
containing the rendered messages. The ordinary type path covers named declarations and transparent synonyms
ending in a local or explicitly selected nominal head. Alias cycles and
other bases, including unresolved builtin names, lack a supported target.
Array axes and elements use simple names. This client preserves those
spans without checking the types. General packages, module cycles,
member lookup on receivers, general family extensions, overload resolution, tool presentation and delivery through
the commands remain open. Only the then arm of an ordinary `if`
admits a [single-return guard](https://github.com/e-wrks/cod-lang/blob/v0.8.5/design/SymbolicDynamicScope.md#single-return-guards).
One semicolon can end that return before an `else`. The alternative and
[while body](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Iteration.md#conditional-loops)
require braces.
Construction covers named field writes, one unlabeled
[braced item](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#comma-separated-lists)
with an optional trailing comma, and [positional and labeled arguments](../syntax/README.md#keep-construction-arguments-in-caller-order)
on a simple type. Optional owner placement precedes a braced initializer or
follows a parenthesized one. Standalone expressions cover calls and explicit
discard. Transfer expressions inside parentheses support `<-` and `<-:+`.
[Formals, receivers and direct results](#distinguish-view-types-and-owners)
and [typed catches](#locate-a-typed-catch) can contain nested
applications. Action inputs still use the flat list. Iteration covers one named variable, a source
expression and a braced body. The optional
range step and inclusive ranges remain open. Definition doclets are
supported on routines, [named types, sum constructors and fields](#locate-a-type-doclet),
enum members, [caps and their direct members](#keep-the-current-parse-session-private),
[free variable symbols](#select-the-writer-hooks-by-default), knowhow
requirements and their operations.

## Read a name-only procedure installation

[Log.cod](writers/Log.cod) uses the two statements from the
[runtime logging example](https://github.com/e-wrks/cod-lang/blob/v0.8.8/design/SymbolicDynamicScope.md#runtime-logging)
with a local symbol declaration and a simple report parameter.

```cod
{{
    effect proc @log
    perform @log(report)
}}
```

The first statement ends at `@log`. Its `ProcedureInstallation` keeps
`proc` on `installation` and the symbol on `binding`, with no value.
A written semicolon extends the statement. The following call keeps
its own verb, symbol and argument. In `effect proc::@quote = f`, the
qualifier is a cap name and the installation marker is `=`.

A path alone before `effect proc @log` takes the provider's defaults.
After `X as`, the word `effect` still completes the alias. Close a
selector group or write a semicolon to end the request explicitly.
A parameter list or a shared header starting with `->` cannot
complete a name-only installation.

CoD v0.8.8 [Installing a declared symbol](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#installing-a-declared-symbol)
describes the later obligations. The reader leaves family selection,
incoming requirements, capture, scope checks and execution open.

## Keep a local method on its installation

[CurrentRate.cod](writers/CurrentRate.cod) follows the
[saved and current binding example](https://github.com/e-wrks/cod-lang/blob/v0.8.8/design/SymbolicDynamicScope.md#L463-L472)
with `UInt64` and bare numerals. In the prepared `OldRate.cod`, the
author writes `effect @rate <- 10u64;`. The reader reports the retired
spelling at 3:17 and suggests `10:UInt64` under CoD v0.11.0
[Postfix type annotations](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/NumericLiterals.md#postfix-type-annotations).
It keeps the two spans for `10` and `u64`, the later body and both calls,
and reaches the separate missing initializer at 9:14. The completed
read still fails. A following call in `10u64()` at this statement
boundary can start a new item, so the name stays with that call.

[Read.cod](Read.cod) checks five module statements. The first installs
10. The second supplies a local body for `@quote`, including the return
of `@rate`. Its block ends at the closing brace. The statement also
includes the semicolon. The third installs 20. The last two calls use
`perform` and `behave` respectively. The local method contributes no
ordinary routine or publication. Its signature belongs to the
installation even inside a routine with its own result.

The reader accepts both `effect @quote() -> UInt64 { return @rate; }`
and the form with `proc` after `effect`. The input list and exact
arrow distinguish this header from a selector named `effect`
followed by the call `@quote()`. Without the arrow that selector and
the alias in `X as effect @quote()` retain their prior readings. With
the arrow, the unfinished alias leaves the request uncommitted.

After a path, the reader treats `effect proc @quote() -> UInt64 { ... }`
as a local installation following a request for defaults. Write
`using "./Names.cod" { effect }` or `using "./Names.cod" effect;`
to finish selecting that name before a [lexical method](#check-a-lexical-procedure-method).
Shared headers and grouped local methods remain open.

See CoD v0.8.8 [Installing a declared symbol](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#installing-a-declared-symbol)
and [Installing a local procedure body](https://github.com/e-wrks/cod-lang/blob/v0.8.8/design/SymbolicDynamicScope.md#installing-a-local-procedure-body).
The observation covers syntax, qualification and grouping. It leaves
method compatibility, incoming bindings, capture and execution open.

## Read the inputs of a local method

[Use.cod](writers/scoring/Use.cod) selects the procedure symbol from
[Base.cod](writers/scoring/Base.cod) with `using`. Its local installation
retains the parameter `x:UInt64` on the method, then `perform @score(10)`
uses a separate call argument. The selection keeps the original symbol
identity. The local method adds no ordinary family entry, and Use
publishes no symbol for a downstream client.

Both `effect proc @score(x:UInt64) -> UInt64` and the shorter
`effect @score(x:UInt64) -> UInt64` can introduce the block. The
reader looks through only flat `name:T` pairs, an optional trailing
comma and the closing parenthesis to the exact arrow. Without it,
`effect` can still be a selector or alias before a direct call with
an annotated argument.

The ordinary parameter reader retains the names and type sites in
order. A parameter named `ref` in `ref:UInt64` has no mode. The
type in `x:ref` receives the usual type-name finding. Patterns, marked
parameters, owner clauses and matching remain open for these methods.
See CoD v0.8.8 [Installing a declared symbol](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#installing-a-declared-symbol)
and [Lexical selection, installation and invocation](https://github.com/e-wrks/cod-lang/blob/v0.8.8/design/SymbolicDynamicScope.md#lexical-selection-installation-and-invocation).

## Check a lexical procedure method

[Add.cod](writers/scoring/Add.cod) imports the procedure from
[Base.cod](writers/scoring/Base.cod). Its `proc @score(x:UInt64) -> UInt64`
has a body and contributes to the selected family. The routine starts at
`proc` and retains the symbol spelling, signature and body. It creates
no new family. Formation checks permission after all selections so the
import may also follow the method.

[Denied.cod](writers/scoring/Denied.cod) imports `@score` and selects
the same symbol as `@points` with `using`. The method on `@points`
fails at that spelling. The diagnostic includes the source paths and
the original `@score`. The graph still lacks the namespaces and family
UUID required by [Method identities in error reports](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#method-identities-in-error-reports).
[Use.cod](writers/scoring/Use.cod) installs a local body under `using`.
That operation needs no lexical extension permission.

The reader recognizes the method with an empty or flat
`name:T` list followed by the exact `->`. After a path, that header
starts a method following default selection. Without that header,
`proc @score` remains a selector and `export proc @score` a publication mark.
After `X as`, a bare method or local installation interrupts the
unfinished request. Close the group or terminate the alias explicitly
to bind it first. Checking method contracts, overlap and handler
execution remains open.

See CoD v0.8.8 [Declaring a symbol by kind or by type](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type),
[Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#public-selectors)
and [Lexical selection, installation and invocation](https://github.com/e-wrks/cod-lang/blob/v0.8.8/design/SymbolicDynamicScope.md#lexical-selection-installation-and-invocation).

## Publish the selected procedure through a method

[Points.cod](writers/scoring/Points.cod) imports `@score` as `@points`.
Its documented method starts at `export`. The reader keeps the doclet
separate and the routine remains a procedure. Formation checks extension
permission at `@points` before marking that family for publication.
A separate `export proc @points` has the same publication effect and
grants no extension permission.

[Same.cod](writers/scoring/Same.cod) selects `@points` from Points and
also selects `@score` from Base under the same spelling. These two
paths reach one procedure. Other aliases in the publishing module
keep their own publication marks.

[DefaultPoints.cod](writers/scoring/DefaultPoints.cod) imports the
same procedure under two names. The combined prefix on the method
marks `@points` for publication and default selection. The separate
mark publishes `@rank` alone. [SelectPoints.cod](writers/scoring/SelectPoints.cod)
omits the selector. Only its second mark fails, at `@rank`. An
explicit selector can still request that spelling.

The method starts at `default`, after its doclet. The reader records
the combined prefix with a flag. It requires the exact result arrow
after the matching input list. After `X as`, the contextual word
`export` still finishes the alias before a bare method. Likewise
`default` can be the selector or alias before an exported method.
A closed selector group or a semicolon ends the request before a
combined prefix.

See CoD v0.8.8 [Publication prefixes and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#publication-prefixes-and-module-defaults).

## Select the writer hooks by default

[Hooks.cod](writers/Hooks.cod) declares the defaults before publishing
the two names. The module doclet ends before the group. The variable
`@sout` comes from the installed string module and the procedure
`@flush` is declared here. Both keep their original identities.

[Flush.cod](writers/Flush.cod) imports the defaults and publishes the
variable and the procedure family. The bare method needs the import
grant. The following two requests have the same effect for this caller.

```cod
import "./Hooks.cod"
```

```cod
import "./Hooks.cod" { var @sout, proc @flush }
```

With `using`, either list supplies both names and permits the local
installation form. The lexical method lacks extension permission.
[HookKinds.cod](writers/HookKinds.cod) selects each public name
correctly and then requests each under the wrong kind. Both wrong
selectors still fail at the symbol tokens.

[DefaultHooks.cod](writers/DefaultHooks.cod) defines both symbols
locally. The description of the stream belongs to `@sout` and the
procedure has its own description before `@flush`. Each declaration
begins with `default export` after its doclet and ends
with the semicolon required by this reader. There is no default
group. [PublishHooks.cod](writers/PublishHooks.cod) omits the selector
and can publish both names. Its output table has no default marks
of its own. A forwarded alias also needs its own mark.

The same procedure declaration can be written
`default export symbol @flush:proc() -> void;`. The reader keeps
the prefix span and each keyword in source order. A request ending
in `X as default` keeps the alias before a following `export`.
Use a semicolon after a path or a closed selector group to start a
separate declaration with the combined prefix.

The reader uses a complete `var @name` or `proc @name` inside
`default {` to distinguish the group from a member list on a head
called `default`. A member named `var` or `proc` alone remains a name.
The same distinction [preserves the group after an unfinished alias](#keep-the-routine-after-an-unfinished-alias).

See CoD v0.8.8 [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#public-selectors),
[Publication prefixes and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#publication-prefixes-and-module-defaults)
and [Default and complete public selections](https://github.com/e-wrks/cod-lang/blob/v0.8.8/design/ModuleWorlds.md#default-and-complete-public-selections).

## Select a free family by default

[The carton library](writers/cartons/__modu__.cod) marks `fits_pallet`
at its definition. There is no opening default group to supply the name.
[Desk.cod](writers/Desk.cod) uses the directory, publishes the selected
name and calls `fits_pallet(24:UInt64)`. The publication checks the
binding independently of the call, which the parser can read even
without a selection.

The [CoD v0.8.8 example](https://github.com/e-wrks/cod-lang/blob/v0.8.8/design/NamespaceModules.md#a-single-file-module)
also lists the family in an opening group. Both marks select the
family once. This reader still needs the private `(<=)` selection
to group `cartons <= 48:UInt64`. Without it the example reaches the
end with a visibility finding at the operator.

A mark on one method survives another definition in either order.
Checking which method applies to the call is separate. See
[Publication prefixes and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#publication-prefixes-and-module-defaults).
