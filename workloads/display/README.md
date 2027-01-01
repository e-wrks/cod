# Write a byte count

[Example expectations](../README.md#retained-cod-examples) · [Client](Limit.cod) · [CoD v0.8.5 building and rendering](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/String.md#building-and-rendering)

The [bounded reader](../../bundled/pcl/ByteStream.cod) needs
`maximum.emitStr()` when a byte count exceeds its limit. This client
installs the same kind of writer, then calls the concrete `emitStr` and
`emitRepr` methods for both the subject and its limit. It verifies the
frozen bytes after leaving the installation.

The [three messages](__main__.cod) contain 16, 21 and 82 bytes. Zero and
the maximum UInt64 use the plural. One uses the singular. The final
subject includes a four-byte scalar, NUL, tab, U+0080, a quote and a
backslash. The first line keeps the original bytes. The second line
quotes the subject and spells the controls and punctuation with escapes.

[Output.cod](../../bundled/string/Output.cod) owns the four methods, the
two rendering contracts and their requirements, the four conformances
and the private helpers shared by both representations. Moving the
declarations from the [entry](../../bundled/string/__modu__.cod) changes
their unreleased [defining keys](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#declaration-identities).
UInt64 and String keep their builtin identities. The entry re-exports
their views and imports String to add iteration. The generic collectors,
concatenation and complete entry still need seed support.

The seed uses the selected receiver and input types for ordinary calls.
The byte transfer to a UInt64 code point uses the released
[lossless conversion](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#numeric-conversions).
All spelling decisions and recursive digit writes run in CoD.
