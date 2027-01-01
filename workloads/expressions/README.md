# Parse one expression line

[Example expectations](../README.md#retained-cod-examples) · [CoD v0.8.5 parser API](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#parser-library-api)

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
byte and prints the lengths. The first four inputs use recursion.

| Input | Observation | Bytes |
| --- | --- | --- |
| `a+(b+c)⊕f(界, g())` and LF | `+(a,⊕([+(b,c)],f(界,g())))` | 29 |
| `a+b+c⊕d⊕e` at EOF | `+(+(a,b),⊕(c,⊕(d,e)))` | 25 |
| `f(a,)` and LF | Expected a name at column 5 | 60 |
| `a<b<c` and LF | The second `<` conflicts at column 4. The legal continuations are `+`, `⊕` or line end. | 80 |

Both recursive failures commit and leave the result slot empty. The shared
[renderer](../render/README.md) writes the message while the working
diagnostic and source are still live. The run and tree vary independently
across the four combinations of 32-bit and 64-bit backing.

The seed forms recursive links in `Pending[T,D]` from the target
declaration and its ordered arguments. A pointer has the width of its owner
even when its target mentions the enclosing declaration. An omitted
`D` in `ExpressionDrafts[T,D = T]` uses the earlier parameter's actual
type. Inline generic fields and nested type arguments remain outside this
slice.

## Build with reusable drafts

[Iterative.cod](Iterative.cod) sends each `ExpressionStep` to `build_terms`.
For an expression without calls it uses `expression_line` and
`ExpressionDrafts[Node]`. A grammar with calls also runs `build_arguments`
and uses `ExpressionDrafts[Node,Arguments]`. Each active list needs its own
writable head. Its completed call retains only the immutable links, so
opening a sibling may clear and reuse the draft.

| Input | Observation | Bytes |
| --- | --- | --- |
| `a+b+c⊕d⊕e` | The default draft gives the same prefix tree as recursion. | 25 |
| `f(a,)` | The missing argument before the closer still rejects. | 60 |
| `a<b<c` | `expression_line_sites` reports [1,2) and [3,4) before the diagnostic. | 96 |
| `f(g(a), h(b,c), i()) + j(d)` | `+(f(g(a),h(b,c),i()),j(d))` | 26 |
| `(a+b)⊕c;` | `expression_phrase` leaves the semicolon for the caller. | 15 |
| `f(,a)` | A missing argument before a comma registers a diagnostic at column 3. The tree reads `f(_,a)`. | 66 |
| `a?` | The caller's semicolon label joins the public exit's three legal operators. | 85 |
| `f(,a,)` and LF | The registered omission at column 3 precedes the terminal failure at column 6. | 122 |

The observer visits the full diagnostic bundle on success or failure
before the run closes. Only a successful parse publishes its tree.
