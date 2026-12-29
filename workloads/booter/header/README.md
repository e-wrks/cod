# Prepare the diagnostic excerpt

[render_diagnostic](../../../bundled/pcl/Diagnostics.cod#L212-L222)
gets a finding, the bytes and line starts of its revision, and a live
builder. In the [22-byte report](../../render/Report.cod#L56-L67) a
finding at 11 covers three unexpected bytes. The first call to
`append_visible_bytes` needs the entire second line, **[2,21)**.
Passing [2,14) prints the same position and header but loses seven bytes
of the excerpt.

This [G₀ component](../../../design/CorePilot.md#derive-the-next-rendering-call)
combines the lookup and the renderer in one [handwritten graph](Wire.cod).
It stops at the first excerpt call. The [observer](Caller.c) records
the four supplied inputs and ends the process there. Status zero at
this boundary means the observation succeeded. It makes no claim that
the diagnostic returned true. An earlier normal false gets its own
`false` observation.

## Run the comparison

From the repository root with Lean 4.37.1, a [built seed](../../../design/Bootstrap.md),
LLVM development tools and matching Clang on x86-64 Linux, run

```sh
seed="$PWD/.lake/build/bin/cod-lean"
export LLVM_CONFIG=llvm-config-19
python3 workloads/booter/header/check.py "$seed"
```

Set `LLVM_CONFIG` to your installed tool. The [runner](../isolated.py)
builds the requested host in a temporary tree. Use `--translate` to
capture just that host's C. Use `--unit path/to/host.c` to run the
remaining steps with the matching translation. A failed command
invalidates its output.

The following Bash replay leaves the reader, pcl, observer and fixture
outside the construction tree. Use an absolute seed path. Only the
final link adds the observer and its [builder storage](../Builder.h).

```sh
(
    set -eu
    tmp=$(mktemp -d)
    trap 'rm -r -- "$tmp"' EXIT
    git archive 84de7627 -- compiler/core/{__modu__,Values,Prepared,Places,Sequence,Emission,Requests}.cod \
        compiler/core/LLVM.c bundled/os/__modu__.cod bundled/cod/operators/__modu__.cod \
        bundled/bytes/{__modu__,Storage}.cod workloads/booter/{isolated.py,PublishIR.h} \
        workloads/booter/header/{__main__.cod,Publish.cod,Wire.cod,Entry.c,check.py} >"$tmp/in.tar"
    tar -xf "$tmp/in.tar" -C "$tmp"
    (cd "$tmp" && python3 workloads/booter/header/check.py "$seed" --ir >report.ll)
    tools=$("$LLVM_CONFIG" --bindir)
    "$tools/opt" -passes=verify -disable-output "$tmp/report.ll"
    "$tools/clang" -std=c11 -O2 workloads/booter/header/Caller.c "$tmp/report.ll" -o "$tmp/probe"
    printf '18 3 9 10 24 128 4 0 7 18\n# 界\r\nval x <- 3\n界:' | "$tmp/probe"
)
```

The first row gives byte size, start count, offset, unexpected end,
builder offset, byte limit, prefix size and the starts. Supply the
source bytes and prefix immediately after the newline. This visit
appends `2:3: error\n  ` after `界:` and reaches `excerpt 7 17`.
Standard output is the exact builder content. Standard error records
the boundary, calls and moves. The caller supplies matching buffers,
with deliberately inconsistent tables only for the miss controls.

## Which writes survive?

[The prefix](Wire.cod#L904-L1214) reads a private projection of the
[Diagnostic](../../../bundled/pcl/DiagnosticStorage.cod) containing
`offset` and `unexpected_past` in declaration order. The omitted
`unexpected` tag and other fields are outside this view. These two
offsets and the point's two UInt64 fields each fit a pair of machine
words. Their checked [layouts and field links](../../../compiler/core/Prepared.cod)
are distinct. No production record layout follows from the packing.

1. Reject a reversed or past-end unexpected span before allocating the
   point or calling the lookup.
2. Allocate and initialize the lexical point and a separate offset
   slot. [try_locate_line](../../../bundled/pcl/IndexedSource.cod#L20-L33)
   receives both writable loans and the actual source, starts and
   offset. A false result returns immediately.
3. Reborrow that point readonly for [render_position](../decimal/README.md).
   A refused append leaves the already completed bytes in the caller's
   builder. The same owner and offset reach the header and the excerpt.
4. After the header append succeeds, read the one-based line. A
   successful lookup gives a positive number. Subtract one, check
   against the actual count, load the start and read the end slot.
   The selected method's four formals receive the builder, source,
   first and past in that order. The [adapter](Entry.c) expands both
   loans at the private C boundary. The observer checks owner, offset,
   backing and length, reports the two offsets and exits. It never
   searches the table, formats the position or renders the excerpt.

See CoD v0.11.0 [receiving destinations](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#receiving-destinations-and-overlap),
[bounds and indexed destinations](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Collections.md#bounds-and-indexed-destinations)
and [building and rendering](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/String.md#building-and-rendering).
The failure sinks expose only the handler-free observations.

**Seeing the locals.** The [check](check.py) links the original
emission and a separate instrumented IR copy. The copy inserts one
read-only snapshot immediately after the unique call with two counted
loans, an offset, two writable pointers and a Boolean result. It uses
that result and those actual pointers while both locals are live. No
snapshot runs if validation of the issue fails. Both executables must
give the same status, bytes and other observations.

| Input or edit | Local observation | Effect on caller |
| --- | --- | --- |
| Report at [11,10) or [11,23) | No call | False, unchanged |
| [11,14), empty table | False, 0:0 and end 0 | False, unchanged |
| [11,14), starts 0/2/23 | False, 2:10 and end 0 | False, unchanged |
| [11,14), starts 0/2/22 | True, 2:10 and end 21 | Header complete, excerpt [2,21) |
| EOF at 22 | True, 3:1 and end 22 | Header complete, excerpt [22,22) |
| Empty input, start 0 | True, 1:1 and end 0 | Header complete, excerpt [0,0) |
| [11,14), prefix `界:`, limit 7 | True, 2:10 and end 21 | Status 88, `界:2:1` retained |

## Change one input

In a disposable checkout change one link at a time and run `--ir` there.
At [84de7627](https://github.com/e-wrks/cod/tree/84de76273f2dcefb642b2690636d78147cec1dde)
both copies at `-O0` and `-O2` showed the following differences.

- Give `entry_index` the value `line_number`. At EOF with prefix
  `界:` and limit 16 the ten-byte header is refused whole. Status 88
  leaves `界:3:1` and skips the index. With room for the header,
  status 87 reports index 3 against count 3. The header survives.
- Give `excerpt_until` the value `unexpected_end`. The second line
  loses its tail, even though the point is unchanged. EOF alone
  cannot reveal this mutation.
- Supply `local_point` directly to the readonly formal, or use
  `issue_offset` in place of the equal-ordinal line field in
  `reload_line`. Both fail during emission with zero IR. This
  prepared representation requires an explicit readonly edge.
  Restoring the graph recovers byte-identical IR.

A separate linear scan compared both copies over 235 cases per level,
including 55 capacity refusals. It covered every byte and EOF of seven
short fixtures and selected boundaries of the
[1,447-byte damaged revision](../line/README.md#which-writes-survive).
Offset 1,381 gives 37:97 and [1285,1382). In a separate seeded run of
the real report, the first detail excerpt also received [2,21) after
14 completed bytes. The independent [Lean header graph](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#when-can-the-excerpt-start)
makes no observation of these processes.

## Count the work

The fixed seed `aa86d1ce` opened 14 distinct CoD files with the same
[seven Core and four bundled dependencies](../line/README.md#count-the-construction-work)
and three local sources. The production reader and pcl were physically
absent. The host C was 426,554 bytes. The emitted IR was 12,589 bytes.

The combined construction has 1,214 lines, 75,029 bytes and 559 explicit
allocations, including the returned program. It has 238 later field links,
16 separate byte writes, 121 instructions and 165 operands. Count the
two earlier hand-wired method groups once here. They share the coordinate
layout and field identities. The combined file contains the five lookup
methods, the three rendering methods, the new prefix and the external
excerpt declaration. The standalones at
[2474bea2](https://github.com/e-wrks/cod/tree/2474bea25db3386b2ec1e0d8dcb39c356649890a)
and [816037b3](https://github.com/e-wrks/cod/tree/816037b3e01e5de3369851fd1343ba5b0df9e1c4)
remain controls for supplied destinations and arbitrary points. Their
350 and 95 allocations include separate roots. Do not add them to 559.

Reusable changes cover lexical pair and scalar storage, the readonly
loan, layout selection and a declared external endpoint. The C
[entry](Entry.c) and [caller](Caller.c) are specific to this measurement.
The standalone controls and the combined component still leave revision
acquisition, indexing, the finding visit, further formatting, lowering
and B₀'s own emitter open. The [original shared-reader rebuild](../../../design/CorePilot.md#why-does-the-reader-need-this-call)
still stops at 37:72 after the mixed supplier edit.

On x86-64 Linux with LLVM and Clang 19.1.7 during other verification,
five isolated translations took a median 63.7 ms. Three host links at
`-O0` took 906 ms, 21 host runs 13.5 ms, five probe links at `-O2`
127 ms and 21 supplied byte-9 visits 0.51 ms. Each interval runs from
process launch through exit, including output capture and excluding
staging and tracing. The host run includes verification and disposal.
Separately, a monotonic clock immediately around the successful
`build()` call in the host, before numbering and emission, gave a median
79 µs over 51 launches with 10,144 bytes used in the construction frame.
All 51 emitted units matched.
