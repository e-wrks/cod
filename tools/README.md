# Shared C and C++ tools

Use [tools/llvm](llvm) for C and C++ package providers and for the
C++ emitted by the CoD seed translator. The supported configuration here
is conda-forge linux-64 with the [approved LLVM and Clang 23.1.7](../design/Building.md#llvm-version-policy).
Upgrades require explicit human confirmation.

## Set up the two languages

Choose fresh prefixes outside the checkout. The second install adds
development headers without modifying an existing LLVM environment.
If the matching headers are installed in the first prefix, leave
`LLVM_DEVEL` unset.

```sh
prefix="$HOME/.local/cod-llvm-23.1.7"
micromamba create --no-rc -y -p "$prefix" --override-channels -c conda-forge \
  llvmdev=23.1.7 llvm-tools=23.1.7 libllvm23=23.1.7 clang=23.1.7 clang-23=23.1.7 \
  binutils=2.46.1 sysroot_linux-64=2.39 libgcc-devel_linux-64=16.2.0 \
  libgcc=16.2.0 libstdcxx=16.2.0
micromamba create --no-rc -y -p "$prefix-devel" --override-channels -c conda-forge \
  libstdcxx-devel_linux-64=16.2.0=h86e191b_110 sysroot_linux-64=2.39
export LLVM_CONFIG="$prefix/bin/llvm-config"
export LLVM_DEVEL="$prefix-devel"
python3 -EB workloads/native-cxx/check.py
```

Run the last three lines in a fresh shell with `prefix` set to the
installed absolute path. Compile C with `tools/llvm cc -std=c11` and C++
with `tools/llvm c++ -std=c++20`. Pass normal compiler options and files
after the language. Use `tools/llvm c++` to link a program containing C++
objects. Keep the prefix available at runtime. The driver embeds its
library directory for this local build. The host supplies the Linux
loader and glibc. Deployment on another machine needs its own runtime
check.

## Link a production program

`tools/llvm host-cc` emits the checked C driver and default arguments
as NUL-separated strings. The [command build](../translator/units.py)
embeds that argv prefix in the [host provider](../compiler/HostPosix.c)
and uses the pinned `llvm-config` for the LLVM C headers and libraries.
Keep the same absolute installation at runtime. The compiler spawns
that driver directly with an empty environment, `-O1 -pthread`, the
verified bitcode, the target adapter object and a private output path. No compiler is selected from the
invoking user's PATH. See [the launch check](../design/Building.md#save-and-run-a-checked-exit).

The compiler and its output have different byte owners. The compiler
uses [regional loans](../translator/runtime/delivery.hpp). Each
generated program gets a [C11 adapter](../compiler/ImageAbi.c)
compiled together with the unchanged [standard error](../bundled/os/file/StandardErrorPosix.c)
and [input](../bundled/os/file/InputPosix.c) providers.
In that image, `input_bytes` checks immutable bytes against their extent.
For a writable loan, `output_bytes` checks the offset and count against the
current allocation, then resolves the address for the synchronous read.
Neither provider retains the address. See CoD v0.12.1
[Borrowed locations](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/NativeInterop.md#borrowed-locations)
and [Native handles](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/NativeInterop.md#native-handles).

The build writes the target object as a private byte initializer in
`image_object.inc`. The host provider carries it in the compiler image.
On a production build it stages `image.o` beside `module.bc`, closes
both before linking and removes both on departure. Launch requires no
access to the provider source or the generated tree. [CoD emission](../compiler/Build.cod)
alone decides when to call its leaves.

## Exercise the C boundary

The [C client](../workloads/native-cxx/client.c) and
[C++ provider](../workloads/native-cxx/provider.cc) compile separately.
The provider exports a C function. A bounds failure in the standard
library becomes status 19 with the caller's output intact. Keep C++
objects and exceptions inside the provider. See CoD v0.12.1
[Native C calls and handles](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/NativeInterop.md).

At [1543b0ef](https://github.com/e-wrks/cod/tree/1543b0ef87fd8b9afaaedb9e60d230fdb895eadb)
two clean archives passed the [check](../workloads/native-cxx/check.py).
The compiler subprocesses saw just the LLVM bin directory on PATH.
Both traces used the packaged Clang, Clang++ and ld. The client selected
42 and caught the translated failure. Dependency output identified the
C and C++ headers. The link used the packaged sysroot and GCC support
for startup and termination objects. With no environment overrides,
the loader found libstdc++.so.6 and libgcc_s.so.1 in the LLVM prefix.
This exercises the shared tools independently of production launch,
publication and the translator build.
