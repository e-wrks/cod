# CoD production compiler

A developer edits a dependency and runs the client with `cod`. With `cfe` they save the same program for a later launch. Both commands must use the chosen sources and give the same answer.

**The Lean seed compiles all 25 production pcl sources.** See the
[source and API inventory](bundled/pcl/Inventory.md) for exercised
generic instances and remaining dependency limits. The
[CoD source-position code](compiler/SourcePosition.cod) indexes a UTF-8 revision
and locates both endpoints of a selected span. It uses the [public pcl operations](bundled/pcl/README.md).
A [bounded Rune probe](examples/runes/README.md) uses the same source type.
The [production reader inventory](compiler/Inventory.md) records which
syntax the compiler reads, how its own dependency edit is diagnosed and
what remains live after a read.
The production commands above and self-hosting remain ahead.

## Run the first caller

From the repository root, use Elan with the [pinned Lean 4.37.1](lean-toolchain)
and a host C11 compiler. The declaration client also needs POSIX file input. No previous CoD compiler is needed.

```sh
(
    set -eu
    work=$(mktemp -d)
    trap 'rm -rf "$work"' EXIT
    lake build
    for example in positions indexed revisions runes predicates unicode lines state expectations snapshots registration bundles runs failures fixities checkpoint choice bytes builder render output display stream context manifest operators slots groups expressions results actions rules syntax worlds; do
        .lake/build/bin/cod-lean . "examples/$example/__main__.cod" > "$work/$example.c"
        cc -std=c11 -O1 "$work/$example.c" -o "$work/$example"
        "$work/$example"
    done
    .lake/build/bin/cod-lean . examples/declarations/__main__.cod > "$work/state.c"
    cc -std=c11 -O1 -D_POSIX_C_SOURCE=200809L -include "$work/state.c" \
        bundled/os/file/InputPosix.c -o "$work/state"
    "$work/state"
)
```

