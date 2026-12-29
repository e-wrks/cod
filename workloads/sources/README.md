# Read the compiler's syntax declarations from disk

[File acquisition](../../compiler/Files.cod) · [Bundled file contract](../files/README.md) · [Revision lifetimes](../../design/Parsing.md#locate-a-span-in-the-read-revision) · [CoD v0.8.8 byte positions](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Parser.md#byte-positions-in-a-revision)

Run [the observer](Read.cod) on a POSIX host from the repository root.

```sh
lake build
(
    set -eu
    d=$(mktemp -d)
    trap 'rm -rf "$d"' EXIT
    .lake/build/bin/cod-lean . workloads/sources/__main__.cod > "$d/read.c"
    cc -std=c11 -O1 -Wall -Wextra -Werror -D_POSIX_C_SOURCE=200809L \
        -include "$d/read.c" bundled/os/file/InputPosix.c -o "$d/read"
    ln -s "$PWD/bundled" "$PWD/compiler" "$d"
    cd "$d"
    mkdir 编辑
    printf 'a界!\r\n界🚀!' > 编辑/marks
    sed 's/visible:GrammarMark/visible:/' bundled/pcl/State.cod > 编辑/State.cod
    ./read
)
```

The program prints `478` and the byte count of [Syntax.cod](../../compiler/Syntax.cod) on separate lines.

* The two exclamation marks in `a界!\r\n界🚀!` occupy [4,5) and [14,15).
  CR and LF remain at offsets 5 and 6. The second line begins at 7.
  The diagnostic spans start at (1,5) and (2,8) and end at (1,6) and (2,9).
* Three independent projects read the same logical `pcl/State.cod`
  from the original file, an edited file and the original again. Each
  first loads the [operator catalog and both byte modules](../declarations/Dependencies.cod)
  through the bundled POSIX provider. The
  [declaration observer](../declarations/Check.cod) checks the three
  trees together after the sessions retire. The middle revision is 467
  bytes. Its missing field type has insertion span [161,161), with the
  comma at [161,162) reported once. All three line indexes locate byte
  161 at line 7, byte column 13. The starts of line 8, the enum line and
  the final empty line shift back by eleven bytes and return on repair. Only
  the original and repaired revisions pass the clean parse check.
* A separate outline request reads [compiler/Syntax.cod](../../compiler/Syntax.cod).
  Its saved spans reconstruct the dependency requests, all declarations
  and their members in [written order](Expected.cod), including binding
  and target qualifiers. [The caller](Read.cod#L57-L86) keeps source
  and line index outside the full scope that owns the parse run. It
  drains the findings inside that block. After [block cleanup](../../design/LeanSeed.md#release-the-run-in-its-declaring-full-scope)
  it checks that the outline still refers to the
  [original two arrays](../../design/LeanSeed.md#compare-the-arrays-kept-by-an-outline),
  reads the second line start and uses the source to spell the declarations.
  The outline carries no publication or parser state.
* For an absent file the compiler gets null. For a directory it gets a
  checked I/O failure. Neither path publishes a document or a selection,
  or advances the session. Only absence permits trying another candidate.

The compiler supplies the physical spelling to the shared library and
uses a separate package-relative name for formation. It counts line
breaks and builds the index over the returned bytes in CoD. This caller
supplies dependency order and requests each read independently. The separate
[project reader](../projects/README.md) discovers operator, type and free family dependencies. It also reads
[the compiler's span reader](../projects/README.md#parse-the-compilers-span-reader)
as a complete unit and [forms the syntax declarations](../projects/README.md#parse-the-compilers-syntax-declarations)
against an explicit project entry.
General callable formation and automatic edits in a running driver remain open.
