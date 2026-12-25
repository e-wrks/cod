# Read a damaged routine

[Run the examples](../../README.md#run-the-first-caller) · [Production parser](../../design/Parsing.md#recover-in-the-expected-role) · [CoD v0.8.5 source](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#delimiters-and-literals) · [pcl bounded input](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#bounded-input)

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
source, cursor or tree. `parse_unit` borrows an indexed revision and writes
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
An empty interior parameter or argument stops at the second comma. A missing
outer parenthesis stops at the closing brace. None publishes a closed routine.
See CoD v0.8.5 [call matching](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md)
and [grouping](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#user-defined-infix-fixity).

## Current scope

This first path accepts a sequence of `func` and `proc` bodies with named
parameter and result types. Initializers and returns can use names, decimal
digits, explicit groups and positional calls.
The confirmed clarification after v0.8.5 allows one trailing comma in a
nonempty ordinary parameter or call argument list. The same observer checks
both spellings without changing the number of entries. Leading commas,
interior omissions and a second trailing comma each fail at the offending comma.
Only an explicitly terminated missing initializer recovers. Other unsupported
forms stop with a located finding. General literals, labeled arguments, grouping
under a module vocabulary, file input and command delivery remain ahead.
