# Project one byte offset through LLVM

The call to [named](../../../compiler/Spelling.cod) needs both
ends of a span. Can the emitter project either field without mistaking
a field ordinal for a value position? This workload exercises that
boundary before wiring [the translator itself](../../../design/CorePilot.md#start-inside-the-translator).

Use the [LLVM 23.1.7 provider environment](../../README.md#run-all-seven-llvm-providers)
for `LLVM_CONFIG` and `LD_LIBRARY_PATH`.

From a clean checkout with Lean 4.37.1, a C11 compiler and a matching
LLVM development installation and Clang, run

```sh
lake build
python3 workloads/booter/projection/check.py .lake/build/bin/cod-lean
```

Use the path to the installation's `llvm-config` or leave the variable
unset to find `llvm-config` on PATH. The driver uses Clang in the
reported binary directory. The exercised configuration is LLVM and
Clang 23.1.7 on x86-64 Linux. The output descriptor is a private
regular file. Only a successful run supplies bitcode to the linker.

[Emit.cod](Emit.cod) opens one session and chooses the parameter
order, both insertions and the field to extract. Its [counter](../../../compiler/core/Values.cod)
issues positions 0 and 1 for the two arguments, 2 for the zero pair,
3 and 4 for the updated aggregates and 5 for the result. Only at a C
call does a value number, parameter position or field index become a
plain UInt64. See [declarations and scalar results](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/NativeInterop.md#declarations-and-scalar-results)
and [native handles](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/NativeInterop.md#native-handles).

[LLVM.c](LLVM.c) supplies a private two-word function signature and
entry block. Each operation borrows the same live context. Only the
session holds LLVM references. Positions have meaning only within
that session. They carry no authority to identify an object in a
different session. This caller keeps them local and drops them on
departure. The provider grows its table before the fifth value.
It checks the aggregate kind and compares the full field index with
the field count before converting to the narrower LLVM index.

[check.py](check.py) runs the generated code with [Caller.c](Caller.c)
and inspects disposal in separate runs with [Observe.c](Observe.c).

- For (2, 13), changing only the projected field changes 13 to 2.
  The endpoints may also be equal. A past value of UInt64.max survives.
- Two successive sessions in one CoD process produce the same bytes as
  the two isolated runs. Each releases six initialized positions.
- Field 2, field 4294967296, projection on a scalar, reading an absent
  input and overwriting a position all fail before committing position
  5. Each releases five values, reports a native boundary error and
  emits no bytes. Deleting the return instead leaves six values and
  fails LLVM verification before the write.
- Where available, `/dev/full` fails the write after verification.
  The checked IOException path releases six values, returns 74 and
  skips the second session. Cleanup never retries the write.

The [milestone](../../positions/check.sh) compares both generated C
units even without LLVM. In that case it explicitly reports translation
only. If a configured tool fails or a detected installation is incomplete,
the check fails. This private provider has no public ABI. A linked
projection alone does not demonstrate a source translation by the booter.
