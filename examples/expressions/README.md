# Parse one expression line

[Build and run](../../README.md#run-the-first-caller) · [CoD v0.8.5 parser API](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#parser-library-api)

[Recursive.cod](Recursive.cod) supplies a term, the [operator scanner](../operators/Scan.cod)
and a binary constructor to [the expression algorithms](../../bundled/pcl/Expressions.cod).
A group runs `infix_expression` with its own exit diagnostic. A call
runs `infix_phrase` for each argument. The list parser accepts an empty
list and requires an argument after each comma. The caller obtains the
line boundary from the same revision's index.

[Read.cod](Read.cod) closes the parse run before walking the
[tree](Tree.cod). The tree retains byte spans and immutable links
under its own owner. The observer writes binary nodes in prefix order
and brackets groups. The [client](./__main__.cod) compares every UTF-8
byte and prints the four lengths.

| Input | Observation | Bytes |
| --- | --- | --- |
| `a+(b+c)⊕f(界, g())` and LF | `+(a,⊕([+(b,c)],f(界,g())))` | 29 |
| `a+b+c⊕d⊕e` at EOF | `+(+(a,b),⊕(c,⊕(d,e)))` | 25 |
| `f(a,)` and LF | Expected a name at column 5 | 60 |
| `a<b<c` and LF | The second `<` conflicts at column 4. The legal continuations are `+`, `⊕` or line end. | 80 |

Both failures commit and leave the result slot empty. The shared
[renderer](../render/README.md) writes the message while the working
diagnostic and source are still live. The run and tree vary independently
across the four combinations of 32-bit and 64-bit backing.

The seed forms recursive links in `Pending[T,D]` from the target
declaration and its ordered arguments. A pointer has the width of its owner
even when its target mentions the enclosing declaration. An omitted
`D` in `ExpressionDrafts[T,D = T]` uses the earlier parameter's actual
type. Inline generic fields and nested type arguments remain outside this
slice. The iterative expression builders still need native clients.