Each program prints one number per line. The [original caller](examples/positions/README.md)
prints `1 5 2 8` from supplied line starts. The [indexed caller](examples/indexed/README.md)
prints `1 5 2 8` and `2 1 2 8` from two byte arrays.
The [revisions caller](examples/revisions/README.md) prints `1 5 2 8`, `2 4 2 13`
and `2 1 2 9` across two live revisions. The [Rune probe](examples/runes/README.md)
prints `2 128640 5` for a four-byte scalar starting at offset 1. The
[predicate scan](examples/predicates/README.md) prints `12` after matching `界🚀🚀`.
The [Unicode client](examples/unicode/README.md) prints `7 9 15` for `总价2·税率`.
The [excerpt](examples/lines/README.md) prints `1 5 0 4 10` for a mark at LF.
The [checkpoint](examples/state/README.md) prints `3 2 4 4 11 1 4 8` on rejection.
The [expectations client](examples/expectations/README.md) prints `7` for two token spellings.
The [snapshot client](examples/snapshots/README.md) prints `1 5 3 9 4 12` for two findings.
The [registration client](examples/registration/README.md) prints `3 20 1 2 3 11 11 8`
after saving and restoring a history. The [bundle client](examples/bundles/README.md)
prints `0 6 144447 276658 45` for a successful parse, a failure and a restored branch.
The [run client](examples/runs/README.md) prints `2 7 2 7` across live 32- and 64-bit regions.
The [failure client](examples/failures/README.md) prints `4 5 7 9` at each width.
The [fixity lookup](examples/fixities/README.md) prints `1 0 1 2 3 17 41` for
one fill, four token lookups and two precedence ranks.
The [speculative parser](examples/checkpoint/README.md) prints `8 4 0` on
success and `4 7 7` on rejection.
The [recovery client](examples/choice/README.md) prints `14 22 16 17` for
four saved failures with a shared retry position.
The [byte reader](examples/bytes/README.md) prints `14 17 3 31` for the
last complete payload and two diagnostics.
The [message writer](examples/builder/README.md) prints `18 19` for each
region width after reusing a builder.
The [renderer](examples/render/README.md) checks 314 bytes of diagnostic
output after each run and prints 314 twice.
The [scoped output client](examples/output/README.md) prints `13 6 1` for
the full line, a nested field and a forwarded write.
The [byte count formatter](examples/display/README.md) prints `16 21 82`
after checking the display and diagnostic bytes of three messages.
The [length reader](examples/stream/README.md) prints `5` and
`18446744073709551615` for a payload end and a delivered magnitude.
The [installed grammar](examples/context/README.md) prints `9` at the
committed failure in the inner session.
The [manifest replay](examples/manifest/README.md) prints `332 83 123 98`
after checking the four rendered messages and surviving routes.
The [operator scanner](examples/operators/README.md) prints `13` for
the first byte of an undeclared two-byte operator.
The [leaf parser](examples/slots/README.md) prints `3 2` for the byte
lengths of a name and a decimal literal after the parse run closes.
The [group constructor](examples/groups/README.md) prints `7` for the
end of a parenthesized name before trailing trivia.
The [expression client](examples/expressions/README.md) prints
`29 25 60 80` for recursive parsing and `25 60 96 26 15 66 85 122` for
[iterative parsing](examples/expressions/README.md#build-with-reusable-drafts),
including conflict sites and a recovered argument.
The [setting reader](examples/results/README.md) prints `5 8 2` after
returning a switch and a limit through parser choices and checking a
committed failure. The [frame reader](examples/actions/README.md) prints
`12 12` after applying the same actions in nested parse sessions.
The [quota reader](examples/rules/README.md) prints `5 4 4 2 0` for
two successful binds, a retry, a committed failure and a miss. The
[production syntax client](examples/syntax/README.md) prints `76 77 78` for
the surviving return operand before and after two repairs, `62` for a grouped name
and `58 64` for the roots of two [infix trees](examples/syntax/README.md#group-after-reading-the-declarations).
The [supplied project](examples/worlds/README.md) prints `14 10` for the same
expression under two selected fixities. The [declaration client](examples/declarations/README.md)
prints `478 467 478` for the source sizes before, during and after a missing field type.
The [file reader](examples/files/README.md) links a POSIX provider and
checks presence, exact bytes and checked failures in a temporary directory.
The [file-backed compiler client](examples/sources/README.md) reads revisions
of the checkpoint definitions and the actual compiler syntax declarations.
The [project reader](examples/projects/README.md) follows operator selections
from disk and prints `10` after a dependency edit. Run
`examples/positions/check.sh` for two independent builds, edits and failure cases.

## Engineering decisions

| Start here | What you can find |
| --- | --- |
| [Engineering decisions](design/README.md) | Follow a caller from source selection to execution, or find the rule for a particular change. |
| [Contributor instructions](AGENTS.md) | Scope, prohibitions, review and evidence. |
| [CoD v0.8.8](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/README.md) · [release notes](https://github.com/e-wrks/cod-lang/releases/tag/v0.8.8) | The current language contract, including [dot tokens](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#dot-tokens) and [DBMR publication](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Regions.md#publishing-a-private-graph). |
| [Bootstrap](design/Bootstrap.md) | Start with Lean 4. Build the [Lean seed](design/LeanSeed.md), then the production compiler written in CoD. Keep the seed after independent self-hosting. |
| [First milestone](design/Building.md) | Build `cod` and `cfe` with the Lean seed. Use pcl in production to parse the compiler's own sources. |

The [C++ seed and CoD booter](https://github.com/e-wrks/cod-seed) remain available for comparison outside the production build. The [language project](https://github.com/e-wrks/cod-lang) maintains the specification, rationale and [application roadmap](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md). The planned [tool family](https://github.com/e-wrks/cod-lang/blob/main/docs/Glossary.md#project-and-tools) also includes `codp` for packages and `ffe` for formatting.
