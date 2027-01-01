# Render an indexed revision

[Example expectations](../README.md#retained-cod-examples) · [Caller](Report.cod) · [CoD v0.8.5 parser API](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#parser-library-api)

The caller selects the same free [renderer](../../bundled/pcl/Diagnostics.cod)
through `pcl` and its direct child. It copies and indexes a single revision
and reuses one working issue. After the source, index and parse region
expire, the caller checks every output byte and prints the length, 314,
for each region width.

- Two consecutive reports start at byte zero. The expectation chain
  contains two identical labels. Each report contains one label and a
  final LF. Omitting the LF would join a label to the next header.
- The second line starts at offset 2. The nine bytes of `界🚀AB` place
  the tab at byte column 10. The excerpt keeps both scalars and escapes
  the tab, NUL, malformed bytes, C1 control, backslash, quote, truncated
  scalar and CR. LF ends the line. The report orders tokens by spelling
  before the label and end of input. Its builder shares the issue owner.
- The final LF starts an empty third line. A custom message contains an
  escaped newline. A separate failure reports unexpected EOF. A position
  beyond EOF returns false and contributes no output.

The [writer](../../bundled/string/Builder.cod) borrows a checked digit
slice from the formatting helper. A byte span must decode completely
before it can extend the output. Malformed input lets the CoD loop
escape the first byte and advance. Allocation failure exits the call.
The caller supplies the source bytes directly.
