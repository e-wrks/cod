# Read a damaged routine

[Run the workloads](../README.md#run-the-first-caller) · [Production parser](../../design/Parsing.md#recover-in-the-expected-role) · [CoD v0.8.5 source](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#delimiters-and-literals) · [pcl bounded input](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#bounded-input)

The [client](__main__.cod) supplies these UTF-8 bytes with LF after each line.

```cod
proc answer() -> UInt64 {
    val first <- ;
    val second <- ;
    return 42
}
```

At each explicit terminator the [parser](../../compiler/Parser.cod) records a
missing initializer, registers the finding with pcl and consumes the semicolon.
The empty expression span marks the insertion point. The unexpected token
in the report covers the semicolon. The following statement survives.

The [observer](Check.cod) prints the first byte of `42` in each tree.
Each repair inserts `7` before one semicolon, starting with the first.

| Repairs | Missing expressions and ordered findings | Return operand | Clean syntax |
| ---: | --- | --- | --- |
| 0 | [43,43), [63,63) | [76,78) | no |
| 1 | [64,64) | [77,79) | no |
| 2 | none | [78,80) | yes |

All three roots reach EOF. Only the last passes `parsed_cleanly`.
A malformed byte after the closing brace keeps the complete routine.
Removing the brace leaves it unpublished. Both cases fail the syntax check.

## Lifetimes and bounds

The [lexer](../../compiler/Lexer.cod) uses pcl's bounded decoder and
[Unicode predicates](../../bundled/pcl/Characters.cod). A damaged comment
points to the first malformed byte and resumes at LF or the supplied limit.
A truncated scalar differs from EOF. In `甲⊗+乙` the middle spelling is
one token, and `while变量` is one name.

Ordinary CoD rules run under one `during` per unit. The rules retain no
source, cursor or tree. [Revision.parse_unit](../../compiler/Revision.cod)
borrows an indexed revision and writes
[syntax](../../compiler/Syntax.cod) in the caller's result owner. The
[retaining driver](../../compiler/Revision.cod) copies a supplied array once,
keeping the bytes and line index with the tree. Use a fresh document and
parse run for each input. Visit the ordered bundle before releasing the run.
The observer reads each of the damaged and repaired trees after releasing
the other, using both 32- and 64-bit region backings.

## Preserve argument order and explicit grouping

The [call observer](Calls.cod) checks the names and type spans in the first
routine, both pairs of parentheses and the three positional arguments in
the second. It prints `62`, the byte offset of the enclosed `b`.

```cod
func score(a:UInt64, b:UInt64, c:UInt64) -> UInt64 { return ((b)) }
proc test() -> UInt64 { return score(2, 3, 4) }
```

The reader handles a nested expression before looking for the next comma.
An empty interior parameter gets a [missing parameter](../projects/README.md#keep-a-missing-parameter-in-its-list)
at the second comma. An empty call
argument gets a [located missing node](../projects/README.md#keep-the-missing-argument-in-its-slot).
A missing outer parenthesis stops at the closing brace and leaves the
unfinished routine unpublished, even after a missing argument.
See CoD v0.8.5 [call matching](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md)
and [grouping](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#user-defined-infix-fixity).

## Keep labels on ordinary call arguments

The first [zip overload](../../bundled/containers/Zip.cod) calls
`yield(ca.current() -> first, cb.current() -> second)`.
The [expression observer](Infix.cod) reads each actual, arrow and
label in source order. A positional argument can precede a labeled
nested call or a callback literal. The optional final comma adds
no argument. In an expression, `if(a -> first)` is a call. A following
branch block requires a single unlabeled condition. A list introducing
a callback with `=>` requires bare names.

See CoD v0.8.8 [Generator and loop body](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Iteration.md#generator-and-loop-body).

## What does the argument label receive?

In `f(x = y -> slot, z <-:+ w)` the [observer](Infix.cod) reads
`slot` on the whole first assignment. The second argument is an
augmented transfer. Removing the first label leaves the same two
operand trees. In `f(x = y <- z -> slot, w)` the first expression
groups as `x = (y <- z)`. The arrow and label follow both operations.

The same [list rule](../../compiler/Inventory.md#transfer-operands-in-argument-lists)
keeps `x = y` inside the brackets in `a[x = y]`. The examples test
syntax. Whether these expressions have usable results and whether
the destinations admit the operations are questions for checking.

## How do augmented transfers group?

The [client](__main__.cod) reads `f(x <-:- y -> slot, z <-:* w)`.
Both four-byte markers survive, and `slot` belongs to the first
transfer. In `a[i] <-:/ b <-:% c <-:+ d` the outer transfer divides.
Its source is `b <-:% (c <-:+ d)`. This follows the right associativity
at rank 100 in the [standard vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#standard-operator-vocabulary).

After `lo .. /+ by`, a separate `{ a }[i] <-:* y` can follow the
initializer. The name `by` supplies the step. The next statement owns the
indexed destination, four-byte marker and source `y`. See the
[reader comparisons](../../compiler/Inventory.md#augmented-transfer-spellings).

## Which transfer belongs to the test?

The [saved expressions](__main__.cod) keep `x = y` in the subject
of `case x = y of { _ | p <-:+ q -> v <-:% w }`. The guard ends
after `q` and the arrow introduces the last transfer. In the
conditional `if (p) { x = y <- z } else { a <-:- b }` the first
branch groups as `x = (y <- z)`. The two branches keep separate
operands. See the [delimiter comparisons](../../compiler/Inventory.md#one-value-before-a-delimiter)
and CoD v0.11.0 [Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#standard-operator-vocabulary).

## Which operation can stand alone?

In `x <=> y; a[i] <-> b[j]; done()` the [client](__main__.cod)
checks two separate [swap expressions](../../compiler/Inventory.md#swap-expressions)
and the following call. Both swaps keep the full three-byte operator.
Neither takes the place of a statement transfer marker.

The root matters. At rank 99 for `⊗`, `a <-> b ⊗ c` groups as
`(a <-> b) ⊗ c`. The inner swap cannot make this a standalone swap.
At 101 the same text gives `a <-> (b ⊗ c)`. At 100 both swaps
require parentheses next to another operation of that rank.
`a = b <=> c` conflicts on the source side of the assignment.
`a <-> b = c` conflicts on the destination side. These checks concern
grouping. They leave destination eligibility to checking.

A swap can also follow a range. In `lo .. by(k) by(m) <=> b .. c /- (d)`
the first call supplies the stop. The swap begins at `by(m)` and its
right operand is a range with a grouped step input.

## When does a call start the next transfer?

In `val r <- lo .. by(k) by(m)[i] <- v <- w; done()` the first
call supplies the stop. The [next statement](../../compiler/Inventory.md#a-call-destination-after-a-range)
writes `v <- w` to `by(m)[i]`. With `by(m,).n = lo .. hi by(d,)` the
assignment ends at `hi` and the call `by(d,)` follows.

## When does the transfer end?

With `⊗` at rank 99, `func f()->T { x <- n .. p by(d) ⊗ z }`
has two statements. The transfer ends at `p` and `by(d) ⊗ z` supplies
the final value. In `proc f()->void { x <- p .. by by(e,) <=> z; done() }`
the stop is the name `by`. The swap can stand alone before `done()`.
See the [source comparison](../../compiler/Inventory.md#the-tail-after-a-transfer-source).

## A collection in a statement value

The [client](__main__.cod) now binds the result of
`7:SheetRow in seen`, calls a routine named `in` and returns the
result of `k not in tally()`. The first semicolon ends the
initializer. The second ends the independent call. The last
parentheses belong to the collection expression.

See [the statement boundaries](../../compiler/Inventory.md#membership-in-statement-values)
and the [delimited controls](#which-operand-supplies-the-key)
for the separate case of parentheses just after the operator.

## Which operand supplies the key?

The [client](__main__.cod) passes `7:SheetRow in seen` and
`7:SheetRow not in tally -> found`. The annotated numeral stays
on the left. The label receives the complete membership expression.
See the [released SheetRow example](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/CollectionsAndBuiltinContainers.md#L269)
and [Collection operations](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Collections.md#collection-operations).

In `k not in not(k,) is not y`, [Infix](Infix.cod) displays the
first and last `not` in square brackets at opposite ends of their
operators. The middle `not` names a call. The [reader](../../compiler/Inventory.md#membership-in-delimited-expressions)
groups left at rank 1200 under CoD v0.11.0
[Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#standard-operator-vocabulary).
These checks inspect syntax after the parse session ends.

## A name inside a group

In `pass((not))` the group has one name. In `pass(not(not))`
the first `not` negates that group. In `pass((not)(x))` the
second pair calls the [operator](#explicit-negation-calls).
The [reader](../../compiler/Inventory.md#a-name-inside-a-group)
also preserves the name in `pass(k not in (not))`. The
outer `not` belongs to membership.

See CoD v0.11.0 [Delimiters and literals](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#delimiters-and-literals)
and [Unicode names and operator characters](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#unicode-names-and-operator-characters).
The [grouped example](https://github.com/e-wrks/cod-lang/blob/9469edcf88e456035807cddcbb9b1a5b3661c5a6/spec/Source.md#naming-unary-negation)
is a later clarification.

## Explicit negation calls

CoD v0.11.0 [Unary logical negation](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/SymbolicDynamicScope.md#L2381)
names `(not)` and `(!)` for explicit calls. The
[v0.11.1 rule](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Source.md#naming-unary-negation)
preserves the [postfix rank](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#standard-operator-vocabulary).
At rank 1899 the [client](__main__.cod) sees `(!)(q)` on the
right of `⊗`. At 1900 and 1901 the call takes the binary result
as its callee. Each operator name keeps its written spelling.

In `in(not)(x)` the first pair delivers the name `not`.
In `f(!)(x)` the prefix still lacks an operand. The
[saved reader](../../compiler/Inventory.md#explicit-negation-calls)
also contrasts `lo .. /+ (not)(x)` with `lo .. by(not)(x) /- 2`.
The first step calls `(not)`. The second range needs both
calls in its stop before the final step input `2`.

## When a statement needs a call

In `defer not(k)()` the [client](__main__.cod) checks both
calls. The semicolon belongs to the deferred statement.
Before `done()`, `not(k).n()` has to be a call. The same
text at a function's normal tail can negate `(k).n()`,
even with a final semicolon.

The [reader](../../compiler/Inventory.md#calls-required-at-statement-roots)
chooses the role before it reads the input. In
`defer not(x is not(k -> site))`, delivery permits an owner
projection. In the same function's final negated group
`not(k -> site)` is a labelled call. A comma in
`not(k,):void` leaves only the call reading.
See CoD v0.11.0 [Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#deferred-registration-and-execution)
and [Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#standard-operator-vocabulary).

## Is this a call of not?

`pass(x is not(k,))` tests identity with the result of a call.
The comma cannot occur in a group. Removing it leaves `is not`
and the group `(k)`. The [client](__main__.cod) also checks the
ordinary call after a prefix in `!not(k,)` and `not not(k,j)`.

In `pass(x is not(k -> site) -> dst)` an owner projection
can still supply the grouped operand. The outer arrow delivers
the identity result. In a guard the same inner arrow needs a
labelled call. The [coverage notes](../../compiler/Inventory.md#calls-named-not)
separate these cases from statement roots and record nested costs.

## When does a label become a projection?

In `pass(lo .. and /+ (k -> site) -> dst)`, `and` names the stop.
The step is a group containing an owner projection. The enclosing
argument still names `dst`. In `pass(lo .. by(k -> site) -> dst)`
the stop calls `by` with a labelled input. See [the retained sites](../../compiler/Inventory.md#projected-steps-in-a-delivery).

## Which word takes the array?

In `pass((lo ..) and [1,])` the group ends before the connective.
The [client](__main__.cod) checks the array on its right. In
`lo .. by[1][0]` both indices belong to the stop. Adding `/- 2`
after the first index gives a step on the range.

## Where does a connective force an open range?

In `pass(lo .. and q -> slot,z)` a stop named `and` would
leave `q` before the label. The [client](__main__.cod) checks
the whole conjunction delivered to `slot` and the next argument.
In `case .. and case(s) of { _ -> y }` the first `case` has
the entire conjunction as subject. The second names a call.

In `lo .. and by (k)` a stop named `and` would strand the call to `by`.
The connective combines the open range and the call, including when
a comma follows `k`. In `lo .. and by && p` the name `by` supplies
the right operand. See the [saved comparisons](../../compiler/Inventory.md#connectives-after-an-open-range)
and the [open question about complete readings](https://github.com/e-wrks/cod-lang/issues/32#issuecomment-8209356392).

## Which operator takes the omitted bound?

In `pass(lo .. |> p)` the pipe receives the complete range.
The [client](__main__.cod) also puts a visible `⊗` immediately
against either edge. At rank 1399, `lo..⊗q` gives `(lo ..) ⊗ q`
and `a⊗..=q` gives `a ⊗ (..= q)`. In each tree the unwritten
bound has zero width at the corresponding end of the range token.

At 1401 the neighboring operator would take that bound. Both
readings need parentheses, even though the two operators touch
at the same byte. Grouping the range works. In `-..q` the
prefix has the same problem at the left edge. See the [retained
sites and remaining word cases](../../compiler/Inventory.md#omitted-range-operands).

## Which way does a processor chain group?

The [client](__main__.cod) reads `p1 |> p2 |> p3` as
`(p1 |> p2) |> p3` and `p3 <| p2 <| p1` as
`p3 <| (p2 <| p1)`. Exposed directions conflict in either
order at the second operator. Both `(p |> q) <| r` and
`p |> (q <| r)` retain the written grouping.

In `A | test |> ready -> g(t) |> p` the single bar introduces
the guard. Each `|>` is a complete operator. See the [rank and
spelling checks](../../compiler/Inventory.md#processor-composition).

## Which group supplies the test?

In `if ({ k }) { work() }; done()`, the first pair of braces belongs
to the expression between the parentheses. The second pair belongs
to the branch. The semicolon ends the branch and `done()` follows it.
See CoD v0.11.0 [Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#standard-operator-vocabulary).

The [saved examples](__main__.cod) also use a field after a group
in a `while` test and `lo .. by /- { k }` in a parenthesized
`for` header. The name `by` supplies the stop and the braces
supply the step operand. See [range and slice values](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Iteration.md#range-and-slice-values).

The [observer](Infix.cod) reads the statement kind, iteration binding,
test, body span and links after the parse run ends. The
[coverage inventory](../../compiler/Inventory.md#groups-in-statement-conditions)
records the damaged reads.

## Which braces enclose the branch?

In the [conditional](__main__.cod) `if (a) { { k }.x } else { lo .. by /- { j } }`,
the first branch contains a field access on a group. The second
contains a range whose step is another group. The [visitor](Infix.cod)
checks the branch spans and shows the two operands inside them.
See CoD v0.11.0 [Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#standard-operator-vocabulary).

The [definition-context default](../projects/README.md#group-a-default-in-the-declaring-world)
also reads an expression before a closing brace. The
[project comparisons](../../compiler/Inventory.md#groups-before-a-closing-brace)
include the distinct caller form.

## How does a positional initializer end?

The [examples](__main__.cod) read `make One { { k }, }`,
`make One { lo .. }` and a stepped range with a group.
The construction owns the outer braces and any trailing comma.
The operand keeps its own end. In `lo ..` the omitted stop sits
at the end of the dots. In `a and` a missing operand belongs at
the following comma or closing brace and the read fails.

See CoD v0.11.0 [Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#comma-separated-lists).
The [payload declaration](../../compiler/Inventory.md#positional-sum-payloads)
and the [written inputs](../../compiler/Inventory.md#multiple-positional-inputs)
have independent source sites. Compare these inputs after `make Both in r`.

| Braces | Retained syntax |
| --- | --- |
| `{ 3, 9 }` | `PositionalInit` with two values in order |
| `{ x = f(a,b), 3 }` | `PositionalInit` with a binary assignment first |
| `{ x = f(a,b); low <- 3 }` | `FieldWrites` with two names, markers and sources |
| `{ x <- y }` | `Construction` with one name, marker and source pending selection |
| `{}` | `Construction` with no inputs, distinct from omitting the braces |

These are syntax probes. Only the selected alternative can establish
which payload it accepts. See CoD v0.11.0
[Nominal declarations and construction](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#nominal-declarations-and-construction).

With `infix left 99 (⊗)`, the list `{ x <- y ⊗ z, }` keeps
`(x <- y) ⊗ z`. In `{ x <- y ⊗ z; }` the field receives `y ⊗ z`.
Without the separator the reader reports a grouping limitation on
`⊗`. Parenthesizing the intended operand makes the grouping explicit.
The source of `=` already has a transfer rank check even in a field
write. A conflicting rank-100 tie in an expression needs parentheses
even with the comma.

## Where does the next arm start?

In `A -> lo .. by /- { k }; Q -> y` the name `by` supplies the stop
and the group supplies the step operand. In
`A -> lo .. by by { val x <- field } | active -> y` the first name
still supplies the stop. The next head is a constructor called `by`
with a field receipt and guard. In `A -> lo .. /+ by Some -> y`
the stop is omitted and the step input is `by`.

The [reader](../../compiler/Parser.cod) checks the token after a possible
field list. The guard bar is a single token. In `a and { k } || r`
the group supplies the right operand of `and` and the disjunction
continues that result. See the [coverage and remaining ties](../../compiler/Inventory.md#groups-before-a-short-pattern).

## Which word belongs to the receiver?

In `0 -> lo .. val n | ready(n) -> n ..` the second head binds
`n` for its guard and body. A semicolon after the dots keeps this
boundary. In `lo .. val; n` the stop is `val` and the bare head is
`n`. See the [coverage](../../compiler/Inventory.md#short-receivers-after-a-range)
and the [v0.11.1 case rule](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Source.md#case-heads-and-control).

The [saved arms](__main__.cod) also distinguish a stop named `by`
before `val n:UInt8` from a step named `by` before `ref count`.
An adjacent sign can belong to the next integer head, as in
`lo .. by -1:Int32 -> y`.

## Which parentheses start the next arm?

The [retained expressions](__main__.cod) distinguish the two calls in
`g(1)(2)` from the following slice pattern `(val lo .. /+ _)`.
The pattern owns its parentheses. The [observer](Infix.cod) checks
both delimiter bytes, the enclosed head and the later guard and arrow.

In `A -> lo .. by (k) -> y`, the stop is named `by` and the next
head is `(k)`. In `A -> lo .. /+ by (k) -> y` the step is named
`by`. With `lo .. /+ (k) (val n) | ready(n -> candidate) -> y`
the step is the grouped expression `k`. The second pair starts the
receiver and the delivery arrow inside `ready` belongs to its argument.
See the [arm boundary and cost](../../compiler/Inventory.md#an-enclosed-head-after-a-direct-result).

## Which case owns the arms?

In `case @flag .. /+ { k } of { _ -> x }` the step is a group.
The subject ends before `of`. The [reader](../../compiler/Parser.cod)
also needs that same boundary to decide whether the symbol after
`case` belongs to a subject.

The [second example](__main__.cod) uses `case case case of { … } and { k } of { … }`.
The innermost `case` is a name. The first list belongs to the inner
case and the second to the outer one. Removing the name leaves
[a missing subject](../projects/README.md#distinguish-bare-bars-from-incomplete-guards-and-results).
Both lists stay in place. See CoD v0.11.0 [Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control)
and the [project comparisons](../../compiler/Inventory.md#groups-within-a-case-subject).

### Is the subject grouped or called?

In `case case(s).field of { _ -> u }` the single arm list belongs
to the outer case. Its subject is a field of the call `case(s)`.
Append `of { _ -> v }` and the inner `case` can take the first
list. Its subject is now a field of the grouped expression `(s)`.

The [client](__main__.cod) also compares one and two lists after
`case (s) and case(t)`. In `case (f(x -> arg)) of { _ -> z }`
the first arrow stays inside the call. See the [retained trees
and delimiter costs](../../compiler/Inventory.md#parenthesized-case-subjects).

### Where does a literal subject end?

In `case "of { }".size of { _ -> z }` the quoted text is one
token. The projection belongs to the subject. The arm list starts
after `size`. In `case 1:UInt8 ..= 2:UInt8 of { _ -> z }` the
subject is the entire range, with two separate annotations.

The [client](__main__.cod) also checks `case 1.5e+3 of { _ -> z }`.
The exponent sign stays inside the decimal token. A sign before
the number is a separate operator. See the [saved subjects and
failure checks](../../compiler/Inventory.md#literal-case-subjects).

### Which pair has to be a call?

In `case case(s,) and case(t) of { _ -> u } of { _ -> v }`
the comma belongs to the first pair. Only the second pair can
group a subject. The outer case tests the result of `case(s,)`
combined with the case on `(t)`. Remove the second arm list and
both pairs supply calls.

The [client](__main__.cod) substitutes `case(args...)` and
`case(-> site)` for the first call. Both keep their argument sites.
Inside `case (f(s,t)) of { _ -> u }` the comma is local to `f`,
so the outer pair still groups its result. See the [competing
list checks](../../compiler/Inventory.md#competing-case-lists).

### Is the minus part of the subject?

The [client](__main__.cod) gives `case case -f(x -> arg)` one
arm list and an infix minus. The subject subtracts the result of
`f` from a value named `case`. With two arm lists the second
`case` takes a subject starting with prefix minus. The call keeps
the label `arg` in both readings.

In `case -0.0 of { _ -> z }` the decimal starts at the minus.
In `case - 0.0 of { _ -> z }` the decimal starts at the first
digit and supplies the operand of negation. See the [signed
subject checks](../../compiler/Inventory.md#signed-case-subjects).

### Is the bracket group a subject?

In `case case[i] of { _ -> u }` the arm list belongs to the outer
case. The subject retains brackets on the name `case`. Append
`of { _ -> v }` and the inner case gets its own list. Its subject
is the array literal `[i]`.

The [client](__main__.cod) also compares `case[i] and case(s)`
with `(case[i]) and case(s)` between an outer `case` and two
lists. Grouping `case[i]` leaves `(s)` as the inner subject.
See the [saved bracket checks](../../compiler/Inventory.md#bracketed-case-subjects).

### Which word opens the arm list?

The [client](__main__.cod) checks `case .. /+ by of { _ -> y }`.
Here `by` supplies the step. In `case .. by /- of of { _ -> y }`
the stop is named `by` and the first `of` names the step operand.
The final `of {` still starts the arms.

A pair followed by `=>` can introduce the subject itself, as in
`case (a,b,) => { a } of { _ -> y }`. In
`case case() () => {{ work() }} of { _ -> y }` the subject
is a call with a supplied body. The [saved syntax checks](../../compiler/Inventory.md#more-case-subjects)
also distinguish standalone groups, immediate scopes and receipts.

## Which arrow follows the group?

In the [case guard](__main__.cod) `(_) | lo .. by /- { k } -> x`,
the name `by` supplies the stop. The marker is `/-`. The braces
enclose its value. The arm owns the bar and the arrow before `x`.
The [observer](Infix.cod) visits the retained step and checks both
delimiters. See CoD v0.11.0 [Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control).

In a later named return item or a fresh exception region, the arrow
instead introduces a label. The [coverage inventory](../../compiler/Inventory.md#groups-before-an-arrow)
compares the saved operands at all three sites.

## Which group advances the index?

In the [bracket examples](__main__.cod), `m[lo .. /+ { k }]`
has an open stop. In `m[lo .. by /- { k }]` the stop occupies
bytes [8,10), the marker [11,13) and the group [14,19).
The [step rule](#choose-the-step-in-a-selector) applies inside
nested indices as well.

## Which braces supply a callback?

The [calls](__main__.cod) differ by just `() =>` in their first
argument. CoD v0.11.0 [Inline here arguments](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/SymbolicDynamicScope.md#inline-here-arguments)
requires that head even for a callback without parameters.
[Effect installations in here callbacks](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#effect-installations-in-here-callbacks)
gives a checker a reason to distinguish these roles.

- In `pass({ work() } -> slot, z -> last)` the first value is a group.
  In `pass(() => { work() } -> slot, z -> last)` it is a callback.
  The same argument still owns the arrow and label `slot`.
- In `pass({ x <- y }, z) { report() }` the transfer stays inside
  the first operand. The trailing supplier belongs to the call.
- In `pass(lo .. /+ { k }, lo .. by /- { k })` both step inputs are
  groups. The first range has an open stop. The second stop is
  named `by`. In `pass(lo .. by(k) { work() })` the call with its
  supplier is the stop.

The [visitor](Infix.cod) follows the saved values and prints the
markers from the actual argument sites. The [coverage inventory](../../compiler/Inventory.md#groups-in-round-lists)
keeps the separate bracket and control-body limits.

## Visit the operands around a default request

In `wrap(adjust(5, -> scale, 3), -> format)`, the outer call has two
written positions and one operand. The inner call has three positions
and two operands. The [visitor](Infix.cod) descends into the inner call,
visits 5 and 3 in order and prints each request from its own arrow and
name. The [reader](../../compiler/Parser.cod) creates no operand chain
for either request. The `DefaultRequest` site spans both tokens.

| Written arguments | Supplied operands | Requests |
| --- | --- | --- |
| `5, -> scale, 3 -> bias` | 5 and 3 | scale |
| `5, -> scale, -> bias` | 5 | scale and bias |
| `5, 3 -> bias` | 5 and 3 | None written |
| `5, null -> scale, 3` | 5, null and 3 | None |

An [empty position or missing label](../projects/README.md#keep-the-supplied-value-and-arrow)
still produces a finding. The exact `->` token at the start of a call
argument introduces a request. If a comma or close replaces its name,
the request spans only the arrow. The visitor skips that position
and still visits the next supplied value. A callback header
rejects the arrow. A braced conditional rejects a marked condition.
Constructor inputs and type arguments have their own rules.

See CoD v0.8.8 [Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#argument-binding-and-defaults).
The [declaration reader](../projects/README.md#group-a-default-in-the-declaring-world)
distinguishes a definition-context default from a [caller default](../projects/README.md#locate-a-return-in-a-caller-default) on a plain formal. Matching arguments
to slots and evaluating defaults remain separate.

## Keep construction arguments in caller order

In `make UUID(7 -> low, 3 -> high)` the first argument is still 7.
The [caller](__main__.cod) also supplies both labels in declaration
order and only the first label in `make UUID(3 -> high, 7)`.
The observer reads each value, arrow and label from its own span. The
[constructor declaration](../projects/README.md#keep-constructor-labels-separate-from-arm-names)
names the public slots. Its arm locals have no part in this parse.
Matching belongs to checking under CoD v0.8.8
[Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#argument-binding-and-defaults).

The existing `Positional` expression kind denotes a parenthesized
construction. Both calls and ordinary construction use `supplied`
for a value with an optional label. Braced field writes put the name
before the value. Handle acquisition still needs `()`.

The reader treats a label on the first written value after `make region(` as
the start of [region options](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#region-construction-options)
and requires a root block. Consequently it cannot yet read a labeled
first argument on a product named `region` without roots. This is a
reader limitation. An initial positional argument establishes an ordinary
construction and allows later labels, as in `make region(3, 7 -> low)`.
Both `make region(3)` and `make region()` without a root block keep
their ordinary constructor reading.
A [gap at a comma](../projects/README.md#keep-the-missing-argument-in-its-slot)
does not make that decision. The visitor checks the empty site and
absent arrow and label on a missing entry. It still requires both
written spans on every real option.

## Group after reading the declarations

The [infix observer](Infix.cod) supplies a routine containing `a ⊗ b ⊕ c`
before either local family or its fixity declaration. It prints the root
operator's first byte. With `⊗` ranked one below `⊕`, the root is `⊗`
at 58. Moving it one above makes `⊕` at 64 the root. All three written
ranks exceed UInt64. See [CoD v0.8.5 user-defined infix fixity](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#user-defined-infix-fixity).

The reader saves operands and complete operator spans. Each group or call
argument has its own expression boundary. Only a closed routine contributes
chains to the unit. The [local vocabulary](../../compiler/Vocabulary.cod)
compares significant decimal digits and counts strictly lower ranks for
each pcl table row. Thus `001500` ties `1500`. Numeric rank and written
span remain distinct. [Grouping](../../compiler/Grouping.cod) visits each
chain once, pushing and popping operators using that table. It can report
a missing spelling or incompatible tie without resetting any input cursor.

The controls cover a rightward tie, a nonassociative conflict, a direction
conflict, explicit grouping and an unavailable whole `⊗+` in `甲⊗+乙`.
An attempted infix declaration for the fixed transfer `<-:+` fails.

The [explicit operator caller](../projects/README.md#keep-each-clause-on-its-call)
uses the operator's visible spelling. In `a ⊗ (⊗)(p,q) where [T]`
only the first ⊗ contributes an infix rank. At 1899 the right operand
is the call. At 1900 and 1901 the call applies to `a ⊗ (⊗)`.
Both readings keep the clause on the call. Visibility is checked
on each written operand before reduction, even if a previous lookup
failed. [Explicit negation calls](#explicit-negation-calls) have the same
postfix rank. In `f(+)(x)` the first parentheses enclose an ordinary
argument list.
See CoD v0.8.8 [user-defined infix fixity](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#user-defined-infix-fixity).
The longer `<-:++` remains an ordinary spelling.

The inclusive bound in [walk_suffix](../../bundled/os/path/__modu__.cod)
uses `start ..= used`. Keep all three operator bytes together, including
in `1..=3`. With two bounds, `..` and `..=` are nonassociative at 1400.
An explicit group closes the inner range.

[CoD v0.8.7 dot tokens](https://github.com/e-wrks/cod-lang/blob/v0.8.7/spec/Source.md#dot-tokens)
leave the minus separate in `1..=-3` and both fractions intact in
`1.5..=2.5`. [Check.cod](Check.cod) observes the full exponent in
`1.25e-3` and the boundaries of `..==+....·..+`. The first dot pair
takes the first equals sign. Four dots split into three and one.
[The caller](__main__.cod) compares the signed decimal at two infix
ranks and rejects a decimal rank, enum code or dot-bearing alias at
its original byte span.

### Choose the step in a selector

CoD v0.11.1 [Choosing the step marker](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Iteration.md#choosing-the-step-marker)
replaces the former contextual use of `by`. **Review old sources
even if they still parse.** The following trees have different operands.

| Written selector | Stop | Marker | Input |
| --- | --- | --- | --- |
| `lo .. by(k)` | Call `by(k)` | Absent | Absent |
| `lo .. /+ by(k)` | Omitted | `/+` | Call `by(k)` |
| `lo .. by(k) /- 2` | Call `by(k)` | `/-` | `2` |
| `..= /- -1` | Omitted | `/-` | Signed literal `-1` |
| `lo .. hi /+ 0` | `hi` | `/+` | Literal `0` |

[Parser](../../compiler/Parser.cod) leaves a zero-width omitted stop
at the written marker, even across a comment and CRLF.
[Grouping](../../compiler/Grouping.cod) reduces the stop before
attaching the marker to the pending range. Its original rank remains
in force until the step operand is complete. At 1401, `⊗` groups
inside either field. At 1399 it closes the range. At 1400 a tie
requires parentheses. The [project reader](../projects/README.md#keep-the-next-axis-after-a-step)
checks division by a negative operand against a written `/-`.
A longer spelling such as `/--` remains one operator.

### A following statement

In `val odd <- 1 ..= 5 /+ (2); return odd` the initializer includes
the step. In `val odd <- 1 ..= 5; by (2); return odd` the middle
statement is a call. The same call can follow a written stop without
a separator. A single guarded return keeps only its own statement.
The [saved items](__main__.cod) compare statement ends, following
siblings and block ends after the run has retired.

### Which statement owns the group?

In `val r <- lo .. /+ { k }; done()` the group supplies the operand.
In `val r <- lo .. /+ by { k }; done()` the operand is a name and
the group is a separate statement. Its own postfixes may give
an indexed destination, a swap or a field in a final value slot.
See the [statement roles](../../compiler/Inventory.md#where-can-a-group-start-an-operand).

## Prefixes and postfixes in the same chain

The [CoD v0.8.6 mixed precedence rule](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#user-defined-infix-fixity)
gives the infix priority at equality. The reader saves each written postfix with
its closing byte and any name and arguments. Grouping decides which
expression is its head. For each unary boundary the vocabulary counts all strictly lower
ranks, using the same order as the infix table. This works even when
the exact boundary rank is absent.

The [vocabulary](../../compiler/Vocabulary.cod) compares significant
digits directly, including ranks larger than a machine word. A fixed
threshold such as 1800 is a bound for that comparison. The number of
visible operators below it is a [numeric brand](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Storage.md#numeric-brands)
called `RankOrdinal`. Both unary boundaries and individual operator
ranks use this type. Only the [pcl table](../../bundled/pcl/Fixities.cod)
stores ordinals as `UInt64`. The conversion sites are the vocabulary's
write to `Fixity.rank` and [Grouping.rank_of](../../compiler/Grouping.cod).

The [build checks](../positions/check.sh) substitute the table size for
the prefix ordinal and a byte offset for the postfix ordinal. Both edits
now fail before C emission. They used to produce the lower column of
the first two rows below even at equality.

| Source | Lower | Equal | Higher |
| --- | --- | --- | --- |
| `-a ⊗ b` | 1799 gives `(-a) ⊗ b` | 1800 gives `-(a ⊗ b)` | 1801 gives `-(a ⊗ b)` |
| `a ⊗ b(1)` | 1899 gives `a ⊗ (b(1))` | 1900 gives `(a ⊗ b)(1)` | 1901 gives `(a ⊗ b)(1)` |
| `a ⊗ lines[low].size:UInt64` | 1899 gives `a ⊗ (lines[low].size:UInt64)` | 1900 gives `(a ⊗ lines)[low].size:UInt64` | 1901 gives the same grouping as 1900 |

In `a ⊗ -b(1)` at 1901 the call belongs to `b`. The prefix needs its operand
before the earlier infix can reduce. The observer also checks explicit
parentheses, successive calls, argument order and the difference between
`-1` and `- 1` under [numeric inference](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#numeric-inference-and-text-literals).
Only an adjacent minus with a complete integer operand joins its span.
One immediate annotation still types that literal. In `-128:Int8`, the
integer covers `-128` and the annotation covers the whole expression.
In `- 1:T` and `-(1:T)` the minus remains a prefix, as it does in
`-1:T ⊗ b` when the infix rank reaches 1800. The [sign decision](https://github.com/e-wrks/cod-lang/blob/main/design/NumericLiterals.md#group-first-then-recognize-a-sign)
leaves range checks such as rejecting `-1:UInt8` to semantic analysis.

[The observer](Infix.cod) reads `lines[low]`, `source.size` and
`0:UInt64` as used in [the line locator](../../bundled/pcl/SourceStorage.cod).
It prints annotation arguments in angle brackets and explicit expression
groups in square brackets in its comparisons. Thus `x:T[i]` gives `x:T<i>`,
while `(x:T)[i]` gives `[x:T][i]`. The former has one type argument and
the latter has a bracket operation on a group. [Delimiters and literals](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#delimiters-and-literals)
specifies this distinction. A bracket operation retains its head and
contents until [name resolution](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#type-literals)
can distinguish indexing, a static array literal and type application.

## Read the fields of a mirrored pattern

In `case s of { (.. _) -> end; (_) -> any }`, the first underscore
requires a supplied stop. The second accepts any subject. In
`(val lo .. /+ _)` the start binds a name, the stop is absent and the
step is present without a binding. See [case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Source.md#case-heads-and-control)
and [matching a stored step](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Iteration.md#matching-a-stored-step).

[CaseArm](../../compiler/Syntax.cod) keeps the outer pair. Its head
points at `..` or `..=`. A [field](Infix.cod) can retain `val`,
a name and its type annotation. The step has its own marker and
required field. Thus `(..= val by)` binds the stop and
`(.. /+ val by:T)` binds the step. The observer follows those links
after the parse run ends, including a CRLF comment before the marker.
The [guard and recovery comparison](../projects/README.md#keep-the-guard-after-a-slice-pattern)
uses the ordinary expression chain after the closing parenthesis.

## Distinguish an explicit throwing fallback

In [`exit_status`](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/TypedEnums.md#L71-L77)
the two named alternatives return codes. Reaching `_ -> throw;`
requests a fresh `UnexpectedCaseError`. The [client](__main__.cod)
uses inferred numerals in place of the example's retired type suffixes.
See [CoD v0.11.0 Numeric literals](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/NumericLiterals.md#postfix-type-annotations).

The [visitor](Infix.cod) prints `<throw>` for the direct fallback leaf
and reads its semicolon from the arm. A written bar with no test
still allows this form. A predicate, a call named `throw` or a bare
name before the closing brace leaves the ordinary expression in place.
The braced `{ throw; }` has a different obligation to propagate the
current exception. See [Explicit throwing fallback](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/DomainLanguageDesign.md#L816-L828).

## Current scope

The examples here use a sequence of `func` and `proc` bodies with named
parameter and result types. Initializers and returns can use names, integer and
decimal numerals, explicit groups, positional and labeled calls, prefixes (`+`, `-`, `!`, `not`) and
locally declared infix families. The [line queries](../projects/README.md#read-both-line-queries)
use fixed logical spellings, a call statement, named field writes and
single returns in unbraced branches. The [fixity table reader](../projects/README.md#read-the-fixity-table-implementation)
also checks explicit iteration scopes, reference fields, owner placement
and a discarded transfer inside parentheses.
The [CoD v0.8.8 list rule](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists) allows one trailing comma in a
nonempty ordinary parameter or call argument list. The same observer checks
both spellings without changing the number of entries. Leading commas,
interior omissions and a second trailing comma each fail at the offending comma.
[Check](Check.cod) compares `return f(a,,x }` with a cut just before
the brace, and repeats with `return f(-,x }`. Both versions keep the
earlier gap and missing `)` at identical bytes. With the brace, the
call ends at the insertion and the routine ends after the brace.
The revision is complete and has errors. At EOF it remains partial
without the routine. Both revisions keep the parse cursor at their
respective byte sizes. Only the one with the closing brace passed the
grammar's end check.

Missing initializers recover at a semicolon or their closing brace. Failed grouping
leaves an ungrouped expression with a finding. A bare prefix without an
operand can stop at the missing expression. The postfix examples here use
calls, fields, nonempty bracket lists and annotations with a simple name
and optional list of named type arguments. The observer compares the number and
order of operands in an indexed read, static literal, annotation and
[call clauses with positional and labeled names](../projects/README.md#keep-each-clause-on-its-call).
The same reader also handles [empty value brackets](../projects/README.md#keep-the-missing-argument-in-its-slot),
[nested type arguments](../projects/types/ReceiverApplications.cod)
and formal defaults [at the definition](../projects/README.md#group-a-default-in-the-declaring-world)
and [at the caller](../projects/README.md#locate-a-return-in-a-caller-default).
The project observers visit those trees. A written `[]` in an expression
can have zero elements. Type applications and explicit call clauses
still require an argument.
The [file-backed result caller](../projects/README.md#keep-each-result-list-in-source-order)
also checks structural fields, named returns and fresh `val` receptions.
An empty reception is valid. In [Receive.cod](../projects/Receive.cod)
doubling the final comma in each list separately reports a missing
result field, receiver or return item at the second comma. All three
reads reach a later declaration.
The [line locator](../projects/README.md#keep-a-transfer-after-a-missing-source)
exercises owner clauses, assertions, braced loops and branches. A missing
transfer source at a semicolon retains the next assignment.
The [supplied project](../worlds/README.md) also selects published infix
operators across files. The [file-backed client](../sources/README.md)
reads regular files through the shared POSIX provider. The [project reader](../projects/README.md)
follows explicit operator, type and free family selections.
Argument matching, element type inference and command delivery through
`cod` and `cfe` remain open. The [reader inventory](../../compiler/Inventory.md#where-collection-still-stops)
records examples where recovery still stops before a later declaration.
