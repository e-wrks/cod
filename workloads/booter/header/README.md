# Render the diagnostic excerpt

[render_diagnostic](../../../bundled/pcl/Diagnostics.cod#L212-L223)
gets a finding, the bytes and line starts of its revision, and a live
builder. In the [22-byte report](../../render/Report.cod#L56-L67) a
finding at 11 covers three unexpected bytes. The first call to
`append_visible_bytes` needs the entire second line, **[2,21)**.
Passing [2,14) prints the same position and header but loses seven bytes
of the excerpt.

This [G₀ component](../../../design/CorePilot.md#derive-the-next-rendering-call)
combines the lookup, position and excerpt in one [handwritten graph](Wire.cod).
The [observer](Caller.c) ends the process after the newline in the caller.
The marker `boundary` and status zero record reaching that point. An
earlier normal false gets its own `false` observation. There is no
successful diagnostic return here. The custom and ordinary message
paths follow this cut in the production source.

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
final link adds the observer, [builder storage](../Builder.h) and
[UTF-8 storage operations](Span.h).

```sh
(
    set -eu
    tmp=$(mktemp -d)
    trap 'rm -r -- "$tmp"' EXIT
    git archive 49092cf4 -- compiler/core/{__modu__,Values,Prepared,Places,Sequence,Emission,Requests}.cod \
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
appends `2:3: error\n  val x <- 3\n` after `界:`.
Standard output is the exact builder content. Standard error records
validation attempts, the boundary, calls and moves. The caller supplies matching buffers,
with deliberately inconsistent tables only for the miss controls.

## Which writes survive?

[The prefix](Wire.cod#L904-L1222) reads a private projection of the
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
   first and past in that order. The [adapter](Entry.c) packs the
   incoming loans at the private C boundary. All rendering decisions
   stay inside the emitted methods.
5. The [loop](Wire.cod#L1789-L2225) visits every index but processes
   a byte only when its index reaches the cursor. A successful span
   advances the cursor by its width. After a rejected encoding, escape
   one byte and advance by one. Only normal completion returns to the
   caller's newline append.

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
| [11,14), starts 0/2/22 | True, 2:10 and end 21 | 56 new bytes through the newline |
| EOF at 22 | True, 3:1 and end 22 | Header, empty excerpt and newline |
| Empty input, start 0 | True, 1:1 and end 0 | Header, empty excerpt and newline |
| [11,14), prefix `界:`, limit 7 | True, 2:10 and end 21 | Status 88, `界:2:1` retained |

## Which bytes are tried?

At [49092cf4](https://github.com/e-wrks/cod/tree/49092cf46517b42850bdcb0a31f8a31737f3c74d)
the empty detail builder receives exactly the following text, including
a final LF. The second line starts with two spaces.

~~~text
2:10: error
  界🚀AB\t\x00\xFF\xC2\x80\\\"\xE2\x82\r
~~~

The [source rule](../../../bundled/pcl/Diagnostics.cod#L31-L74) determines
the width and short circuits before the intrinsic. The graph calls
[byte_distance and offset addition](../../../bundled/bytes/Storage.cod#L15-L23)
for the remaining length and new offsets. Each byte load has its own
source bound. The C2 lookahead also needs two bytes **inside the excerpt**
before testing either bound of the control range.

| Input in the report | Operation |
| --- | --- |
| [2,5), [5,9), [9,10), [10,11) | Four successful validations and writes, including two multibyte characters |
| [11,14) | Tab, NUL and FF take escape paths |
| [14,16) | C2 80 encodes a control. Both bytes are escaped without validation |
| [16,18) | Backslash and double quote take short escapes |
| [18,21) | E2 82 CR fits exactly. Validation fails. Escape E2, then visit 82 and CR separately |

The [emitter](../../../compiler/core/Emission.cod) takes the four prepared
operands of `TryAppendSpan` once. For this synchronous call the counted
source stays live and separate from the builder. The validation and
conditional append use the same backing, count and endpoints.
[Span.h](Span.h) tests the encoding and passes a valid range to storage
only on the graph's success path. The private storage can move the
builder's backing. It resolves the same owner and offset for every
write. Validation failure returns false without a write. Storage failure
after validation departs immediately. No fallback runs on that edge.

See CoD v0.11.0 [intrinsic dependencies](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#intrinsic-dependencies)
and [immutable text](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/String.md#immutable-text).
The particular intrinsic and its split follow the compiler's
[trusted translation](../../../Seed/Emit.lean#L519-L522). These are
implementation details. The capacity refusal exercises the private
sink, without establishing a general exception ABI.

| Detail limit | Last completed bytes | Refused operation |
| --- | --- | --- |
| 17 | Header and 界 | First byte F0 of the four-byte rocket. No partial character |
| 48 | `\xE` | Low digit 2 of the first malformed byte |
| 55 | `\r` | The caller's newline |
| 56 | Complete excerpt and LF | None, 32 whole writes |

The same limits retained the same prefixes in a separate run of the
[production report](../../render/Report.cod) with the direct seed at
84de7627. A disposable refusal at each of 28 successive append calls
after the position preserved all earlier bytes at `-O0` and `-O2`.

## Change one input

In a disposable checkout change one edge or literal in [Wire.cod](Wire.cod)
and repeat `--ir`. These observations use LLVM 19.1.7 at both optimization
levels.

- Send `if_copied.other` to `scan_advance`. The failed three-byte
  attempt skips all three escapes. The builder still gets the LF.
- Use `Below` instead of `AtMost` on `scan_fits`. Report still looks
  correct but skips the [18,21) validation. A single `?` at EOF
  becomes `\x3F`.
- Change `c2_two` to one. A disposable IR copy recorded indices just
  before the three byte load sites. For C2 followed by LF, both
  versions print `\xC2`. Only the edit reads the LF outside the excerpt.
  With C2 alone the edit fails at index 1 against count 1, status 87.
- Pass `visible_out` as the source of `span_bytes`. Both loans fit a
  pointer and a word. The logical role check fails before publication,
  leaving zero IR. Repair restores byte-identical IR.

A separate scan split the supplied bytes at LF, decoded each excerpt
with Python's UTF-8 decoder and preserved malformed bytes individually.
Both the original and snapshot copies matched 1,154 cases per level,
including 451 capacity refusals. This covers all 256 single bytes and
all 256 bytes after C2, empty input, adjacent LF, CRLF, the report,
and positions in the [damaged revision](../line/README.md#which-writes-survive).
Separately, 185,425 inputs to the private validator agreed with strict
decoding, including every one- and two-byte string.

The [earlier probe](https://github.com/e-wrks/cod/blob/2c889e1bc28defb9a103053c03ec40611a4ada81/workloads/booter/header/README.md#change-one-input)
observed the four arguments at the excerpt call. It also checked a
refused header before an invalid index and the opposite order of
observations with space for the header. Its observer is retired on this
path. The [Lean graph](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#does-the-caller-append-the-newline)
uses supplied primitive responses independently.

## Count the work

The fixed seed `aa86d1ce` opened 14 distinct CoD files with the same
[seven Core and four bundled dependencies](../line/README.md#count-the-construction-work)
and three local sources. The production reader and pcl were physically
absent.

| Component | Through excerpt entry at 84de7627 | Through LF at 49092cf4 |
| --- | ---: | ---: |
| Handwritten construction lines | 1,214 | 2,225 |
| Construction bytes | 75,029 | 137,491 |
| Explicit allocations including the program | 559 | 1,013 |
| Later field links | 238 | 486 |
| Separate payload byte writes | 16 | 36 |
| Instructions / operands | 121 / 165 | 224 / 287 |
| Construction host C bytes | 426,554 | 645,850 |
| Emitted LLVM IR bytes | 12,589 | 22,244 |

The 14 methods include the five lookup and three position methods once,
the diagnostic prefix, two escape methods, width, checked addition
and the excerpt traversal. [Line](../line/README.md) and
[decimal](../decimal/README.md) remain independent controls. The hand
wiring is specific to G₀. Reusable work includes checked byte loads,
byte operations, local offset stores and the UTF-8 span lowering.
The stop, private adapter, storage and fixture are comparison costs.

On x86-64 Linux during other verification, five isolated translations
took a median 99.7 ms. Three host links at `-O0` took 1,084 ms, 21 host
runs 15.0 ms, five probe links at `-O2` 153 ms and 21 supplied byte-9
visits 0.56 ms. Each interval runs from launch through exit, including
output capture and excluding staging and tracing. The host run includes
verification and disposal. A separate monotonic timer immediately
around `build()` before numbering and emission gave a median 149 µs
over 51 launches, with 18,664 bytes used in the construction frame.
All 51 emitted units matched.

The linked component receives the finding, source and line starts.
Acquiring the revision, building its index, reading and retaining the
finding, completing the report, lowering and B₀'s own emitter remain
open. The [original shared-reader rebuild](../../../design/CorePilot.md#why-does-the-reader-need-this-call)
still stops at 37:72 after the mixed supplier edit.
