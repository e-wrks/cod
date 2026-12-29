# Read an editable file

[CoD v0.8.5 native handles and loans](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/NativeInterop.md) · [Checked departures](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#incoming-bindings-and-checked-departures) · [Compiler source files](../../design/Native.md#reading-compiler-source-files)

Run the [byte observer](Read.cod) from the repository root on a POSIX host.

```sh
lake build
(
    set -eu
    d=$(mktemp -d)
    trap 'rm -rf "$d"' EXIT
    .lake/build/bin/cod-lean . workloads/files/__main__.cod > "$d/read.c"
    cc -std=c11 -O1 -Wall -Wextra -Werror -D_POSIX_C_SOURCE=200809L \
        -include "$d/read.c" bundled/os/file/InputPosix.c -o "$d/read"
    cd "$d"
    printf 'a\000界🚀\r\n' > 图.bin
    : > empty
    ./read
)
```

The expected output is `0 0 1 2 2 2`, one number per line.

| Input | Observation |
| --- | --- |
| 图.bin, empty | Both are present. All eleven bytes of the first and the zero length of the second match. |
| absent | The nullable result is absent. |
| Directory, embedded NUL, descent through a regular file | The caller catches `IOException`. In particular, the embedded NUL cannot shorten the request to `empty`. |

The same [observer](Read.cod) reloads one `Snapshot` before printing
the six results. Its `load` method assigns the result of `read_if_present`
directly to `content` and returns a reference to the snapshot. The caller
checks every byte of 图.bin, then tries `selected = file.load(".")`.
The method leaves by `IOException` before either assignment. The
selection stays null and the stored file still matches all eleven bytes.
The next reload uses a second snapshot. In `ref current = file`,
`current` starts on the file just checked. When `other.load(".")` fails,
`current is file` still holds and the same bytes remain available.
When `other.load("absent")` succeeds, `current is other` and its content
is null. The original file still has its own bytes until the caller
loads the absent path on that object too. See CoD v0.11.0
[Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#binding-access-and-placement).

The [seed](../../Seed/Form.lean) admits this checked method with a required
reference result. It uses the selected exception type and the same handler
and owner checks as a checked free call. A `throws` clause grants no
allocation permission. See CoD v0.8.8 [Incoming bindings and checked departures](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#incoming-bindings-and-checked-departures).

## Delivery and cleanup

[read_if_present](../../bundled/os/file/Input.cod) accepts a length-delimited
[PathBytes](../../bundled/os/path/PathStorage.cod) spelling without a terminator.
The [POSIX provider](../../bundled/os/file/InputPosix.c) opens that spelling
directly. A missing candidate yields null. A dangling final link, an
unreadable file or a failed completion is an I/O error. This reader accepts
ordinary regular files. Short reads advance the destination by the number
received. Interrupted reads retry. Early EOF, an extra byte or a changed
length at completion fails the request. Concurrent changes can escape these
checks. This operation provides no atomic snapshot.

[regular_file_present](../../bundled/os/file/Input.cod) opens the same kind of
file, checks its size and finishes the handle. It reads no content. Only
absence yields false. [Project lookup](../projects/README.md) uses this
operation to detect competing providers before reading a selected file.
A dangling final link or directory is a checked failure. A later read can
see a changed file, including a confirmed candidate that has disappeared.

The caller chooses the backing for [FileBytes](../../bundled/os/file/Storage.cod).
The reader allocates once after measuring the opened file, lends the writable
range for a synchronous read, then finishes the file before returning a
readonly pointer. A failed request can leave reserved space in the destination
owner. It delivers no pointer. The owning activation disposes its private
handle on exit. Explicit close detaches the descriptor before the attempt,
including when close fails. On an earlier failure disposal closes any
remaining descriptor and preserves the first error.

The seed supports one private owning handle per activation, a parameterless
C constructor and synchronous procedures borrowing that handle with at most
one named byte array. The provider and generated interface share one C
translation unit. The adapter receives the original owner and offset, checks
the extent, and checks transport before using a scalar result. Checked I/O
carries the host error to a declaring procedure or a direct try/catch.
Boundary and transport failures bypass this handler. Exception inspection,
general handlers, native callbacks, mappings and a stable provider ABI
remain outside this slice.
