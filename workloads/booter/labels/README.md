# Which formal receives each offset?

A call in [pcl](../../../bundled/pcl/SourceStorage.cod) can put two
`ByteOffset` values in the opposite order. Both still type check if
bound to the wrong parameters. The hand-wired graph binds all three arguments of the
selected signature in one call.

## Try an edit

From the repository root with Lean 4.37.1 and a C11 compiler, run

```sh
lake build
project=$(mktemp -d)
cp -R compiler bundled "$project/"
mkdir "$project/trial"
cp workloads/booter/lookup/Location.cod "$project/trial/"
workloads/booter/labels/run.sh .lake/build/bin/cod-lean "$project"
```

In the **copy** at `$project/bundled/pcl/SourceStorage.cod`, change
`source_position(low, lines[low], offset)` to

```cod
source_position(low, offset -> offset, lines[low] -> line_start)
```

Repeat the last command. Each invocation compiles the CoD entry into a
new temporary directory, links the file reader, runs in the target
project and removes the executable on exit. No LLVM tools are required.
Only the edited copy is input to the running reader. The clean tool
sources, including the original pcl, are input to Lean.

Expect three groups of five numbers, in written order. Each group
holds two byte offsets for the value, the selected zero-based position
and two byte offsets for the formal name. Ends are exclusive.

| Written value | Position | Formal name |
| --- | ---: | --- |
| `low` [1344,1347) | 0 | `line_index` [357,367) |
| `offset` [1349,1355) | 2 | `offset` [399,405) |
| `lines[low]` [1367,1377) | 1 | `line_start` [376,386) |

Change just the label `line_start` to `beginning`. Expect status 2
and no links. Rename that parameter and its use in the declaration too.
The same positions should return with new source offsets. Remove the
temporary project when finished. To exercise the edited and repaired
inputs together, run

```sh
python3 workloads/booter/labels/check.py .lake/build/bin/cod-lean
```

## Follow one label

[Run.cod](Run.cod) reads the complete [lookup caller](../lookup/Location.cod)
with `read_project`. The read owns the source bytes and syntax through
the last visit. This trial fixes the original files, module selections,
one three-argument signature and the one receipt in
`locate_source_position`. It accepts edits to the argument order,
labels and parameter spelling within that contract. There is no general
overload or body check. A failed project read returns 1, an unsupported
selection returns 2 and a checked I/O failure returns 74.

The interpreter and [MCJIT](../jit/README.md) use the same
[hand-wired graph](../word/Wire.cod). Its entry is `bind`.
[Select.cod](Select.cod) keeps the written argument count, even for
four arguments, and three views of the syntax. Each view has a real
value bit, a separate label bit and the label span. A default request
has no value. The visitor checks the supported signature and syntax
shapes, including three distinct required names.

1. The entry requires exactly three values. With no defaults, a request
   or a missing argument rejects the call.
2. Each `candidate` invocation returns its position for a positional
   input. For a label it invokes `choose`, which compares against the
   three actual formal names through `word` and `named`.
3. The graph checks the range of each returned position. After a
   displacement it requires every later argument to have a label.
   Three distinct positions in range fill all three required slots.
4. The success bit and three position fields come from the graph.
   On success the visitor follows the positions back to the real
   parameters and preserves the actual arguments in source order.
   All rejection edges share one result. Neither entry reads its
   positions as assignments.

This implements the positional and label rules for this one signature
under CoD v0.11.0 [Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults).

