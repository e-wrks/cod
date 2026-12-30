# Bind a three-input call with MCJIT

Use the [LLVM 23.1.7 provider environment](../../README.md#run-all-seven-llvm-providers)
for `LLVM_CONFIG` and `LD_LIBRARY_PATH`.

Use the [same edited project](../labels/README.md#try-an-edit) on
x86-64 Linux with Lean 4.37.1, LLVM development tools and matching
Clang. From the root, run

```sh
python3 workloads/booter/jit/run.py .lake/build/bin/cod-lean "$project"
python3 workloads/booter/jit/run.py .lake/build/bin/cod-lean --check
```

Set `LLVM_CONFIG` to your own installation or put `llvm-config` on PATH.
The first command translates and links this host in a fresh temporary
directory. Only a successful build runs, with the project as its working
directory. The directory goes away on return. The second command checks
all fifteen numbers against written positions, including swaps, a rename
and three names differing only in their last byte. It also checks damaged
and unsupported calls and a subsequent repair. The [interpreter](../labels/README.md)
runs the same checks independently, without LLVM.

Append `--emit` after the project to [emit the trusted lookup trial](../labels/README.md#run-the-prepared-call).
Keep the original source templates except for the argument and receipt edits
there. A nonzero exit invalidates all output. The command without the
switch still prints links. The native check includes the C comparison.

## Follow the provider

The private `--bitcode` target starts at
[`locate`](../lookup/Location.cod). It follows `provider.revision`
and then the selected revision's `source` and `lines`. The
[caller](Location.cod) saves each first operand once. It uses the
operand's logical type to select the declaration and checks its identity
against the body it prepared. This trial admits one provider and one
revision wrapper with disjoint first inputs. The declarations may share
the name `locate` in either order. Replacing the direct projection by
`const ref body = provider.revision` also works. Selecting
`provider.path` instead returns 4 with no bitcode. Keep the surrounding
project, declarations and imports fixed as in the [lookup trial](../README.md#what-the-fixed-translator-does).
This exercises one case of CoD v0.11.0
[Overload resolution](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#overload-resolution)
and [Member selection and receiver access](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#member-selection-and-receiver-access).

[Target.cod](Target.cod) describes just the fields used here. One
private view contains another with two counted loans. The workload
selects the field by name. The same [Core projection](../../../compiler/core/Prepared.cod)
used for span and coordinate fields requires a unique layout for the
logical base role in this program, the selected field in declaration
order and the right result kind. A second record sharing a role would
need an explicit type or layout link. LLVM's two identical pointer/count
types cannot distinguish these loans. The adapter only packs them.
These views establish neither a production record layout nor an identity
test for the records.

For example, the two 18-byte sources below have three starts each.
The same span lies on different lines according to which
revision supplied the index.

| Source with escapes shown | Starts | Result for [7, 9) |
| --- | --- | --- |
| `# 界\r\nval x <- 3\n` | 0, 7, 18 | `2 1 2 3` |
| `# 012345\r\n#abcdef\n` | 0, 10, 18 | `1 8 1 10` |

In `--check`, the private [sample observer](../lookup/Inputs.cod)
reads each sample through the production reader. With `--snapshot`
it sends the ordinary byte size and starts followed by the exact bytes
from that same live revision. The harness checks the complete stream
against the ordinary observation and original input, then uses both
parts from the snapshot. A nonzero status disqualifies even a complete
header. On the first sample, limiting a regular output file to 0, 12,
13 or 29 bytes with `SIGXFSZ` ignored in the child gave status 74
and exactly that prefix. All 30 bytes arrived on success. An empty
source gives `0 1\n0\n` with no payload.

## Write both ends of a span

Use the [mixed call in the edited copy](../labels/README.md#try-an-edit).
Keep the surrounding declarations, imports, loan lifetimes and input
types fixed. The two wrappers call
[locate_span](../../../compiler/SourcePosition.cod#L59). The target includes
both assertions and both calls of
[locate_source_position](../../../bundled/pcl/SourceStorage.cod#L23).
The [earlier single-position trial](https://github.com/e-wrks/cod/blob/b2ac3a7d27424fdc52e067afef06ac4bd218dfa8/workloads/booter/jit/README.md#compute-the-predecessor)
used the same search with a different entry signature.

From the repository root with the same tools, run

```sh
(
    set -eu
    tmp=$(mktemp -d)
    trap 'rm -r -- "$tmp"' EXIT
    python3 workloads/booter/jit/run.py .lake/build/bin/cod-lean "$project" \
        --bitcode >"$tmp/target.bc"
    "$("$LLVM_CONFIG" --bindir)/clang" -std=c11 -O2 \
        workloads/booter/jit/Caller.c "$tmp/target.bc" -o "$tmp/look"
    printf '18 3\n0\n7\n18\n# 界\r\nval x <- 3\n7 9\n18 18\n' | "$tmp/look"
)
```

The example uses UTF-8 and CRLF. The first line gives byte size and
start count. Three lines give the starts, followed by exactly 18
source bytes, then two requested spans. Use only matching buffers
and valid start tables, including the single zero for an empty source.
The [probe](Caller.c) holds both loans through the last call. There is no
search or LF scan in C. The subshell runs the probe only after successful
translation and linking, then removes its files. A write to `/dev/full` returned 74.
A closed pipe can instead terminate the host with `SIGPIPE`. Any nonzero
exit invalidates the entire output.

The probe supplies two writable records in one array. The first two
numbers on each output line are the line and byte column in the first
record. The last two are the contents of the second record.

| Span | Ordinary call | Add `--alias` to `"$tmp/look"` |
| --- | --- | --- |
| [7, 9) | `2 1 2 3` | `2 3 201 202` |
| Empty at EOF | `3 1 3 1` | `3 1 201 202` |

With `--alias`, the caller supplies the first record twice. The second
invocation overwrites the first record. The other record keeps its
initial values. Changing only the second call's destination in the
source from `finish` to `start` has the same effect without that switch.

[Span.cod](Span.cod) lowers the two assertions and two positional calls
in source order. [Receipt.cod](Receipt.cod) resolves each received name
and each destination independently. Each of the two ordinary field
transfers writes through the selected writable loan when it runs. The
two calls are separate statements. The overlap rule for simultaneous
reception does not apply across them. See CoD v0.11.0
[Selecting the operation](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Transfer.md#selecting-the-operation)
and [Receiving destinations and overlap](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#receiving-destinations-and-overlap).

For these failures request just one span. The observer prints the two
records to stderr on the failure path. Status 86 produces no normal
output. The first two requests fail before either write. In the last
two, swap only the offset labels in the mixed call as shown below.

| Request | Cause | Records at departure |
| --- | --- | --- |
| `9 7` | First exceeds past | `101 102 201 202` |
| `7 19` | Past exceeds source size | `101 102 201 202` |
| `9 9` | First call asserts 9 ≤ 7 | `101 102 201 202` |
| `7 9` | Second call asserts 9 ≤ 7 | `2 1 201 202` with either destination choice |

The last observation would be lost if the generated entry waited to
return four numbers together. The independent [Lean span](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#which-record-received-the-end-position)
uses a separate native Lean graph.

## Compute the predecessor

[Search.cod](Search.cod) reads the local initializers, loop condition,
middle assignment, comparison and both transfers. Both paths return to
the loop test. Changing only `lines[middle] <= offset` to a strict
comparison changes the first row to `1 8 2 3` and the empty EOF row to
`2 12 2 12`. Equality decides the result at an exact start. See the
[independent Lean case](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#which-line-owns-an-exact-start).

For a failure, change the comparison's `lines[middle]` to `lines[high]`
and request `9 9`. Expect status 87, no normal output, and
`index 3 count 3` before the unchanged records on stderr. Requesting
`7 19` instead takes the size assertion in `locate_span` first (86).
Alternatively, leave the comparison intact and change only the receipt's
`lines[low]` to `lines[high]`. Request `18 18` to
exercise the bounds failure on the final read.

CoD v0.11.0 [Bounds and indexed destinations](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Collections.md#bounds-and-indexed-destinations)
requires an `IndexOutOfBoundsError` for the checked read. The
[emitter](../../../compiler/core/Emission.cod) uses the saved index
and the logical count from the selected line loan. Each access splits
the machine block. Only the success edge computes the address, reads
the word and continues. The failure edge forwards the same index and
count to the private sink. The [position table](../../../compiler/core/Places.cod)
reserves distinct block numbers across those splits and later methods.
Neither failure status defines general exception handling.

Using [the snapshots](#follow-the-provider), [target.py](target.py) compares
both ends of 4,206 spans with an independent byte walk at `-O0` and
`-O2`. Each byte supplies one span and each EOF an empty span.

### Further edits to the same call

Edit the **copy** of [SourceStorage.cod](../../../bundled/pcl/SourceStorage.cod).
Request `7 9` and observe the second call for these trials.

| Change | Outcome |
| --- | --- |
| Write `lines[low] -> line_start, offset -> offset, low -> line_index` | Save 7, 9, 1 and supply 1, 7, 9. Return `2 3`. |
| Write `offset -> offset, low -> line_index, lines[low] -> line_start` | The inverse cycle also returns `2 3`. |
| Receive into `{ val byte_column <-, val line <- }` | The caller selects by name and still returns `2 3`. |
| Change only `+ 1 -> byte_column` to `+ 2 -> byte_column` | Different bitcode returns `2 4`. |
| Write `low, offset -> line_start, lines[low] -> offset` | Both offsets still type check. Translation and linking succeed. The program exits 86 with the first point written. |

For that last call, offset 7 still gives `2 1`. The selected
[byte_distance](../../../bundled/bytes/Storage.cod#L15) checks 7 ≤ 7
there, and 9 ≤ 7 at byte 9. Swapping the operands of **only** the
assertion has the same effect on the original mixed call.
[CoD v0.11.0, Moving between endpoints](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Bytes.md#moving-between-endpoints)
requires an unchecked `AssertionFailedError`. The prepared failure
exit precedes subtraction, receipt and both writes in the failing call. The
handler-free program terminates at a private sink. This demonstrates
the departure and absent delivery. Catching, trace construction and
general exceptional cleanup are outside this probe.

### What runs where?

The host reads the entire project once. It executes the hand-wired
binder and releases that engine. [Target.cod](Target.cod) uses its
links and the retained bodies in the same read. It checks the selected
declaration by identity. [Expressions.cod](Expressions.cod) prepares
operands in source order. [Procedures.cod](Procedures.cod) reads the
assertion, calculation and named results. [Receipt.cod](Receipt.cod)
follows each actual to its formal, then each selected field to a fresh
local and the final writes. See CoD v0.11.0
[Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults)
and [Receiving destinations and overlap](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#receiving-destinations-and-overlap).

The expression reader is limited to this caller, including its simple
names, constants 0, 1 and 2, annotations, indexing and arithmetic. Division here requires the literal 2. It
refuses an unsupported operation before publishing. For example, using
`>` in the byte distance assertion first needs that operator in scope. Without it the
read fails (1). With it the target refuses the unsupported comparison
(4). An unknown argument label fails binding (2). These are distinct from
failure while running a successfully built target (86).

A fresh LLVM session lowers the target with the same
[Core emitter](../../../compiler/core/Emission.cod) as the binder.
[Sequence.cod](../../../compiler/core/Sequence.cod) records source
operations on the target side. The authored [booter graph](../word/Wire.cod)
still allocates and connects its nodes by hand. A span's two offsets and a coordinate's two
unsigned values lower to the same machine pair. Core checks the base
kind, actual field identity, position and result kind before extraction.
The line table and bytes also share a pointer and count. The line loan
takes an unsigned index and loads a 64-bit offset. A byte loan loads one
byte. The caller keeps the backing stable for the whole call.

The [C adapter](Entry.c) packs the source and line loans and passes
both offsets and destination pointers unchanged. The private target
signature is `void (ptr, i64, ptr, i64, i64, i64, ptr, ptr)` on this host.
There is no disjointness promise. The adapter has no search, argument binding, assertion predicate or coordinate
computation. The final signature and failure status are local to this
trial. The independent [Lean check](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#does-a-prepared-line-reach-its-receiver)
runs on a separate native Lean graph.

## Where the decision happens

[Run.cod](Run.cod) reads the complete project. The [shared visitor](../labels/Select.cod)
selects the one signature and receipt in this trial. It keeps the
actual count and the presence and label facts for the first three
arguments. Even an all-positional call now runs the graph. The
`candidate` method skips name lookup on the positional path.

[Wire.cod](../word/Wire.cod) constructs the same `bind` root as the
interpreter. [Emission.cod](../../../compiler/core/Emission.cod)
lowers all five methods, including their actual argument links, in
one session. At the [private native boundary](Entry.c), four counted
views supply the source and formal names. The adapter passes the count
independently. For each of the three actuals it packs two bits and
a span from four scalar words. Only the emitted program chooses slots.

The actual labels and all three formals belong to **one immutable revision**.
The provider copies its counted bytes once during the loan. It checks
`first <= past <= size` separately for each name and each label. Three
counted views of that copy supply the names in declaration order. The
callee reads the label at the source offset and the candidate name from
its own start. This interface cannot take a name from a different file.
It trusts the prepared methods, including the length test before their
byte reads. LLVM verification alone cannot establish that property.

The graph returns a product with one success bit and three positions
in written order. The adapter unpacks it into four session-local words.
The CoD visitor reads the positions only on success. An ordinary
[binding rejection](../labels/README.md#follow-one-label) returns status 2
without any links. An invalid native boundary stops execution separately.
This trial establishes no public calling convention or saved graph.

## Who owns a failed build?

The session owns the builder, module and context through LLVM verification.
It drops the builder and hands the module to
[LLVMCreateJITCompilerForModule](https://github.com/llvm/llvm-project/blob/llvmorg-23.1.7/llvm/lib/ExecutionEngine/ExecutionEngineBindings.cpp#L133-L148)
at optimization level 1. In LLVM 23.1.7 the engine builder takes the
module even on failure. A successful engine lives until the same session
ends, including on an entry lookup failure. Disposal releases the engine
before the context and frees the copied bytes. The managed loan expires
when the copy returns. No native address belongs to the graph.

## Earlier comparison with lookup alone

The measurements below apply to the earlier entry, which invoked
`choose` once per written label and left positional binding in CoD.

On [b8b7df60](https://github.com/e-wrks/cod/tree/b8b7df60982c0db94b2f8aec292d20b11ec5f7a5)
the two launchers ran the mixed edit independently with the other
executor's CoD file removed. Both returned 0/2/1. Swapping only the
`source` edges of `b_text` and `c_text` in a disposable copy of
[Wire.cod](../word/Wire.cod) changed both to 0/1/2. The two offset types
still agree. Replacing the construction source with a syntax error
stopped the JIT launcher before execution. Repair restored the original
60 bytes of links. No executable remained in the temporary directory.

In a disposable instrumented provider the positional case made no
session. The mixed case copied **1,457 bytes once** and called the
compiled method twice, returning 2 and 1. Changing only the second
label to an unknown name gave 2 and 3, status 2 and no links. A late
invalid range must instead fail the native operation. The observer saw
the following exits with status 1 and no links.

| Fault | Disposal observed |
| --- | --- |
| Missing LLVM terminator | Module, context |
| Unsupported target triple at engine creation | Session, context. LLVM consumed the module |
| Missing function after creation | Engine, session, context |
| Invalid name end, reversed label or label past EOF | Engine, session, context |

An earlier attempt crashed printing an absent error message. Repeating
the real verifier and creation failures with their diagnostics removed
and simulating an engine error without a diagnostic preserved the failure
and the applicable cleanup in each case.

## What does the second lookup cost?

Measurements on [6d0cc979](https://github.com/e-wrks/cod/tree/6d0cc979a88e9a9976eaab42f28ee0810dab78cf)
precede the two C error-reporting corrections above. Both hosts used the
same verified Lean 4.37.1 seed (`aa86d1ce`), Clang 19.1.7 at `-O0` and
the same project on the development machine during verification. The
JIT uses optimization level 1. These are local comparisons.

| Median of six alternating fresh builds per entry | Interpreter | MCJIT |
| --- | ---: | ---: |
| Translate host to C | 487 ms | 497 ms |
| Compile and link host | 2,214 ms | 2,781 ms |
| Launch through exit on mixed edit | 891 ms | 917 ms |
| Total per edit | 3,624 ms | 4,174 ms |
| Peak resident size for mixed launch | 17,682 KiB | 77,610 KiB |
| Positional launch alone | 914 ms | 901 ms |

Each interval was measured from immediately before process creation
to reaping the child with Linux `wait4`, using a monotonic clock.
Totals are medians of per-run sums. Each launch includes the complete
project read. Seed construction, staging the project and the Python
and shell launchers are excluded. The small launch difference reverses
on the positional control.

A separate run put monotonic clock reads into temporary copies of
the generated C. Medians below cover 15 fresh launches per entry in
alternating order. Both observe the same two answers on each launch.

| Interval | Interpreter | MCJIT |
| --- | ---: | ---: |
| From just before graph construction through storing the first answer | 136 µs | 5,355 µs |
| Second lookup from the call through storing its answer | 175 µs | 0.13 µs |
| From just before construction through return after cleanup | 311 µs | 5,448 µs |

These intervals exclude project reading, collecting requests, binding
slots and printing. The first includes numbering, preparing the name
loans, and for MCJIT lowering, verification, compilation and copying.
The second uses the live session. Its very short native time includes
clock overhead. The two queries match different names. This workload
has too few queries to recover the setup cost. Use the interpreter for
a quick edit without LLVM and MCJIT to exercise native emission.

## What still depends on Lean?

A trace of successful distinct CoD opens with `strace -f -qq -s 2048
-e trace=openat` on the measurement pin showed 96 per host translation
(59 compiler, 33 bundled, 4 workload). One uses `Interpret.cod` and the
other `Emission.cod`. Their generated C measured 3,151,487 and 3,168,533
bytes respectively. Each host read 80 files before and after the edit.
Of those, 79 were shared with its build. Only `trial/Location.cod` was
unique to the running reader. A rebuild from that same edited project
stopped at **37:72** after 13 opens with zero C for both entries. Repair
restored each build's original opens and byte-identical C.

On the corrected lookup-only pin both routes reuse the 269-line CoD visitor,
the graph and the position tables. The interpreted route adds 259
lines of CoD operations and a 59-line driver. The native route uses
the 333-line CoD emitter and 309 lines of private LLVM C shared with
the bitcode caller. Its extra workload code includes a 38-line CoD
driver, 113 lines of C for the local entry and session, and the 71-line
launcher. Neither entry yet closes the [cold build](../../../design/CorePilot.md#compare-cold-builds).

### Cost with the LLVM target

At [a0a58e76](https://github.com/e-wrks/cod/tree/a0a58e76ffbbdfd76067061b0256397033db0339)
the verified Lean 4.37.1 seed `aa86d1ce` still built the reader,
[hand-authored binder](../word/Wire.cod), emitter and source lowering.
On x86-64 Linux with LLVM and Clang 19.1.7, the same successful-open
trace on each host reached the following files, including the original
pcl. The two C sizes are for the hosts.

| Host | CoD files | Generated C bytes | Translate | Compile and link at -O0 | Read and report links |
| --- | ---: | ---: | ---: | ---: | ---: |
| Interpreter | 105 | 3,405,132 | 0.507 s | 2.286 s | 0.900 s |
| MCJIT | 109 | 3,515,848 | 0.545 s | 2.825 s | 0.910 s |

These are local wall times from process launch through exit with other
builds active. Translation and compilation each ran once per host.
Read times are medians of three fresh runs of each built host on the
mixed edit, capturing output. The same measure for native `--bitcode`
was 0.890 s for 1,700 bytes, including project reading, both sessions
and disposal. A single subsequent Clang `-O2` link with the caller took
0.098 s. Timing excluded the separate file traces. These few runs
measure the work involved and cannot resolve small speed differences.

Both hosts opened 80 CoD files for the edited target, 79 shared
with their own build. Rebuilding each from that same edited directory
stopped at 37:72 after 13 opens without C. Repair restored identical C.
The seven LLVM target comparisons at this pin needed the supplied predecessor.
The earlier C route covers the search and both ends of 4,206 spans.

Relative to [the formal-link build](https://github.com/e-wrks/cod/tree/863160b6),
the reusable Core change added 193 lines of CoD and removed 21, with
53 additions and three deletions in its LLVM C leaves. Four new
workload modules take 735 lines of CoD for this bounded source lowering.
Count those separately from reusable Core and from the six additions
and five deletions in the hand-authored graph for the selected layout.
These are source counts, excluding the driver, adapters, checks and
documentation. No part of the search or the cold rebuild is credited
to this result.

At [37e109b3](https://github.com/e-wrks/cod/tree/37e109b36361cc1ab23677cf9b2caa82ca556c91)
the same trace reached 105 and 110 CoD files in the two host builds.
The new file is [Search.cod](Search.cod). Target reading still opened
80 files with 79 shared, and both host rebuilds with the mixed edit
still failed at 37:72 after 13 opens. The native host took 0.532 s to
translate and 2.898 s to compile and link. With the same timing scopes,
the median of three launches through bitcode output was 0.884 s.
The private lookup unit grew from 1,700 to 1,956 bytes to include the
search and bounds failures. Its single measured link took 0.113 s.


At [9f091f98](https://github.com/e-wrks/cod/tree/9f091f988197b72d90954f92e71281c3339ace2f)
the interpreter host opened 105 files and the native host 111,
including [Span.cod](Span.cod). With the same timing scopes and an
independent build running concurrently, the native host took 0.557 s
to translate (3,574,675 C bytes) and 3.095 s to compile and link.
Median launch through bitcode output took 0.913 s for the 2,088-byte
unit. The link took 0.134 s. Both hosts read 80 target files, 79
shared with their own translation. Both still stopped at 37:72 after
13 opens when rebuilt on the mixed edit. Repair restored the original
open sets and byte-identical C.

Against [the single-position implementation](https://github.com/e-wrks/cod/compare/b2ac3a7d...9f091f98),
reusable Core changed by 152 additions and 27 deletions across its CoD
operations and LLVM leaves. The trial's CoD source lowering changed by
225 additions and 91 deletions. The remaining edits cover the private
adapter, caller and observer. The hand-wired binding program is unchanged.
The earlier C comparison still covers the outer `Location.cod` calls.

### Cost with the provider and revision

At [828ca58f](https://github.com/e-wrks/cod/tree/828ca58f778bd9f3c8aa5af3ec33e349cab87de3)
the interpreter host opened 105 files and the native host 112,
including [Location.cod](Location.cod). With the same timing scopes,
seed and concurrent build, the native host took 0.608 s to translate
(3,608,882 C bytes) and 3.066 s to compile and link. Median launch
through bitcode output took 0.926 s for 2,240 bytes. Linking the
probe took 0.129 s. Both hosts still read 80 target files with
79 shared. Rebuilding either against the same mixed edit failed at
37:72 after 13 opens. Repair restored the open sets and identical C.

Eleven variants each matched 4,206 spans at both optimization levels.
Five extend the previous six with the saved revision and both orders
of the two overloads with and without that local. Seven further edits
exercise destination changes, search boundaries and failures. In
separate disposable builds a wrong ordinal, reversed field order,
absent and competing layouts, a foreign field of the same type and
ordinal, an unrelated result and exchanged loan roles all stopped
before bitcode publication. Repair reproduced all 2,240 bytes.

### Which calls does the host reader actually make?

This [comparison host](../../../design/CorePilot.md#why-does-the-reader-need-this-call)
still builds the reader with Lean. At
[444c2197](https://github.com/e-wrks/cod/tree/444c21977ec1b67fbc73d082370c2fe0dc3d2948)
the native host used the original pcl and seed
`aa86d1ce`. I built it with GCC `-O0 --coverage` and LLVM 19.1.7
and ran `--bitcode` on three edits of the same project. Each run
started with fresh counters. I counted distinct generated
`static inline Departure callN` functions entered in the host
translation unit from the gcov function entry lines.

| Target call | Status | Entered out of 1,304 | Visits to `try_locate_line` |
| --- | ---: | ---: | ---: |
| Mixed call | 0 | 767 | 0 |
| Replace the final label with `missing` | 2 | 662 | 0 |
| Delete just `line_start` after the arrow | 1 | 613 | 88 |

The last edit reached [the report visit](../../../compiler/Project.cod),
`keep_finding`, `render_finding`, [diagnostic rendering](../../../bundled/pcl/Diagnostics.cod)
and the [line lookup](../../../bundled/pcl/IndexedSource.cod) 88 times
each, including dependent reports. The first location points at
`)` at byte 1,381 of 1,447. Starts 1,285 and 1,383 give 37:97
and LF at 1,382. The read failed before the binder ran. Both other
runs entered the binder. Only the mixed call produced bitcode.
These counts describe executed host functions on these inputs.
They exclude adapters and runtime code and cannot estimate a number
of Core nodes or the complete reachable closure of a trusted booter.
