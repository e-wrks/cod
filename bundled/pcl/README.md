# Production pcl coverage

[Source and API inventory](Inventory.md) · [Diagnostic client](../../workloads/revisions/README.md) · [Current checks](../../workloads/README.md#check-the-production-path) · [Production parsing](../../design/Parsing.md)

Use the [production grammar](../../design/Parsing.md#use-the-compiler-to-improve-pcl)
to find hard-to-write rules and measure behavior under load. Verify a
library improvement in that caller and show how it affects independent clients.

The [CoD v0.8.8 parser namespace](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#parser-combinator-library-namespace)
is `pcl`. Its [entry](__modu__.cod) requires explicit selection. The first
[parser API](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Parser.md#parser-library-api)
client locates both ends of a diagnostic span.

For [byte positions](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Parser.md#byte-positions-in-a-revision)
select `ByteOffset` and `ByteLength` from `pcl` or [bytes](../bytes/__modu__.cod).
They have the same defining declarations on both paths. A span covers
`[first,past)`. Read `source[i]` only for `first <= i && i < past`.
An empty span at EOF has no readable byte. Use `span.byte_length` for
the byte count.
The [spelling comparison](../../compiler/Spelling.cod) takes a length
from one buffer and advances from a different origin in each input.

```cod
using "bytes" { ByteOffset, ByteLength, byte_distance, (+) }
using "cod/operators" (==)
```

For example, once a span is in bounds, compare `a.byte_length` with
`byte_distance(first, past)` before indexing `a[0:ByteOffset + delta]`
and `b[first + delta]` for each `delta` in `0:ByteLength .. a.byte_length`.
A brand alone cannot distinguish the two buffers.

| Implemented selection | Defining source | Client observation |
| --- | --- | --- |
| `pcl` and `pcl/SourceStorage.cod` | [SourceStorage.cod](SourceStorage.cod) | `SourceBytes` aliases a named byte array. Its `.size` is the exclusive `ByteOffset` and `.byte_length` measures the buffer. `SourceLines` stores offsets by line index. The free `locate_source_position` fills a `SourcePosition` under the supplied result owner. |
| `pcl/SourceStorage.cod` only within pcl | [SourceStorage.cod](SourceStorage.cod) | `source_position` converts an already known line index, start and offset into coordinates. The [compiler](../../compiler/SourcePosition.cod) re-exports it for the [original client](../../workloads/positions/README.md). |
| `pcl` and `pcl/RuneDecode.cod` | [RuneDecode.cod](RuneDecode.cod) | The [bounded input client](../../workloads/runes/README.md) calls `read_rune` and matches `RuneRead`. An empty range yields `AtEnd`, a malformed or truncated prefix yields `InvalidUtf8`, and `Decoded` carries a scalar and an exclusive byte offset. |
| `pcl/RuneInput.cod` | [RuneInput.cod](RuneInput.cod) | The [spelling client](../../workloads/predicates/README.md) passes separate first and following predicates to `rune_end`. The child also re-exports `RuneRead` and `read_rune`. |
| `pcl/Characters.cod` | [Characters.cod](Characters.cod) and [CharacterData.cod](CharacterData.cod) | The [Unicode client](../../workloads/unicode/README.md) calls `rune_end` with `initial`, `following` and `symbol`. The packed tables supply the class of each decoded scalar. |
| `pcl` and `pcl/IndexedSource.cod` | [IndexedSource.cod](IndexedSource.cod) | The [excerpt client](../../workloads/lines/README.md) stores a half-open range in `ByteSpan`. `try_line_past` forwards the caller's end slot when only the boundary is needed. The child also re-exports the source types and locator. |
| `pcl/IndexedSource.cod` | [IndexedSource.cod](IndexedSource.cod) | `try_locate_line` supplies coordinates and an end offset. |
| `pcl`, `pcl/State.cod` and `pcl/Session.cod` | [State.cod](State.cod) | The [checkpoint client](../../workloads/state/README.md) saves and restores `ParseState.visible` as a `GrammarMark`. It distinguishes the `ParseOutcome`, `Hints` and `ParseError` observations. |
| `pcl/DiagnosticStorage.cod` | [DiagnosticStorage.cod](DiagnosticStorage.cod) | The [expectations client](../../workloads/expectations/README.md) follows `Diagnostic.expected` and the linked `ExpectedItem` spellings, including an empty list. The [snapshot client](../../workloads/snapshots/README.md) uses `Diagnostic.snapshot_failure` to retain two headers and their links. |
| `pcl` and `pcl/Session.cod` | [Session.cod](Session.cod) | The [registration client](../../workloads/registration/README.md) calls `ParseSession.move_cursor`, `restore_choice_entry`, `finish_error` and `register_diagnostic`. The child also supplies `RegisteredDiagnostic` for inspecting a saved history. |
| `pcl` and `pcl/DiagnosticBundles.cod` | [DiagnosticBundles.cod](DiagnosticBundles.cod) | The [bundle client](../../workloads/bundles/README.md) calls `ParseSession.finish_diagnostics` and `DiagnosticBundle.visit`. It observes terminal and registration order, duplicates and restoration of an earlier history. |
| `pcl` and `pcl/Run.cod` | [Run.cod](Run.cod) | The [run client](../../workloads/runs/README.md) receives two independent `ParseRun` regions from `fresh_run`. It calls `run_in` and revisits both histories. |
| `pcl` and `pcl/WorkingDiagnostics.cod` | [WorkingDiagnostics.cod](WorkingDiagnostics.cod) | The [failure client](../../workloads/failures/README.md) exercises `Diagnostic` expectation, copy, unexpected input and custom failure members. The child re-exports the storage types and supplies `diagnostic_scratch`, `continuation_label`, `select_choice_failure` and `merge_choice_failure`. |
| `pcl/DiagnosticByteOrder.cod` | [DiagnosticByteOrder.cod](DiagnosticByteOrder.cod) | `ByteOrder` and `compare_bytes` serve spelling comparison. Only this implementation child exports them. |
| `pcl` and `pcl/Fixities.cod` | [Fixities.cod](Fixities.cod) | The [operator client](../../workloads/fixities/README.md) builds `Fixities` with `Fixity` rows and `Associativity`, calls `infix_table` and looks up complete tokens via `InfixTable.infix_at`. Only the child exports `unique_fixities`. |
| `pcl` and `pcl/Checkpoint.cod` | [Checkpoint.cod](Checkpoint.cod) | The [declaration probe](../../workloads/checkpoint/README.md) uses `attempt` and `look_ahead` on success and rejection. Both call `succeed` at entry. |
| `pcl` and `pcl/Choice.cod` | [Choice.cod](Choice.cod) | The [manifest header client](../../workloads/choice/README.md) runs `sequence`, `sequence_with_diagnostics`, `continue_with`, `end_of_input`, `label`, `observing`, `ordered_choice`, `choice_of_three`, `optional` with `OptionalMatch`, `with_recovery`, `repeat_until` and `repeat_to_end`. The entry also selects `attempt`, `look_ahead` and `succeed` through this child. |
| `pcl/Choice.cod` | [Choice.cod](Choice.cod) | The [setting reader](../../workloads/results/README.md) uses `RuleReturn` with `ordered_result` and `resume_result` through Parsing. |
| `pcl`, `pcl/ByteStream.cod` and `pcl/ByteInput.cod` | [ByteInput.cod](ByteInput.cod) | The [record client](../../workloads/bytes/README.md) uses `match_chunk`, `expect_chunk`, `match_keyword`, both `take_byte_run` heads, `take_bounded_bytes`, `take_line_trivia`, `skip_line_trivia`, `skip_line` and `with_line_recovery`. These call `reject_token`, `line_trivia_end` and `recover_line`, also public. |
| `pcl/ByteStream.cod` and `pcl/ByteInput.cod` | [ByteInput.cod](ByteInput.cod) | `match_word` tests the next decoded scalar with the Unicode name predicate. |
| `pcl` and `pcl/ByteStream.cod` | [ByteStream.cod](ByteStream.cod) | The [length reader](../../workloads/stream/README.md) checks `read_bounded_decimal`, `read_bounded_decimal_with_hint`, `decimal_then`, `line_bytes_after` and `counted_line_bytes`. |
| `pcl/ByteStream.cod` | [ByteStream.cod](ByteStream.cod) | `read_byte_count` supplies a continuation hint on success and a [formatted limit](../../workloads/display/README.md) on overflow. The [manifest header](../../workloads/choice/README.md) checks both. |
| `pcl` and `pcl/Parsing.cod` | [Parsing.cod](Parsing.cod) | The [installed grammar](../../workloads/context/README.md) uses `Parsing::@reject`, `during` and `cut` in nested sessions. Only this defining source can select `Parsing::@active`. |
| `pcl/Parsing.cod` | [Parsing.cod](Parsing.cod) | The same client checks `offset`, `item`, `combine`, `choose`, all three heads of both `token` and `lexeme`, `optional_token`, `space`, `identifier`, `keyword`, the two-argument `byte_count`, `bytes` and `end_line`. It selects `initial`, `following` and `symbol` through this child. |
| `pcl/Parsing.cod` | [Parsing.cod](Parsing.cod) | The [four complete manifests](../../workloads/manifest/README.md) use `advance`, `described`, `read_lines` and the three-argument `byte_count`. Each run checks the saved diagnostic, recovery position, sole retry hint and its use, line recovery, ordered rendering and surviving route. |
| `pcl/Parsing.cod` | [Parsing.cod](Parsing.cod) | The [setting reader](../../workloads/results/README.md) exercises `begin_result`, `combine_result` and `continue_result` through live Boolean and UInt64 returns, a restored grammar mark and a committed failure. |
| `pcl` and `pcl/Parsing.cod` | [Parsing.cod](Parsing.cod) | The [frame reader](../../workloads/actions/README.md) invokes stored actions with the `Parsing` cap under nested installations of `during` and `item`. |
| `pcl/Rules.cod` | [Rules.cod](Rules.cod) | The [quota reader](../../workloads/rules/README.md) selects `Monad[Parsing]` and `Alternative[Parsing]` with the [monad entry](../monad/__modu__.cod). It instantiates `Bound` with bool to UInt64 and UInt64 to bool, and `Branch` with both result types. |
| `pcl` and `pcl/ExpressionOperators.cod` | [ExpressionOperators.cod](ExpressionOperators.cod) | The [scanner](../../workloads/operators/README.md) fills `OperatorSpan`, calls `classify_operator` on full spellings and uses `expression_exit` to separate the expected tokens of two expressions. |
| `pcl` and `pcl/ExpressionSlots.cod` | [ExpressionSlots.cod](ExpressionSlots.cod) | The [leaf parser](../../workloads/slots/README.md) delivers a name and a decimal through two applications of `ResultSlot[T]` in a separate tree owner. The [group constructor](../../workloads/groups/README.md) replaces a leaf with its parent through the same slot. |
| `pcl` and `pcl/Expressions.cod` | [Expressions.cod](Expressions.cod) | The [recursive grammar](../../workloads/expressions/README.md) uses `parenthesized_expression`, `expression_arguments`, `infix_expression`, `infix_phrase` and `infix_expression_line`. They use `expression_end` for the closing delimiter or line end. |
| `pcl` and `pcl/Expressions.cod` | [Expressions.cod](Expressions.cod) | The [iterative grammar](../../workloads/expressions/README.md#build-with-reusable-drafts) calls `expression_phrase`, `expression_line` and `expression_line_sites`. It uses `ExpressionStep`, `open_call`, `missing_argument`, `build_terms` and `build_arguments` with default and distinct `ExpressionDrafts[T,D]` draft types. |
| `pcl` | [Diagnostics.cod](Diagnostics.cod) | `render_position` appends a located line and byte column separated by a colon, without a heading, excerpt or newline. The [project reader](../../compiler/Project.cod) uses it to cite the declaration behind a denied access. |
| `pcl` and `pcl/Diagnostics.cod` | [Diagnostics.cod](Diagnostics.cod) | The [renderer client](../../workloads/render/README.md) selects `render_diagnostic` through both paths and checks positions, escaping, order and separation of consecutive messages. |

[IndexedSource.cod](IndexedSource.cod) reuses the production locator. For a
one-based line number N, the start is `lines[N - 1]`. Its terminating LF is
at `lines[N] - 1` when another line follows. The last line ends at EOF,
including an empty line after a final LF.

The [working child](WorkingDiagnostics.cod) extends the original
`Diagnostic` from [DiagnosticStorage.cod](DiagnosticStorage.cod). The
[rendering child](Diagnostics.cod) re-exports that view and the existing
free helpers. Moving the working definitions and the byte comparison out
of the unreleased rendering child changes their [defining keys](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#declaration-identities).
The storage declarations, `snapshot_failure` and `render_diagnostic` stay
in their defining files.

Use `issue.snapshot_failure()` within one run. It saves a header and
shares its list tails. When the consumer outlives the run, use
`issue.retain_diagnostic() where [N -> N]` with the consumer’s owner.
[DiagnosticStorage.cod](DiagnosticStorage.cod) copies both chains from
head to tail and copies each byte array, including empty spellings.
The [failure client](../../workloads/failures/README.md) reads them after
the run ends. Retain the source revision separately to resolve the byte
span. Choose the issue before copying it. The copy has a new identity
and carries no record of which registration won.

[Choice.cod](Choice.cod) re-exports `attempt`, `look_ahead` and `succeed`.
Moving these three unreleased definitions into [Checkpoint.cod](Checkpoint.cod)
changes their defining keys. The entry now also publishes `Expectation`,
`ExpectedItem`, `CustomMessage` and `UnexpectedKind` from the working
diagnostic view. The recovery client reads them through the entry.

[ByteStream.cod](ByteStream.cod) re-exports the byte operations from
[ByteInput.cod](ByteInput.cod), including both heads of `take_byte_run`.
Moving those unreleased definitions changes their [defining keys](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#declaration-identities).
The helpers for chunk comparison, byte runs and comment boundaries remain
private. The entry selects the operations through ByteStream.

[Expressions.cod](Expressions.cod) re-exports the three definitions from
[ExpressionOperators.cod](ExpressionOperators.cod). Moving them to that
child changes their unreleased [defining keys](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#declaration-identities).
The entry selects those same declarations through Expressions.

[ExpressionSlots.cod](ExpressionSlots.cod) holds the single definition of
`ResultSlot[T]`. Its move from [Expressions.cod](Expressions.cod) also
changes its unreleased defining key. Both sources and the entry publish it.

## Choose a reference

Select `choose` directly from [pcl/Parsing.cod](Parsing.cod) under
`during`. This is a production compiler proposal alongside `combine`.
The [v0.8.8 API](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Parser.md#parser-library-api)
and the `pcl` entry stay unchanged.

Both producers return `ref T in O`. Supply the target and owner on
the outer call, for example `where [ByteSpan -> T, P -> O]` in
[the digit reader](../../workloads/context/Grammar.cod) or
`where [Request -> T, N -> O]` in the
[outer selector group](../../compiler/grammar/Selections.cod). The nested member
choice in the same reader uses `SelectedMembers` as its target type
for both a request and a default. Each producer
is responsible for its own placement. O supplies no allocation grant.
The [choice checkpoint](Choice.cod) decides retry, including when
the first producer returns a target alongside a failed outcome.
A cut inside that choice can prevent retry. A checked departure
propagates. Only normal success delivers a target to the caller.
Keep tentative writes local to their arm until success.

## Choose an element

The unreleased [choice example](https://github.com/e-wrks/cod-lang/blob/main/spec/libraries/Parser.md#choosing-an-element)
allows `here first() -> view E` and `here second() -> view E`.
The selected producer supplies an independent value or a required
readonly loan. Check the [complete result and owner bounds](../../design/Parsing.md#keep-the-producers-result-through-choice)
before forwarding. Keep the caller's result untouched on failed or
cancelled attempts. A real span can arrive with a failed parse.
Preserve retry, cut, checked departures and cleanup. The existing
`choose` above still serves the writable reference callers.

An action can require the same result in its invocation signature.
In `action read:[-> view E] with Parsing in G`, G places the action.
The delivered target keeps its own actual owner. Keep
[Bound and Branch](Rules.cod) under the existing
[Monad and Alternative requirements](../monad/Operations.cod),
including the directional argument check on bind. The stored action
and [synchronous formal](../../design/Parsing.md#retain-the-mode-of-a-synchronous-producer)
have separate readers. The [action reader](../../design/Parsing.md#retain-each-action-invocation-result)
keeps each marker on its own invocation, including a nested result.
The current library does not implement these new delivery paths.

## Read a token stream

[Native token input](../../design/Parsing.md#read-tokens-with-one-session-cursor)
is planned. The current production grammar uses byte positions and
a separate scratch lexeme. Give each session a single logical cursor
over its input. A retry or recovery must observe the correct leaf
without a second cursor update by the grammar. Independent sessions
can read the same stream. The compiler owns `Piece`. Keep the library
independent of that type.

Keep byte literals and whole-token matching distinct. On `..=`,
`token("..")` consumes the two-byte prefix today. A stream matcher
for the wildcard must leave the entire leaf untouched. Preserve the
[byte positions](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#byte-positions-in-a-revision)
of existing callers, including the distinct saved positions in
[committed recovery](#recover-a-committed-item).

### Indexed input contract

**Planned.** pcl owns the readonly nominal `IndexedInput[E,I]`.
The selected input view must publish the conformance. Current
[byte clients](SourceStorage.cod) still use the released API.

| Readonly operation | Result | Valid positions |
| --- | --- | --- |
| `input.size` | Exclusive end of type `I` | Independent of the cursor |
| `input[i]` | The element of type `E` at `i` | `[0,size)` |
| `input.byte_offset(i)` | Original `ByteOffset` | `[0,size]` |

Reuse size and indexed read. Only the byte mapping needs a new member.
No separate start, next, end or item member is needed. Every provider
promises dense zero-based integer positions. Both `E` and `I` are
ordinary type parameters without a constraint, nominal bound or
knowhow requirement.
Check zero, comparison and a one-element advance yielding `I` wherever
the specialized caller uses them, with the selected operators and
brand rules. Reading or mapping alone makes no progress.
At EOF map to the original byte size, including trailing trivia, without
an element read. The empty input maps zero to zero.

The [approved bodyless declaration](../../design/Parsing.md#require-a-view-result-on-a-bodyless-read)
for indexed read is

```cod
export const func IndexedInput[E,I].([])(i:I) -> view E ∀[E,I];
```

This unreleased requirement adds no operation or mode parameter.
The selected implementation fixes the result as an independent value
where valid or a required readonly reference with its actual owner.
Different implementations can deliver the same `E` differently.
The choice cannot vary from call to call within one implementation.
See [the selection rule](https://github.com/e-wrks/cod-lang/blob/main/design/ParserCombinatorLibSupport.md#receive-the-selected-element).

In generic code receive a readable element with
`view element := input[i]`. Evaluate once and preserve the
[independently selected result](../../design/HaskellSeed.md#receive-the-selected-element-once).
The byte read supplies independent `UInt8` bits. A borrowed leaf
retains its original target, owner, readonly access and lifetime.
Check each operation on `E` where it is used. Avoid assuming that
every element can be copied or that every element has an address.

Use `UInt8` and `ByteOffset` for `SourceBytes` with identity mapping.
The [production client](../../design/Parsing.md#index-the-input-in-its-own-domain)
supplies its own index and immutable leaves, including comments,
whitespace and malformed spellings. Each readable position maps to
that same leaf's starting byte. The grammar controls trivia consumption.
Restore the saved index on retry. Preserve an interior diagnostic byte
independently of the recovery position. See the
[owner and index example](https://github.com/e-wrks/cod-lang/blob/main/docs/IdiomaticCoD.md#keep-the-input-index-with-its-revision).

### Peek at a readable index

The [generic helper](../../design/Parsing.md#forward-the-selected-read)
uses only indexed read. It adds no fourth member. Call it below
`input.size`. At EOF use `input.byte_offset(input.size)` directly.

```cod
func peek(input:const T in O, i:I) -> view E
    ∀[E, I, T <: IndexedInput[E,I], const owner O] {
    return input[i]
}
```

Neither a read nor this helper advances the session. Each
specialization forwards the selected read once. In
`view element := peek(input, i)`, a byte from `SourceBytes` remains
independent. A borrowed scalar stays a loan just like a borrowed
piece. Keep the actual target, owner, access and lifetime. This
[extension](https://github.com/e-wrks/cod-lang/blob/main/design/ParserCombinatorLibSupport.md#forward-one-indexed-read)
is unreleased. The current library has no such helper.

### Take one element

The planned generic procedure [take](https://github.com/e-wrks/cod-lang/blob/main/spec/libraries/Parser.md#taking-one-element)
uses the same three operations. At EOF record the expectation at
`input.byte_offset(input.size)` and invoke the installed
`behave Parsing::@reject()`. Leave the index at EOF and never read
`input[input.size]`. Otherwise, with the session's writable index
`i` readable and its checked successor `past` in `I`, the body can use

```cod
view element := input[i]
i <- past
return element
```

The explicit return [forwards the binding](../../design/Parsing.md#advance-after-receiving-an-element)
even when the new index is EOF. On `77`, two byte reads deliver
independent values of 55. The piece input delivers one readonly
loan of the original two-byte leaf. The next attempt on that input
rejects at byte two. Only a normal return delivers an element.
See [the cursor and cleanup example](https://github.com/e-wrks/cod-lang/blob/main/design/ParserCombinatorLibSupport.md#advance-after-one-read).
This helper is not yet in the library.

## Read another rule on the same input

Inside `during`, a caller can select `during_input` directly from
[pcl/Parsing.cod](Parsing.cod). Supply a separate run and working
diagnostic. The nested installation borrows the active source and line
index. It starts at the supplied session's cursor. Use `item` inside
the installation to handle rejection in that run.

The [compiler's case reader](../../compiler/Parser.cod) checks whether
an expression continues to another arm list. Either success or failure
can change the nested session. Its cursor, hints and registrations die
with that run. The caller keeps the ordinary parse at the original
word. The grammar must also keep its own tentative writes private.

## Observe registrations in the current run

Within `during`, select `has_registered_diagnostics` alongside `offset`
from [pcl/Parsing.cod](Parsing.cod). It reads whether the current session
has any visible registrations. The answer can change from true to false
when an [attempt restores its entry](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/libraries/Parser.md#transactional-parsing-state).
A terminal failure alone leaves the answer false. It contributes to
`finish_diagnostics` independently.

The [nested grammar](../../workloads/context/README.md#observe-the-current-history)
keeps a registration across a child run. A grammar recording sticky
progress can ask at a committed boundary. The answer says nothing about
who reported a cause, so ask before adding any propagation notes.

## Recover a committed item

Select `recover_committed` from [pcl/Parsing.cod](Parsing.cod) inside
`during`. Like `choose`, this is a production compiler proposal.
Supply a producer of `ref T in O` and a synchronizer taking the original
`ByteOffset` and returning `bool`. The installed session chooses where
synchronization starts and owns the saved diagnostic. The target may
have a different owner. For callers that need the full diagnostic,
[with_recovery](Choice.cod) retains its original interface and behavior.

Success delivers the producer's target. Only a cut in this item permits
synchronization. If that succeeds, register the original once after any
additional reports and return null. An uncommitted or unrecovered failure
rejects. As in [choice](#choose-a-reference), ordinary mutations in a
callback remain the caller's responsibility. [The context client](../../workloads/context/README.md#recover-a-committed-item)
checks the distinction with a pre-existing report and target.
In the [compiler](../../compiler/grammar/Selections.cod), `read_request` owns
publication. Its synchronizer receives the original offset even when
the recovery cursor points at a different token. See the
[retained requests](../../workloads/worlds/README.md#recover-a-selection-before-formation).

## Read a separated list

Select `separated` and `FirstItem` from [pcl/Parsing.cod](Parsing.cod).
Both overloads are proposed additions for review in the production compiler.
The [v0.8.8 API](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Parser.md#parser-library-api)
and the `pcl` entry are unchanged.

Inside `during` and `item`, the [tag reader](../../workloads/context/Grammar.cod)
accepts a final separator after a tag.

```cod
lexeme("【")
separated(() => { space() }, "、":Rune, "】":Rune, RequireFirst:FirstItem) {{
    lexeme(initial, following, "tag"):void
    count <- count + 1
}}
token("】")
```

Use distinct, single-Rune delimiters that always stand alone in this
grammar. Equal delimiters fail before either rule runs. Enter after the
opener and its trivia. `AllowEmpty` skips the first item only at the close.
`RequireFirst` always invokes the item, even at the close.

For a close such as `->` that can be a prefix of `->+`, supply a synchronous
Boolean observation. The [token reader](../../compiler/grammar/reader/Reader.cod)
keeps the current lexeme in a lexical record.

```cod
return separated(element,
    () => {{ return self.at(close) }},
    () => {{ self.refresh() }},
    ",":Rune, first)
```

The grammar must reserve the separator as a stand-alone Rune. The
observer compares a whole token and may refresh private scratch. On
either normal answer it must preserve the cursor, grammar state and
findings. The list calls it once on entry for `AllowEmpty` and once
after each successful separator action. A checked departure propagates.
The observer overload returns true only for a trailing separator. An
initially empty list and a stop without a separator both return false.

Both overloads use the same loop. Each item leaves the cursor at the next
significant byte. A separator consumes one Rune and runs `after_separator`
to handle trivia or refresh lookahead. An immediate close ends the list.
Otherwise another item is required. A missing separator stops the rule
silently. The caller still checks and consumes the close. Malformed input
remains for the responsible rule to diagnose.

The item can insert a zero-width recovery node. Each further iteration
has already consumed a separator. Each item and separator action must
finish between its entry and the input end, inclusive. A violation
reports a custom failure at that callback's entry. Rejection propagates
to the enclosing rule.
The list adds no retry point, cut or expectation. Keep draft writes private
until the enclosing production can publish them. Use [`repeat_until`](Choice.cod)
when a parser needs to try a closing rule and checkpoint each advancing item.

## Unicode data

[Characters.cod](Characters.cod) uses the [Unicode 18.0.0 profile](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#unicode-names-and-operator-characters).
The [generator](../../workloads/unicode/generate.py) checks the SHA-256
digests of [DerivedCoreProperties.txt](https://www.unicode.org/Public/18.0.0/ucd/DerivedCoreProperties.txt)
and [extracted/DerivedGeneralCategory.txt](https://www.unicode.org/Public/18.0.0/ucd/extracted/DerivedGeneralCategory.txt).
From the repository root, preserve those paths under the input directory
and verify [CharacterData.cod](CharacterData.cod) with
`python3 workloads/unicode/generate.py /path/to/ucd`. Add `--write` to
refresh the two packed strings and the table bound. The build reads
the checked-in data directly.

The [previous profile](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/workloads/level-2/unicode-profile/generate.py)
included ASCII dot in Symbol. CoD v0.8.7 removes U+002E and keeps
U+00B7 (middle dot).
Keep the [Unicode notice](UNICODE-LICENSE.txt) with the data.