In [Requests.cod](../../../compiler/core/Requests.cod), each call to
`new_actual() where [N]` places a view in the caller's owner. The
next `const ref` starts a fresh binding. After the third allocation
`return make Invocation in N` uses all three. [Select.cod](Select.cod)
likewise places the inputs and result in the same read. These five
calls use the positional equivalent of `where [N -> N]` under
[Declaration and call clauses](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#declaration-and-call-clauses).
No separator or line break is required. In contrast,
`new_actual() where[i] <- value` starts a separate indexed destination.
The frontend reads both entries and their dependencies from source.

The read and its syntax stay alive until the last link is printed.
The default visitor stops here. The optional comparison below uses
the links to prepare the arguments and emit the callee.

## Which direction do the positions go?

For `source_position(lines[low] -> line_start, offset -> offset, low -> line_index)`,
the written values bind to positions **1, 2, 0**. A caller that prepares
the operands in that order must pass the prepared values **2, 0, 1** in
declaration order. Swapping just the two offsets cannot detect confusion
between a permutation and its inverse.

In `source_position(lines[low] -> line_start, low -> line_index, offset)`
all three positions would be distinct and the types would fit. The
positional last input is still illegal after the first displacement.
Writing `offset -> offset` repairs it. By contrast, an initial
`low -> line_index` keeps the ordinary positional path open.

## Which order does Core use?

There are two calls to distinguish. The edited pcl call is the
**input** to the binder. The binder itself also contains a call,
from `candidate` to `choose`. In [Wire.cod](../word/Wire.cod) its
five already prepared values occur in the order

```cod
choose(hay, key, y -> b, z -> c, x -> a)
```

The nodes record written positions 0 through 4. Their links point to
formals 0, 1, **3, 4, 2**. The callee takes the saved values at 0, 1,
**4, 2, 3**. The text loans stay live through this synchronous call.
No receiver or argument is evaluated again. See CoD v0.11.0
[Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults).

[Interpret.bind](../../../compiler/core/Interpret.cod) fills the new
activation. [Emission.arguments](../../../compiler/core/Emission.cod)
passes existing registers to LLVM. Both walk the written list and
declaration together **only to check their lengths and positions**.
[Places.argument_number](../../../compiler/core/Places.cod) uses the
current operand if it points to the requested formal. Otherwise it
searches the same call by formal identity. It checks the source shape
before supplying its register. This costs up to a scan per displaced
input. Ordinary in-order calls need no search or temporary map.

With finite lists of equal length and one formal link per operand,
finding every declared formal accounts for every operand. A duplicate,
absent or foreign link must leave a formal missing, even if its position
and shape agree. Other instructions still use positional inputs.

The original implementation stopped at `Places.cod:130:13` on this
cycle. In disposable edits both routes rejected all seven malformed
cases before publishing links. They included a fourth text input, a
missing operand, a null link, a duplicate link, a link to the caller's
own identically positioned text formal, and a repeated index in either
list. Exchanging only the links to b and c leaves a legal permutation.
It changed the mixed input's answer from 0/2/1 to 0/1/2. By contrast,
reordering the first three operands of the call from `word` to `named`
with their original formal links preserved all 60 report bytes.

## Run the prepared call

Use only the trusted project above. Keep the original compiler, libraries,
imports, declarations and bodies, with the one `source_position` call
and its two fresh value receivers as the edit sites. An extra call
clause or trailing supplier on that call rejects both modes. The surrounding
source and its interfaces are assumptions of this experiment. **Do not
run the resulting C on arbitrary input projects.** This is the earlier
[CoD-to-C lookup comparison](../README.md#earlier-comparisons), with a
binding plan from the graph. LLVM in the native entry compiles the
binder. Emitting the lookup target through shared LLVM and rebuilding
the host with the edited pcl are still open.

For either entry append `--emit` to the invocation with the project.
Without it the same invocation prints the retained links. The checks
build only the chosen entry and compare the result with an independent
walk over the sample bytes. For example, from the repository root
with the mixed edit still in the copy, use

```sh
(
    set -eu
    work=$(mktemp -d)
    trap 'rm -r -- "$work"' EXIT
    workloads/booter/labels/run.sh .lake/build/bin/cod-lean "$project" --emit >"$work/unit.c"
    cc -std=c11 -O2 -include workloads/booter/lookup/Boundary.h -include "$work/unit.c" \
       workloads/booter/lookup/Visit.c -o "$work/visit"
    printf '18 3\n0\n7\n18\n' | "$work/visit"
)
```

This small invocation supplies the already known index of the 18-byte
sample in [check.py](../lookup/check.py). The automated comparison gets
the index from the production reader. At byte 9 the tenth row must be
`2 3 2 4`. To use the [native entry](../jit/README.md), replace only
the line producing `unit.c` with

```sh
python3 workloads/booter/jit/run.py .lake/build/bin/cod-lean "$project" --emit >"$work/unit.c"
```

### From a plan to a receipt

1. One project read keeps the chosen declaration, the call, the written
   arguments and their formal parameters alive through emission. The
   selected family has one signature. A second candidate in the supplier
   is unsupported. No type of the first written argument selects this
   method. The comparison without a plan still takes the earlier
   positional route and refuses the mixed edit.
2. [Bound.cod](../lookup/Bound.cod) finds the gathered method by routine
   identity. For each link it checks the expression against its actual
   formal type and emits one temporary in written order. At the call
   each formal retrieves its temporary by parameter identity. For the
   cycle **1, 2, 0**, these are `prepared2, prepared0, prepared1`.
3. [Bodies.cod](../lookup/Bodies.cod) receives the single `Coordinates`
   result. An omitted source label selects the receiver's own name
   under CoD v0.11.0 [Receiving destinations and overlap](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#receiving-destinations-and-overlap).
   Reversing the receivers to `{ val byte_column <-, val line <- }`
   must still give **2 3 2 4**. Choosing by list position gave **3 2 4 2**.
4. [Translate.cod](../lookup/Translate.cod) stages the complete unit.
   A failed read or selection, rejected plan, or unsupported signature
   or body publishes no C. A checked output failure returns 74. Discard
   any bytes on failure. The example uses a fresh directory and stops
   before linking or launching if an earlier step failed.

The two checks separately exercise positional, mixed, three-cycle and
mixed with reversed receivers. Each compares all 4,206 spans, including
empty input, UTF-8 and EOF. A labelled spelling can still ask for the
wrong values. At offset 9 in the sample, the containing line starts at
7. In a disposable run the legal wrong labels and, separately, the
result-edge swap on the correct source both passed 9 before 7. Both
hit the original `byte_distance` assertion. Only the second fault
changed the plan for unchanged source. Neither established a column.

### Cost to a link-only caller

The optional comparison adds a dependency even without `--emit`.
At [a309a0f9](https://github.com/e-wrks/cod/tree/a309a0f973100319d550629b681f6d84f02fc68b),
both host builds opened **104** distinct CoD files, up from 96 at
[e2d09b1b](https://github.com/e-wrks/cod/tree/e2d09b1bc538e449a98135398602ac71de45d817).
The eight extra sources are the sink and seven lookup modules.
Neither entry builds the other. The checked comparison also builds the
old lookup driver for its independent sample indexes and positional
control. Ordinary launches skip that build.

| Default report | Generated C bytes | Seed | Link | Launch | Total |
| --- | ---: | ---: | ---: | ---: | ---: |
| Interpreter before | 3,251,587 | 461 | 2,117 | 832 | 3,410 |
| Interpreter with emission available | 3,389,059 | 476 | 2,279 | 844 | 3,598 |
| MCJIT before | 3,266,360 | 478 | 2,569 | 842 | 3,886 |
| MCJIT with emission available | 3,403,748 | 484 | 2,632 | 845 | 3,955 |

Times are rounded medians in milliseconds for three alternating pairs
per entry on the development host. Each interval used a monotonic clock
around one child, from creation through exit. Seed covers translation
with verified `aa86d1ce`, link includes compilation with matching
Clang 19.1.7 at `-O0`, and launch includes reading the mixed project
and writing the same 60 bytes. Total is the median of per-run sums.
These measurements exclude building Lean, preparing inputs and tracing.

A separate `strace -f -qq -s 2048 -e trace=openat` comparison on the new
pin used one tree for both roles. After editing pcl, each already built
entry with `--emit` read 80 CoD files, 79 shared with its build. Only
`trial/Location.cod` was unique to the target. Both emitted the same
1,861 bytes of C. Each attempt to build the host itself from that
edited tree stopped at **37:72** after 13 opens and produced no C.
Repair restored byte-identical host C and the original opened files.

## What does binding the whole call cost?

At [7f4623db](https://github.com/e-wrks/cod/tree/7f4623db92538c0b27637850a8fe3bb2d3858ca3)
the [construction program](../word/Wire.cod) has 349 explicit allocation
sites and 176 subsequent field assignments. One of two roots is built.
Adding `candidate` and `bind` to the spelling trial cost 194 sites and
106 assignments. Both entries use the same wiring.

In a disposable copy, exchanging just the last two fields of the
accepted result changed the mixed edit from **0/2/1** to **0/1/2** in
both entries. The written value spans stayed fixed. Writing
`low, offset -> line_start, lines[low] -> offset` instead gives **0/1/2**
on the intact graph. These labels really do request the wrong arithmetic.
Binding alone cannot establish the precondition of `byte_distance`.

The following are median elapsed times in **nanoseconds** for 11 pairs
of fresh processes on the development host, alternating which ran first.
Disposable probes used `CLOCK_MONOTONIC` in the generated host C and
the native adapter, with Clang 19.1.7 at `-O0` and the mixed edit above.
The uninstrumented C units matched the two generated at this pin.

| Interval | Interpreter | MCJIT |
| --- | ---: | ---: |
| Construct and prepare | 57,940 | 9,666,063 |
| First invocation | 760,981 | 350 |
| 1,000 additional invocations together | 801,021,585 | 46,468 |
| Finish and release | 742 | 131,268 |

Preparation starts just before `build(true)`. It ends at the interpreter
call operator or the first call through the native function pointer.
It includes numbering and input preparation, plus compilation and the
private revision copy for MCJIT. The next two intervals time those
calls with the same live inputs. The interpreter writes CoD results on
each call. The native entry reuses its buffers and transfers only the
last result back into CoD. The final interval ends as the enclosing
operation returns, including disposal. Each process reported the
expected 60 bytes. Host compilation, project reading, selection,
formatting and process startup are outside these intervals.

For one decision the interpreter avoided the native setup cost. The
repeated calls show what changes if the same prepared entry can be
reused. They do not measure a project making a thousand distinct calls.
Compile only the entry being tried. Neither path requires installing
a tool for future invocations.

## Cost of the first entry

On [83831e3d](https://github.com/e-wrks/cod/tree/83831e3d2c23f0b1b93b81e30f3181c624a037e0)
the shared spelling graph needed explicit caller placement on all 101
allocations. The new entry adds 54 allocation sites and 27 separate
field assignments. The two final program allocations are alternatives.
The interpreted path executes 154 allocations in the construction
program. The interpreter takes 259 lines, the fixed source visitor and
slot checks another 233. The interpreter is an experiment. Both entries
use the same formal identity checks and operand lookup in
[Places.cod](../../../compiler/core/Places.cod).

Median measurements from three fresh builds and invocations on the
development host during verification follow. Each build used the same
verified Lean seed (`aa86d1ce`) with no saved translation. Process wall
time came from a monotonic clock and peak resident size from Linux wait4.

| Operation | Time | Peak resident size |
| --- | ---: | ---: |
| Translate the interpreter and reader to 3,144,128 C bytes | 495 ms | 62,116 KiB |
| Compile and link at `-O0` | 6.58 s | 333,996 KiB |
| Launch, read and report the two-offset swap | 977 ms | 18,156 KiB |
| Launch on the positional control instead | 994 ms | 18,132 KiB |

The median total for the edited case was 8.04 s, excluding building
Lean itself and preparing the target project. Reading the full project
is included. These numbers do not isolate the cost of label comparison.

In a disposable tool checkout the launcher ran the edited target,
then a change from the past to the first projection in the graph, a
damaged construction source, and a repair. The two successful calls
reported the same 60 bytes. The faulty graph returned 2. Translation
of the damaged file stopped at 1:1. Neither failure produced any links.
No temporary executable remained after any run.

### Rebuild after changing the shared dependency

An independent trace on the same revision and seed used
`strace -f -s 2048 -qq -e trace=openat` to count distinct successfully
opened CoD files. With the tool and target in one disposable project,
translation opened 94 files (58 compiler, 33 bundled, 3 workload).
The earlier lookup translator also opened 94 files, with different
membership. The resulting interpreter at `-O0` read the same 80 files
before and after swapping the two labelled offsets. It shared 79 with
its build. Only `trial/Location.cod` was unique to the target.

That binary reported 0/2/1 on the edit. Rebuilding it from the edited
tree stopped at 37:72 after 11 opens and produced no C. Repair restored
the original 94 opens and byte-identical C. Processing the change with
an existing reader leaves the cold rebuild open.
