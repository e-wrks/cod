# How much compiler work can move past a fixed Lean seed?

[Assessment of all 19 specification areas](../../design/BooterAssessment.md) · [Current bootstrap](../../design/Bootstrap.md) · [Billing smoke test](billing/README.md)

## CoD IR Core pilot

Build the [prepared production operations](../../design/CorePilot.md#what-should-the-authored-graph-look-like)
needed to compile trusted production sources. Write each operation in
production CoD and [wire its Core representation by hand](../../design/CorePilot.md#keep-construction-boring).
The construction host must emit LLVM IR for that graph (G₀) with **no
production reader or pcl source dependencies**. Link a native booter
(B₀). Only B₀ gets the production sources to read, lower into G₁ and emit.
The [first reader operation](../../design/CorePilot.md#derive-a-reader-operation)
runs in a [linked probe](line/README.md) with supplied inputs. A complete B₀ remains open.

From the root, run the five production methods with
`python3 workloads/booter/line/check.py .lake/build/bin/cod-lean`.
For the next three methods, the [position renderer](decimal/README.md)
accepts a supplied point and live builder. Run it independently with
`python3 workloads/booter/decimal/check.py .lake/build/bin/cod-lean`.
The [connected diagnostic renderer](header/README.md) creates its own
point, reads the line and renders the header and visible excerpt.
The [custom arm](header/README.md#which-custom-message-comes-next) renders
distinct messages in byte order through the final newline. The ordinary
arm may quote the unexpected bytes and renders the [expected list](header/README.md#which-lf-ends-the-expected-list).
Both use supplied finding and revision data. Run
`python3 workloads/booter/header/check.py .lake/build/bin/cod-lean`.
The separate [payload copy](payload/README.md) retains a byte array
through growth of the receiving owner. Run it with
`python3 workloads/booter/payload/check.py .lake/build/bin/cod-lean`.
Set `LLVM_CONFIG` to the matching LLVM development installation's
`llvm-config` executable. The [isolated replay](line/README.md#run-the-component)
shows when the input fixture becomes available.

### Isolate the construction inputs

The [word probe](word/README.md) is a small control for the build
boundary. It emits a spelling check and has no reader of its own.
Use a checkout with [828ca58f](https://github.com/e-wrks/cod/tree/828ca58f778bd9f3c8aa5af3ec33e349cab87de3)
available, its matching seed, the [LLVM tools](word/README.md) and
`strace` on x86-64 Linux. From the repository root, export `LLVM_CONFIG`
to the matching executable and run

```sh
(
    set -eu
    seed="$PWD/.lake/build/bin/cod-lean"
    tmp=$(mktemp -d)
    trap 'rm -r -- "$tmp"' EXIT
    git archive 828ca58f -- \
        workloads/booter/word workloads/booter/Bitcode.h \
        compiler/core/__modu__.cod compiler/core/Values.cod \
        compiler/core/Prepared.cod compiler/core/Places.cod \
        compiler/core/Sequence.cod compiler/core/Emission.cod \
        compiler/core/Requests.cod compiler/core/LLVM.c \
        bundled/os/__modu__.cod bundled/cod/operators/__modu__.cod \
        bundled/bytes/__modu__.cod bundled/bytes/Storage.cod >"$tmp/input.tar"
    tar -xf "$tmp/input.tar" -C "$tmp"
    cd "$tmp"
    strace -f -qq -s 2048 -e trace=open,openat,openat2 -o opens \
        "$seed" . workloads/booter/word/__main__.cod >unit.c
    grep -E '\.cod", .*\) += [0-9]+' opens
    python3 workloads/booter/word/check.py "$seed" --unit unit.c
)
```

The staged tree contains exactly three CoD workload sources, seven
Core files and four bundled files. All 14 opened. With Lean 4.37.1 seed
`aa86d1ce` the resulting 291,096 C bytes matched the full checkout.
The host emitted 1,684 bytes of bitcode. The linked caller matched all
eleven results at `-O0` and `-O1`. The changed edge lost the two nonempty
matches. Failed publication to `/dev/full` returned 74.

The [emitter](https://github.com/e-wrks/cod/blob/828ca58f778bd9f3c8aa5af3ec33e349cab87de3/compiler/core/Emission.cod#L476) at that revision also
declares the older `bind_call` route. Count its `Requests.cod` and
`bytes` imports even though this probe never invokes it.
`bytes/Storage.cod` contains `byte_distance`. The [line probe](line/README.md#count-the-construction-work)
traces where that operation actually runs.

### Compare the existing entries

On the same revision and seed, translating the [interpreter](labels/README.md)
opened 105 distinct CoD files and [MCJIT](jit/README.md) opened 112.
Each opened 53 compiler sources outside Core and 24 pcl sources.
Both use a seed-built reader before reaching the hand-wired graph.
They remain useful for testing the labelled call and the shared emitter.
They cannot demonstrate the [cold build](../../design/CorePilot.md#compare-cold-builds).

The [native entry comparison](word/README.md#run-the-same-graph-two-ways)
measures a temporary link and an in-process JIT. The
[on-demand entries](../../design/CorePilot.md#try-entries-on-demand)
bind the arguments of the same edited library call. Each can
[emit the lookup comparison](labels/README.md#run-the-prepared-call)
using the links from that read. MCJIT can also [emit a separate LLVM
target](jit/README.md#follow-the-provider) for the same call,
including the provider's selected revision, search and writes to two caller-owned points. Keep only
entries that help with real changes.

The [projection caller](projection/README.md) sends two dynamic offsets
through a private LLVM session. Check both fields, a wide invalid index,
the verifier and failed publication independently of the graph experiment.

## Earlier comparisons

The [lookup trial](lookup/Location.cod) changes the compiler's caller and
a library dependency after building the experimental translator. Compare
that with passing the same inputs straight to the seed. Neither route
here builds a finished command or changes the bootstrap decision.

From the repository root with the [build tools](../README.md#run-the-first-caller)
and a POSIX host, run the following.

```sh
lake build
python3 workloads/booter/lookup/check.py .lake/build/bin/cod-lean --direct --rebuild
workloads/booter/check.sh .lake/build/bin/cod-lean
```

The [driver](lookup/check.py) prepares a fresh private tree and builds
the initial CoD translator. It accepts only the prescribed edits to
`trial/Location.cod` and `bundled/pcl/SourceStorage.cod` over the checkout's
trusted sources. Run the driver, since the binary alone assumes those
interfaces and imports. The optional `--direct` builds separate controls.
The optional `--rebuild` adds the shared library comparison below,
including its own two direct controls. Omit it to repeat just the earlier
experiment. The last command preserves the billing comparison.

## Compare the same caller

A diagnostic refers to a spelling in a provider's revision. Starting
with that `ReachedText`, locate both ends using the retained bytes and
line starts. Day-to-day changes to this caller should still let us
rebuild the compiler. These two changes draw on the [compiler
checks](../../design/Bootstrap.md#open-caller-checks).

1. Introduce `const ref body = provider.revision` and pass `body` onward.
   The new binding borrows the existing revision under [CoD v0.11.0
   Storage § Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#binding-access-and-placement).
2. Name both operations `locate`. Select the five-input overload on the
   actual readonly `Revision` or `ReachedText` under [Calls § Overload
   resolution](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#overload-resolution).
   Swap their declaration order. A first-match shortcut can recurse
   into the provider method or pass the wrong reference.

Both routes receive the same [caller](lookup/Location.cod) in
`trial/Location.cod`, with the same imports and parameter types.
The [direct client](lookup/Direct.cod) reads an 18-byte sample, visits
each byte and EOF, and checks both positions. The first line contains
界 and ends with CRLF. The final LF leaves an empty third line.
The client's own byte walk expects line starts at 0, 7 and 18.

For the dependency edit, extract the existing binary search into
`line_index(lines:const SourceLines in S, offset:ByteOffset) -> UInt64`
in [pcl](../../bundled/pcl/SourceStorage.cod). This keeps the
zero-based index distinct from the byte offset and makes the search
available without constructing a position. Both translations can
handle this edit on its own. As a sensitivity check, change the
column calculation from distance plus one to distance plus two in
that same library. The check expects every column, including EOF, to
move one byte. This deliberate perturbation would fail normal lookup.

## What the fixed translator does

Lean builds the [entry](lookup/__main__.cod) and its dependencies **before**
the test creates the target project. The resulting program has two uses.

- With a root it reads `trial/Location.cod` through [read_project](../../compiler/Project.cod).
  [Methods](lookup/Methods.cod) collects ordinary callable bodies in
  the fixed project and installed roles and selects methods for both
  targets. [Scope](lookup/Scope.cod) looks
  up local bindings by spelling and gives each declaration a C name
  from its byte offset. [Values](lookup/Values.cod) determines the first
  operand's nominal type before choosing a method and checks the rest of
  its arguments against that declaration. [Bodies](lookup/Bodies.cod)
  writes declarations then definitions, including both assignments to the
  caller's position. The [sink](Sink.cod) sends the unit only after success.
- With a root and sample filename, [Inputs](lookup/Inputs.cod) separately
  reads the sample and sends its byte size and the complete retained line
  index. For the [LLVM probe](jit/README.md#follow-the-provider),
  appending `--snapshot` includes that revision's bytes after its index.
  The generated functions accept new data without recompilation.
  The [C boundary](lookup/Boundary.h) projects just these fields and the
  links between them. The [visitor](lookup/Visit.c) supplies inputs,
  iterates spans and prints four results. It has no line splitter or
  search. The independent Python oracle counts LF and bytes directly in
  the original input and compares every printed endpoint.

The two caller bodies reach [locate_span](../../compiler/SourcePosition.cod),
`locate_source_position`, `source_position` and
[byte_distance](../../bundled/bytes/Storage.cod). The generated C
includes the actual comparisons, loop, typed calls, named pair and field
writes from these six or seven definitions. No residual Lean translation
takes place. The smoke test has its own [selected rate](billing/README.md#follow-the-selected-rate)
and [compiler edit](billing/README.md#what-changed).

### Assumptions and refusals

The trusted inputs are the checkout's compiler, bundled files, caller and
[listed edits](lookup/check.py). In the private tree the driver checks file
membership and fixed file contents and permits only the prepared caller
and supplier texts. This excludes another provider, changed imports and
unrelated local definitions. An arbitrary edited checkout or a raw
invocation of the translator outside this harness has no such guarantee.

Assume the declared owners, visibility, named array layouts, builtins
and arithmetic domains of these sources. The small table suffices because
every call in the fixed graph has one eligible definition by spelling and
first input type. Remaining arguments can invalidate it. Methods do not
need a choice between two different applicable requirements. An indexed
read consumes a valid line index. The location code neither grows storage
nor retains an address across movement. The transient C pointers belong
to this single immutable input and its stack outputs. This says nothing
about a general managed layout or production ABI.

The [result field reader](../../compiler/Inventory.md#the-type-of-each-result-field)
now retains applications and quantities. [Methods](lookup/Methods.cod)
requires a plain supported type at the corresponding inputs and fields.
On `0516e34d`, changing only `past` to `ByteOffset(Row)` in
`byte_distance` still produced the original 1,765 C bytes. The comparison
had checked only the representation name.

In a separate run on `bcf81ef2`, appending `(Row)` or `[Row]` at
each of eight sites in turn produced no C. Gathering stopped with
status 2 for `line_index`, both result fields, `first` and the direct
`ByteLength` result. Header checking stopped with status 3 for
`line_start`, `offset` and `past`. Repair restored the original bytes.
The ordinary lookup including rebuild and direct comparison, the
interpreted binding and the native binding checks passed their
4,206-span comparisons. These edits test the limits of this reader
client without expanding its translation scope.

A failed read returns 1, unsupported formation 2, a refused header 3
and a refused body 4. The driver requires empty output for tested
refusals. A checked I/O failure returns 74 and any partial output must be
discarded. General application checking, diagnostics, full module-world
composition, other storage, overflow and unwinding remain outside the
experiment. Rebuilding the translator itself still requires the seed to
handle every operation used by its reader and dependencies.

## Rebuild with the same line table edit

At [16c7bbb3](https://github.com/e-wrks/cod/tree/16c7bbb3124038d3b980c08ebdddfa31edd137c9)
two clean Lean builds produced executable `1267795a` (receipt `c08baed2`).
The driver stages the [same overload](../../design/BooterAssessment.md#change-a-library-on-both-sides)
in disposable copies of pcl. The checked-in library stays unchanged.
`library-original` uses the original caller. `library-both` also overloads
`locate` and binds `provider.revision` once.

| Route | Original caller | Both caller edits |
| --- | --- | --- |
| Direct seed | 3,019,789 C bytes, printed 3 | 3,019,789 C bytes, printed 3 |
| Translator built before the library edit | 2,074 C bytes, 4,206 spans | 2,103 C bytes, 4,206 spans |
| Translator rebuilt against the edited pcl | 2,074 C bytes, 4,206 spans | 2,103 C bytes, 4,206 spans |

Each translator read all five samples and built its own line indexes.
The compiled output for each caller matched both endpoints through EOF
against the independent byte walk. The direct controls use the separate
three-line sample. On this run the initial translator took 6.90 s to build
(3,132,272 C bytes). The extra build from fresh sources took 6.79 s
(3,132,945 C bytes). The full command with both flags took 92.17 s
alongside other verification. It includes compilation of each direct
control. The earlier timings below cover less work.

## Direct lookup with both heads

At [a0724830](https://github.com/e-wrks/cod/tree/a072483003cc13edea36b177f77d5665d897c9a5)
the matching seed (`650a93f9`, executable `e1fcb497`) built all seven
direct variants with the original column convention. Each printed 3.
The overload alone, both edits and the reversed order each produced
3,019,116 bytes of C, the same size as the original and the field
edit alone. Extracting the search with or without the caller edits
produced 3,019,538 bytes. The standalone translator still passed
eight sets of 4,206 spans, including the shifted columns, and four
refusals. A disposable billing edit giving both visitors the name
`prints_rate` also passed the billing checks.

The [shared library overload](../../design/BooterAssessment.md#change-a-library-on-both-sides)
still stopped a rebuild of lookup at 9:13 on this seed. The earlier
direct observations below belong to their pinned versions.

## Direct lookup after field selection

At [59c5aa2b](https://github.com/e-wrks/cod/tree/59c5aa2bceb4bab925d5b7fdd52c5f14debfcde1),
run the same `--direct` command with the updated seed (`5ed21c1d`,
executable `869b5fb5`). The original and the fixed reference to
`provider.revision` each produced 3,019,116 bytes of C and printed 3.
Extracting the search alone also printed 3. All three direct variants
with overloaded `locate` still stopped at 7:6 without C. The separate
CoD translator passed the same eight sets of 4,206 spans and four
no-output refusals. The earlier comparison below records what the
previous seed could build.

## Measured work

Measured at [21a4e9ac](https://github.com/e-wrks/cod/tree/21a4e9ace4f6570659d1a9042f3f273f64911e77)
using the matching Lean 4.37.1 seed (input digest prefix `040117b1`,
executable SHA-256 prefix `a8cb9331`), GCC 14.2 and Python 3.13 on Linux.
Each generated executable visited **4,206 spans** including EOF across
five samples. The other four samples were an empty file, blank lines and
an unterminated comment line, a UTF-8 comment with CRLF, and the actual
[compiler source](../../compiler/SourcePosition.cod).

| Source change | Direct control | Standalone result |
| --- | --- | --- |
| Original | 3 lines | 1,765 C bytes, all positions matched |
| Loan | No C at 16:31 on `revision` | 1,794 bytes, matched |
| Overloads | No C at 7:6 on `locate` | 1,765 bytes, matched |
| Both | Same 7:6 refusal | 1,794 bytes, matched in either order |
| Extract search | 3 lines | 1,908 bytes, matched |
| Both and extract | Same 7:6 refusal | 1,937 bytes, matched |
| Also shift columns | Untested directly | 1,937 bytes, all columns shifted |
| Delete the initializer, borrow `provider.path`, swap an offset for an output record, or add an unsupported defer | Untested directly | Status 1 for deletion and 4 for the other three, zero C bytes |

A successful `openat` trace of the seed translating the lookup entry
found eight workload sources, 53 compiler and 33 bundled sources
including 24 pcl files. The already-built translator reading the combined
edit opened the caller, 50 compiler and 29 bundled sources including
24 pcl files. These are distinct paths, not counts of emitted bodies.
The original sources of the reader and line library are themselves
among Lean's inputs. The edited ones are supplied later in a separate
tree. Keeping the translator fixed for this experiment leaves open how
frequently that shared code would have to change.

The seven new translator and input modules took 803 CoD lines including
comments and spacing, besides the shared sink. Another 61 CoD lines
cover the caller and direct control, 41 C lines the boundary and visitor,
and 214 Python lines the driver. Maintaining the intermediate route
requires updating the admitted shapes and checking both boundaries
when representation or interfaces change. For example the record
views here expose only six fields across four readonly types.

One timed rebuild took 0.48 s to produce 3,128,089 bytes of translator
C and 5.89 s to compile at `-O0`. Three original and three combined
translations took 0.908–0.952 s each with peak RSS 18,280–18,376 KiB
per process (`wait4`). GCC took 0.056–0.065 s per generated unit with
the visitor at `-O2`. The complete `--direct` comparison took 32.08 s
including control builds. These are local observations. The direct
client also builds the project reader and acquires its own sample, so
its size and runtime do not measure equivalent work.

For the [independent run](../positions/check.sh), each clean seed builds
and runs the translator without the extra direct controls. The two
translator C units must match. The [frontend](../verify.py) includes
both nested entries and their neighboring CoD sources.
