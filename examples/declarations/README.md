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

This stage reads supplied bytes. It handles a leading module doclet and
empty defaults, simple type synonyms and brands, named field types and
enums with a named backing and implicit member codes. Definition doclets,
generic type applications, ordinary named selection, file acquisition
and checking remain separate work.
