# What the Lean seed builds for pcl

[Client observations](README.md) · [Run every example](../../README.md#run-the-first-caller) · [CoD v0.8.8 parser contract](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Parser.md#parser-library-api)

[Unicode data](README.md#unicode-data) supplies the predicates.
The [operator client](../../examples/context/Grammar.cod) checks both
the Symbol boundary and literal matching under one installed input.

## Select a source

The [public entry](__modu__.cod) exports **87 names**, including
`ByteOffset` and `ByteLength` from the [bytes entry](../bytes/__modu__.cod).
Select `render_position` through `pcl` alone. The namespace publishes this
operation from [Diagnostics.cod](Diagnostics.cod) for a caller that already
has a `SourcePosition`. A direct selection from that child still offers
`render_diagnostic`. Neither path publishes `append_decimal`.

The second column lists the shared names by child. The same name can appear on several rows
through re-export. The third column adds 41 names available directly
from children, two operator spellings and 20 methods listed where they
are declared. Methods travel with the selected type. For example,
`ParseSession` at the entry includes `finish_diagnostics`.

The 24 children have 176 direct top-level selections counting repeated
paths and operators. A name counts once per child, including the two
heads of `take_byte_run`, the three each of `token` and `lexeme`, and
the two of `byte_count`. The cap `Parsing` publishes `@reject` and
keeps `@active` private. `RuneRead` has the constructors `AtEnd`,
`InvalidUtf8` and `Decoded`.

| Child under `pcl/` | Also at the public entry | Additional selections and declared methods |
| --- | --- | --- |
| [ByteInput](ByteInput.cod) | `match_chunk`, `reject_token`, `expect_chunk`, `match_keyword`, `take_byte_run`, `line_trivia_end`, `skip_line_trivia`, `take_line_trivia`, `take_bounded_bytes`, `skip_line`, `recover_line`, `with_line_recovery` | `match_word`, `reject_with_hints` |
| [ByteStream](ByteStream.cod) | `match_chunk`, `reject_token`, `expect_chunk`, `match_keyword`, `take_byte_run`, `line_trivia_end`, `skip_line_trivia`, `take_line_trivia`, `take_bounded_bytes`, `skip_line`, `recover_line`, `with_line_recovery`, `read_bounded_decimal`, `read_bounded_decimal_with_hint`, `decimal_then`, `line_bytes_after`, `counted_line_bytes` | `match_word`, `read_byte_count` |
| [CharacterData](CharacterData.cod) | — | `character_class` |
| [Characters](Characters.cod) | — | `initial`, `following`, `symbol` |
| [Checkpoint](Checkpoint.cod) | `attempt`, `look_ahead`, `succeed` | — |
| [Choice](Choice.cod) | `OptionalMatch`, `attempt`, `look_ahead`, `succeed`, `sequence`, `sequence_with_diagnostics`, `continue_with`, `end_of_input`, `label`, `observing`, `ordered_choice`, `choice_of_three`, `optional`, `with_recovery`, `repeat_to_end`, `repeat_until` | `include_continuation`, `RuleReturn`, `resume_result`, `ordered_result` |
| [DiagnosticBundles](DiagnosticBundles.cod) | `ParseSession`, `DiagnosticBundle` | `ParseSession.finish_diagnostics`, `DiagnosticBundle.visit` |
| [DiagnosticByteOrder](DiagnosticByteOrder.cod) | — | `ByteOrder`, `compare_bytes` |
| [DiagnosticStorage](DiagnosticStorage.cod) | `Expectation`, `ExpectedItem`, `UnexpectedKind`, `CustomMessage`, `Diagnostic` | `Diagnostic.snapshot_failure` |
| [Diagnostics](Diagnostics.cod) | `Expectation`, `ExpectedItem`, `UnexpectedKind`, `CustomMessage`, `Diagnostic`, `render_diagnostic` | `diagnostic_scratch`, `continuation_label`, `select_choice_failure`, `merge_choice_failure` |
| [ExpressionOperators](ExpressionOperators.cod) | `OperatorSpan`, `classify_operator`, `expression_exit` | — |
| [ExpressionSlots](ExpressionSlots.cod) | `ResultSlot` | — |
| [Expressions](Expressions.cod) | `ResultSlot`, `OperatorSpan`, `classify_operator`, `expression_exit`, `expression_end`, `parenthesized_expression`, `expression_arguments`, `infix_expression`, `infix_expression_line`, `infix_phrase`, `ExpressionStep`, `missing_argument`, `open_call`, `expression_phrase`, `expression_line`, `expression_line_sites`, `ExpressionDrafts`, `build_terms`, `build_arguments` | — |
| [Fixities](Fixities.cod) | `Associativity`, `Fixity`, `Fixities`, `InfixTable`, `infix_table` | `unique_fixities`, `InfixTable.infix_at` |
| [IndexedSource](IndexedSource.cod) | `SourceBytes`, `SourceLines`, `SourcePosition`, `locate_source_position`, `ByteSpan`, `try_line_past` | `try_locate_line`, `ByteSpan.byte_length` |
| [Parsing](Parsing.cod) | `Parsing`, `during`, `cut` | `initial`, `following`, `symbol`, `offset`, `combine`, `advance`, `combine_result`, `begin_result`, `continue_result`, `item`, `described`, `token`, `optional_token`, `lexeme`, `space`, `byte_count`, `bytes`, `keyword`, `identifier`, `end_line`, `read_lines`, [proposed Rune and token-observer overloads of `separated` and `FirstItem`](README.md#read-a-separated-list) |
| [Rules](Rules.cod) | — | `Monad`, `Alternative`, `(>>=)`, <code>(&lt;&#124;&gt;)</code> |
| [Run](Run.cod) | `ParseRun`, `fresh_run`, `run_in` | — |
| [RuneDecode](RuneDecode.cod) | `RuneRead`, `read_rune` | — |
| [RuneInput](RuneInput.cod) | `RuneRead`, `read_rune` | `rune_end` |
| [Session](Session.cod) | `GrammarMark`, `ParseState`, `Hints`, `ParseError`, `ParseOutcome`, `ParseSession` | `RegisteredDiagnostic`, `ParseSession.move_cursor`, `ParseSession.restore_choice_entry`, `ParseSession.finish_error`, `ParseSession.register_diagnostic` |
| [SourceStorage](SourceStorage.cod) | `SourceBytes`, `SourceLines`, `SourcePosition`, `locate_source_position` | `source_position` |
| [State](State.cod) | `GrammarMark`, `ParseState`, `Hints`, `ParseError`, `ParseOutcome` | — |
| [WorkingDiagnostics](WorkingDiagnostics.cod) | `Expectation`, `ExpectedItem`, `UnexpectedKind`, `CustomMessage`, `Diagnostic` | `diagnostic_scratch`, `Diagnostic.expect`, `continuation_label`, `Diagnostic.expect_byte`, `Diagnostic.expect_token_span`, `Diagnostic.add_missing`, `Diagnostic.union_expected`, `Diagnostic.copy_failure`, `Diagnostic.expects_only`, `select_choice_failure`, `merge_choice_failure`, `Diagnostic.unexpected_at`, `Diagnostic.unexpected_failure`, `Diagnostic.expected_failure`, `Diagnostic.custom_failure` |

## From source to native calls

The seed reads all 25 sources and forms their declarations. The [client
suite](../../examples/positions/check.sh) exercises **232 separately
emitted pcl callable bodies**. This count includes private helpers.
Of these, 230 are ordinary declarations, including the 12 generic
expression bodies below. The other two are the call methods of `Bound`
and `Branch`. The two Rules constructors and the two operation bodies
are translated at the uses into allocation, field initialization and
action presentation. They add four source bodies without adding four
out-of-line calls.

- [Slots](../../examples/slots/README.md) use `ResultSlot[Name]` and
  `ResultSlot[Decimal]`. The [expression grammar](../../examples/expressions/README.md)
  uses `ResultSlot[Node]`. Recursive parsing exercises
  `parenthesized_expression`, `expression_arguments`, `climb`,
  `infix_expression`, `infix_expression_line` and `infix_phrase`.
- Iterative parsing uses `ExpressionDrafts[Node]` with the default
  draft and `ExpressionDrafts[Node,Arguments]`. It exercises
  `create_frame`, `push_child`, `push`, `save`, `build_terms` and
  `build_arguments`. The missing-result check deliberately withholds
  the leaf after reading a name. It observes a diagnostic at column 2
  for `a` and column 3 for `(a)`, both followed by LF, with no tree.
- The [request reader](../../examples/rules/Requests.cod) binds the
  Boolean from a choice of two named rules to another named rule and
  delivers a ModuleHead containing the grant and a ByteSpan. The
  stored action and its formal carry that type through nested sessions.
  The [rename reader](../../examples/rules/Names.cod) uses the same
  choice operation at ByteSpan and keeps both results across two calls.
  The [quota reader](../../examples/rules/README.md) invokes
  `Alternative[Parsing]` at bool and UInt64. It invokes `Monad[Parsing]`
  from bool to UInt64 and from UInt64 to bool. It uses the same bind
  family for `Monad[Ordinary]` from UInt64 to UInt64. Its receivers take
  zero or one scalar input and have no checked departures.
- All [four recovery inputs](../../examples/manifest/README.md) use
  their complete source bytes. They preserve the sole route hint at
  entry and the saved diagnostics at offsets 14, 22, 16 and 17. The
  ordered reports render to 332, 83, 123 and 98 bytes. The published
  routes survive release of the parse runs.

## Dependencies and limits

[SourceStorage](SourceStorage.cod) selects the named array
[Bytes](../bytes/Storage.cod) for `SourceBytes`. Both names and
[FileBytes](../os/file/Storage.cod) use the `ByteOffset` axis. The
array supplies `byte_length` and [ByteSpan](IndexedSource.cod) has
its own accessor. Both return `ByteLength`.
The [operator catalog](../cod/operators/__modu__.cod) supplies intrinsic
fixities. [Builder](../string/Builder.cod) and [Output](../string/Output.cod)
supply the text builder, output contract, scoped writer and display
operations. The [text storage primitives](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/BuiltinModules.md)
used here are `Utf8BuilderStorage`, `append_utf8`, `utf8_size`, `utf8_byte`,
`utf8_slice`, `try_append_utf8_span` and `try_decode_utf8`.
Clients also use [source acquisition from arrays](../../compiler/SourcePosition.cod)
and `std:io` printing. No file reader is needed for these inputs.

[Operations](../monad/Operations.cod) declares the two requirements and
their fixities. The [monad entry](../monad/__modu__.cod) re-exports them
and adds `Ordinary` and its bind implementation. The seed reads the rest
of that entry as source templates, retaining the declarations, contracts
and bodies together in their defining environment. These are 13 data
declarations and 29 callable bodies for `pure`, `join`, `both`, `either`,
mapping, composition and partial application. Their published spellings
also include `(<$>)`, `(<&>)`, `(·)`, `($)`, `(\)`, `BoundValue`,
`BoundReference` and `BoundAction`. [Names](../../examples/rules/README.md#keep-the-spans-of-two-names)
uses the shared mapping receiver with a ready parser and a named unary
function. Both factory orders support that nonthrowing case.
[Fields](../../examples/rules/README.md#read-a-quota) binds the cut
policy through the value overload. The seed supports either binding
operator for a named rule taking one Boolean, one
UInt64 or one numeric brand on UInt64, as in the
[frame reader](../../examples/actions/README.md). The other templates remain
uninstantiated. Unsupported demands stop at the use.
See [capabilities for composition](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Monad.md#capabilities-for-composition).

## Inherit parser operations

A caller of [Rules](Rules.cod) can use a sub-cap of `Parsing` for both
verbs and the continuation in the [request example](../../examples/rules/Requests.cod).
For example, a grammar that records a trace on successful reception
can require its own trace in addition to the current parse session.
The ordinary example needs only `Parsing`.

For the seed's bind and choice operations, first select the operation
family. Within that family an implementation on the actual cap wins.
Otherwise follow the single declared `extends` chain to the first
applicable definition. The seed admits only one unconditional
implementation per cap in that family. It rejects conflicting definitions.
It has no syntax for mandatory reductions on these heads. Multiple
parents, conditional evidence and fallback selection remain open.

The [body check](../../Seed/Supply.lean) uses the cap that admitted the
implementation. The [composition](../../Seed/Select.lean) keeps the
actual cap of its two operands. Its private fields store their original
receiver edges and invocation tags. The template's fresh result types
prevent handing a field to an independently fixed scalar action parameter.
Each [native result variant](../../examples/rules/README.md#translation-boundary)
forwards the current bindings. Invoking the
composed action still requires the whole child cap, even when a branch
will never run. See CoD v0.8.6 [Inheriting knowhow implementations through caps](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Calls.md#inheriting-knowhow-implementations-through-caps).

## Reproduce the checks

Run from the repository root with [Lean 4.37.1](../../lean-toolchain)
and a C11 compiler.

```sh
git rev-parse HEAD
examples/positions/check.sh
lake build
(
    set -eu
    d=$(mktemp -d)
    trap 'rm -rf "$d"' EXIT
    for example in rules manifest expressions; do
        .lake/build/bin/cod-lean . "examples/$example/__main__.cod" > "$d/$example.c"
        cc -std=c11 -O1 -Wall -Wextra -Werror "$d/$example.c" -o "$d/$example"
        "$d/$example"
        readelf -d "$d/$example" | grep NEEDED
    done
)
```

The script builds the seed twice in fresh directories, compares generated
C and checks each listed top-level client twice, plus the nested
[argument-order caller](../../examples/predicates/order/__main__.cod),
source edits and failures. On Linux the three
programs above required only libc. The quota reader printed `5 4 4 2 0`.
The [root instructions](../../README.md#run-the-first-caller) list the
other expected outputs.

Before the shared token failure helper, a disposable build associated each selected link
with its source declaration. Its C matched the normal build before adding
a trace at each selected C function entry. The unchanged examples reached
228 distinct bodies. The missing-leaf edit also reached `missing_result`.
The [context client](../../examples/context/README.md) now also reaches
`reject_with_hints` directly after a missing optional suffix.
The [choice client](../../examples/choice/README.md) reaches
`choice_hints` at entry and after recovery at the failed frame field.
The [byte client](../../examples/bytes/README.md) reaches
`include_continuation` on immediate keyword, name and end-of-input misses.
These observations establish that the calls ran. They do not exhaust
possible inputs, type arguments, failures or branches.
