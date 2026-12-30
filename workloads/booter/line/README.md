# Emit the production line lookup from an isolated construction host

A damaged read needs the line containing a finding before it can print
the excerpt. The [production caller](../../../bundled/pcl/Diagnostics.cod#L212-L225)
already has an offset and two writable destinations. A late miss can
leave its point changed. An early miss can leave both destinations
untouched. Checking just the Boolean would lose that distinction.

This is [one component of G₀](../../../design/CorePilot.md#derive-a-reader-operation).
The construction program wires five real production methods. A single
CoD process constructs the graph in memory and runs the shared emitter.
Clang links the resulting LLVM IR with a [private observer](Caller.c).
The resulting executable has no parser and cannot build a compiler.
It takes supplied bytes, starts and offsets. **B₀ still has to read and
index its own inputs** and emit the compiler it prepares.

## Run the component

Use the [LLVM 23.1.7 provider environment](../../README.md#run-all-seven-llvm-providers)
for `LLVM_CONFIG` and `LD_LIBRARY_PATH`.

Use Lean 4.37.1 with a [built seed](../../../design/Bootstrap.md),
LLVM development tools and matching Clang on x86-64 Linux. From
the repository root run

```sh
seed="$PWD/.lake/build/bin/cod-lean"
python3 workloads/booter/line/check.py "$seed"
```

Choose the installed `llvm-config` executable with `LLVM_CONFIG`.
The [runner](check.py) uses [shared staging](../isolated.py) in a fresh temporary directory. It first
copies exactly the CoD inputs below. After translation it adds the
LLVM leaf and the private entry adapter, compiles the host and runs
it. Only after successful emission does it read the damaged fixture
and link with the observer at `-O0` and `-O2`. It checks the actual
Clang declaration against the emitted entry, including the Boolean
return convention. The directory goes away on exit. A failed command
invalidates its entire output.

Use `--translate` for just the host C or `--ir` for just the five bodies
and their private adapter in textual LLVM IR. Neither mode opens a
production reader or pcl source. The following replay also removes
those files from the checkout available to the commands. The final
link adds the observer outside the construction directory. This command
uses the original pin. At [816037b3](https://github.com/e-wrks/cod/tree/816037b3e01e5de3369851fd1343ba5b0df9e1c4)
add `workloads/booter/{isolated.py,PublishIR.h}` to the archive for
the shared runner and publication code. The larger emitter generated
320,193 C bytes for line lookup and preserved its 6,847 IR bytes.

```sh
(
    set -eu
    tmp=$(mktemp -d)
    trap 'rm -r -- "$tmp"' EXIT
    git archive 2474bea2 -- compiler/core/{__modu__,Values,Prepared,Places,Sequence,Emission,Requests}.cod \
        compiler/core/LLVM.c bundled/os/__modu__.cod bundled/cod/operators/__modu__.cod \
        bundled/bytes/{__modu__,Storage}.cod workloads/booter/line/{__main__,Publish,Wire}.cod \
        workloads/booter/line/{Entry.c,check.py} >"$tmp/source.tar"
    tar -xf "$tmp/source.tar" -C "$tmp"
    (
        cd "$tmp"
        strace -f -qq -s 2048 -e trace=open,openat,openat2 -o opens \
            "$seed" . workloads/booter/line/__main__.cod >host.c
        grep -E '\.cod", .*\) += [0-9]+' opens
        python3 workloads/booter/line/check.py "$seed" --ir >component.ll
    )
    tools=$("$LLVM_CONFIG" --bindir)
    "$tools/opt" -passes=verify -disable-output "$tmp/component.ll"
    "$tools/clang" -std=c11 -O2 workloads/booter/line/Caller.c "$tmp/component.ll" -o "$tmp/probe"
    printf '18 3\n0\n7\n18\n# 界\r\nval x <- 3\n6 9 18 19\n' | "$tmp/probe"
)
```

This example uses Bash brace expansion. The header gives byte length
and count of starts, followed by each start, the exact 18 bytes and
the requested offsets. Both buffers stay live and stable through all
calls. The adapter packs the two counted loans and passes both
writable loans unchanged. No code in the observer chooses a line,
compares spellings, computes coordinates or decides when to write.

## Which writes survive?

The observer starts each call with line 101, column 102 and end offset
103. `past` is the offset of the LF or EOF. The checked-in tests include
the following cases.

| Starts | Offset | Boolean, line, column, past |
| --- | ---: | --- |
| 0, 7, 18 | 6 | `true 1 7 6` |
| 0, 7, 18 | 9 | `true 2 3 17` |
| 0, 7, 18 | 18 | `true 3 1 18` |
| 0, 7, 18 | 19 | `false 101 102 103` |
| None, or first start 1 | 9 | `false 101 102 103` |
| 0, 7, **19** in 18 bytes | 9 | `false 2 3 103` |
| 0 in an empty input | 0 | `true 1 1 0` |
| 41 starts in the damaged revision | 1,381 | `true 37 97 1382` |

For the last case an independent production read retained the
[damaged finding](../jit/README.md#which-calls-does-the-host-reader-actually-make).
The observer for that read selected the first finding's client
revision and exported its index and bytes while the owner was live.
Deleting only `line_start` after the arrow in the mixed call leaves
1,447 bytes. The closing parenthesis lies between starts 1,285 and
1,383. The runner keeps the observed starts as fixture data and
recreates those input bytes **only for the linked probe**. No result
or fixture supplies an operation to the graph.

## Derive the operations

The [handwritten construction](Wire.cod) fixes the calls selected
in the production interpretation. Each method has one prepared body.
The two borrowed inputs come from one revision. The caller keeps
the point and scalar loans live. This probe exercises those loan roles
with native buffers. It does not implement a general owner checker.

1. [try_locate_line](../../../bundled/pcl/IndexedSource.cod#L20-L33)
   rejects bad offsets and empty or unanchored tables before the call.
   It reads the written line to decide whether to inspect a next start.
   A bad next start returns false after the point writes. The two
   successful branches write `past` independently.
2. [locate_source_position](../../../bundled/pcl/SourceStorage.cod#L23-L40)
   checks the offset and searches for the last start at or before it.
   Both back edges go to the same loop test. Each subscript uses its
   saved unsigned index and the table's logical count. Each iteration
   advances one endpoint, so the divisor is nonzero and the midpoint
   calculation stays in range.
3. [source_position](../../../bundled/pcl/SourceStorage.cod#L9-L12)
   receives the saved index, selected start and offset. Its two
   results feed separate named receipts. The two point transfers
   run in source order after receipt.
4. [byte_distance](../../../bundled/bytes/Storage.cod#L15-L18)
   asserts that its endpoints are ordered before delivering a length.
   The column calculation uses that length.
5. The selected [offset subtraction](../../../bundled/bytes/Storage.cod#L25-L28)
   calls the same distance method from zero to the next start.
   It checks the requested length before subtracting. The earlier
   `offset < next` establishes that a one-byte step is possible here.

See CoD v0.11.0 [Moving between endpoints](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Bytes.md#moving-between-endpoints),
[Bounds and indexed destinations](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Collections.md#bounds-and-indexed-destinations)
and [Receiving destinations and overlap](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#receiving-destinations-and-overlap).
In this handler-free probe the private sinks observe the stores
and terminate with 86 for an assertion or 87 for a bad index.
Neither returns a Boolean. Catching, propagation through other
frames and general cleanup remain open.

### Change one decision

In a disposable copy change only the indicated links or operation in
[Wire.cod](Wire.cod) and repeat the isolated emission and link with
one requested offset. On [2474bea2](https://github.com/e-wrks/cod/tree/2474bea25db3386b2ec1e0d8dcb39c356649890a)
these changes gave the same observations at both optimization levels.

| Edit | Input and observation |
| --- | --- |
| For `next_index` only, read `column` instead of `line` | At 9 the index is 3 with count 3. Status 87, point 2:3, past 103. The IR changed one field ordinal. |
| Exchange the formal links on `pass_start` and `pass_at` | At 9, status 86 before either point write. At 7, equal offsets still give true and 2:1. |
| Exchange the two operands of the subtraction prerequisite | At 9, status 86 **after** the point became 2:3. Past remains 103. |
| Change `compare_start` from `AtMost` to `Below` | Byte 9 still succeeds. At 7 the point becomes 1:8 and the following line check returns false, with past 103. |

Repair restored identical LLVM IR. A separate manual change to prepare
the two offsets in the opposite order with their correct formal links
also preserved the IR. This tests the authored derivation. Reading
and binding the changed pcl call in B₀ is still required.

## Count the construction work

At [2474bea2](https://github.com/e-wrks/cod/tree/2474bea25db3386b2ec1e0d8dcb39c356649890a)
on x86-64 Linux, the verified Lean 4.37.1 seed `aa86d1ce` opened all
14 staged CoD files. The isolated tree contained no production reader,
pcl, generated implementation or copy of their sources.

| Inputs | What they contribute |
| --- | --- |
| Three files here | [Entry](./__main__.cod), [construction](Wire.cod) and [publication](Publish.cod) |
| Seven [Core](../../../compiler/core) files | Namespace, values, prepared operations, places, sequences, emission and the earlier request types |
| Four bundled files | `os` and `cod/operators` entries, `bytes` entry and `bytes/Storage.cod` |

**Where does byte_distance run?** The older MCJIT
[`bind_call`](../../../compiler/core/Emission.cod) receives `Bytes`
and uses the same private `NativeModule` installation. Splitting it
out by exporting the handle stopped at the declaration with
`expected a private handle type` and zero C. Changing the defining
file of the byte types would conflict with CoD v0.11.0
[Bytes](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Bytes.md).
The construction cost includes the shared import.

The 299,357 bytes of generated C included four definitions from
`Storage.cod`. Only the other three referenced its `byte_distance`.
Clang `-O0` omitted all four unused inline functions. Changing the
imported distance assertion to `assert false` in a disposable build
changed the C but left the emitted 6,847 bytes of LLVM IR identical.
The linked program executes the two calls to the distance body
[authored in G₀](Wire.cod#L12-L45).

| Work | Measured scope |
| --- | --- |
| Hand wiring | 713 lines, 45,481 bytes, 350 explicit allocations (349 named and the returned program) and 146 later link assignments in `Wire.cod`. These include 5 methods, 25 blocks, 78 instructions and 106 operands. |
| Reusable changes | [Core](../../../compiler/core/Prepared.cod) and [emission](../../../compiler/core/Emission.cod) keep the selected point field and distinguish a writable offset from a local index. The [LLVM leaf](../../../compiler/core/LLVM.c) loads through the selected field and stores through the live scalar loan. |
| Local experiment | 17 CoD lines for entry and publication. The [adapter](Entry.c), 45 C lines, packs counted inputs and publishes IR. The [observer](Caller.c), 57 C lines, owns the buffers and failure sinks. |

### Local timings

Each row covers process launch through exit, with other builds
running. These medians exclude staging, tracing and the separate
coverage run. I used a monotonic clock and LLVM and Clang 19.1.7.
Each construction launch includes allocation, wiring, emission,
verification, capture of the complete IR and disposal.

| Operation | Runs | Median |
| --- | ---: | ---: |
| Translate the isolated sources on the fixed seed and capture C | 5 | 47.1 ms |
| Compile and link the construction host at `-O0` | 3 | 868 ms |
| Launch the construction host and capture LLVM IR | 21 | 14.2 ms |
| Link the component and observer at `-O2` | 5 | 120 ms |
| Supply the damaged fixture and observe one result | 21 | 0.53 ms |
| Supply it once and observe 10,000 results in one process | 11 | 2.91 ms |

The last two rows include parsing the probe input and printing the
observations. No row measures reading a project with B₀.

### What still has to emit G₁?

The construction host runs [emit](../../../compiler/core/Emission.cod)
on this component. It acquires a module, declares method signatures,
reserves blocks, looks up prepared operands, emits instructions and
transfers, selects the entry and publishes through LLVM. Per-emission
positions and native handles live outside the graph. A separate
`gcc -O0 --coverage` replay entered 72 of 108 generated `callN`
functions and 38 `cod_native_ir_*` leaves including publication.
Those numbers count executed functions on one input, including the
construction program. They cannot bound the full compiler.

The [adapter](Entry.c) verifies before publication. In disposable
instrumented hosts, a field ordinal of 4,294,967,296 failed before
narrowing or publishing. Injecting a checked I/O departure at the
scalar store leaf returned 74 with no IR. Writing to `/dev/full`
returned 74. Each run, including success, disposed the module once.
A signal can terminate the process. Never use output from a failed run.

The five emitted methods have no LLVM dependencies. They perform
a lookup inside a reader. G₀ still owes that reader's actual input
operations, indexing, parsing, finding retention and rendering.
It also owes world formation, selection, preparation and graph
construction for the input program. **The emitter's own reachable
logic must also be in G₀** so a standalone B₀ can invoke it on G₁
with fresh state. The linked probe performs none of that second
emission. The earlier [37:72 cold rebuild failure](../../../design/CorePilot.md#why-does-the-reader-need-this-call)
still applies to the old entries.
