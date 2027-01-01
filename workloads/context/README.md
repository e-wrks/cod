# Run a grammar under a borrowed parser context

[Example expectations](../README.md#retained-cod-examples) · [Production pcl](../../bundled/pcl/README.md) · [CoD v0.8.7 lexemes](https://github.com/e-wrks/cod-lang/blob/v0.8.7/spec/libraries/Parser.md#rune-predicates-and-lexemes)

[Grammar.cod](Grammar.cod) reads [`a界 ++ 3:界` followed by LF](__main__.cod).
The name occupies bytes [0, 4), the operator [5, 7) and the payload
[10, 13). The predicate token stops before the space. The operator
lexeme returns its span by value and advances to byte 8. The optional
literal `3!` misses there, leaving the digit for the count. The first
item consumes the complete line.

On `+.+..=·` the first `token(symbol, "operator")` stops at byte 1.
The next fails there with the dot as the unexpected Rune. A literal
`token("..")` at byte 3 accepts the two dots and leaves the equals sign.
The final predicate token accepts both bytes of the middle dot.

Two live calls to `accepted` install [the same rejection symbol](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#bottom-returning-here-symbols).
The inner rejection runs deferred diagnostic construction at byte 5
before returning false. The outer call continues to byte 8, where
`!` is absent. The conditional `behave` reaches the restored outer
handler and skips the assertion after it. That call returns false.
A fresh call accepts `3` and returns true at byte 9.
A later alternative retries at byte 8. Both callbacks borrow the
same automatic pointer through the enclosing item. Rejection of
`4` leaves it empty. The second callback sees that absence before
selecting the span of `3`. The supplier then reads [8, 9) from the
selected target. See CoD v0.8.8 [Calls § Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#direct-lexical-access).

The returning [choice](../../bundled/pcl/README.md#choose-a-reference)
starts with [7, 8) selected. An inner item catches the rejection of
`4` so the producer returns [8, 8) alongside a failed outcome. With a
cut inside the choice the caller keeps [7, 8). A second choice starts
with that earlier cut already in force, retries and delivers [8, 9).
The later cut at the colon brings the inner count to two.

At the colon, a missing optional `!` and a predicate lexeme expecting
a name contribute [both expectations](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/Parser.md#backtracking-at-choice)
at byte 9. The [lexeme](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/Parser.md#rune-predicates-and-lexemes)
leaves that colon in the input and the continuation empty. A separate
count probe there expects `!` and the size. At the line limit (byte 13),
the payload probe expects `!` and the payload, with the destination
still holding the identifier span [0, 4). Neither failure carries its
expectations into the next item.

The caller returns to byte 9, where [cut](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#committing-to-a-production)
commits the failing arm. The grammar prints the retained position `9`
after both sessions have restored their enclosing cut counts.

[Parsing.cod](../../bundled/pcl/Parsing.cod) alone can select the
[private cap member](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#selecting-cap-members).
Each `during` borrows the input, line index, session and diagnostic
[as one lexical record](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#borrowing-a-lexical-record).
The binding retains the actual owners. A [const owner role](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Regions.md#root-access-and-owner-roles)
cannot authorize allocation even if another role can allocate in that owner.

The [separate tag grammar](../../bundled/pcl/README.md#read-a-separated-list)
reads `【a、 b、 】` as two tags. In `【a、 、】` the second separator occupies
bytes [8, 11). Only the tag expectation survives there. The failed read
discards the partial count. Both inputs use the same compiled rule.

The seed handles fixed reference components, value records with branded
byte offsets and zero-input bottom handlers returning a Boolean literal to
their supplying activation. It treats incoming roles in a callback or
deferred action independently of earlier loans. This can reject a use
whose owner equality would require further evidence. General outward
results, exception aggregation and handler replay remain outside this slice.

## Observe the current history

In [Grammar.cod](Grammar.cod), successful lookahead and a failed attempt
each register a finding at byte 9. It is visible inside the attempt and
gone after either rollback. The outer run then retains a report at the
same byte. The inner run ends with a terminal failure there and no
registrations. On return the outer registration is still visible.
[Recovery.cod](Recovery.cod) also checks the query with a prior report
on both success and terminal failure. See the
[active context query](../../bundled/pcl/README.md#observe-registrations-in-the-current-run).

## Recover a committed item

Keep this [one-cursor comparison](../../design/Parsing.md#read-tokens-with-one-session-cursor)
when adding native token streams. The current example exercises the
byte path. In the stream client check the leaf observed on entry to
recovery and again on return or refusal, independently of the position
rendered for the diagnostic.

[Recovery.cod](Recovery.cod) keeps a prior span from a successful
producer. A second producer commits, registers a tentative report at
byte 2, leaves a failed outcome and returns a different span. Recovery
observes the original byte 3 once at cursor 4. It adds a finding at
byte 5 and advances to 6.

On success the caller receives null and the ordered offsets are 1,
3 and 5. On refusal the caller keeps the prior span, the residual
cursor is 2 and the recovery cursor is 4. Only offsets 1 and 3
remain. The enclosing cut persists in either case. See
[committed recovery](../../bundled/pcl/README.md#recover-a-committed-item).
