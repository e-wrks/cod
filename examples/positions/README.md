# From a source offset to a diagnostic position

[Run the caller](../../README.md#run-the-first-caller) · [Bootstrap stages](../../design/Bootstrap.md) · [Lean seed decisions](../../design/LeanSeed.md)

The [launch client](../launch/Read.cod) also runs against both clean builds.
The [script](check.sh) passes `__main__.cod`, an empty argument, two copies
of `账单` and the program spelling. The dependency initializes its private
`argument_count` by checking the six arguments including index zero. The
entry then reads both billing projects and checks the returned status
after [deferred reporting](../../design/LeanSeed.md#return-a-signed-status-through-cleanup). Expect
`6` and `0` on separate lines for the count and diagnostic byte length.
See [host argument ownership](../../design/LeanSeed.md#read-the-host-vector-before-the-first-initializer).
The separate [operand check](../../design/LeanSeed.md#terminate-only-after-preparing-the-status)
expects process status 64 without an operand and zero for one empty argument.

A diagnostic needs the line and byte column of the selected token. A reader already
tracking the line start can supply three zero-based quantities from one revision.
[`source_position`](../../bundled/pcl/SourceStorage.cod) converts those quantities
to the [CoD v0.8.5 coordinates](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/BuiltinModules.md#source-locations).
Its caller must supply an offset on that line and representable results.

The [caller](__main__.cod) supplies the offsets of both exclamation marks in
`a界!\n界🚀!` with a single LF. The first line occupies six bytes including LF.
The next mark follows a three-byte character and a four-byte character.

| Line index | Line start | Mark offset | Line | Byte column |
| ---: | ---: | ---: | ---: | ---: |
| 0 | 0 | 4 | 1 | 5 |
| 1 | 6 | 13 | 2 | 8 |

The second call receives the column first and prints the line first. Matching
[results by label](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/ResultsAndCleanup.md#receiving-destinations-and-overlap)
gives `2` then `8`. Positional matching would reverse them. Counting Unicode scalars
would give column 3 for both marks.

## Reproduce the observations

Run [`examples/positions/check.sh`](check.sh) from the repository root. It builds
the translator in two empty directories from the Lean sources, Lake configuration
and toolchain pin. Each build translates the same CoD files, compiles the C and
checks native stdout. The generated C must agree byte for byte. All scratch files
are removed on exit.

- In a scratch copy, move the second mark to just after `界` by changing the argument
  from `13:ByteOffset` to `9:ByteOffset`. Only the final number changes, from 8 to 4.
- Replace `line_index + 1` with `10 - line_index`. The UInt64 operand supplies the
  [type of the bare numeral](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#numeric-inference-and-text-literals).
  The two line values become 10 and 9 in that order.
- Select the function through two namespace interfaces. The [check](check.sh)
  gives `helper/Marks.cod` a private binding `locate` and a private function
  `offset`. The outer interface selects `position` through `./helper` and
  `locate as position` through `./../locations/helper/Marks.cod`. Both resolve to the
  original family. The caller still prints 1, 5, 2 and 8. Direct logical
  selection of `locate` must fail even after that file has been loaded.
  A climb to `./../locations2/Marks.cod` must also keep `offset` private.
- Publish `offset` as `using`, `import` or `var`. Each client calls the
  selected family and prints 13. A following quoted path distinguishes a
  directive after `export`, and `var @name` selects a variable symbol.
- Omit the name after `as` in a file with a CRLF before the selection and
  `位置` in the module path. The seed must fail at `}` on line 2, byte
  column 50, without delivering any C.
- Selecting `ByteOffset` through `pcl` yields the same positions. Passing
  `13:ByteLength` in its place fails before C generation.
- With an offset before the line start, the second call fails the ordering
  assertion in [byte_distance](../../bundled/bytes/Storage.cod).
  Even when the filename contains the C11 trigraph `??=`, the runtime report must
  preserve `bundled/bytes/Mark??=v2.cod:16:5`. Only the first pair reaches stdout.
- The translator returns 0 after delivering C and 1 after delivering a diagnostic.
  A failed command write or final flush takes precedence and returns
  [74](../../design/Diagnostics.md#delivery). Where available, `/dev/full` exercises
  both streams, including usage and file-read errors.
- To inspect the generated executable on Linux, run
  `readelf -d "$work/positions" | grep NEEDED` inside the build subshell.
  The program uses the host C library. Only the translator needs Lean.

## What the seed handles

[Main](../../Main.lean) takes a loose source root and a logical entry filename.
It follows acyclic selections of files and namespaces and reads the bundled
[operator fixities](../../bundled/cod/operators/__modu__.cod) for the intrinsic
arithmetic and comparison families. Each [reader](../../Seed/Read.lean) resumes after its
selection header with that file's vocabulary. See CoD v0.8.5
[operator grouping](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#standard-operator-vocabulary)
and [loose declaration identities](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#stable-uuid-derivation).

The interface example follows CoD v0.8.8 [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#public-selectors)
and [Project roots and entry files](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#project-roots-and-entry-files).
For named ordinary routine families the seed searches published names
first. A parent `__modu__.cod` using a path written with `./` can then
select a private binding in a descendant of that namespace within the
same package. Following [Selecting a module](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-a-module),
the seed resolves leading `../` segments after `./` against the selecting
file's directory before checking that boundary. It rejects climbs past
the root and embedded `..` segments. A direct `export from` uses only
published names. The seed still requires explicit selectors.

[Formation](../../Seed/Form.lean) establishes type layouts and signatures before
checking bodies. The entry receives selected public facts and invocation-local
declaration links. Each view keeps its own abstract reference type.
[Selection](../../Seed/Select.lean) saves UInt64 computations in written order,
then associates the saved values with their result fields. The
[C emitter](../../Seed/Emit.lean) receives [typed operations](../../Seed/Code.lean).
Call operands are already prepared, so C argument evaluation order cannot change
[CoD evaluation order](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#argument-binding-and-defaults).

The original caller uses ASCII identifiers, one exported definition per
function family, UInt64 and `ByteOffset` parameters, named UInt64 results, fresh `val` receivers
and the entry's [`@print`](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/BuiltinModules.md#standard-exceptions-and-output)
with no rebinding. Arithmetic range failures terminate this program at the
offending operation. This caller uses only scalar values.
This is a translator for trusted sources. It does not validate arbitrary CoD.

The [indexed caller](../indexed/README.md) supplies UTF-8 bytes and a span.
Its CoD code derives line starts and uses the same coordinate calculation.
