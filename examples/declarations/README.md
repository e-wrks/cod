# Read the checkpoint declarations

[Run the examples](../../README.md#run-the-first-caller) · [Production parser](../../design/Parsing.md) · [CoD v0.8.5 doclets](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#module-and-definition-doclets) · [Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#comma-separated-lists)

The [client](__main__.cod) supplies the complete [pcl checkpoint definitions](../../bundled/pcl/State.cod).
The [clean build](../positions/check.sh) compares the supplied bytes with
that file before running the native program. The program reads three
independent revisions and prints their byte counts, `437 426 437`.

| Revision | Field in ParseState | Start of the final enum | Findings |
| --- | --- | ---: | --- |
| Original | `visible:GrammarMark` | 341 | None |
| Remove [136,147) | `visible:` followed by a comma | 330 | Expected field type at [136,137) |
| Restore the bytes | `visible:GrammarMark` | 341 | None |

The [reader](../../compiler/Parser.cod) keeps the missing type at [136,136).
The comma belongs to the list. The next field and all later declarations
survive. A field with an empty type span differs from an enum member, which
has no field type. The damaged revision reaches EOF and fails the clean
syntax check.

After the parse runs retire, the [observer](Check.cod) uses each tree's own
byte spans to reconstruct the brand, products and enum with their names,
bases and members in written order. It also checks the module doclet,
empty default group, publication marks and declaration boundaries.

## Discover requests before dependency lookup

The [outline client](Check.cod) can inspect the request for `ByteSpan` as
`Span` and the original name of a re-exported operator before acquiring
their defining sources. A [field](../../compiler/Syntax.cod) retains
its written mode, binding qualifier and target qualifier separately.
For example, `const ref target:Node` has a fixed binding and a writable
target. See CoD v0.8.5 [stored fields](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#stored-fields)
and [binding and access](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#binding-access-and-placement).

The [parser](../../compiler/Parser.cod) offers two callers of one private
collector. An independent outline request returns a readonly `Outline`
with unresolved requests and type declarations under the input owner.
Inspect the findings before releasing the parse run. A compilation request
uses its own single collection, forms the vocabulary and groups its saved
chains. There is no conversion from an outline to a successful revision
or a publication. [Integrated operator formation](../../compiler/Formation.cod)
reports an unsupported named selection at the original name.

The complete [compiler syntax source](../../compiler/Syntax.cod) can be
supplied to `outline_of` with its expected request and declaration list.
This check exercises the source's own record fields and recursive links.
The checked-in example keeps a short caller with both kinds of qualifiers.

This stage reads supplied bytes. It handles a leading module doclet,
empty defaults, simple type synonyms and brands, named field types and
enums with a named backing and implicit member codes. Definition doclets,
generic type applications, named selection in formation, file acquisition
and checking remain separate work.
