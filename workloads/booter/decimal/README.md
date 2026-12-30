# Render a position in the caller's builder

The [diagnostic caller](../../../bundled/pcl/Diagnostics.cod#L212-L222)
already has a builder and a point when it calls
[render_position](../../../bundled/pcl/Diagnostics.cod#L205-L210).
A prefix such as `file.cod:` must still be there when the line number
forces the backing to move. A failed append must stop later effects.
With room for just nine more bytes, rendering the largest UInt64 line
leaves `file.cod:184467440`. The next attempted byte is 55, the digit 7.

This [component of G₀](../../../design/CorePilot.md#what-should-the-authored-graph-look-like)
wires three actual methods by hand. It takes a supplied point. The [connected prefix](../header/README.md)
adds the [preceding lookup](../line/README.md), header and visible
excerpt through its newline.
The executable exercises this one component. A standalone booter still
needs the reader, lowering and its own emission logic.

## Run the component

Use the [LLVM 23.1.7 provider environment](../../README.md#run-all-seven-llvm-providers)
for `LLVM_CONFIG` and `LD_LIBRARY_PATH`.

Use the [built seed](../../../design/Bootstrap.md), LLVM development
tools and matching Clang on x86-64 Linux. From the repository root run

```sh
seed="$PWD/.lake/build/bin/cod-lean"
python3 workloads/booter/decimal/check.py "$seed"
```

Set `LLVM_CONFIG` to the installed executable. The [shared runner](../isolated.py)
stages only the requested component, seven Core sources and four bundled
sources. It translates the host, compiles and runs it in a fresh directory
and captures verified textual LLVM IR. The [observer check](check.py)
compares Clang's signature with the emitted one before linking at
`-O0` and `-O2`. Use `--translate` to capture just the host C and
`--unit path/to/host.c` to check that saved translation. Regenerate the
unit after any input change. A failed command invalidates all its output.

To remove the production reader, pcl and the observer from the construction
directory altogether, run the following in Bash with an absolute seed path.
The probe takes line, column, builder offset, capacity limit in bytes and
a nonempty whitespace-free prefix. It writes the retained builder to
standard output and the observations to standard error.

```sh
(
    set -eu
    tmp=$(mktemp -d)
    trap 'rm -r -- "$tmp"' EXIT
    git archive 816037b3 -- compiler/core/{__modu__,Values,Prepared,Places,Sequence,Emission,Requests}.cod \
        compiler/core/LLVM.c bundled/os/__modu__.cod bundled/cod/operators/__modu__.cod \
        bundled/bytes/{__modu__,Storage}.cod workloads/booter/{isolated.py,PublishIR.h} \
        workloads/booter/decimal/{__main__.cod,Publish.cod,Wire.cod,Entry.c,check.py} >"$tmp/in.tar"
    tar -xf "$tmp/in.tar" -C "$tmp"
    (cd "$tmp" && python3 workloads/booter/decimal/check.py "$seed" --ir >position.ll)
    tools=$("$LLVM_CONFIG" --bindir)
    "$tools/opt" -passes=verify -disable-output "$tmp/position.ll"
    "$tools/clang" -std=c11 -O2 workloads/booter/decimal/Caller.c "$tmp/position.ll" -o "$tmp/probe"
    printf '37 97 8 128 file.cod:\n' | "$tmp/probe"
    printf '\n'
    status=0
    printf '18446744073709551615 37 24 18 file.cod:\n' | "$tmp/probe" || status=$?
    test "$status" = 88
    printf '\n'
)
```

## Trace the three methods

1. [The construction](Wire.cod) selects the actual line field of the
   readonly point, calls the decimal routine, calls the selected append
   with the image colon, then reads the column and calls the same routine.
   The two loads have different field identities and the same scalar type.
2. [append_decimal](../../../bundled/pcl/Diagnostics.cod#L25-L29)
   first renders the quotient recursively when the value is at least
   ten. Each activation retains its original number for the remainder.
   The last digit selects the half-open slice from that remainder through
   the next byte of `0123456789`.
3. [StringBuilder.append](../../../bundled/string/Builder.cod#L11-L14)
   receives the builder and a readonly String. This selected method calls
   the privileged storage operation. On refusal the prepared branch
   leaves through the failure sink before any following append.

See CoD v0.11.0 [Immutable text](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/String.md#immutable-text),
[Building and rendering](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/String.md#building-and-rendering)
and [Intrinsic dependencies](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#intrinsic-dependencies).

**Where the bytes live.** Two counted byte arrays in the construction
region supply the image payloads. The [emitter](../../../compiler/core/Emission.cod)
checks each literal's identity and accepts up to 256 ASCII bytes, including
zero. The [LLVM leaf](../../../compiler/core/LLVM.c) copies these bytes into
private constants. No address into the construction region survives.
Only these static inputs are admitted for slicing. Every boundary in this
limited alphabet is a UTF-8 boundary. The emitted branches require
`first <= past <= size` before copying. The activation provides explicit
lexical storage for the counted String, with a header at offset 8 and
the bytes immediately after the length. The synchronous call finishes
while the loan is live. This bounded stack allocation has no separately
fallible heap request. Stack exhaustion is outside the probe.

**Where the builder lives.** The [entry](Entry.c) packs the caller's
owner and nonzero offset. The [storage leaf](../Builder.h) resolves the
builder in the current backing on each call. Its record contains a size,
capacity and data offset. On growth it allocates new backing while the
previous one is live, copies the record and prior bytes, replaces the
backing, then uses the saved offsets for both writes. The immutable
piece has its own stable owner. The controlled capacity refusal happens
before committing any bytes of that append. Both completion and the
handler-free failure sinks observe the prefix and free the current
backing once. Status 88 is local to the storage comparison, 87 to
invalid bounds. These observations establish no general exception,
allocator or runtime ABI.

## Change one edge

At [816037b3](https://github.com/e-wrks/cod/tree/816037b3e01e5de3369851fd1343ba5b0df9e1c4)
the following disposable edits ran separately at both optimization levels.
Recreate them in `Wire.cod` and use `--ir` in that edited checkout.

| Edit | Observation |
| --- | --- |
| Change the threshold comparison from `AtMost` to `Below` | 37:97 survives. 10:100 becomes 0:00 and 2:10 becomes 2:0. |
| Supply `ten` instead of `one` to `step` | 2:10 fails on 12 against 10 before any append. For 0:2 the whole digit table and colon survive the following failure. |
| Set the fourth image byte to zero | 37:93 appends the five bytes `00 37 3a 39 00` in hex. |
| Give the storage operation its receiver in place of the piece | Both loans have the same LLVM shape. Core rejects the input role before publication. |
| Set that image byte to 128 | The bounded emitter refuses the image. Restoring the original produces byte-identical IR. |

With prefix `界:`, a separate observer checked 25 pairs including
powers of ten at every capacity from the initial size through the full
output, plus 125 other UInt64 pairs with enough space. Per level it
observed 150 completions and 480 refusals. Each refusal preserved the
expected prefix and stopped at the expected next byte. With both fields
at the maximum, offset 32 and limit 128, all 41 appends succeeded
across four moves. The [Lean comparison](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#what-survives-a-refused-digit)
checks whole-append refusals on its independent native graph.

For a separate direct control I exposed the production rendering call
in a disposable copy of Diagnostics.cod at
[2474bea2](https://github.com/e-wrks/cod/tree/2474bea25db3386b2ec1e0d8dcb39c356649890a).
A seeded caller appended `file.cod:`, supplied a fresh point and
compared the resulting length and every byte on the five pairs in
the runner. Both optimization levels passed. In a second build I
made the generated C growth path return false when the existing size
was 18 and recorded the old bytes there. Both levels printed the same
prefix through 184467440 and reported growth failure at
`Builder.cod:13:5`. This separate control reads pcl and uses the
seed runtime. It supplies no part of the isolated program.

## Count the work

At that revision, Lean 4.37.1 seed `aa86d1ce` opened 14 CoD files
in the isolated build, with the same [shared bytes dependency](../line/README.md#count-the-construction-work).
The three files here replace the three line files. The new literal
payloads also depend directly on Bytes. The host C was 210,806 bytes.
The verified LLVM IR was 3,344 bytes. Neither the seed nor the host
opened a production reader or pcl file.

- The 204 lines of [hand wiring](Wire.cod) occupy 12,703 bytes.
  There are 95 allocations including both byte arrays and the returned
  program, 40 later field links and nine element writes. They include
  three methods, seven blocks, 17 instructions and 25 operands.
- Reusable changes include [typed literal and storage operations](../../../compiler/core/Prepared.cod),
  remainder, readonly point loads and the shared bounds departure.
  The 19-line [adapter](Entry.c) and the original 85-line
  [observer and bounded storage](https://github.com/e-wrks/cod/blob/816037b3e01e5de3369851fd1343ba5b0df9e1c4/workloads/booter/decimal/Caller.c)
  served the linked comparison. The [observer](Caller.c) now shares
  its [storage implementation](../Builder.h) with the prefix.
- The direct CoD spelling `data Literal { text:String, }` stopped
  `aa86d1ce` on `String` with `expected a declared type` and zero C,
  even with a same-owner copy made for the initializer. A UInt64 control
  passed. This direct [stored field](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#stored-fields)
  remains a seed gap. The image experiment starts with already encoded bytes.

Local medians on x86-64 Linux with LLVM and Clang 19.1.7 during
concurrent verification follow. Each row times process launch through
exit with a monotonic clock. Staging and tracing are excluded.

| Work | Runs | Median |
| --- | ---: | ---: |
| Translate the isolated inputs and capture C | 5 | 30.5 ms |
| Compile and link the construction host at `-O0` | 3 | 679 ms |
| Construct, emit, verify, capture IR and dispose | 21 | 13.4 ms |
| Link the probe at `-O2` | 5 | 114 ms |
| Supply 37:97 and capture both streams | 21 | 0.55 ms |

A separate instrumented host timed only the call to `build()` in
[publication](Publish.cod) with a monotonic clock, from immediately
before the call through its successful return, before scratch numbering.
The median of 51 launches was 14.5 µs. The frame's used extent was
1,728 bytes after construction. That excludes emission, LLVM storage
and final disposal. All 51 emitted units matched the original IR.
