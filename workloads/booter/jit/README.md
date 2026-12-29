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
