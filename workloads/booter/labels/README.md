# Which formal receives each offset?

A call in [pcl](../../../bundled/pcl/SourceStorage.cod) can put two
`ByteOffset` values in the opposite order. Both still type check if
bound to the wrong parameters. This entry executes a hand-wired lookup
on the actual argument label and the three names of the chosen signature.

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

[Wire.cod](../word/Wire.cod) explicitly connects three calls to the
same `word` and its selected `named` method. Each call sees the same
source and label site and a different name loan. Success returns the
ordinal. Three misses return 3, outside the three valid positions.
The [CoD interpreter](../../../compiler/core/Interpret.cod) follows
these operations and branch links with separate registers for each
activation. Its input positions refer to the live source, span and
three counted strings for this call. [Position tables](../../../compiler/core/Places.cod)
are separate from graph data. The [LLVM probe](../word/README.md)
uses the same two spelling methods without the lookup entry.

[Select.cod](Select.cod), shared with the [native entry](../jit/README.md), still finds the fixed declaration, visits arguments
in written order, handles positional inputs, detects duplicate or missing
slots and links each actual to its selected formal. See CoD v0.11.0
[Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults).
The graph chooses the ordinal for each **written label**. This step
neither evaluates the operands nor runs the callee. Translating the
changed sources and rebuilding the reader with the same edit are
[separate obligations](../../../design/CorePilot.md#compare-cold-builds).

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
