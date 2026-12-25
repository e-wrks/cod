# Discover operator and type definitions on disk

[Project reader](../../compiler/Project.cod) · [Project and bundled lookup](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#selecting-a-module) · [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#direct-lexical-access) · [Supplied project](../worlds/README.md)

Run the [observer](Read.cod) from the repository root on a POSIX host.

```sh
lake build
(
    set -eu
    d=$(mktemp -d)
    trap 'rm -rf "$d"' EXIT
    .lake/build/bin/cod-lean . examples/projects/__main__.cod > "$d/project.c"
    cc -std=c11 -O1 -Wall -Wextra -Werror -D_POSIX_C_SOURCE=200809L \
        -include "$d/project.c" bundled/os/file/InputPosix.c -o "$d/project"
    ln -s "$PWD/bundled" "$PWD/examples" "$d"
    examples/projects/prepare.sh "$d"
    cd "$d"
    ./project
)
```

The program prints `10` for the edited project and exits successfully.
[Main.cod](graph/Main.cod) selects the same family from [Math.cod](graph/low/Math.cod)
directly and through [the renamed re-export](graph/low/__modu__.cod).
The driver supplies the installed operator catalog separately. Formation
asks for a project file by its normalized logical spelling. An absent
project candidate permits bundled lookup for a logical selection only.
Each new file has its own syntax tree and parse run. While a dependency
is being read, the requesting file retains its collected declarations
and ungrouped expressions. The supplier receives only the spelling.
The caller groups once using the completed vocabulary.

For inputs 2, 3 and 4, rank 1450 gives `2 * (3 + 4) = 14`.
[High.cod](graph/High.cod) selects rank 1550 and gives `(2 * 3) + 4 = 10`.
The [edit](prepare.sh) changes only the rank in the first project's
`low/Math.cod`. Reading the same logical entry in a fresh project now
gives 10. Its original tree still gives 14.

[The entry](__main__.cod) also compares the exact report bytes.

* Two missing initializers in the shared dependency give byte columns
  14 and 25 on line 5. They appear once. Its two consumers retain their
  own failed selections and ungrouped expressions. No tentative fixity
  escapes a failed file.
* An active cycle gives a located limitation at the back edge. Relative
  lookup cannot reuse the catalog even after a logical lookup of the same
  file. A grouped selection of two project operators shadowing the catalog
  gives one advisory identifying both files.
* A directory in the project slot raises a checked I/O error. A single-brace
  supplier passes it through three intervening calls with local handlers.
  All three deferred appends run before the supplier's caller catches it.

## Follow the defining type

The same [preparation](prepare.sh) copies four unmodified sources to their
logical project paths. The type observer reconstructs the declared array
names, axes, element types and synonym target from retained byte spans.

| File | Declaration | Observation |
| --- | --- | --- |
| [bytes/Storage.cod](../../bundled/bytes/Storage.cod) | `array Bytes[UInt64]:UInt8` | Original nominal type |
| [os/file/Storage.cod](../../bundled/os/file/Storage.cod) | `type FileBytes = Bytes` | Same type after selection |
| [os/path/PathStorage.cod](../../bundled/os/path/PathStorage.cod) | `array PathBytes[UInt64]:UInt8` | Independent declaration with the same layout |
| [pcl/State.cod](../../bundled/pcl/State.cod) | `type GrammarMark =: UInt64` | Distinct from [another brand](types/Brand.cod) on UInt64 |

[Forward.cod](types/Forward.cod) declares two synonyms before the selection
that supplies their target. [Expose.cod](types/Expose.cod) renames the public
one again. [Use.cod](types/Use.cod) and [Reverse.cod](types/Reverse.cod) bring
the three paths to one spelling in opposite orders. Both succeed.
[Conflict.cod](types/Conflict.cod) and [Other.cod](types/Other.cod) require
both original filenames and names in the diagnostic. [An unresolved
synonym](types/Unresolved.cod) has no identity to merge with an independent
selection of the same spelling.

See CoD v0.8.5 [values and member types](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Storage.md#values-and-member-types)
and [declaration identities](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#declaration-identities).
The [formation step](../../compiler/Formation.cod) uses the defining key
within this project. The [vocabulary](../../compiler/Vocabulary.cod)
receives only operator spellings, ranks and associativities.

## Keep each result list in source order

[Preparation](prepare.sh) places the unchanged prefix of
[SourceStorage.cod](../../bundled/pcl/SourceStorage.cod) through the
`SourcePosition` declaration and [a caller](Receive.cod) in the same
temporary file. This exercises the actual `source_position` definition
with its selected operators. The remainder of the child still needs
owner-qualified formals, transfers and control flow.

The [observer](Results.cod) reads the three lists independently after
the session ends. The producer declares `line`, then `byte_column`.
Its second result groups as `(offset - line_start) + 1`. The caller
binds `row` from the explicit label `line` and binds `byte_column`
with no written label. Both belong to one call with arguments 1, 6, 13.
A separate empty receipt retains a call with arguments 0, 0, 4.
The caller declares `number` before `column`, then delivers `column`
before `number`. The syntax tree preserves that order without deciding
the correspondence between the lists.

See CoD v0.8.5 [structural results and receiving lists](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/ResultsAndCleanup.md#structural-results-and-receiving-lists)
and [comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#comma-separated-lists).
This step covers simple named field types, named return items and fresh
`val` receipts. Other modes, forwarding checks and result delivery remain
outside the syntax observation.

## Limits

This is synchronous discovery of explicit operator and type selections under one
project root. Supply a normalized entry filename and a fresh document.
Each request reads the trusted installed catalog up front. Completed and
missing files are remembered for that request only. Errors are rendered
per file in dependency completion order, then shadow advisories for that
file. The driver retains only the entry tree, copied publications during
formation and the rendered messages. The ordinary type path covers named declarations and transparent synonyms
ending in a local or explicitly selected nominal head. Alias cycles and
other bases, including unresolved builtin names, lack a supported target.
Array axes and elements use simple names. This client preserves those
spans without checking the types. General packages, bundled discovery
beyond the separate operator catalog, module cycles, members, callable
selections, structured reporting for tools and delivery through the
commands remain open.
