# CoD seed translator

[Engineering decisions](../design/HaskellSeed.md) · [Shared native tools](../tools/README.md) · [Independent build](../design/Bootstrap.md#what-each-build-establishes)

The current executable reads the selection headers of trusted CoD sources
and discovers their providers. It can also translate a small launch
program into C++. Run it from the repository root. The
commands below use x86-64 Linux, Stack 3.11.1 and the [LTS 25.3 lock](stack.yaml.lock).
Keep the Stack snapshot and LLVM version fixed until a human approves an upgrade.

## Prepare GHC

First set `LLVM_CONFIG` and, for a separate C++ header prefix, `LLVM_DEVEL`
as in the [shared setup](../tools/README.md#set-up-the-two-languages).
Choose an empty work directory outside the repository. These instructions
use Bash, core shell utilities, GNU Make, Stack, micromamba, curl, tar and xz.
Keep the configured GHC directory in place. The bindist setup writes
its tool paths there.

```bash
work="$HOME/.local/cod-translator"
export GHC_HOME="$work/ghc" GHC_SUPPORT="$work/support" STACK_ROOT="$work/stack"
mkdir -p "$GHC_HOME"
micromamba create --no-rc -y -p "$GHC_SUPPORT" --override-channels -c conda-forge \
  gmp=6.3.0 ncurses=6.6 libffi=3.7.0 zlib=1.3.2
(
  set -eu
  cd "$work"
  archive=ghc-9.12.5-x86_64-deb12-linux.tar.xz
  curl -fLsS "https://downloads.haskell.org/~ghc/9.12.5/$archive" -o "$archive"
  echo "27c5c60230e7328a569d5af72692a2563fd9a7e5b9073cb1c0e4e4cc339140ac  $archive" | sha256sum -c -
  tar -xJf "$archive" -C "$GHC_HOME" --strip-components=1
) && translator/toolchain configure
```

[The launcher](toolchain) builds GHC's native settings for that bindist.
It exposes a small set of host utilities, GHC, Stack, the packaged
binutils and the [shared C and C++ driver](../tools/llvm). The private
Stack root has an empty global override to avoid inheriting a system
mirror. Use the launcher with these same environment variables for each
Stack operation. It selects the calling checkout's driver. Only the
configuration step needs the original Stack command on PATH.

## Build and read the compiler inputs

```bash
translator/toolchain build
exe="$(translator/toolchain path --local-install-root)/bin/cod-seed-translator"
"$exe" sources . compiler/cfe/__main__.cod
"$exe" sources . compiler/cod/__main__.cod
python3 -EB translator/check-sources.py "$exe"
```

The [reader](src/CoD/Header.hs) records the module doclet, default list,
fixities, selection modes, names, aliases and member lists. Sites count
UTF-8 bytes in the retained input. The body starts at the first remaining
token. [Discovery](src/CoD/Sources.hs) resolves each written request in
the project or its bundled tree before sharing a read. A relative request
stays in the originating root. A later ordinary request must still detect
a competing provider. A broken link or failed directory traversal is a
read failure. Catalog requests retain their spelling and have no file.
See CoD v0.12.1 [Project roots and entry files](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Modules.md#project-roots-and-entry-files)
and [Module and definition doclets](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#module-and-definition-doclets).

The output is a list of unique file paths, ordered by root and logical
path. It establishes discovery only. It does not establish semantic
visibility, evaluation order, successful translation or a production
read. This first caller uses explicit lists, ASCII selection names,
unescaped paths, and one project with its bundled tree. Revisit other
name spellings, omitted lists and staged packages at their first real
use. A complete grammar remains the design scope.

### Discovery evidence

Two archives of [933e305f](https://github.com/e-wrks/cod/tree/933e305fe232b2231d04b130b0174fea60c0a986)
used separate Stack roots, sharing the GHC installation and copying
only the Pantry cache. Both rebuilt seven dependencies and produced
the same executable SHA-256
`0f916fc70be5b0a02c851f0ec37940405fc4277706694c385e6802845d7d32e0`.
Each build trace recorded 576 packaged Clang and 35 packaged linker
invocations. A host `dirname` locates the launcher before path setup.
With an empty environment the executable loads GMP from the support prefix.

Both runs of [check-sources.py](check-sources.py) passed. Each pair of
source lists matched byte for byte. Each entry reached 67 compiler and
34 bundled files, including 24 pcl files. Only the entry changed.
The temporary project checks a relative re-export, a competing ordinary
request for the same path and a dangling link. A separate compiled
client recovered the written doclet, request, alias, member, operator
and symbol sites with Unicode comments and CRLF. The first body token
started at byte 149. Use compiled clients for this setup. A separate
`runghc` attempt failed loading libc through the sysroot linker script.

## Translate and run a launch

With the same setup and executable, run the [launch checks](check-launch.py)
or inspect the standalone program for [RequireOperand.cod](../workloads/projects/types/RequireOperand.cod).

```bash
python3 -EB translator/check-launch.py "$exe"
(
  set -eu
  project=$(mktemp -d)
  trap 'rm -r "$project"' EXIT
  ln -s "$PWD/bundled" "$project/bundled"
  cp workloads/projects/types/RequireOperand.cod "$project/__main__.cod"
  "$exe" cpp "$project" __main__.cod > "$project/check.cpp"
  tools/llvm c++ -std=c++20 -O2 "$project/check.cpp" -o "$project/check"
  status=0
  env -i "$project/check" || status=$?
  test "$status" = 64
  env -i "$project/check" ""
)
```

[Body parsing](src/CoD/Body.hs) resumes at the recorded byte offset.
[Resolution](src/CoD/Resolve.hs) visits dependencies before users,
collects the local heads before checking calls, and carries each
selected operation through aliases. This subset has acyclic requests,
plain selections and re-exports, niladic procedures, count comparisons
against decimal numerals, and literal process statuses. It cannot read
back the stored Boolean yet. The [C++ tree](src/CoD/Cpp.hs) gives each
launch its own fields and methods. Only the resolved host exit prepares
an Int32 once and calls `std::exit`. See CoD v0.12.1
[Entry and lifetime](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Modules.md#entry-and-lifetime)
and [Host modules](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/BuiltinModules.md#host-modules).

Two clean archives of [3643c9dd](https://github.com/e-wrks/cod/tree/3643c9ddc5c62d2571deec5f049e183d06d4c00f)
used the same pinned toolchain and shared Stack dependency cache.
They rebuilt the translator, matched its SHA-256
`dab13f1e3365fbbe44df97452a1ea20dc562f156c4cca74709ef22820ffb48d0`
and emitted identical C++ for the workload. Both discovery checks
passed. The shared driver compiled both launch cases at `-O0` and
`-O2`. Without an operand the workload exited with 64. An empty operand
counted and the program finished with 0. In the second case the dependency
could still exit with 64 before the entry ran. With operands, a local
`exit()` returned normally and the renamed host operation `stop` gave
42 for four operands and 19 for one. Unsupported calls, a status above
Int32, and a missing comparison selection produced no C++.

The complete command inputs still stop at `bundled/string/Builder.cod`
line 3 on an exported type. Neither command has run through this route.
