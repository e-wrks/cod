# Look up a label with MCJIT

Use the [same edited project](../labels/README.md#try-an-edit) on
x86-64 Linux with Lean 4.37.1, LLVM development tools and matching
Clang (tested on 19.1.7). From the root, run

```sh
export LLVM_CONFIG=llvm-config-19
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

## Where the decision happens

[Run.cod](Run.cod) reads the complete project. The [shared visitor](../labels/Select.cod)
selects the one supplier, signature and receipt in this trial and collects
the written labels. An entirely positional call skips graph construction,
LLVM emission and JIT execution. The host itself is still linked with LLVM.

With a label present, [Wire.cod](../word/Wire.cod) constructs the same
`choose` root as the interpreter. [Emission.cod](../../../compiler/core/Emission.cod)
lowers all three methods, including their actual argument links, in a
single session. The [private native adapter](Entry.c) packs ten scalar
arguments into the five pairs expected by the entry. The first is a pointer
and byte count, the second two byte offsets, the last three a pointer and
byte count each. The result is one 64-bit ordinal. Only the emitted
program compares spellings.

The actual labels and all three formals belong to **one immutable revision**.
The provider copies its counted bytes once during the loan. It checks
`first <= past <= size` separately for each name and each label. Three
counted views of that copy supply the names in declaration order. The
callee reads the label at the source offset and the candidate name from
its own start. This interface cannot take a name from a different file.
It trusts the prepared methods, including the length test before their
byte reads. LLVM verification alone cannot establish that property.

An ordinary miss returns 3. The CoD visitor rejects it with status 2 and
publishes no links. The visitor still decides positional binding, duplicate
occupation and omissions under CoD v0.11.0
[Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults).
The graph does not yet bind a whole call or translate the revised compiler.
This private invocation creates no public calling convention or saved graph.

## Who owns a failed build?

The session owns the builder, module and context through LLVM verification.
It drops the builder and hands the module to
[LLVMCreateJITCompilerForModule](https://github.com/llvm/llvm-project/blob/llvmorg-19.1.7/llvm/lib/ExecutionEngine/ExecutionEngineBindings.cpp#L134-L149)
at optimization level 1. In LLVM 19.1.7 the engine builder takes the
module even on failure. A successful engine lives until the same session
ends, including on an entry lookup failure. Disposal releases the engine
before the context and frees the copied bytes. The managed loan expires
when the copy returns. No native address belongs to the graph.

## Change the same program two ways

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

On the corrected pin both routes reuse the 269-line CoD visitor,
the graph and the position tables. The interpreted route adds 259
lines of CoD operations and a 59-line driver. The native route uses
the 333-line CoD emitter and 309 lines of private LLVM C shared with
the bitcode caller. Its extra workload code includes a 38-line CoD
driver, 113 lines of C for the local entry and session, and the 71-line
launcher. Neither entry yet closes the [cold build](../../../design/CorePilot.md#compare-cold-builds).
