# Build and verify the Lean seed and its clients

> For current [production builds and launch comparisons](../design/Building.md#run-the-seed-built-readers)
> use the [CoD seed translator](../design/HaskellSeed.md). The Lean material below is historical.

The [Lean seed](../design/LeanSeed.md) translates trusted CoD to C.
[Run the workloads](#run-the-first-caller) to try it locally or
[verify a committed change](#verify-a-committed-frontend-change) in a clean archive.
[Exercise the earlier production entries](https://github.com/e-wrks/cod/blob/360ba09dcacc3d4c5a25a15f8ed6fb5a17af0ccb/design/Building.md#run-the-seed-built-readers) at that revision. See the [project board](../README.md#milestones) for production coverage.

The [CoD source-position code](../compiler/SourcePosition.cod) indexes a UTF-8 revision
and locates both endpoints of a selected span. It uses the [public pcl operations](../bundled/pcl/README.md).
A [bounded Rune probe](runes/README.md) uses the same source type.
The [contract client](contracts/README.md) holds a readonly
reference in a sum and checks the selected payload across region growth.
The [production reader inventory](../compiler/Inventory.md) records which
syntax the compiler reads, how its own dependency edit is diagnosed and
what remains live after a read.

## Run the first caller

From the repository root, use Elan with the [pinned Lean 4.37.1](../lean-toolchain)
and a host C11 compiler. The declaration client also needs POSIX file input. No previous CoD compiler is needed.

```sh
(
    set -eu
    work=$(mktemp -d)
    trap 'rm -rf "$work"' EXIT
    lake build
    for example in positions indexed revisions runes predicates unicode lines state expectations snapshots registration bundles runs failures fixities checkpoint choice bytes builder render output display stream context manifest operators slots groups expressions results actions rules syntax worlds; do
        .lake/build/bin/cod-lean . "workloads/$example/__main__.cod" > "$work/$example.c"
        cc -std=c11 -O1 "$work/$example.c" -o "$work/$example"
        "$work/$example"
    done
    .lake/build/bin/cod-lean . workloads/declarations/__main__.cod > "$work/state.c"
    cc -std=c11 -O1 -D_POSIX_C_SOURCE=200809L -include "$work/state.c" \
        bundled/os/file/InputPosix.c -o "$work/state"
    "$work/state"
)
```

### Expected results

Each program prints one number per line. The [original caller](positions/README.md)
prints `1 5 2 8` from supplied line starts. The [indexed caller](indexed/README.md)
prints `1 5 2 8` and `2 1 2 8` from two byte arrays.
The [revisions caller](revisions/README.md) prints `1 5 2 8`, `2 4 2 13`
and `2 1 2 9` across two live revisions. The [Rune probe](runes/README.md)
prints `2 128640 5` for a four-byte scalar starting at offset 1. The
[predicate scan](predicates/README.md) prints `12` after matching `界🚀🚀`.
The [Unicode client](unicode/README.md) prints `7 9 15` for `总价2·税率`.
The [excerpt](lines/README.md) prints `1 5 0 4 10` for a mark at LF.
The [checkpoint](state/README.md) prints `3 2 4 4 11 1 4 8` on rejection.
The [expectations client](expectations/README.md) prints `7` for two token spellings.
The [snapshot client](snapshots/README.md) prints `1 5 3 9 4 12` for two findings.
The [registration client](registration/README.md) prints `3 20 1 2 3 11 11 8`
after saving and restoring a history. The [bundle client](bundles/README.md)
prints `0 6 144447 276658 45` for a successful parse, a failure and a restored branch.
The [run client](runs/README.md) prints `2 7 2 7` across live 32- and 64-bit regions.
The [failure client](failures/README.md) prints `4 5 7 9` at each width.
The [fixity lookup](fixities/README.md) prints `1 0 1 2 3 17 41` for
one fill, four token lookups and two precedence ranks.
The [speculative parser](checkpoint/README.md) prints `8 4 0` on
success and `4 7 7` on rejection.
The [recovery client](choice/README.md) prints `14 22 16 17` for
four saved failures with a shared retry position.
The [byte reader](bytes/README.md) prints `14 17 3 31` for the
last complete payload and two diagnostics.
The [message writer](builder/README.md) prints `18 19` for each
region width after reusing a builder.
The [renderer](render/README.md) checks 314 bytes of diagnostic
output after each run and prints 314 twice.
The [scoped output client](output/README.md) prints `13 6 1` for
the full line, a nested field and a forwarded write.
The [byte count formatter](display/README.md) prints `16 21 82`
after checking the display and diagnostic bytes of three messages.
The [length reader](stream/README.md) prints `5` and
`18446744073709551615` for a payload end and a delivered magnitude.
The [installed grammar](context/README.md) prints `9` at the
committed failure in the inner session.
The [manifest replay](manifest/README.md) prints `332 83 123 98`
after checking the four rendered messages and surviving routes.
The [operator scanner](operators/README.md) prints `13` for
the first byte of an undeclared two-byte operator.
The [leaf parser](slots/README.md) prints `3 2` for the byte
lengths of a name and a decimal literal after the parse run closes.
The [group constructor](groups/README.md) prints `7` for the
end of a parenthesized name before trailing trivia.
The [expression client](expressions/README.md) prints
`29 25 60 80` for recursive parsing and `25 60 96 26 15 66 85 122` for
[iterative parsing](expressions/README.md#build-with-reusable-drafts),
including conflict sites and a recovered argument.
The [setting reader](results/README.md) prints `5 8 2` after
returning a switch and a limit through parser choices and checking a
committed failure. The [frame reader](actions/README.md) prints
`12 12` after applying the same actions in nested parse sessions.
The [quota reader](rules/README.md) prints `5 4 4 2 0` for
two successful binds, a retry, a committed failure and a miss. The
[production syntax client](syntax/README.md) prints `76 77 78` for
the surviving return operand before and after two repairs, `62` for a grouped name
and `58 64` for the roots of two [infix trees](syntax/README.md#group-after-reading-the-declarations).
The [supplied project](worlds/README.md) prints `14 10` for the same
expression under two selected fixities. The [declaration client](declarations/README.md)
prints `478 467 478` for the source sizes before, during and after a missing field type.
The [file reader](files/README.md) links a POSIX provider and
checks presence, exact bytes and checked failures in a temporary directory.
The [file-backed compiler client](sources/README.md) reads revisions
of the checkpoint definitions and the actual compiler syntax declarations.
The [project reader](projects/README.md) follows operator selections
from disk and prints `10` after a dependency edit.
The [bootstrap assessment](booter/README.md) changes the source lookup
caller and a library helper on a fixed translator. The [billing smoke
test](booter/billing/README.md) separately checks the selected arithmetic.
The [delivery workload](delivery/README.md) reads two damaged initializers
and checks both findings after the second diagnostic write fails. Run
`workloads/positions/check.sh` for two independent builds, edits and failure cases.

## Run all seven LLVM providers

The [approved version](../design/Building.md#llvm-version-policy) is
23.1.7. To reproduce the linux-64 environment from conda-forge, choose
a new prefix outside the checkout. From the repository root run

```sh
prefix="$HOME/.local/cod-llvm-23.1.7"
micromamba create --no-rc -y -p "$prefix" --override-channels -c conda-forge \
    llvmdev=23.1.7 llvm-tools=23.1.7 libllvm23=23.1.7 clang=23.1.7 clang-23=23.1.7
lake build
LLVM_CONFIG="$prefix/bin/llvm-config" workloads/booter/providers.sh .lake/build/bin/cod-lean
```

The [launcher](booter/providers.sh) checks the versions of `llvm-config`
and Clang in its reported binary directory. It rebuilds each provider
in a fresh directory and fails if any check fails or a tool is missing.
You can also pass the path to a [verified matching seed](#verify-a-committed-frontend-change).
To compare two clean seed builds and run the providers on the compared
translations, use `LLVM_CONFIG="$prefix/bin/llvm-config" workloads/verify.sh HEAD milestone`.

Both commands set the loader path only during provider checks. For
individual Python clients, put the exports and command in a subshell.
The system C compiler can link the projection and word hosts even
when the loader cannot find `libLLVM.so.23.1` at launch.

```sh
(
    export LLVM_CONFIG="$prefix/bin/llvm-config"
    export LD_LIBRARY_PATH="$("$LLVM_CONFIG" --libdir)${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    python3 workloads/booter/projection/check.py .lake/build/bin/cod-lean
)
```

On x86-64 Linux at [f67c5303](https://github.com/e-wrks/cod/tree/f67c5303f49e3cf65eebb2a7baa04ecbd0173a58)
the launcher ran all seven checks from source with the verified
[Lean 4.37.1 seed](../design/Bootstrap.md#lean-seed-acceptance-evidence)
(`4f1b6e35`, SHA-256 prefix). With only `LLVM_CONFIG` set for selection,
`strace -f -e trace=execve,openat` showed each provider using the selected
Clang and opening the prefix's `libLLVM-23.so`. The JIT comparison
checked 4,206 spans at both `-O0` and `-O2` for both cycles and the
reversed receipt. These checks exercise the individual providers.
Building a production successor remains [open](../README.md#production-compiler).

## Verify a committed frontend change

From the repository root, select a trusted revision and the
[scope for the change](../AGENTS.md#choose-verification-for-the-change).
The launcher reports the resolved commit and tree, extracts a fresh Git
archive and runs the candidate's own checks. Commit any local edits you
want to test. The checks use the tools above plus Python 3.9 or newer
for routine and frontend runs.

```sh
workloads/verify.sh HEAD routine
workloads/verify.sh HEAD routine projects declarations syntax
workloads/verify.sh HEAD frontend
workloads/verify.sh HEAD milestone
```

* `routine` defaults to `projects`. An explicit list selects exactly
  those clients. Add the relevant focused regressions for the change.
* `frontend` runs `syntax`, `worlds`, `declarations`, `files`, `sources`,
  `projects` and `roots`. The last uses the bundled reader on each
  compiler module, workload entry and adjacent workload module as a
  project root. The clients above exercise live revisions, varying
  region widths, edits, failure and cleanup. Also inspect the specific
  layouts and lifetimes affected by the change.
* `milestone` runs [independent acceptance](positions/check.sh)
  in the archive, bypassing the cache. The [LLVM projection](booter/projection/README.md),
  [hand-wired caller](booter/word/README.md), [native lookup](booter/jit/README.md),
  [line lookup](booter/line/README.md), [position renderer](booter/decimal/README.md),
  [diagnostic renderer](booter/header/README.md) and
  [payload copy](booter/payload/README.md) always participate
  in the translation comparison. Without a configured or discoverable `llvm-config`
  the script reports those entries as translated only. With one, the
  [provider checks](#run-all-seven-llvm-providers) require the approved pair.
  Run the stage's end-to-end callers too.

For a revision from before the move, run its own launcher. It expects
the scripts inside that revision at their original paths. For example,
from the current checkout run this command for [#840](https://github.com/e-wrks/cod/pull/840).

```sh
git show 0432f619:examples/verify.sh | sh -s -- 0432f619 routine worlds
```

Every selected client is translated again, compiled as strict C11 and
run with fresh inputs. Only the Lean seed can be reused. The
[builder](build_seed.py) resolves the candidate's Elan pin and
keys the build by its Lean sources and configuration, build recipe,
host and toolchain contents. It builds twice in separate clean roots
on a miss, compares generated C byte for byte and publishes only after
the native checks succeed. The two executable digests and original
paired translation digests remain in the receipt with the originating
commit. A hit checks the receipt and the copied executable and reports
the evidence reused. The checksums detect accidental damage in a trusted
local checkout. Keep the toolchain stable during a run.

The checkout owner can remove `.lake/verified/` after the last check.
Run [the cache regression](verify-test.sh) to exercise the
command against real builds in a disposable local clone, including
uncommitted changes, incomplete evidence, executable damage and failed
publication.

## Where to look next

- For covered generic instances and dependency limits, see the [pcl inventory](../bundled/pcl/Inventory.md).
- For the language contract, use the [CoD v0.11.1 specification](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/README.md) and [release notes](https://github.com/e-wrks/cod-lang/releases/tag/v0.11.1).
- For the [first production milestone](../design/Building.md), follow the [engineering decisions](../design/README.md) and [contributor instructions](../AGENTS.md). The [C++ seed and booter](https://github.com/e-wrks/cod-seed) remain outside the production build.
