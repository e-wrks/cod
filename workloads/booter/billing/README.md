# Change the billing compiler on the same Lean seed

The [billing entry](../../../design/Building.md#one-compiler-two-entries)
selects `rate` and prints its result. Change the precedence exported by
[Math.cod](../../projects/graph/low/Math.cod). The same rate expression must
then give a different answer. Now teach the compiler about a discount
and repeat both readings.

This is an assessment of the [bootstrap work](../../../design/Bootstrap.md#how-far-can-the-lean-seed-take-a-cod-booter).
It adds no bootstrap stage. Neither production command exists yet.

## Run both versions

From a clean checkout with the [build tools](../../README.md#run-the-first-caller),
run the [workload](../check.sh) on a POSIX host.

```sh
lake build
workloads/booter/check.sh
```

Success prints one verification line. The script uses a temporary directory,
builds the CoD driver with the seed and a C11 compiler, and runs the driver
on each edit. For a success it compiles the emitted C and compares the
program's output byte for byte, including the newline. For a refusal it
requires the expected nonzero status and an empty C file. It never runs a
previous executable after a refusal.

To compare the [first version](https://github.com/e-wrks/cod/tree/9049ba12cfd0eb20bcb3ff851c16e66812482f7c)
and [the discount edit](https://github.com/e-wrks/cod/tree/ccfcddbc30ae5eda2d70a3c5bfab005caffdea74)
with the same seed, use a checkout containing both commits. After the build
above, run the following from the repository root.

```sh
(
    set -eu
    seed="$PWD/.lake/build/bin/cod-lean"
    work=$(mktemp -d)
    trap 'rm -rf "$work"' EXIT
    for revision in 9049ba12 ccfcddbc; do
        mkdir "$work/$revision"
        git archive -o "$work/source.tar" "$revision"
        tar xf "$work/source.tar" -C "$work/$revision"
        (cd "$work/$revision" && workloads/booter/check.sh "$seed")
    done
)
```

## Follow the selected rate

The script installs the same entry for every run. The imported billing
module selects `(⊗)` from `./Math.cod` and `(+)` from `cod/operators`.
The discount version can also select `(-)` alongside `(+)`.

```cod
export func rate() -> UInt64 {
    return 3:UInt64 ⊗ 4:UInt64 + 10:UInt64 - 2:UInt64
}
```

| Math rank | Without discount | With discount of 2 | With discount of 15 |
| --- | --- | --- | --- |
| 1450 | 3 × (4 + 10) = 42 | 3 × (4 + 10 − 2) = 36 | 14 − 15 would underflow, so preparation refuses |
| 1550 | (3 × 4) + 10 = 22 | (3 × 4) + 10 − 2 = 20 | (3 × 4) + 10 − 15 = 7 |

[CoD v0.11.0 Modules](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#selecting-user-defined-infix-operators)
places fixity on the selected family. The explicit literal types follow
[Source § Numeric inference and text literals](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#numeric-inference-and-text-literals).

1. [Driver](Driver.cod) calls the shared [project reader](../../../compiler/__modu__.cod)
   with the supplied root, `__main__.cod` and `bundled`. It requires a clean
   project. [Select](Select.cod) follows each project request to the reached
   revision and checks the catalog role for arithmetic. The provider may
   implement `⊗` by `x * y` or by `x + y` with its corresponding import.
   Changing that body and import while retaining the glyph gives 17 before
   the discount.
2. [Check](Check.cod) sees the actual parameter, operand and return sites.
   It admits two plain UInt64 formals used in order. It consumes the
   reader's binary operations without reading ranks or choosing a provider.
   It inlines this one pure operation into the closed [UInt64 expression](Rate.cod).
   The print root owns the connection to the value to print.
3. [Prepare](Prepare.cod) schedules dependencies before uses. A `Local`
   names a temporary and cannot be confused with the UInt64 held in it.
   Literals have one or two decimal digits. Each intermediate must be
   between 0 and 9999, so even the product of two admitted operands fits
   UInt64. Subtraction checks the order before computing a difference.
4. [Emit](Emit.cod) emits literal leaves, scheduled computations and the
   print of the selected temporary. It never substitutes the prepared
   result for the computation. A private [byte sink](../Sink.cod) hands
   the completed C unit to [stdout](../Sink.c). The shell supplies files,
   compilation and observations. All program operations come from CoD.

This caller assumes the prepared declaration and import shapes and the
repository's installed operators. It has one candidate for each selection.
It excludes extra executable statements, local type declarations, changed
parameter modes, a repeated operand, applied annotations and a second print.
It does not establish general name resolution, overload selection, effects,
runtime arithmetic policy, diagnostic delivery or a production IR.
Status 1 is a failed read, 2 an unsupported shape or type, 3 a rejected
intermediate and 74 a checked I/O failure. On an output failure even a
partial C file must be discarded.

## What changed

The same Lean seed translated all 43 workload entries at each revision. The
billing driver alone opened 53 compiler files, 33 bundled files and
eight workload sources. Its entry and seven neighboring CoD modules
bring the [frontend](../../README.md#verify-a-committed-frontend-change)
to 168 direct reads. [Independent acceptance](../../positions/check.sh)
compares generated C for 42 checked-in entries and the assembled
dependency initializer. A separate run covers the argument-order entry.

The compiler edit added 58 lines and removed 20 across five CoD files.
The selection and checks account for 51 additions. Preparation gained a
range check and the backend gained one arithmetic case. The driver, native
sink, production reader, libraries and Lean stayed fixed. The observer
changed by 34 additions and three removals. In separate runs both versions
processed 16 discount edits across the two ranks. The first refused all
16 before preparation. The second ran 12 and refused four underflows.

| One local measurement | 9049ba12 | ccfcddbc |
| --- | ---: | ---: |
| Seed translation, process CPU time | 485 ms | 504 ms |
| C for the driver, bytes | 3,068,060 | 3,075,445 |
| Build driver with GCC 14.2 at -O1, process CPU time | 16.32 s | 15.85 s |
| Read project through C output, median process CPU time | 1.08 ms | 1.08 ms |

The last row uses 20 fresh driver processes per revision on the same
undiscounted inputs, ten for each rank. It includes startup, file reads
and output, excluding compilation and execution of the resulting rate
program. The build rows are single observations with the verified Lean
4.37.1 seed (executable digest prefix `f57f599c`). The two archived checks together
used 33 seconds of elapsed time on that host. These figures describe
the work exercised here. They cannot predict the cost of either complete
production command.

For a different compiler edit, in a disposable copy of ccfcddbc rename
both occurrences of `invokes_rate` in [Check.cod](Check.cod) to
`prints_rate`. The two visitors then differ by their second readonly input,
`Argument` or `Statement`. The production reader accepted Check, Driver and
the entry as separate roots. The same seed stopped at Check.cod:23:6 on
overlapping inputs without emitting C. The current [family check](../../../Seed/Form.lean)
does not distinguish this pair. This remains an [open caller check](../../../design/Bootstrap.md#open-caller-checks).
