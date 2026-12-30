# Run the hand-wired call and loop

Does [word](../lookup/Methods.cod) still recognize `SourceLines` if the
third operand to [named](../../../compiler/Spelling.cod) points to the
first projection? Both offsets have the same type. The result changes
even though both graphs pass LLVM verification.

Use the [LLVM 23.1.7 provider environment](../../README.md#run-all-seven-llvm-providers)
for `LLVM_CONFIG` and `LD_LIBRARY_PATH`.

On x86-64 Linux with Lean 4.37.1, a C11 compiler, LLVM development
headers and matching Clang, run from the checkout root

```sh
lake build
python3 workloads/booter/word/check.py .lake/build/bin/cod-lean
```

[The driver](check.py) uses Clang and llvm-dis from the selected LLVM
installation. With no setting it searches PATH for llvm-config.
The [milestone](../../positions/check.sh) compares both clean translations
even when llvm-config is absent. In that case it reports translation
only. A configured provider failure stops the run.

## Where the work happens

1. The direct Lean seed translates [the entry](__main__.cod) and its
   dependencies. [Wire.cod](Wire.cod) constructs a prepared interpretation
   explicitly in memory. Each family has one method. The two distinct
   span fields have the same base. The third operand holds both the
   projected value and its own formal link. Both mismatches share a
   return block. The increment has a back edge to the test.
2. In the same CoD process [Core](../../../compiler/core/__modu__.cod)
   receives the read-only graph and fresh scratch space in the live owner.
   [Emission](../../../compiler/core/Emission.cod) declares the definitions
   before calls and allocates blocks before branches. It follows the
   actual formal, argument and control links. The writable counter and
   [identity tables](../../../compiler/core/Places.cod) number positions
   in this emission only. No handles are stored in the graph.
3. [Private LLVM calls](../../../compiler/core/LLVM.c) build the requested
   instructions in one session. The session verifies the module before
   one write to a private regular file. A failed write leaves no usable
   output. The caller returns 74 after disposal. No DBMR is saved.
4. [Entry.c](Entry.c) packs six scalar inputs for the internal entry and
   marks its Boolean result zero-extended. The driver checks the target
   and signature against Clang's declaration before linking. Both methods
   stay internal. [Caller.c](Caller.c) passes stable, counted loans and
   valid ranges through each synchronous call and prints the results.
   All comparisons and loop control execute in the emitted code.

## Change one edge

The driver changes only `arg_past.source` from `right` to `left` in a
disposable copy. Both projections remain allocated. The actual span
passed to `named` becomes empty.

| Source and range | Name | Original | Rewired |
| --- | --- | --- | --- |
| `x SourceLines` [2,13) | `SourceLines` | 1 | 0 |
| Same | short or differing at the start, middle or end | 0 | 0 |
| Same [2,2) and [13,13) | empty | 1 | 1 |
| Same empty ranges | `SourceLines` | 0 | 0 |
| `a界` [1,4) | `界` | 1 | 0 |
| Same | `畍` | 0 | 0 |

This is a trusted prepared graph with ordered definitions, finite
instruction lists, valid control links and live backing. Each byte view
has a distinct readonly loan role. An invalid graph need not be
diagnosed. The private ABI and bitcode sink serve this caller only.
See CoD v0.11.0 [Native interop](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/NativeInterop.md)
and [Calls](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md).

The [Core pilot](../../../design/CorePilot.md#compare-cold-builds) still
needs a native translator that reads changed compiler and library sources.
These two emitted operations perform no such translation. The independent
Lean graph neither observes this graph nor gates emission.

## What this operation cost

At [3bd7115f](https://github.com/e-wrks/cod/tree/3bd7115f0b6fb568b9c662be1594e19e24803a47)
the 234 lines of hand-written construction contained 101 allocations
and 43 separate field assignments. The mutation changed one operand.
The new shared sources comprised 56 lines of prepared records, 106 for
position tables, 315 for emission and 313 for the LLVM C interface,
plus the namespace exports. The entry adapter and independent C caller
each took 28 lines. These counts include comments and blank lines.

On this development host with LLVM and Clang 19.1.7 both graphs produced
1,684 bytes of bitcode. Both linked probes gave the table above at
`-O0` and `-O1`. The disassembly changed only the third actual of the
internal call. In separate edits, branching to the increment on a byte
mismatch or reusing the source byte for the name byte accepted all four
equal-length misspellings. Using the relative index for the source byte
lost both nonempty matches. A wrong formal link and a missing branch
destination each stopped before writing. A disposable disposal observer
saw one release on each failure, on success and on a write to /dev/full.

With the verified `aa86d1ce` seed, median wall times were 17.9 ms for
translation (9 launches, 109,307 C bytes), 1.18 s for compilation and
linking with cc at `-O1` (3 launches) and 13.2 ms to start the CoD
program, emit and exit (25 launches). Builds ran concurrently on this
machine. To separate construction, a disposable copy of the translated
C sampled CLOCK_MONOTONIC at entry to `build` before its frame initializer,
immediately after the last store to the program and just after successful
return from `emit`. Across 51 fresh processes the median first interval
was 23.6 µs and the second was 327 µs. The second includes `new_places`,
LLVM setup, lowering, verification, writing and session disposal. Both
exclude process startup, final frame release, linking and running the
probe. All samples wrote the same bytes as the uninstrumented program.
Frame usage advanced from 1,760 bytes after wiring to 2,624 with scratch.
These are used bytes in the construction frame, excluding allocator
overhead, LLVM and other frames. This small case gives no reason to
persist a graph.

## Run the same graph two ways

On [5d9e87b7](https://github.com/e-wrks/cod/tree/5d9e87b757f95bebd9c8b37df4086cf3dbbe9abb/workloads/booter/word)
the same hand-wired program, entry adapter and eleven calls ran through
two native paths. Both used the verified seed `aa86d1ce` and LLVM 19.1.7
on x86-64 Linux. Both agreed with the table above on the original and
on the one-edge edit.

| Entry | Work timed from a fresh launch | Median |
| --- | --- | ---: |
| Temporary link | Build the graph, emit verified bitcode, link the probe with Clang at `-O1`, run it and remove both temporary files | 104.77 ms |
| In-process JIT | Build the graph, verify the module, compile it with LLVM MCJIT at level 1, invoke the same probe and release the engine | 17.88 ms |

These are wall times for 15 launches of each original entry, alternating
which ran first. Both host programs were already built. The linked
case includes compiling the C caller on every run. The JIT case includes
that caller in the host. These numbers measure the two ways of starting
this small probe. They exclude building the host and translating a
changed CoD library.

The disposable JIT experiment replaced the bitcode write after verification.
It released the builder, transferred the module to the engine, looked up
`word` and called it while both the engine and the borrowed bytes were
live. An invalid module stopped before creating the engine. A missing
entry released the engine without invoking the probe. Both paths released
the session. The C caller owned the test bytes. The trial leaves borrowing
from a live compiler revision open. The [linked probe](check.py) remains
available. The experimental adapter was removed after measurement.

## Next translation decision

The seed opened nine CoD files for this entry (five in Core, two
workload sources and the bundled operators and os catalogs). The
[lookup entry](../lookup/Translate.cod) opened 94, including 53 compiler
files and 33 bundled files, of which 24 were in pcl. Only those two
catalogs overlapped. The lookup reader itself needs the line index.

In [SourceStorage.cod](../../../bundled/pcl/SourceStorage.cod) the
`source_position` call can name each input. In particular, exchanging the
two written byte offsets while keeping their labels must preserve which
is the start of the line. The next experiment must account for both
reading that changed target and rebuilding the translator's own reader.
The [on-demand comparison](../../../design/CorePilot.md#try-entries-on-demand)
uses this call to decide which entries are useful in practice.

A separate process measurement on the earlier 3bd7115f revision followed one launch per stage.
On Linux, wall time from a monotonic clock and peak resident size from wait4 (including loaded
libraries) were 17.6 ms and 21,136 KiB for word translation, 12.9 ms
and 52,392 KiB for the CoD process emitting bitcode. The corresponding
seed translation of the existing lookup translator took 487 ms and
64,132 KiB. Its C compilation and link at `-O0` took 5.93 s and
329,316 KiB. Reading and translating the original target took 936 ms
and 18,240 KiB. These operations do different work.

### Distinguish reading the call from binding its arguments

On the same pin, replace `source_position(low, lines[low], offset)` at
line 37 of the shared pcl source with

```cod
source_position(low, offset -> offset, lines[low] -> line_start)
```

The leading input stays positional. The last two values are both
`ByteOffset`. Prepare explicit inputs once in written order and match
both labels against the selected signature under CoD v0.11.0
[Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults).
Dropping the two labels gives a different program. It still translated
directly but failed at [byte_distance](../../../bundled/bytes/Storage.cod#L16)
where the start exceeded the end. The original direct client printed 3.

A disposable visitor followed the returned revision of the edited
`pcl/SourceStorage.cod` to the receipt in `locate_source_position`.
The production reader retained the same call at bytes [1328,1392)
in the target, the direct client and the translator, respectively
80, 88 and 94 reached revisions.

| Value | Arrow | Parameter name |
| --- | --- | --- |
| `low` [1344,1347) | absent | absent |
| `offset` [1349,1355) | [1356,1358) | `offset` [1359,1365) |
| `lines[low]` [1367,1377) | [1378,1380) | `line_start` [1381,1391) |

All three reads also succeeded for the original and three fully labelled
orders. For the two build entries, the verified seed stopped at the first
arrow with zero C. This was 37:72 above, 37:64 with all labels in order
or just the two offsets exchanged, and 37:67 with first and last reversed.
The existing lookup translator built with the original pcl returned 4
and zero C on each labelled target. It produced 1,765 C bytes for the
original.

On [5d9e87b7](https://github.com/e-wrks/cod/tree/5d9e87b757f95bebd9c8b37df4086cf3dbbe9abb)
the unedited runs shared 79 CoD files across all three operations.
Only `trial/Location.cod` among the 80 target files was absent from
the 94 files used to build the translator. The edit above changed
one of those shared files.

| Operation | Distinct CoD files opened before the edit | After the edit |
| --- | ---: | ---: |
| Seed builds the direct client | 88 | 11, stopped at 37:72 |
| Seed builds the lookup translator | 94 | 13, stopped at 37:72 |
| Previously built translator reads the target | 80 | 80, returned 4 |

The counts come from successful `openat` calls traced with `strace -f`
on Linux, grouped by file within each run. The two smaller counts
reflect early failures. The last row still uses the original reader.
Report that run separately from rebuilding the reader with the edit.
