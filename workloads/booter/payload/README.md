# Copy a diagnostic payload into the read owner

[Project.keep_finding](../../../compiler/Project.cod#L280-L294) retains a
diagnostic before its parse run ends. Both [list copies](../../../bundled/pcl/DiagnosticStorage.cod#L50-L95)
call [copy_payload](../../../bundled/pcl/DiagnosticStorage.cod#L43-L48).
A successful call returns a readonly array in the receiving owner. Even
an empty array needs a fresh target. Returning the incoming loan can
appear to work until its owner goes away.

This [isolated component](../../../design/CorePilot.md#what-should-the-authored-graph-look-like)
exercises that one method. The [construction program](Wire.cod) wires
the production operation by hand. The shared emitter writes LLVM IR.
Clang links it to a [private storage provider and observer](Caller.c).
Only that linked program gets the payloads. It has no parser or list
visitor. The [renderer](../header/README.md) still receives supplied
chains. Joining retention, registration and rendering remains open.

## Run the component

Use the [LLVM 23.1.7 provider environment](../../README.md#run-all-seven-llvm-providers)
for `LLVM_CONFIG` and `LD_LIBRARY_PATH`.

Use a [built Lean 4.37.1 seed](../../../design/Bootstrap.md) and matching
LLVM development tools and Clang on x86-64 Linux. From the repository
root, run the following.

```sh
set -eu
seed="$PWD/.lake/build/bin/cod-lean"
python3 workloads/booter/payload/check.py "$seed"
```

The [runner](check.py) compares Clang's declaration with the LLVM entry.
It links the unmodified IR and an instrumented copy at both `-O0` and
`-O2`. The latter moves the entire receiving backing immediately after
each source byte load, before the store. Both copies must return the
same offsets and payloads. The source buffer is overwritten after each
return. The observer reads **all** returned objects after the last call.

To check the saved translation and replay the four payloads used by
[Choose](../../failures/Choose.cod), continue in the same shell.

```sh
work=$(mktemp -d)
trap 'rm -r "$work"' EXIT
run=workloads/booter/payload
python3 "$run/check.py" "$seed" --translate > "$work/host.c"
python3 "$run/check.py" "$seed" --unit "$work/host.c"
python3 "$run/check.py" "$seed" --ir > "$work/copy.ll"
bin=$("$LLVM_CONFIG" --bindir)
"$bin/opt" -passes=verify -disable-output "$work/copy.ll"
"$bin/clang" -std=c11 -O2 "$run/Caller.c" "$work/copy.ll" -o "$work/copy"
printf '43 4\n3\n界0\n4\nnote3\n界' | "$work/copy"
```

The first two numbers are capacity in bytes and call count. For each
call supply a length, LF and exactly that many bytes. Each output line
contains the returned offset, size and hexadecimal bytes. The empty
second array at offset 12 still has its own eight-byte length.

```text
1 3 e7958c
12 0
20 4 6e6f7465
32 3 e7958c
```

There is a space after each size, even for zero. With capacity 42,
the last reservation fails. The observer shows the three earlier
objects, writes `reservation` on stderr, releases the owner and exits
88. The failed call delivers no loan. Exit 87 identifies an index
failure. These are private handler-free exits. Production exception
delivery and cleanup through intervening frames are separate work.

## Which subscript fails first?

CoD v0.11.0 [Bounds and indexed destinations](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Collections.md#bounds-and-indexed-destinations)
requires a checked builtin destination before evaluating the right
side. For `copy[i] <- bytes[i]` the [destination](Wire.cod#L92-L99)
retains the owner, offset and checked index. The [source load and
store](Wire.cod#L99-L112) follow on the successful path. An address
computed at the first check could already be obsolete by the store.
See [Relocation and publication](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#relocation-and-publication)
and [managed addresses](../../../design/Ownership.md#no-early-managed-address).

In a disposable graph, change the source of the operand named `left`,
`right` or both from `i` to `size`. Run the IR and link steps above,
then supply `printf '20 2\n0\n3\n界' | "$work/copy"`. An initial empty
object remains readable at offset 1. The second call fails at index 3
with count 3. Its unfinished bytes at offset 9 are visible only in the
private failure observer. A separate edit selected `size` only at
`i == 1`. A marked IR copy recorded both guards, reads and stores.

| Index changed | Operations on the failing iteration | First iteration fails | Second iteration fails |
| --- | --- | --- | --- |
| Destination or both | Destination check | `00 00 00` | `E7 00 00` |
| Source only | Destination and source checks | `00 00 00` | `E7 00 00` |

Both optimization levels agreed with the uninstrumented results.
The original transferred all three bytes. Repair restored identical
IR. An [independent Lean graph](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#which-subscript-fails-first)
checks the transfer order on supplied storage.

## What remains live

The fixture supplies distinct owners. The parse input in P is stable
through a call. The read owner N moves on every reservation. It reserves
offset zero for failure. The [graph](Wire.cod#L46-L81) supplies the size
and zero fill byte, then obtains the range end for traversal.
[Emission](../../../compiler/core/Emission.cod) branches on failed
reservation before forming the loan. It checks the destination against
its current logical count. The storage leaf uses the current backing
only for immediate access. A source whose own backing could move would
also need fresh resolution.

N uses a private byte extent and a count per object. The C adapter
assumes the same two-word loan convention as the [entry](Entry.c).
Core distinguishes the allocator, writable and readonly arrays and
checked destination. Nine edits including a source loan as the
destination, a store without a checked destination, returning a writable
loan and returning the original input each stopped before publishing
IR. A program with no record fields needs no record layout. A field
access still requires a matching layout and selected field.

## Count the work

At [c0251270](https://github.com/e-wrks/cod/tree/c02512701aa83587d3c5965da9db9e0c430baec3)
the [isolated runner](../isolated.py) opened 14 CoD files with the
same [seven Core and four bundled dependencies](../line/README.md#count-the-construction-work)
as the line lookup. No production reader or pcl source was present.
The seed translated 267,490 C bytes. The construction executable
emitted 2,694 bytes of verified LLVM IR. The 141 lines in `Wire.cod`
allocate 64 objects including the program, four blocks, 15 instructions
and 20 operands. They assign another 31 field links. The [typed
operations](../../../compiler/core/Prepared.cod) and [LLVM leaves](../../../compiler/core/LLVM.c)
belong to the reusable emitter. Fixture storage and failure observation
are local to this probe.

Local medians during concurrent acceptance on LLVM 19.1.7 follow.
Each interval starts immediately before launching the process and
ends after exit and collection of its output.

| Step | Runs | Median |
| --- | ---: | ---: |
| Seed translation | 5 | 40.0 ms |
| Compile and link construction host at `-O0` | 3 | 750 ms |
| Launch host through IR output | 21 | 14.3 ms |
| Compile and link probe at `-O2` | 5 | 117 ms |
| Launch through four payloads and output | 21 | 0.68 ms |

Across 51 separate launches a monotonic clock immediately around
`build()` measured 10.9 µs median, including its allocations. The
lexical frame used 1,192 bytes at return. This interval excludes
process startup, numbering, LLVM and release. These small operations
do not estimate the cost of constructing the whole compiler.
