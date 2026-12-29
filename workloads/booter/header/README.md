# Follow a diagnostic to the custom or expected list

[render_diagnostic](../../../bundled/pcl/Diagnostics.cod#L212-L239)
gets a finding, the bytes and line starts of its revision, and a live
builder. In the [22-byte report](../../render/Report.cod#L56-L67) a
finding at 11 covers three unexpected bytes. The first call to
`append_visible_bytes` needs the entire second line, **[2,21)**.
Passing [2,14) prints the same position and header but loses seven bytes
of the excerpt.

This [G₀ component](../../../design/CorePilot.md#derive-the-next-rendering-call)
combines the lookup, position and excerpt in one [handwritten graph](Wire.cod).
Next the graph checks the custom link. If absent, the ordinary report
may traverse **[11,14)** with a fresh cursor. The [observer](Caller.c)
records the builder and readonly object received by `render_custom` or
`render_expected` and ends the process there. Earlier normal false
gets its own `false` observation. Neither list body nor a successful
diagnostic return is included.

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
    git archive 7a61a7ab -- compiler/core/{__modu__,Values,Prepared,Places,Sequence,Emission,Requests}.cod \
        compiler/core/LLVM.c bundled/os/__modu__.cod bundled/cod/operators/__modu__.cod \
        bundled/bytes/{__modu__,Storage}.cod workloads/booter/{isolated.py,PublishIR.h} \
        workloads/booter/header/{__main__.cod,Publish.cod,Wire.cod,Entry.c,check.py} >"$tmp/in.tar"
    tar -xf "$tmp/in.tar" -C "$tmp"
    (cd "$tmp" && python3 workloads/booter/header/check.py "$seed" --ir >report.ll)
    tools=$("$LLVM_CONFIG" --bindir)
    "$tools/opt" -passes=verify -disable-output "$tmp/report.ll"
    "$tools/clang" -std=c11 -O2 workloads/booter/header/Caller.c "$tmp/report.ll" -o "$tmp/probe"
    printf '18 3 9 10 24 128 4 0 7 18\n# 界\r\nval x <- 3\n界:' | "$tmp/probe" --bytes --expected
)
```

The first row gives byte size, start count, offset, unexpected end,
builder offset, byte limit, prefix size and the starts. Supply the
source bytes and prefix immediately after the newline. This visit
appends `2:3: error\n  val x <- 3\n  unexpected "l"\n` after `界:`.
Standard output is the exact builder content. Standard error records
validation attempts, the `expected` entry, calls and moves.

Use `--bytes` or `--end` for the two unexpected tags. Omitting both
supplies NoUnexpected. Independently add `--custom` or `--expected`
or both for non-null links to distinct live objects. The caller
supplies matching buffers except for deliberate miss controls.

## Which writes survive?

[The prefix](Wire.cod#L905-L1232) lays out all five fields of
[Diagnostic](../../../bundled/pcl/DiagnosticStorage.cod#L22-L29) in
declaration order. Execution reads `unexpected_past` before `offset`.
It reads `custom` after the excerpt LF and checks the tag only when
that link is absent. The probe stops before `render_expected` reads
the expected link. The issue and the two optional targets share one
fixture owner. The builder and the readonly source and starts remain
separate. Addresses are stable for the synchronous visit and never
enter G₀. The private packing establishes no production layout.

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
5. The [loop](Wire.cod#L1799-L2233) visits every index but processes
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
| [11,14), starts 0/2/22 | True, 2:10 and end 21 | 56 bytes through LF, 82 with `--bytes` |
| EOF at 22 | True, 3:1 and end 22 | Header, empty excerpt and newline |
| Empty input, start 0 | True, 1:1 and end 0 | Header, empty excerpt and newline |
| [11,14), prefix `界:`, limit 7 | True, 2:10 and end 21 | Status 88, `界:2:1` retained |

## Which object reaches the next call?

At [7a61a7ab](https://github.com/e-wrks/cod/tree/7a61a7abc30a293cd544acd63008346e457f3033)
the [continuation](Wire.cod#L2234-L2485) follows the selected fields.
Both list links occupy pointers. Only the untagged node link can
supply the custom head. On the other route the second formal receives
the **whole issue** even if its expected link is absent. The private
[adapter](Entry.c) expands the actual arguments at each stopping entry.
The caller checks the builder owner and slot and reports which object
arrived, by identity.

| Visit with an empty builder | Observed entry | Bytes |
| --- | --- | ---: |
| [11,14), `--bytes --expected` | Expected after the quoted range | 82 |
| Same with `--custom` | Custom immediately after the excerpt LF | 56 |
| [22,22), `--end --custom` | Custom with no ordinary EOF line | 14 |
| [22,22), `--end` | Expected after the ordinary EOF line | 40 |

On the [detail report](../../render/Report.cod#L21-L32) the second call
uses the original unexpected span. The 14-byte opening, ten bytes
of escapes and two-byte closing append add 26 bytes. Give `range_begin`
the earlier `excerpt_end` to get empty quotes and 72 bytes. Change only
`range_until` instead to get 104 bytes. Both edits have valid offset
roles. At capacity 79 the intact report ends in `\xF`. At 80 or 81 it
ends in `\xFF` without the closing quote. No list entry runs on refusal.

In a separate direct production control at 84de7627, calling
`unexpected_at` after the custom failure retained the message.
Clearing it with `unexpected_failure` gave two ordinary EOF lines.
The full builder grew from 314 to 329 bytes. The isolated probe
receives populated fields and performs neither update.

### What makes the custom loan valid?

CoD v0.11.0 [stored fields](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#stored-fields),
[case heads](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control)
and [typed enums](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#typed-enum-domains)
govern the source. Three bounded checks support this call.

1. The [field list](../../../compiler/core/Prepared.cod) keeps declaration
   identity, ordinal and result role. Each role has one selected layout
   in a program. The emitter currently admits one general readonly
   record alongside the existing fixed shapes. It checks every ordinal
   before using the LLVM type. A foreign field with identical position
   and role, the expected link in place of custom, and a repeated
   ordinal all stopped before publication.
2. The refinement has exactly one incoming edge, the direct true arm
   of a branch on presence of the same saved link. A different flag,
   a false edge or a second predecessor failed. This local check scans
   the method's exits and testing block at the refinement. General
   dominance analysis remains open.
3. Each formal or instruction result must have a unique place.
   At eb77eb69 adding a second producer of `has_custom` after the
   presence test emitted an unconditional true branch. Inspection
   stopped before running that IR. [Numbering](../../../compiler/core/Places.cod)
   now refuses redefinition, including the tested link between the
   test and the reborrow. A second definition before the test or
   after the reborrow and a repeated formal also produced zero IR.
   Reads, stores and back edges reuse their selected slots.
   The unedited graph emitted byte-identical IR before and after.

At each optimization level both copies matched a separate byte
scan across 1,606 cases, including 1,294 capacity refusals. This covers
all 276 spans of the report and all byte limits at three visits with
twelve combinations of tag and link presence. The [Lean check](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#which-message-follows-the-excerpt)
uses its own graph and supplied inputs.

## Which bytes are tried?

At [49092cf4](https://github.com/e-wrks/cod/tree/49092cf46517b42850bdcb0a31f8a31737f3c74d)
the empty detail builder received the following text through LF.
This prefix still precedes both branches. The second line starts with two spaces.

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

| Component | First excerpt entry at 84de7627 | LF at 49092cf4 | List entries at 7a61a7ab |
| --- | ---: | ---: | ---: |
| Handwritten construction lines | 1,214 | 2,225 | 2,485 |
| Construction bytes | 75,029 | 137,491 | 152,958 |
| Explicit allocations including the program | 559 | 1,013 | 1,111 |
| Later field links | 238 | 486 | 538 |
| Separate payload byte writes | 16 | 36 | 69 |
| Instructions / operands | 121 / 165 | 224 / 287 | 244 / 312 |
| Construction host C bytes | 426,554 | 645,850 | 716,425 |
| Emitted LLVM IR bytes | 12,589 | 22,244 | 24,631 |

The 16 methods include the five lookups and three position methods
once, the diagnostic prefix, two escapes, width, checked addition,
excerpt traversal and two stopping entries. [Line](../line/README.md)
and [decimal](../decimal/README.md) remain separate controls.
Hand wiring belongs to G₀. Field lists, presence, refinement and
unique numbering are reusable. The adapter, storage and fixture
are comparison costs.

During other verification on x86-64 Linux with LLVM and Clang 19.1.7,
five isolated translations took a median 107 ms. Three host links
at `-O0` took 1,141 ms, 21 host runs 14.9 ms, five probe links
at `-O2` 162 ms and 21 supplied byte-9 visits without a tag 0.70 ms.
Each interval runs from launch through exit, including output capture
and excluding staging and tracing. The host run includes verification
and disposal. A separate monotonic timer around `build()` before
numbering and emission gave a median 151 µs over 51 launches, with
20,504 bytes used in the construction frame. All 51 emitted units matched.
[Earlier timings](https://github.com/e-wrks/cod/blob/9fb5f691b61b8cf7a23c542c4023daf25ce48397/workloads/booter/header/README.md#count-the-work)
cover less work.

The numbering fix scans already assigned values on insertion.
On the same 247-value graph, alternating 51 launches per build,
a monotonic clock from just before `signatures` through completion
of `bodies` gave medians of 520 µs at eb77eb69 and 929 µs at
7a61a7ab. Both used `-O0`, excluding session setup, publication
and disposal. All 102 units matched. The linear scan per insertion
is quadratic in total. Revisit indexing in production scratch when
larger programs make this cost significant.

The linked component receives the finding, source and line starts.
Acquiring the revision, building its index, reading and retaining the
finding, completing the report, lowering and B₀'s own emitter remain
open. The [original shared-reader rebuild](../../../design/CorePilot.md#why-does-the-reader-need-this-call)
still stops at 37:72 after the mixed supplier edit.
