# Production pcl coverage

[Diagnostic client](../../examples/revisions/README.md) · [Build](../../README.md#run-the-first-caller) · [Production parsing](../../design/Parsing.md)

The [CoD v0.8.5 parser namespace](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#parser-combinator-library-namespace)
is `pcl`. Its [entry](__modu__.cod) requires explicit selection. The first
[parser API](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#parser-library-api)
client locates both ends of a diagnostic span.

| Implemented selection | Defining source | Client observation |
| --- | --- | --- |
| `pcl` and `pcl/SourceStorage.cod` | [SourceStorage.cod](SourceStorage.cod) | `SourceBytes` aliases a named byte array. Its `.size` counts bytes. `SourceLines` holds line starts separately. The free `locate_source_position` fills a `SourcePosition` under the supplied result owner. |
| `pcl/SourceStorage.cod` only within pcl | [SourceStorage.cod](SourceStorage.cod) | `source_position` converts an already known line index, start and offset into coordinates. The [compiler](../../compiler/SourcePosition.cod) re-exports it for the [original client](../../examples/positions/README.md). |

## Contracts still to implement

This inventory groups the remaining work by caller. Only the selections above
are available. The groups below include their supporting types and dependencies.

- **Bounded input.** [`read_rune` and `RuneRead`](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#bounded-input)
  must distinguish an empty range, malformed or truncated input, and a decoded
  scalar with its exclusive byte offset. Add `ByteSpan` and the Rune predicates
  from `pcl/Parsing.cod` for bounded and consuming clients.
- **Run and working diagnostics.** Supply `fresh_run`, `run_in`, `during`,
  `Parsing`, `ParseSession` operations, state, outcomes, errors, hints, typed
  result slots and [transactional GrammarMark](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#transactional-parsing-state).
  Include `Diagnostic`, `DiagnosticBundle.visit`, the members and free helpers of
  [`pcl/Diagnostics.cod`](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#direct-child-selections)
  and `render_diagnostic` with its writer.
- **Consuming rules.** Implement [token, optional_token, lexeme, space, identifier and keyword](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#rune-predicates-and-lexemes)
  in `pcl/Parsing.cod`, and the free chunk, keyword, byte-run, bounded byte,
  line trivia, line recovery and bounded decimal families from the entry.
- **Composition and recovery.** Cover attempts, lookahead, observation, choice,
  sequencing, labels, end of input, repetition, optional parsing, recovery and
  cut. Exercise the `pcl/Rules.cod` implementations through the [monad operators](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Monad.md#parser-choice-and-sequencing)
  with real result types. Check the [four failed-recovery hint cases](https://github.com/e-wrks/cod-lang/blob/v0.8.5/design/ProductionCompilerRoadmap.md#preserving-diagnostic-hints-after-failed-recovery)
  independently of the selected diagnostic and recovery offsets.
- **Expressions.** Supply fixities, operator spans, `infix_table`,
  `InfixTable.infix_at`, `pcl/Fixities.cod`'s `unique_fixities`,
  `expression_exit` and the expression algorithms with typed grammar callbacks.
  Exercise finalization and rendering through a client using the public entry
  and the relevant child selections.
