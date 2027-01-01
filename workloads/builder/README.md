# Freeze a message before reuse

[Example expectations](../README.md#retained-cod-examples) · [Caller](Message.cod) · [Writer](../../bundled/string/Builder.cod)

The caller builds a message in each of two parse runs, with 32-bit and
64-bit links. It first freezes an empty builder. The next piece contains
`a`, a zero byte and `界`, five bytes together. A second builder in the
same owner supplies the four bytes of `🚀`. The caller passes the icon
to `suffix.append` as a [readonly CString](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#pass-a-readonly-entry-operand-to-the-project-reader)
and then passes the builder itself to `out.append`. Writing the result to itself
doubles the original nine bytes. A closing quote extends the writer to 19
bytes after the caller freezes the 18-byte message. The client checks the
complete text and the copy kept by `Diagnostic.custom_failure`. It prints
`18 19` for each width, one number per line.

The [CoD v0.8.5 text contract](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/String.md#building-and-rendering)
requires the builder to remain usable. Growth can move the backing during
a write or a freeze. The seed keeps each input's offset and original size
until the copy. Only the storage operations use the
[bootstrap linkage](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/BuiltinModules.md).
The selected `append` and `writeUtf8` bodies run as ordinary CoD calls.

[Builder.cod](../../bundled/string/Builder.cod) now defines `Utf8StreamOut`,
its two requirements, `StringBuilder` and its four methods. Moving them
from [the string entry](../../bundled/string/__modu__.cod) changes their
unreleased [defining keys](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#visibility-and-family-identity).
The entry re-exports both types. This client calls the concrete methods.
The [output client](../output/README.md) exercises the nominal writer through
`@sout`. The complete entry remains pending.
The [renderer](../render/README.md) uses the explicit builder.
