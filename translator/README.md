# CoD seed translator

[Engineering decisions](../design/HaskellSeed.md) · [Shared native tools](../tools/README.md) · [Independent build](../design/Bootstrap.md#what-each-build-establishes)

The translator [builds both production readers](#build-both-production-readers)
from the unedited compiler and bundled sources. Run it from the repository root. The
commands below use x86-64 Linux, Stack 3.11.1 and the [LTS 25.3 lock](stack.yaml.lock).
Keep the Stack snapshot and LLVM version fixed until a human approves an upgrade.

## Acceptance for trusted inputs

Assume correct CoD. Resolve only the facts needed to translate each real
caller faithfully. Production owns source validation and diagnostics.
Never require the translator to reject invalid source for delivery,
merge or further self-hosting work. Earlier refusal counts below record
observations at the cited revisions. Incidental refusals may remain.

At [1ccce6e4](https://github.com/e-wrks/cod/tree/1ccce6e45097a1ef063bdb964f5fdbef5ce5e344/translator)
the comparisons use the following observations.

- [Source discovery](check-sources.py) follows both command roots.
  Relative and ordinary requests for the same provider must produce one
  source in the temporary project.
- [Launch](check-launch.py) passes `r.source.size` to three overloads.
  The [array axis](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Collections.md#array-size-and-index-type)
  selects the `ByteOffset` method, returning 1. For the same numeric
  value four, `ByteLength` selects 2 and `UInt64` selects 3. This exposes
  a lost brand even when the byte count is correct.
- [Meaning](check-meaning.py) and launch check observable calls. Two
  valid uses that previously ran the wrong method still have known gaps,
  [mixed helper interpretations](#check-imported-helpers) and retaining
  an owner from a dynamic installation. Each must stop explicitly at the
  unsupported operation before creating a tree or run with the correct
  result once supported.
- [Delivery](check-delivery.py) includes damaged text as data for a
  correctly written production parser. Its recovery, diagnostic state
  and effects remain observable translator obligations.

The four checks passed with the [transfer policy build](#read-transfer-fields-with-a-live-boundary)
inputs and the same translator digest, `50443e94`. Both entries selected
101 files each, including 24 pcl files. Both still stopped at the
[null arm after `check_calls`](../compiler/Command.cod#L122-L124) before
producing C++.

Follow the [review guidance](../design/HaskellSeed.md#decide-in-cod-before-generating-c)
when an operation needed for the build is missing. Raise a concrete
obstacle early and continue work on the actual caller.

## Replay symbolic bindings

At [20e098ee](https://github.com/e-wrks/cod/commit/20e098eee9366e1b3e01f83ccc7a2e640452e912)
two independent clean source archives built with `translator/toolchain build`
on x86-64 Linux, Stack 3.11.1, LTS 25.3, GHC 9.12.5 and the packaged
LLVM 23.1.7 produced identical executables. The SHA256 was
`714517d5ffd26ece697a2ced2679fa6698a46955f2a282d386582daa5ae2dcd1`.
Both ran [source discovery](check-sources.py) and
[the symbolic comparisons](check-symbols.py). To repeat in each archive
after [preparing GHC](#prepare-ghc), use a fresh output directory.

```sh
translator/toolchain build
exe="$(translator/toolchain path --local-install-root)/bin/cod-seed-translator"
python3 -EB translator/check-sources.py "$exe"
python3 -EB translator/check-symbols.py "$exe"
python3 -EB translator/build-commands.py "$exe" .build/readers -O2
```

The [rate and callback clients](../workloads/README.md#check-symbolic-replay)
and 16 related inputs each exited 86 with empty streams at both
`-O0` and `-O2`. The rate went from 20 to 10 and back to 20.
The later callback observed true and its counter reached one under
`perform` and two after `behave`. Other comparisons cover renamed
bindings, transitive overloads, local supplies at cleanup, nested
replay, embedded records, borrowed targets and checked I/O failure.
See [the supported contracts](../design/HaskellSeed.md#keep-replay-within-the-supported-contracts)
before extending this to another family. A separate installation
of `@read` with both Boolean and `UInt64` methods stopped at
`effect proc @read` with no generated tree.

In the generated callback client, the installation names just the
`@rate` slot. Both callers prepare the supplied body before entry.
Only `perform` constructs a replay guard. A separate two-thread native
probe of [the runtime](runtime/delivery.hpp) used a Boolean, an octet
and a 64-bit word. The word began at byte 8, presence at 16 and the
next slot at 24. At both optimization levels a lexical return through
replay ran callee cleanup first, restored the prior binding and left
a neighboring update intact. The reference followed its original
target across backing growth at both owner widths.

The [meaning](check-meaning.py), [launch](check-launch.py) and
[delivery](check-delivery.py) comparisons passed on the first clean
executable at the same revision.
The delivery probe cuts `analyze` at its revision branch. The previous
`val rendered` anchor had moved to a different procedure. The probe
still reads the selected source and checks the retained parse state
for both project and bundled roots.

[2de34579](https://github.com/e-wrks/cod/commit/2de345796e7b64886b3ca20ec8911c40dee1bbc0)
includes [#1465](https://github.com/e-wrks/cod/pull/1465) with unchanged
translator, tools and symbolic clients. Both executables rebuilt both
commands there using [the same build operation](units.py) at `-O2`.
Each pair matched across 139 C++ files, the launch header, the image
include and the linked executable. Each entry selected 138 sources
including 24 pcl files.

| Entry | Input bytes | Executable SHA256 |
| --- | ---: | --- |
| `cfe` | 2,588,635 | `909872e7d6e0efe2b602a50424c51e3953957151e00c7df72ead223d9c5889e8` |
| `cod` | 2,588,617 | `def7c0c88608801fa143f0afffc97495579b1323e7b8fdd918010018810a80bc` |

Reading their own sources, both reached `error: program preparation is not implemented`
on stderr with status 1 and empty stdout. No successor was created.
The [command comparisons](../workloads/launch/commands.py) reused
the first pair of binaries. Both passed changed dependencies, failed
diagnostic writes, protection of prior output, checked exits and usage.
The [independent build](../design/Bootstrap.md#what-each-build-establishes)
remains open.

## Read Boolean slots at cleanup

At [d228d313](https://github.com/e-wrks/cod/commit/d228d31306db559895a3b93a41c4363e747e8427)
the [resolver](https://github.com/e-wrks/cod/blob/d228d31306db559895a3b93a41c4363e747e8427/translator/src/CoD/Resolve.hs#L265-L301) follows the same slot reads
for a Boolean argument as for a word in a delayed group. The
[continuation](../bundled/pcl/Choice.cod#L58-L81) needs to remember
whether an earlier hint was live at entry. Passing that saved Boolean
to a helper at exit previously stopped translation. Capturing every
argument by value at registration would lose later writes to a live flag.

Under CoD v0.13.1 [Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#deferred-registration-and-execution),
`defer { observe(run, live, saved) }` evaluates the call at exit. The
[emitter](https://github.com/e-wrks/cod/blob/d228d31306db559895a3b93a41c4363e747e8427/translator/src/CoD/Cpp.hs#L379-L390) keeps the two
[retained locals](https://github.com/e-wrks/cod/blob/d228d31306db559895a3b93a41c4363e747e8427/translator/src/CoD/Cpp.hs#L97-L108) in distinct
[activation slots](https://github.com/e-wrks/cod/blob/d228d31306db559895a3b93a41c4363e747e8427/translator/runtime/delivery.hpp#L111-L142) through the drain.
The ordinary call must still return void and have no checked failure.
This change does not extend deferred exception handling or the separate
form that prepares call arguments at registration.

The [comparison](check-meaning.py#L394-L425) reverses the live flag
after registration. An early return observed false and true, writing
23. Fallthrough observed true and false, writing 17. Both clean builds
returned 7 at packaged `-O0` and `-O2`. A separate private pcl caller
passed the saved hint and consumption flags to a deferred helper.
It returned 89 with both 32- and 64-bit run owners at both levels,
including a departure before delivery and a changed cursor. The helper
is a comparison here. Its production preparation remains separate.

Two clean archives with separate Stack roots used the [pinned tools](#prepare-ghc).
Both passed the four [translator checks](#acceptance-for-trusted-inputs).
Their [command builds](#build-both-production-readers) matched in all
139 generated files per command. Each reader reached EOF on 137 inputs
including 24 pcl files. The byte counts were 2,358,288 for `cfe` and
2,358,270 for `cod`. Both stopped at preparation with status 1 and
no successor. SHA-256 results follow.

| Product | Both builds |
| --- | --- |
| cod-seed-translator | `bde5ba90501301af8823d0e8b3df2fc366bda9cb6627528cd92e296862dffffc` |
| cfe | `9751ab9f93e7ab087d0a992e8b07702235084ba2f83f10541933c810b3024aa2` |
| cod | `de6bd47d38e32062959f3674472b9dd10ae224c35c911e6aaa452ddbfee5f866` |

<a id="correct-the-shared-tables-before-extending-translation"></a>

## Share launch state on each thread

At [47ac0816](https://github.com/e-wrks/cod/tree/47ac08160db6b7216613e09fac3f07470011b27e)
the [emitter](src/CoD/Cpp.hs) declares `extern thread_local constinit Context ctx`
in `launch.hpp` and defines it once in `launch.cpp`. The zero-initialized
slots belong to one thread across all its generated units. Main sets
the argument count and vector before running any initializer. The
generated calls, including Rune predicates, have no context argument.
The bootstrap starts one launch. It provides no protocol for inheriting
the launch arguments on another thread or running a nested main.

[Each activation](runtime/delivery.hpp) still owns the installations,
cleanup and return targets. A nested call sees the enclosing installation
until a new one succeeds. On exit, delayed work still sees the installed
bindings, then the preceding bindings become visible again. See CoD
v0.13.1 [Effect installations in here callbacks](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#effect-installations-in-here-callbacks)
and [Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#deferred-registration-and-execution).

A private C++ driver linked the generated launch definition and
[pcl](../bundled/pcl/Parsing.cod) in separate units. Two threads met
inside the generated `delivered` on each of 30 iterations and met
again in its nested invocation. Each observed its own argument count
and handler. Inner rejection returned false. An unrelated exception
propagated. In both cases the outer handler became current again.
The outer calls alternated rejection and normal completion, leaving
no handler installed. Both trees returned 73 at packaged `-O0` and
`-O2`. This exercises the generated storage and restoration.

Two clean archives using [the pinned tools](#prepare-ghc) produced
identical seed binaries and [command trees](#build-both-production-readers).
Both commands again read the [137 inputs](../compiler/Inventory.md#read-free-symbols-by-kind-or-type)
through EOF, stopped at preparation and left no successor. SHA-256
results follow.

| Product | Both builds |
| --- | --- |
| cod-seed-translator | `567c1addf1e2b4de38d4a87555f0dc00c771b0337f352b001398eab467d92626` |
| cfe | `0d46a4af3a68b8b49b44783c3bc483a33e314a6195eb1fd8b5790f6e5c5cba40` |
| cod | `fdfbf6ba64b13ac9a330115851eef89474f99316a7c8909d63185a3671d15b2c` |

## Read the output stream symbol

[CoD v0.13.0](https://github.com/e-wrks/cod-lang/blob/v0.13.0/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type)
puts `ref` immediately before [@sout](../bundled/string/Output.cod).
The [seed reader](src/CoD/Declaration.hs) keeps that mode and the
type-led handle declarations. It still allows the ordinary name
`symbol` in pcl exports. With only the stream spelling migrated,
the generated cfe C++ sources matched the earlier spelling.
[Pricing and the reuse vocabulary](../workloads/projects/README.md)
also use the new syntax as production reader inputs. The seed does
not implement general symbolic procedure families or publication
checking for those projects.

At [eab4ad1c](https://github.com/e-wrks/cod/tree/eab4ad1c6daa646d97817044ae90b22dc8c16192)
two clean archives using [the pinned tools](#prepare-ghc) produced
the same `cod-seed-translator`. The previous bce9f32e executable
stopped at the new stream declaration. Each new executable passed
[discovery](check-sources.py) and [built both commands](#build-both-production-readers)
with packaged Clang++ at `-O2`. SHA-256 results follow.

| Product | Both builds |
| --- | --- |
| cod-seed-translator | `e4e68735299fc7653c01159ac3b2b38a7d55090e581ac585f1b887fe84741990` |
| cfe | `cbaf6f7f357c39e4d06f5e9e48b235510689cd92a047632b28609aa9fd693954` |
| cod | `2df6009a93b97e798ebcfa18d44b54ca65c946de49c4b7465a0cce1666e56da3` |

The meaning, launch and delivery comparisons passed on this seed.
See [the production read](../compiler/Inventory.md#read-free-symbols-by-kind-or-type)
for the remaining boundary.

## Historical counterexample at 047b336b

At [047b336b](https://github.com/e-wrks/cod/blob/047b336b7ee892736c1b4c858bd7cc70b71da902/translator/src/CoD/World.hs#L29-L76)
the translator violated [world isolation](../design/CompilerState.md#one-region-per-module-world).
Each source had a spelling scope, but one counter numbered the whole closure.
An `Offer` passed comparable heads and methods to another scope. A set
of parent contributions also lost the order of independent selections.
[Signatures](https://github.com/e-wrks/cod/blob/047b336b7ee892736c1b4c858bd7cc70b71da902/translator/src/CoD/Calls.hs#L65-L73)
and [pending bodies](https://github.com/e-wrks/cod/blob/047b336b7ee892736c1b4c858bd7cc70b71da902/translator/src/CoD/Resolve.hs#L17-L31)
used the same method numbers across worlds. Neither type nor family
definitions distinguished complete local contents from checked verbatim reuse.

A compiled Haskell observer with the pinned dependencies formed this entry.

```cod
using "pcl/Session.cod" ParseSession as Raw
using "pcl/DiagnosticBundles.cod" ParseSession as Extended
```

The observer looked up `ParseSession` in Session to get `h`. The Haskell expression
`contributions bundleScope h` compiled even though `bundleScope` belonged
to DiagnosticBundles. Counting `finish_diagnostics` with that same `h`
gave zero in Session, one in DiagnosticBundles and one in the client. The head even compared equal to the DiagnosticBundles
head. The two locally resolved client aliases correctly saw one method
each. Those correct answers concealed the invalid operation. The [corrected API](#isolate-each-receiving-world) rejects the foreign query itself.

The [old output command](https://github.com/e-wrks/cod/blob/047b336b7ee892736c1b4c858bd7cc70b71da902/translator/app/Main.hs#L19-L22)
also combined every source in one C++ program. A client calling
[command_entry](../compiler/Discovery.cod#L199-L202) on `argv[1]` selected
42 files and emitted one 103-line source. It returned the requested 17 for
`src/__main__.cod` and 19 for `../__main__.cod`. Splitting this output
required a linkage change. Two separate C++ files including
[delivery.hpp](https://github.com/e-wrks/cod/blob/047b336b7ee892736c1b4c858bd7cc70b71da902/translator/runtime/delivery.hpp#L16-L28)
failed to link under packaged Clang++ 23.1.7 with duplicate definitions
of `input_bytes` and `output_bytes`. Including the definitions once and
only the C declarations in the second file linked and returned 42.

These observations motivated the [engineering requirements](../design/HaskellSeed.md#generate-a-source-directory-for-each-module).
The [launch example](#translate-and-run-a-launch) uses the replacement interface.

## Isolate each receiving world

[6392aa40](https://github.com/e-wrks/cod/tree/6392aa408efe6df175e8e649d851fa4921c0623b)
replaces the shared tables and single-file interface described above.
The [formation code](src/CoD/World.hs) introduces a fresh type parameter
before admitting the first selection. Each local head and method carries
that parameter with nominal role. Opening a sealed unit gives the checker
one scope for the whole operation. Publication forces a detached description.
Receipt reconstructs the references inside fields, contracts and owner
patterns as well as the outer head. A pointer needs only its target key
and access. The [layout reader](src/CoD/Layout.hs) can follow required
roots and size embedded fields without granting names or methods.

For this loose source set the two package roles, original package-relative
filename, declaration kind and spelling distinguish named heads. A method
key includes the contributing source, original family (including the
declaring receiver for a member) and [input patterns](src/CoD/Contract.hs).
Bound owner numbers follow first occurrence. The declaration site and
build-local object link are separate. A header outside the subset stays
in the family and blocks a selection that needs it. These temporary keys
support one closed build. They cannot identify packages across builds or
supply UUIDs for interchange. See CoD v0.12.1
[Declaration identities](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Modules.md#declaration-identities)
and [Method definition keys](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Modules.md#method-definition-keys).

[Direct parents](src/CoD/Parents.hs) keep each admitted list and site.
The first eligible head in written order must occur in no remaining tail
and have no remaining strict subtype. An unchanged definition can use
`Verbatim` with a single checked direct path and a local read view.
Forwarding preserves that path. A new contribution, ambiguous target or
changed inherited order requires the complete local `Elaborated` view.
We also elaborate conservatively when an ancestor is independently visible.
A symbol has its own contract. Selection receives uniform contents and can
compare candidate headers before any call requests a body link.
See [A type in the receiving module world](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Modules.md#a-type-in-the-receiving-module-world)
and the [two paths](https://github.com/e-wrks/cod-lang/blob/main/design/CoDIR.md#two-paths-to-keep).

### Check the boundary independently

* **Haskell boundary.** A disposable GHC client called `withUnit` twice.
  Separate local queries compiled. Twelve individual negative clients
  failed at the rigid type variables. They tried the foreign contribution
  lookup above, equality, ordering, coercion of a head or method, method
  equality, foreign header and link lookup, a mixed candidate set,
  comparison of headers or contributions, and returning the local head.
* **Formed views.** A compiled observer saw zero `finish_diagnostics`
  methods on Session alone and one on DiagnosticBundles. Both aliases
  saw one in either order. A declared empty type had an explicit local
  definition. The two independent Parcel parents survived publication
  in either written order. A strict subtype preceded its base. Incompatible
  lists reported both sites. Only the alias selected with permission
  allowed an extension. Adding a second selection that made an unnamed
  Handling a subtype of Peak changed the order from Peak first to Handling
  first. A new local publication then became the direct target. This
  checks formation, without executing a type-qualified Parcel method.
  Selecting only FileOrigin and SyntaxTree retained FileOrigin sizes
  8/16 and required Document sizes 16/32 at 32/64 bits, even with local
  homonyms for Package and Document.
* **Linked execution.** [The price client](check-launch.py) calls both
  defining interpretations. The original call returned 11, the adapter
  returned 29 and both aliases in the combined view returned 29 in
  either order. At 6392aa40 withdrawing the forwarding selection stopped
  translation before directory creation. The current client selects
  only the published policy through that relay and the original price
  separately. These calls must return 29 and 11 respectively.
  Separate project and bundled files both named Both.cod returned 31 and 73. The `command_entry` client matched
  all 42 source directories. The `usage` client matched 101, linked the
  bundled C provider and had one definition each of `main`, `input_bytes`
  and `output_bytes`. Empty and multibyte forms produced the exact usage
  line and status 1. A closed stderr or `/dev/full` gave 74.

Two clean archives of 6392aa40 used the same pinned toolchain and
Stack dependency cache. Both built the translator with SHA-256
`f5f1493992c8d847b92bb562d00e7832f028ed580dbe33f0a9c8223e818ce310`.
Their RequireOperand trees matched byte for byte. Both passed the
source, launch and delivery scripts, including nested restoration
and exact reads at both owner widths. Each full compiler entry selected
101 sources including 24 pcl files. Both still stop at
[the field selection](../compiler/Command.cod#L117) before creating the
output directory. The [full builds](#build-both-production-readers) came later.

## Preserve CoD decisions

The [six counterexamples](../design/HaskellSeed.md#cases-that-passed-translation-with-the-wrong-meaning)
at 6392aa40 compiled and linked successfully. Their wrong answers exposed
decisions that the translator had left to C++. See the
[owner decision](https://github.com/e-wrks/cod-lang/issues/110#issuecomment-8226145183),
[language guidance](https://github.com/e-wrks/cod-lang/pull/301) and
[engineering guidance](https://github.com/e-wrks/cod/pull/1016).

**Corrected at [e9028776](https://github.com/e-wrks/cod/tree/e90287761296265d975bab134196d6f1401637b3).**
[Run the comparisons](check-meaning.py) with the other
[launch checks](#translate-and-run-a-launch). The six corrected programs
must each exit 7 with empty stdout and stderr. Each checks a different
decision before the process exit.

| Decision under CoD v0.12.1 | Implementation and distinguishing observation |
| --- | --- |
| [Return destination](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access) | A single-brace body captures the supplying activation. Its void return carries that target through the intervening invocation, which has a different target. A local lambda return would continue to the wrong exit. |
| [Dynamic installation](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#symbolic-storage-categories) | The [full activation](runtime/delivery.hpp) retains reached installations, handles and regions in registration order. Leaving an ordinary branch keeps ticket 2 active. Leaving its routine restores ticket 1. Cleanup takes the entries in reverse. C process exit skips it. |
| [Graph edges](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#graph-edges-and-backing-movement) | [The backing](runtime/region.hpp) checks width and alignment at the offset slot. Allocation checks the target's own size and alignment. The second one-byte Cell fits at an odd offset. A lexical link and a regional link work, including a target at the last used byte under both regional widths. |
| [Grouping](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Modules.md#selecting-user-defined-infix-operators) | Group supported infixes by verified family rank inside each written group before selecting on inputs. With subtraction renamed to `>`, `9 > 4 + 1` gives 6. An explicit right group gives 4. |
| [Integer inference](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#numeric-inference-and-text-literals) | Keep a bare numeral available to each candidate. A standalone `val n <- 1` gets Int64, so `n - 2` is negative. At a call accepting either Int64 or UInt64, 1 fits both and the largest UInt64 fits only one. |
| [Conversion](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#numeric-conversions) | [Check the source and destination](src/CoD/Calls.hs) and [emit the conversion and scalar slot](src/CoD/Cpp.hs). After conversion to UInt64, adding 300 to the first byte of `"A"` stores 365. A byte slot would store 109. Addition and subtraction check overflow at the selected width. |

Additional disposable clients exercised checked I/O failure and a supplied
return across the inner installation. Both disposed the inner ticket once
before using the restored outer ticket. A stored bare integer selected the
signed overload. Each of these checks ran at both optimization levels.

**Observed at e9028776.** A selected builder shape can use the default
initializer only within the supported contributions. Both a grouped and
a plain explicit constructor on the storage example stop at `make`
before creating the output directory. The translator also refuses an
ambiguous numerical call and a standalone integer exceeding Int64. It
does not implement general checked narrowing, value-carrying returns
from supplied groups, deferred code or general exception handling.
An unhandled arithmetic failure terminates this trusted build.

**Unverified.** The constructor probes do not establish whether that
client is entitled to the privileged text storage. They establish no
execution of a user constructor. The checks cover the admitted operations
on these callers. They cannot establish full grammar or numeric coverage.

**Replay.** Two clean archives of e9028776 shared the pinned Stack
dependency cache. They built identical translators with SHA-256
`738308f14bbc2baed6e9be737793489c76beacb156440bf293d92399ca198b17`
and identical RequireOperand trees. Both passed the source, meaning,
launch and delivery scripts with packaged Clang++ 23.1.7. Each command
selected 101 sources including 24 pcl files and refused at
`Command.cod:117:17` without creating the output directory. The separate
world probes again rejected the twelve foreign operations and retained
the changed parent order and hidden layouts. The 42-source path client
and the two-package client linked and ran at both optimization levels.

On 6392aa40 the nested return and conditional installation gave 9,
both one-byte link programs aborted, the operator gave 4 and the bare
integer gave 9. A strict build diagnosed the comparison against 365
on the former byte slot. Comparing only against 109 exposed the
truncation at runtime. Neither of the two explicit constructor probes
was refused on that earlier revision.

## Check imported helpers

At [e9028776](https://github.com/e-wrks/cod/tree/e90287761296265d975bab134196d6f1401637b3/translator),
calling the original and extended families directly gave 11 and 29.
Calling through the same helper in those two interpretations gave 11
twice. The translator had kept the original body link after an `import`.
See [the example](../design/ModuleWorlds.md#check-an-imported-helper-before-fusion),
[cod-lang #302](https://github.com/e-wrks/cod-lang/pull/302) and
[#1017](https://github.com/e-wrks/cod/pull/1017).

[Formation](src/CoD/World.hs) retains the defining syntax, private
references and fixed calls. For an imported body it reconnects adaptable
dependencies by family identity in the receiving interpretation. This
includes a dependency reached through another helper without bringing
its name or extension permission into scope. The same declaration can
therefore supply two bodies in one executable. Each demanded body checks
its calls against its prepared scope. Fusion connects established links.
See CoD v0.12.1 [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Modules.md#public-selectors)
and [Specificity of input owner equalities](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#specificity-of-input-owner-equalities).

The [launch checks](check-launch.py) pass the same loan twice. The
original helper returns 11. Importing the helper and extending its
dependency selects the stronger owner equality and returns 29. Selecting
the helper with `using` preserves 11. An intermediate helper preserves
the same distinction. A private call still returns 37 despite a local
homonym returning 49. A relay of the adapted family returns 29 for
text and 43 for the added integer overload.

At [f99d3613](https://github.com/e-wrks/cod/tree/f99d3613d8f112dc99ea91a75df7056211afaa9e/translator)
the separate calls worked, but selecting the helper twice in one scope
with different verbs silently gave 29 for both. This subset holds one
interpretation per free method in a scope. It retains all candidates
and withholds the unsupported links for a mixed free family. A call
through either spelling or a further publication stops at the actual
use before output. Unused selections still allow an independent call.
Two `using` aliases gave 11 twice and two `import` aliases gave 29 twice
in either order. A `Verbatim` path on an incomplete record alone cannot
establish a callable target. The `Int32` input and `Rune` result probes
both stopped on demand at 6cac8bd2.

Two clean builds of [6cac8bd2](https://github.com/e-wrks/cod/tree/6cac8bd2340f7703a63dfc0bf95ee33c7a6f7732/translator)
shared the pinned tools and Stack dependency cache. Each translator had SHA-256
`bb7b62bdec3a215c7e9d9701fcf9e434abc64ced356c0d61eeaa13c14e9d9000`.
Both passed the source, meaning, launch and delivery scripts. The
RequireOperand trees and per-command source lists matched byte for byte.
The separate GHC, parent and layout probes repeated the
[boundary checks](#check-the-boundary-independently). The 42-source
path client and the two-package program linked and ran at both optimization
levels. Separate `using` and `import` clients of the real `usage` each
linked 101 sources with the native provider. Empty, multibyte and
18,000-byte forms gave the exact line and status 1. Delivery to
`/dev/full` gave 74. Each executable defined `main`, `input_bytes` and
`output_bytes` once. Both original compiler entries still stop at
[`Command.cod:117:17`](../compiler/Command.cod#L117) before output.

## Prepare GHC

First set `LLVM_CONFIG` and, for a separate C++ header prefix, `LLVM_DEVEL`
as in the [shared setup](../tools/README.md#set-up-the-two-languages).
Choose an empty work directory outside the repository. These instructions
use Bash, core shell utilities, GNU Make, Stack, micromamba, curl, tar and xz.
Keep the configured GHC directory in place. The bindist setup writes
its tool paths there.

```bash
work="$HOME/.local/cod-translator"
export GHC_HOME="$work/ghc" GHC_SUPPORT="$work/support" STACK_ROOT="$work/stack"
mkdir -p "$GHC_HOME"
micromamba create --no-rc -y -p "$GHC_SUPPORT" --override-channels -c conda-forge \
  gmp=6.3.0 ncurses=6.6 libffi=3.7.0 zlib=1.3.2
(
  set -eu
  cd "$work"
  archive=ghc-9.12.5-x86_64-deb12-linux.tar.xz
  curl -fLsS "https://downloads.haskell.org/~ghc/9.12.5/$archive" -o "$archive"
  echo "27c5c60230e7328a569d5af72692a2563fd9a7e5b9073cb1c0e4e4cc339140ac  $archive" | sha256sum -c -
  tar -xJf "$archive" -C "$GHC_HOME" --strip-components=1
) && translator/toolchain configure
```

[The launcher](toolchain) builds GHC's native settings for that bindist.
It exposes a small set of host utilities, GHC, Stack, the packaged
binutils and the [shared C and C++ driver](../tools/llvm). The private
Stack root has an empty global override to avoid inheriting a system
mirror. Use the launcher with these same environment variables for each
Stack operation. It selects the calling checkout's driver. Only the
configuration step needs the original Stack command on PATH.

## Build and read the compiler inputs

```bash
translator/toolchain build
exe="$(translator/toolchain path --local-install-root)/bin/cod-seed-translator"
"$exe" sources . compiler/cfe/__main__.cod
"$exe" sources . compiler/cod/__main__.cod
python3 -EB translator/check-sources.py "$exe"
```

The [reader](src/CoD/Header.hs) records the module doclet, default list,
fixities, selection modes, names, aliases and member lists. Sites count
UTF-8 bytes in the retained input. The body starts at the first remaining
token. [Discovery](src/CoD/Sources.hs) resolves each written request in
the project or its bundled tree before sharing a read. A relative request
stays in the originating root. A later ordinary request must still detect
a competing provider. A broken link or failed directory traversal is a
read failure. Catalog requests retain their spelling and have no file.
See CoD v0.12.1 [Project roots and entry files](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Modules.md#project-roots-and-entry-files)
and [Module and definition doclets](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#module-and-definition-doclets).

The output is a list of unique file paths, ordered by root and logical
path. It establishes discovery only. It does not establish semantic
visibility, evaluation order, successful translation or a production
read. This first caller uses explicit lists, ASCII selection names,
unescaped paths, and one project with its bundled tree. Revisit other
name spellings, omitted lists and staged packages at their first real
use. A complete grammar remains the design scope.

### Discovery evidence

Two archives of [933e305f](https://github.com/e-wrks/cod/tree/933e305fe232b2231d04b130b0174fea60c0a986)
used separate Stack roots, sharing the GHC installation and copying
only the Pantry cache. Both rebuilt seven dependencies and produced
the same executable SHA-256
`0f916fc70be5b0a02c851f0ec37940405fc4277706694c385e6802845d7d32e0`.
Each build trace recorded 576 packaged Clang and 35 packaged linker
invocations. A host `dirname` locates the launcher before path setup.
With an empty environment the executable loads GMP from the support prefix.

Both runs of [check-sources.py](check-sources.py) passed. Each pair of
source lists matched byte for byte. Each entry reached 67 compiler and
34 bundled files, including 24 pcl files. Only the entry changed.
That revision checked a relative re-export, a competing ordinary
request for the same path and a dangling link. A separate compiled
client recovered the written doclet, request, alias, member, operator
and symbol sites with Unicode comments and CRLF. The first body token
started at byte 149. Use compiled clients for this setup. A separate
`runghc` attempt failed loading libc through the sysroot linker script.

## Translate and run a launch

With the same setup and executable, run the [semantic comparisons](check-meaning.py),
[launch checks](check-launch.py) and [delivery checks](check-delivery.py). The invocation
`cpp PROJECT ENTRY NEW_DIRECTORY` requires an absent output directory.
Each selected source, including a pure forwarder, has a `unit.cpp` under
`project/<logical path>/` or `bundled/<logical path>/`. The common
`launch.hpp` declares the links. `launch.cpp` defines the C views once
and [initializes the thread-local context](#share-launch-state-on-each-thread)
before calling dependency initializers. [The build helper](units.py) compiles the active sources to separate
objects and supplies the empty units to the same driver at link time.
For [RequireOperand.cod](../workloads/projects/types/RequireOperand.cod)
one Clang++ invocation can compile and link all the separate sources.

```bash
python3 -EB translator/check-meaning.py "$exe"
python3 -EB translator/check-launch.py "$exe"
python3 -EB translator/check-delivery.py "$exe"
(
  set -eu
  project=$(mktemp -d)
  trap 'rm -r "$project"' EXIT
  ln -s "$PWD/bundled" "$project/bundled"
  cp workloads/projects/types/RequireOperand.cod "$project/__main__.cod"
  out="$project/generated"
  "$exe" cpp "$project" __main__.cod "$out"
  mapfile -d '' -t units < <(find "$out" -name '*.cpp' -print0)
  tools/llvm c++ -std=c++20 -O2 -Itranslator/runtime -I"$out" \
    "${units[@]}" -o "$project/check"
  status=0
  env -i "$project/check" || status=$?
  test "$status" = 64
  env -i "$project/check" ""
)
```

[Body parsing](src/CoD/Body.hs) resumes at the recorded byte offset.
[Resolution](src/CoD/Resolve.hs) forms dependencies before users,
then collects demanded links from callers back to their providers.
Check each demanded definition in its [prepared interpretation](#check-imported-helpers),
including private helper calls.
Initialization runs dependencies first. This subset has acyclic requests,
plain selections and re-exports, niladic procedures, count comparisons
against decimal numerals, and literal process statuses. It cannot read
back the stored Boolean yet. The [C++ tree](src/CoD/Cpp.hs) gives each
launch its own fields and active symbol slots. Only the resolved host
exit prepares
an Int32 once and calls `std::exit`. See CoD v0.12.1
[Entry and lifetime](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Modules.md#entry-and-lifetime)
and [Host modules](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/BuiltinModules.md#host-modules).

Two clean archives of [3643c9dd](https://github.com/e-wrks/cod/tree/3643c9ddc5c62d2571deec5f049e183d06d4c00f)
used the same pinned toolchain and shared Stack dependency cache.
They rebuilt the translator, matched its SHA-256
`dab13f1e3365fbbe44df97452a1ea20dc562f156c4cca74709ef22820ffb48d0`
and emitted identical C++ for the workload. Both discovery checks
passed. The shared driver compiled both launch cases at `-O0` and
`-O2`. Without an operand the workload exited with 64. An empty operand
counted and the program finished with 0. In the second case the dependency
could still exit with 64 before the entry ran. With operands, a local
`exit()` returned normally and the renamed host operation `stop` gave
42 for four operands and 19 for one. Unsupported calls, a status above
Int32, and a missing comparison selection produced no C++.

At that revision the complete command inputs stopped at `bundled/string/Builder.cod`
line 3 on an exported type. Neither command has run through this route.

## Read declarations before translating bodies

At [ee5b1628](https://github.com/e-wrks/cod/tree/ee5b16288581f7afc2a00ceac5d0cf4c184c05c9),
`cpp` reads the [declarations](src/CoD/Declaration.hs) and top-level
statements of each discovered file before formation. A routine retains
the parameter list, optional receiver, result, binders and body as
separate source slices. A named result can have its own braces. Nested
groups, comments and strings must not change the end of the body.

[Resolution](src/CoD/Resolve.hs) starts with every executable prefix,
including the entry. The emitted calls in all branches identify the
procedures still to translate. At this stage each selected procedure used
its declaring scope and revision. Repeated calls shared the translated method. This
revision admitted a single free definition per family. Competing
definitions stopped formation. A procedure outside the demand set
can have an unimplemented body. A selected body with unsupported
statements must stop translation before any C++ is written.

Two clean archives with the same dependency cache produced identical
translators. Both passed the source and launch checks. In the provider
contrast a local helper terminated the process with
status 23, while a renamed procedure reached its own helper and exited
with 37. Changing that helper to use an unsupported binding stopped both
builds at `Provider.cod` line 4. An unused procedure with braces inside
a comment and a triple-quoted string did not interfere.

A compiled observer using `discover` and `readBody` counted 2,102
declarations including publications in 101 files per command. Of the
1,349 routine headers, 1,337 had body extents. The two entry trees keep
the count guards, the indexed inputs of `save` or `run` in order, and
the literal passed to `usage`. Those extents do not establish statement
coverage. Both `cpp` invocations at this revision reach the `std:text-storage` selection
in [Builder.cod](../bundled/string/Builder.cod) at bytes [6,24) and
refuse it with empty output. Building the actual compiler remains open.

## Form the command scopes

At [69168f07](https://github.com/e-wrks/cod/tree/69168f07546d81397b1524906bea6b27336e82ff) formation assigned numbers across the source closure.
That [isolation defect](#correct-the-shared-tables-before-extending-translation) limits what these checks establish.
An interface offers each public spelling with its
contributions. A forwarding request keeps the offered view intact.
A receiving scope joins the selected contributions by identity.
Permission to extend still belongs to the written binding.
A parent interface can reach a private definition like
[render_position](../bundled/pcl/Diagnostics.cod) through an explicit
relative request. Check the resolved directory too, since a request
can climb into a sibling.

The publication mark can precede or follow a definition. Collect marks
before publishing a family so the receiver sees all its overloads. A
public type alone does not expose a private method family. See CoD
v0.12.1 [Selecting a module](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Modules.md#selecting-a-module),
[Publication prefixes and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Modules.md#publication-prefixes-and-module-defaults)
and [A type in the receiving module world](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Modules.md#a-type-in-the-receiving-module-world).

Two clean archives of [69168f07](https://github.com/e-wrks/cod/tree/69168f07546d81397b1524906bea6b27336e82ff)
used the same pinned dependencies. Both passed the discovery and launch
checks. Either order of a separate `export worker` gave status 31.
An unsupported overload blocked the call. A compiled observer inspected
the resulting scopes.

- The original ParseSession alone lacked `finish_diagnostics`. Selecting
  [DiagnosticBundles](../bundled/pcl/DiagnosticBundles.cod) alongside
  [Session](../bundled/pcl/Session.cod) supplied one such method through
  either alias in either order. The same held for Diagnostic and
  [expect](../bundled/pcl/WorkingDiagnostics.cod). A façade offering the
  original and extended views separately kept them distinct for callers
  selecting just one. An extension on a different, unauthorized alias
  failed.
- Three paths to `(+)` retained the intrinsic family and just one
  [byte addition](../bundled/bytes/Storage.cod) method. The plain
  operator selection alone had no such addition.
- The actual [Command.cod](../compiler/Command.cod) declarations for
  `save`, `run` and `usage` started their names at bytes 5921, 6304 and
  1111 respectively. Both entries resolved the launch facilities and
  equality. Translation stopped at the argument list of the first exit,
  [125,167) for cfe and [124,156) for cod, with no C++.

These results cover the observed alias and visibility cases. Signature
applicability, ranking and the demanded bodies still need their own
checks. The ordinals are valid only during one translation.

## Exercise the entry calls

[Call preparation](src/CoD/Calls.hs) uses the declaring scope for each
header. Repeated owner roles require the same actual owner. Independent
roles allow sharing. Compare required equalities for otherwise aligned
signatures and check the result only after choosing a method. A header
outside the supported set or an unresolved ranking blocks translation.
See CoD v0.12.1 [Specificity of input owner equalities](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#specificity-of-input-owner-equalities).

The [generated C++](src/CoD/Cpp.hs) [prepares positional arguments](#prepare-the-selected-input-in-written-order)
once each in source order before calling. A readonly launch `CString`
can supply a `String` with the same owner. Forwarding a parameter uses
its declared type. A direct NUL-free literal can supply either type.
At the entry-call revision the translator accepted unescaped ordinary
literals and borrowed only immutable
image and launch bytes as `std::string_view`. It checks each index before
access and aborts on failure. That is a trusted-build limit. Production
still needs its own failure handling. See [Immutable text](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/String.md#immutable-text).

At [f8d4f304](https://github.com/e-wrks/cod/tree/f8d4f304938ac5648d65dc05701f4c4fe4b7b1c7),
the [launch script](check-launch.py) kept the original cfe and cod
entries, selections and method signatures. A temporary project changed
only the bodies of `save`, `run` and `usage`. Both clean builds with the
pinned dependencies ran the following cases at `-O0` and `-O2`.

| Input to the edited provider | Process status |
| --- | --- |
| Usage text, 29 bytes for cfe and 22 for cod | 41 and 42 respectively |
| Three operands of 1, 3 and 4 UTF-8 bytes, plus a nonempty cfe output path | 17 |
| Reversed three operands | 18 |
| Empty output path for cfe | 22 |

Separate controls exercised repeated and independent owner roles in
both orders. Two launch arguments selected the shared role. One launch
argument and a literal required independent roles. Changing only the
winning result to UInt64 failed at the call. Passing a plain String to
a CString input also failed. A missing index and the maximum UInt64
index aborted before access. A larger index failed translation.

On the **original** sources both translators emitted zero C++ for both
commands. Reading the selected procedures stopped at the region binding
in [Command.cod](../compiler/Command.cod), line 133 for cfe and 139 for
cod. No command executable or successor was built in this comparison.

## Build the usage text

[Command.usage](../compiler/Command.cod) makes a fixed local binding
to a writable builder. The supported product has a single field of the
selected `Utf8BuilderStorage` type. Its own nominal identity still
distinguishes it from a product with the same backing. The receiving
scope supplies both [append methods](../bundled/string/Builder.cod).
Pass the receiver first. The selected method resolves `append_piece`
in its own scope. The generated C++ borrows the stable builder object
throughout that call. No reference to its buffer survives growth.

The snapshot owns a separate immutable string in the lexical scope.
This permits the next call to borrow its bytes even after another
append. These are fixed lexical objects. A field in movable managed
storage needs its own representation. See CoD v0.12.1
[Building and rendering](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/String.md#building-and-rendering).

At [d3d989a6](https://github.com/e-wrks/cod/tree/d3d989a696fdfd7bdbc2fafdc6449e1dced7bdc1),
the [launch comparison](check-launch.py) kept the real `usage` and
builder bodies with temporary `save`, `run` and `report` bodies. The
report measured 37 bytes for cfe and 30 for cod. A separate mutation
appended the builder to itself and then appended more text after
taking the snapshot. The copied three-byte form with its prefix and
newline still measured 11 bytes.

A disposable C++ observer at the temporary report compared the complete
bytes at both optimization levels, including the single trailing LF.
Empty, three-byte and four-byte forms and a 3,000-byte form survived the
mutation. Storage, builder and operation aliases preserved the result.
A missing append target, another backing type and a readonly receiver
stopped translation. With unmodified providers a direct call of `usage`
still stopped on the `text_bytes` binding at Command.cod line 21.
Standard error delivery remains untested through this route.

## Copy the report bytes

[Spelling.text_bytes](../compiler/Spelling.cod) allocates in the
destination supplied by its caller. In [report](../compiler/Command.cod),
`here -> W` supplies the lexical owner. The input loan can have a different
owner. If an input also requires W, check that correspondence before
granting the placement. See CoD v0.12.1
[Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction).

The first lexical client kept a vector alive through the later use.
Today it uses the [same backing operations](#copy-a-filename-in-the-source-list-owner)
as the filename copy.
The fixed binding in the loop permits writes to its target. Fill the
array at its encoded byte count, check the destination index before the
right operand and copy each byte. Return readonly access to that same
object. `SourceBytes` and `FileBytes` denote the same declared array.
Its `ByteOffset` axis excludes a `ByteLength` even with identical backing.
See [Array size and index type](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Collections.md#array-size-and-index-type).
The original comparison covered a fixed lexical result.

At [68db6670](https://github.com/e-wrks/cod/tree/68db667033454c30a6452b71ef5c68136e4138d4),
two clean builds produced the same translator (`cc0377c3`). The
[launch check](check-launch.py) selected the real producer and read
each of the four bytes of both `a界` and `🙌` at -O0 and -O2. Empty text
gave zero bytes. No terminator was included. Separate comparisons
covered a long input, reordered owner declarations, agreement and
conflict with the destination, a different axis and a second array of
the same layout. A direct usage client with unchanged providers stopped
at the protected delivery on Command.cod line 22. The full commands
still refused the tree acquisitions on lines 133 and 139 with no C++.

## Deliver the usage report

Run the [delivery check](check-delivery.py) from the repository root
with the same toolchain and translator as the launch checks.

```sh
python3 -EB translator/check-delivery.py "$exe"
```

The direct client calls [usage](../compiler/Command.cod) with a launch
argument. It reaches the actual `report`, [text copy](../compiler/Spelling.cod),
[with_stderr and send](../bundled/os/file/StandardError.cod).
The [shared driver](../tools/README.md) compiles the unchanged
[POSIX provider](../bundled/os/file/StandardErrorPosix.c) as C11 with
`-D_POSIX_C_SOURCE=200809L -include translator/runtime/cod_native.h`.
Link its object with the generated C++20 units using `-Itranslator/runtime`
and `-I"$out"`. Use `-pthread` in both commands. Keep stderr open and stable with
exclusive access, no pending stdio output and no independent SIGPIPE.

The group occupies the first argument slot. It borrows the lexical
bytes from `report`. Calling the formal runs the group with the current
installation of the resolved symbol. A successful acquisition installs
a new handle. Successful delivery proceeds to flush. Normal and checked
exits restore the previous slot and dispose of the handle. Failed
acquisition creates no such obligation.

The [C interface](runtime/cod_native.h) carries the backing owner, byte
offset and size. The [native accessors](runtime/native_views.inc) check the range
against the current backing at access. A present empty input has a valid
end offset and requires no byte access. A positive I/O error becomes a
checked exception on return from C. A failed transport or malformed
status bypasses this handler. See CoD v0.12.1
[Borrowed locations](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/NativeInterop.md#borrowed-locations)
and [Native handles](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/NativeInterop.md#native-handles).

At [9425b287](https://github.com/e-wrks/cod/tree/9425b2874cd6a570aeecfbb7838ff6dc339f126b),
two clean builds matched `2b5f9394`. At -O0 and -O2 the program
produced the expected usage bytes, one LF
and status 1 for the two command forms, empty input and UTF-8. A closed
descriptor failed acquisition. A readerless pipe failed the write.
Both returned 74. The separate nested client used
[Fault.c](../workloads/delivery/Fault.c) to check counts, partial
output without replay, flush failure and restoration before sending
`host` through the prior writer. A disposable adapter probe followed
a nonzero offset through growth and distinguished malformed status
from checked I/O and transport failure.

This covers synchronous void groups, the two simple catch bodies and
the selected native signatures. Full departure analysis and cleanup
aggregation remain outside this trusted subset. Both complete commands
still stop at `own region tree` with no emitted C++.

## Acquire the syntax tree

The [command](../compiler/Command.cod) acquires one
[SyntaxTree](../compiler/Revision.cod). Resolve the actual result
schema, required root name and target. For the supported flat product
of nullable links, retain the ordered field names and target heads.
Map each null write to its declared position. Install the required root
after those writes. A second product of identical shape cannot take the
place of `Document` in the selected call.

The [private backing](runtime/region.hpp) accepts 32 or 64 at the
width option before acquiring storage. Its eight-byte prefix contains
magic, format and required base alignment. For this layout every offset
field has the same width and alignment. The root slot starts at 8 and
the document at 12 or 16. Growth keeps the controller stable and moves
the payload. Check the count against remaining capacity in wide
arithmetic before multiplying. The 32-bit exclusive end can equal
2³². See CoD v0.12.1 [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#graph-edges-and-backing-movement),
[Required base alignment](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#required-base-alignment)
and [Root access and owner roles](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#root-access-and-owner-roles).

A unique pointer transfers ownership on successful return. Pass the
document location as a backing loan with its offset. The callee can
allocate in that backing. It receives no region root interface.
The caller saves the returned status before its local owner releases
the tree. C exit takes that status afterward.

At [881dd2ec](https://github.com/e-wrks/cod/tree/881dd2ec6c89f84258850af47bddfe7cd565e4ce)
two clean builds matched `17e749c5`. The [delivery comparison](check-delivery.py) exercised both entries
at 64 and with the option changed to 32. Only the body of `compile`
was replaced for the 64-bit client. Both forwarded statuses 17 and 23.
A separate instrumented comparison at -O0 and -O2 reordered the writes,
forced growth by 65,536 slots inside the temporary consumer and read
four absent links through its original loan. One acquisition and one
release surrounded that call. A missing output path skipped both.
4294967360 failed before acquisition. Missing, repeated and unknown
fields, another target and a wrong root stopped translation.

The unmodified commands stop on the first `||` in `compile` at
Command.cod line 108. General record layout, mixed storage and
persistent images remain outside this comparison.

## Check the entry path

[Command.compile](../compiler/Command.cod) rejects a missing source
root before calling [command_entry](../compiler/Discovery.cod).
That predicate copies the text to bytes and checks each segment.
An empty segment must short-circuit before indexing its first byte.
A dot test reads the second byte only for a two-byte segment.
[The final comparison](../compiler/Spelling.cod) checks the length
and then each encoded byte against `__main__.cod`.

Keep `ByteLength` and `ByteOffset` distinct through application.
Adding a length to an offset calls the selected
[declared addition](../bundled/bytes/Storage.cod). Subtracting two
offsets inside `byte_distance` uses intrinsic same-brand arithmetic.
The declared subtraction expects a length on the right. Translation
retains both sides of each short circuit for demand, and evaluation
uses C++ `&&` and `||`. Ordinary operations evaluate inputs once in
written order. `!=` negates the corresponding equality. See CoD v0.12.1
[Numeric brands](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#numeric-brands)
and [Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#standard-operator-vocabulary).

At [ed20ddc3](https://github.com/e-wrks/cod/tree/ed20ddc30439c55af602c6cdd019a8d90546f367),
two clean builds matched `5a0d9c8a`. The [command comparison](check-delivery.py) replaced the remainder of
`compile` after both guards. Both region widths preserved missing
output, missing root and invalid entry reports in order. A separate
client of `command_entry` matched 342 paths at each of -O0 and -O2.
Changing only the selected addition body to return the offset unchanged
made the valid final name fail. Changing its length input to an offset
left no applicable addition. An unsupported sibling on subtraction
also stopped translation.

The complete commands stop while reading the match on `project.texts`
at Command.cod line 117, with zero C++. The statement reader needs the
whole block first. This stop gives no evidence of translating the
preceding `read_project` call. The supported scalar subset covers the
operations on this path. It has no general numeric promotion or
user-defined fixity implementation.

## Probe a file inside the protected call

The [delivery check](check-delivery.py) keeps the
[command](../compiler/Command.cod) through its actual call to
[read_project](../compiler/Project.cod), including the diagnostic
and catch paths. The comparison replaces the reader body with a call
to [file_present](../compiler/Files.cod) on the supplied root as a
file candidate. A temporary continuation after the protected block
returns a known status on success. The real project walk is pending.

The caller supplies its document and a separate writable builder.
A normal false result snapshots that builder and reports the text.
A checked I/O failure skips the snapshot and reports the fixed
read error. Failure delivering either report returns 74 through the
caller's existing tree cleanup.

[The bundled probe](../bundled/os/file/Input.cod) builds a private
handle, opens the file, checks regularity and size, then checks
completion. The size result is unused here. The operation can still
fail and establishes the size for the finish check. The owning local
disposes once after normal return or failure. An absent candidate
returns false without a size or finish call.

Compile the full [C provider](../bundled/os/file/InputPosix.c) as
another C11 unit with the same options as for stderr plus
`-include string.h`. Both buffer directions appear in its interface.
Check the transport before consuming the Boolean byte or the UInt64.
Only 0 and 1 are valid Boolean payloads. See CoD v0.12.1
[Declarations and scalar results](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/NativeInterop.md#declarations-and-scalar-results)
and [Native handles](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/NativeInterop.md#native-handles).

At [f4360b13](https://github.com/e-wrks/cod/tree/f4360b138c8e1b054d91bab2d09383d64ef073e7)
two clean builds matched `99a96cbd`. Both entries at both region widths
accepted empty and nonempty files. Absence delivered the supplied
UTF-8 diagnostic. A directory, dangling final link and non-directory
component reached the checked handler. A disposable C provider and
tree release observer at -O0 and -O2 distinguished invalid bytes
2 and 255 from a failed open that also wrote 255. Size and finish
failures retained their individual cleanup paths. This evidence
does not cover reading the contents. The untouched commands still
stop in the body reader at the match on line 117.

## Read file contents in the project owner

[Files.read_bytes](../compiler/Files.cod) passes its caller's N to B
on [read_if_present](../bundled/os/file/Input.cod). In this comparison
the caller receives the allocation owner through its document loan.
Pass that backing through both calls. A zero offset denotes absence.
An empty file still has a positive offset pointing at its own UInt64
length. The writable target on `input_read_exact` permits the provider
to populate those bytes. Its `const owner D` grants no allocation.
The result becomes available only after a successful read and finish.
See CoD v0.12.1 [Root access and owner roles](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#root-access-and-owner-roles)
and [Borrowed locations](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/NativeInterop.md#borrowed-locations).

The [backing](runtime/region.hpp) keeps used extent separate from
capacity. Check padding, length header and data against the actual
width before growing. Double capacity within that limit or take the
larger requested extent. A 32-bit graph can now require eight-byte
base alignment. Record the increased requirement without changing
the stored link width. As in the earlier
[generated C algorithms](https://github.com/e-wrks/cod/blob/9bf9628ac8fc7543f678946bfef8bcc8cffc5249/Seed/Runtime.lean#L97-L133),
a live selection carries the owner and an offset. Only the immediate
access resolves the current base. Neither the controller nor a C++
container lives in the movable payload.

At [3e912d5d](https://github.com/e-wrks/cod/tree/3e912d5d82a7783ed3cbc9a0665e076123e35aef)
two clean builds matched `8fed4bd2`. The second [file comparison](check-delivery.py) used a temporary
`read_project` and a temporary continuation after the protected block.
It read another 65,792 bytes before sending the first file through
stderr. Both commands at both widths reproduced an empty file, binary
and UTF-8 data, and the corresponding real entry source. A missing
file took the null arm. The complete commands still stop at the
projection in `case project.texts` on Command.cod line 117.

A separate observer at -O0 and -O2 checked both widths and commands.
It verified the document and first array through their original
offsets after growth. Truncating the file or adding a byte just before
the read skipped finish. Changing its size just before finish also
prevented delivery. All three failures disposed of the file and
released the tree. These are checks of the existing POSIX provider
with injected file changes.

## Select the file for the first load

[read_project](../compiler/Project.cod#L135-L155) creates a writable
`Sources` in its lexical owner and a writable `Reached` in the document
owner N. Their bindings stay fixed. All the pointer slots start at zero
and can be rebound. Each slot retains its own resolved target and access.
For example, `findings` points to a readonly `ProjectFinding` and `last`
to a writable one. The lexical backing uses the default 32-bit format.
The other backing keeps the width chosen in `new_tree`. See CoD v0.12.1
[Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#binding-access-and-placement)
and [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#graph-edges-and-backing-movement).

[load](../compiler/Project.cod#L112-L131) maps the source role to an
acquisition demand. A byte represents each simple UInt8 enum here.
Resolve an ordinary binding first, then look for an unbound member in
the annotated enum. Keep the defining enum through checking. For example,
`ReadProject:Demand` cannot supply `ProjectFile:SourceRole` even though
both have code zero. The selected [project_request](../compiler/Discovery.cod#L19-L24)
controls which root [host_file](../compiler/Project.cod#L26-L32) appends.
See [Expected enum members](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#expected-enum-members).

At [118ef368](https://github.com/e-wrks/cod/tree/118ef3689ed3c8783b46b0a28fc57058aa05f8f3)
two clean builds matched `ed8c6401`. The last [delivery comparison](check-delivery.py) keeps both entry
files, the protected call and the prefixes through `read_bytes`.
Temporary continuations send the bytes or report absence, return the
load result and supply observable command statuses. Both commands
read the project bytes when the same path had different contents
under each root. Changing just the role to `BundledFile` selected the
other bytes. Removing either root affected only its own demand.

A separate generated C++ observer at both widths checked the three
records and their owners, forced both backings to move and recovered
65,536 bytes and the original null links. A nearer value named
`ProjectFile` changed the root. A Boolean of that name, a different
enum with the same code, a repeated field and a lexical `Reached`
all stopped translation. Publication, analysis and linking are still
pending. Unchanged command bodies stop at `case project.texts` before
emission.

## Copy a filename in the source list owner

[Discovery.note_source](../compiler/Discovery.cod#L68-L91) calls
`text_bytes(path) where [D -> W]`. D comes from the writable source
list. The input text can belong to another owner. Both this call and
`report` use the same [producer](../compiler/Spelling.cod#L73-L78).
A [placed result](src/CoD/Calls.hs) passes the backing selected by the
owner argument. The return carries the same controller and a positive
array offset. Optional results can also return offset zero. Resolve byte
access through the current base after evaluating the right operand.
The one backing representation removes the lexical vector and the
corresponding native input flag. Rebuild C providers with the matching
[header](runtime/cod_native.h). Compile generated array clients with
`-Itranslator/runtime` even without native calls.

A supplied group allocating in `here` needs the lexical backing of the
supplying activation. Include the group when deciding whether to emit
that backing. The handle for delivery comes from the active installation
when the group runs. See CoD v0.12.1 [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#graph-edges-and-backing-movement)
and [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access).

At [57ccfed6](https://github.com/e-wrks/cod/tree/57ccfed63b4b544903cfc7bfdd0b306032269f35)
two clean builds matched `21f80b1e`. The [delivery comparison](check-delivery.py)
now runs through package and availability selection. In place of the
publication lookup it copies the filename with [copy_span](../compiler/Spelling.cod#L87-L95)
in D, which moves the backing before the first byte read. It checks
the package, the reading or absent state and both copies for each root.
A separate caller copied empty, multibyte and 66,000-byte inputs in
the document owner at both widths and both optimization levels.

At 118ef368 a group containing the only `make Sources` in a routine
could refer to an undeclared C++ variable. The same callback-only
client compiled at -O0 and -O2, returned 13 on success and 74 with
stderr closed. The nested delivery check also allocates its inner
message inside the supplied group. The untouched commands still stop
before emission at the match on `project.texts`.

## Compare paths through the byte array accessor

[find](../compiler/Discovery.cod#L50-L65) needs equal path contents.
[Spelling.same and matches](../compiler/Spelling.cod#L74-L86) call
[Bytes.@byte_length](../bundled/bytes/Storage.cod#L11-L17) through the
effective byte array type. The short readonly receiver binds `self`
without granting allocation. Its body obtains the array count and calls
`byte_distance` to produce a length. Each index addition in the loop
uses the selected offset and length operation. See CoD v0.12.1
[Short and explicit instance receivers](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#short-and-explicit-instance-receivers).

At [4d6bf5d4](https://github.com/e-wrks/cod/tree/4d6bf5d4ffe15a1758596b657038b8c7c18092b5)
two clean builds matched `dd514391`. The [launch check](check-launch.py)
compared two copies in one backing at -O0 and -O2, including empty
inputs, the byte span [2,6) and a last-byte difference at equal length.
Changing only the accessor to return zero changed the outcome for equal
nonempty paths. A separate comparison retained the result through a
consistent accessor rename. A missing accessor stopped at the caller.
An unknown name in its body stopped at the declaration file.

This checks the comparison used by lookup. Traversing the publication
list is separate. Unchanged command bodies still stop at `project.texts`.

## Find and update a publication

[Discovery.note_source](../compiler/Discovery.cod#L68-L91) distinguishes
two packages containing the same path. [find](../compiler/Discovery.cod#L50-L65)
walks the list by copied offsets and compares the package before calling
`same`. A matching arm saves the selected location independently of the
cursor. The result permits an update to the existing record. The
`const owner D` in `find` withholds allocation even when that record
is writable. Only the allocating caller extends the list.
See CoD v0.12.1 [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#binding-access-and-placement)
and [Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction).

The [private layout](src/CoD/Layout.hs) aligns each field in declaration
order, then rounds the extent up to the strongest alignment. As in
[the earlier placement algorithm](https://github.com/e-wrks/cod/blob/9bf9628ac8fc7543f678946bfef8bcc8cffc5249/Seed/Code.lean#L196-L227),
a link needs the target identity and its own width. A self link
can therefore precede the completed layout of its target.

| Actual link width | Publication field starts in bytes | Extent | FileOrigin.path |
| --- | --- | --- | --- |
| 32 bits | 0, 4, 8, 12, 16, 24, 32 | 40 | 4 |
| 64 bits | 0, 8, 16, 24, 32, 40, 48 | 56 | 8 |

The UInt64 brand for depth requires eight-byte alignment in both.
Keep the parent offset while reserving and initializing its nested
`FileOrigin`. Resolve the current base for the store of the completed
origin. Write `sources.first` after the new node has its previous-head
link. See [Required base alignment](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#required-base-alignment).

At [bc4a0346](https://github.com/e-wrks/cod/tree/bc4a0346fb31ecbdfcccbbb2a81da41405c9dbd6)
two clean builds matched `b105016f`. The [direct client](check-launch.py)
added an observer in a private copy of Discovery. Lookup and insertion
ran unchanged at both widths and -O0 and -O2. After three probes, two
reads changed the older entries to reading and absent. The newest path
remained present. Inserting an allocation into `find` stopped translation.

A disposable C++ observer forced movement on every reservation and
then allocated another 65,536 bytes. It checked all three records,
the package and path of each origin, zero depth, absent optional links
and the final null link. Changing the filename owner or the depth brand
stopped translation. The [load comparison](check-delivery.py) now keeps
the entire lookup and insertion after the filename observation. The
temporary client still replaces analysis and later continuations.
Both complete commands still stop before emission at `project.texts`.

## Initialize the two parser roots

[Project.analyze](../compiler/Project.cod#L81-L89) calls
[pcl's fresh_run](../bundled/pcl/Run.cod#L9-L26) before indexing the
source lines. It requests a 64-bit parser even when the document has
32-bit links. The caller can reach both declared roots without selecting
the names of the session's embedded types.

At [870f089d](https://github.com/e-wrks/cod/tree/870f089dac3f12434034e31e539b19a83a24ded3/translator)
[formation](src/CoD/World.hs) carries the ordered root declarations and
their required storage through publication. An inline field needs the
target's full extent and alignment. A graph link needs one slot of the
actual owner's width. [Layout](src/CoD/Layout.hs) follows only inline
dependencies and stops on a cycle. The figures below describe this
private representation in bytes. Both products have alignment eight.

| Link bits | ParseSession extent | state | hints | error | outcome | Diagnostic extent |
| --- | --- | --- | --- | --- | --- | --- |
| 32 | 104 | 8 | 48 | 72 | 96 | 32 |
| 64 | 112 | 8 | 48 | 80 | 104 | 40 |

[The checker](src/CoD/Calls.hs) assigns each root its declared slot and
checks the field names, transfers and target types before output. This
subset requires one explicit initializer per member. The generated code
checks the requested width before acquisition, constructs the targets in
written order and installs each completed target by offset. The producer
owns the graph until delivery. A later reservation can move the backing.
An embedded location retains its controller and offset, with access and
allocation authority inherited from the containing loan.
See CoD v0.12.1 [Region construction options](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#region-construction-options),
[Root access and owner roles](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#root-access-and-owner-roles)
and [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#graph-edges-and-backing-movement).

The [narrow client](check-launch.py) selected the region through a
renaming and declared its own unrelated Hints. It saw EmptySuccess
(ordinal 2) and NoUnexpected at both widths. A disposable copy reversed
the root initializers, changed both enum values and wrote nonzero fields
including 255 and 4294967360. Both clients passed at -O0 and -O2.
Duplicate roots, a different brand on a word field and 256 for a byte
were refused. A C++ observer of the generated producer forced movement
on every reservation, retained both roots and embedded locations through
another 65,536 bytes and checked their offsets, contents and null links.
Widths 0, 4294967360 and maximum UInt64 failed construction.

The [load comparison](check-delivery.py) now keeps the original call
from load into analyze and the acquisition there. It observes the input
in place of source_lines and the remaining analysis. The command and
publication observers still replace later work. The actual entry selects
ProjectFile. A separate edit selects BundledFile. Both use a 32-bit
document and 64-bit parser.

Two clean archives of 870f089d with shared pinned dependencies produced
identical translators (SHA-256
`5d099dfdc186139a9de1bcccb1ad785bb8e39c01a54bc1ea2ccfbe189aa12beb`),
RequireOperand trees and per-entry source lists. Both passed the source,
meaning, launch and delivery scripts. The two unmodified command entries
each selected 101 sources including 24 pcl files. Both still refused
at [Command.cod 117:17](../compiler/Command.cod#L117) before producing
C++. These checks establish acquisition in the edited load client.
Running the production parser on this route remains ahead.

## Index the acquired source

At [7e4ec39c](https://github.com/e-wrks/cod/tree/7e4ec39c79f661561f41bdac182cf6165a0b4072/translator),
[Project.analyze](../compiler/Project.cod#L85-L88) can call the original
[source_lines and index_lines](../compiler/SourcePosition.cod#L29-L53).
The first walk starts the count at one and adds one per LF. The second
stores zero and the byte position after each LF. A final LF therefore
places an entry at EOF. CR and the individual bytes of a UTF-8 character
all contribute to the byte position.

| [Array](../bundled/pcl/SourceStorage.cod#L14-L15) | Count and index | Stored element |
| --- | --- | --- |
| SourceBytes | ByteOffset | UInt8 |
| SourceLines | UInt64 | ByteOffset |

The [formed signature](src/CoD/Contract.hs) retains the array key,
axis and element identity through publication. Only the byte shape
can supply the supported native byte loans. A fresh index can pass to
the writable lines parameter under a const owner. The returned loan
is readonly. See CoD v0.12.1 [Array size and index type](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Collections.md#array-size-and-index-type).

For the local counters, `<-:+` reads one local slot, applies the
selected addition and transfers the result back to that slot. The
right side of `lines[next] <- i + 1:ByteLength` calls the
[declared overload](../bundled/bytes/Storage.cod#L20-L23). Select and
check the destination index before evaluating that right side. See
[Symbolic tokens and operations](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#symbolic-tokens-and-operations).

The [backing](runtime/region.hpp) stores an eight-byte count followed
by the selected one- or eight-byte elements. It checks the count against
the remaining byte budget before multiplication and checks the aligned
reservation before growth. The source and the index can share the
document's backing. Only their offsets and the stable controller survive
the allocation between the two walks.

* [Launch](check-launch.py) checked an empty input and a single line
  without LF, both giving `[0]`. The UTF-8 text `界` followed by CR LF LF
  gave `[0, 5, 6]`. A 256-byte line followed by LF gave `[0, 257]`.
  A ByteOffset as a slot index and a ByteLength as an element both
  stopped translation. A disposable change to the selected addition
  returned its first input. The latter two results changed to
  `[0, 4, 5]` and `[0, 256]` at both optimization levels.
* [Delivery](check-delivery.py) kept acquisition and indexing in the
  edited load client. It inspected the index and delivered the original
  bytes before read_module. The cod client requested a 32-bit document,
  cfe 64 bits. Both ran the project entry and a separate bundled probe.
* A disposable caller of the generated producer forced movement and
  checked the raw slots after a further 1 MiB allocation at both
  widths and optimization levels. A separate backing probe refused
  overflowing extents and out-of-bounds slots. Changing the native
  writer's byte formal to SourceLines stopped translation before output.

Two clean archives of 7e4ec39c with shared pinned dependencies produced
identical executables (SHA-256
`2681ecb408d8b01230c7c7a99469894f87614adf7224b30ba215a78eaea0915a`),
RequireOperand trees and per-command source lists. Both passed the four
translator scripts. Each original entry still selected 101 files including
24 pcl inputs and refused at [Command.cod 117:17](../compiler/Command.cod#L117)
before output.

## An escaping supplied group failure

**Earlier failure at 7e4ec39c.** A receiver with
`try { run() } catch (inside:const IOException) {}` intercepted a failure
from its `here run() -> void` input. The supplier called
`around() { val exists <- file_present(path) }` inside a try returning
74 on IOException. Giving it a path through an ordinary file triggered
ENOTDIR. Both -O0 and -O2 returned the normal 13 instead of 74.
The existing delivery comparison has no such intervening catch.

A group-local
handler can handle its own failure. An escaping failure must bypass
handlers around invocation or forwarding and reach the supplier.
A failure in the receiver's own work still follows its local path.
See CoD v0.12.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access).

At [5490efc1](https://github.com/e-wrks/cod/tree/5490efc1d6605ac3d764685d89d99e41a10683a5/translator),
the [emitter](src/CoD/Cpp.hs) gives a call supplying a group a live
destination. Only an IOException leaving the group becomes a private
[transfer](runtime/delivery.hpp) to that destination. Forwarding the
callable keeps its original target. Intermediate calls let the transfer
pass through cleanup. Only the matching call delivers the IOException
to the supplier. This leaves the separate void return target and the
receiver's handling of its own failures intact.

[Delivery](check-delivery.py) ran the following cases at -O0 and -O2.

| Operation | Observable result |
| --- | --- |
| Forward a group through two intervening catches | A regular file gave 13. ENOTDIR reached the supplier and gave 74. |
| Handle ENOTDIR inside the supplied group | The group completed and the supplier returned 13. |
| Invoke a previously supplied group within the group passed to with_stderr | Success wrote exactly `supplied` and returned 13. A write to /dev/full reached the original supplier and returned 74. |
| Close standard error before acquiring the writer | The receiver handled the acquisition failure and the supplier returned 13. |

In a disposable copy of the generated entry, removing the target
comparison changed the nested write failure to 13 at both levels.
The inner supplying call delivered the error too early. The direct
ENOTDIR reproduction without the forwarder also gave 74 on the
corrected translator. This covers the checked IO path of the supported
single-brace groups. At this revision the typed inline input of
[read_module](../compiler/Revision.cod#L130-L135) still needed translation.

Two clean archives of 5490efc1 built byte-identical translators
(SHA-256 `5b5cd1dcd6f4f1642319d6a8a8eac63fa39fd091ec594beb9b63f5678e0eb13f`)
and identical RequireOperand C++ trees. Source, meaning, launch and
delivery checks passed in both, including the two document widths.
Each complete command still selected 101 files including 24 pcl and
stopped at Command.cod 117:17 before emitting any C++.

## Supply the file request

At [ff86a9a0](https://github.com/e-wrks/cod/tree/ff86a9a031775db755b176db1f04ca73c94218d7/translator),
[analyze](../compiler/Project.cod#L81-L90) supplies a group that calls
`request` on a readonly FileRequest. The ordinary inputs establish
two owner correspondences at [read_module](../compiler/Revision.cod#L130-L137).
The query lives with the document in N. The readonly DiagnosticBundle
must remain available in P alongside the parser session after the
private ModuleWorld closes. See CoD v0.12.1
[Declaration and call clauses](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#declaration-and-call-clauses)
and [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access).

At that revision [Calls](src/CoD/Calls.hs) required a single candidate
for this inline form. It checks the ordinary inputs, binds the query under the actual
owner corresponding to its formal role and checks the group in the
supplier's scope. The receiver checks the actual query on invocation.
Both product loans retain their controller and offset. A competing
overload, an unsupported signature or a missing owner stops translation.

The [delivery comparison](check-delivery.py) keeps the call, the
header and [new_world(32)](../compiler/Formation.cod#L220-L224).
The temporary receiver passes the acquired bytes as the query path
and constructs a bundle with size 43. The temporary request allocates
through the captured Reached owner before reading that path. Both
package probes delivered their exact, different contents for one
spelling. The caller read 43 after the receiver returned. A directory
probe inside the request crossed the receiver's catch and produced
`error: cannot read project` with LF and status 1 through compile.

In a separate disposable comparison the receiver installed the writer
around invocation. The request used it directly. Moving the backing on
every allocation, including another allocation in P after constructing
the bundle, preserved the bytes and size at -O0 and -O2 with cod's
32-bit test document and cfe's 64-bit one. Switching the query role
to P, supplying the document as query, constructing the bundle in N,
returning the session or writing through the result each prevented
output. These probes leave actual request discovery, the
[progress installation](../compiler/grammar/Progress.cod#L24-L27)
and parser execution pending.

At ff86a9a0 the receiver selected FileRequest and DiagnosticBundle.
A mini-client selecting only the procedure and its input storage
lacked the query layout when that type arrived only through the
procedure signature. Field access stopped there. A later change
[carries the callback parameter layout](#supply-both-collection-groups).

Two clean archives of ff86a9a0 produced identical executables
(SHA-256 `92499630773f1adcb7f1c48a764ab44054fd55df661537416cc50ea19c5d334a`)
and RequireOperand C++ trees. Both passed source, meaning, launch
and delivery. Each command selected 101 files including 24 pcl.
Both complete entries still stopped at Command.cod 117:17 with no
C++ tree.

## Return to the progress provider

At [dbf16dc3](https://github.com/e-wrks/cod/tree/dbf16dc3ba565f731931ddac0e08bc0cdfdf1f5a/translator),
[read_module](../compiler/Revision.cod#L130-L137) selects
[with_progress](../compiler/grammar/Progress.cod#L24-L27) with
`[DiagnosticBundle -> T, P -> O]`. The label T belongs to the selected
procedure. The enclosing procedure also uses T for the path owner.
The supplier must return a readonly DiagnosticBundle in P.
The receiver's const owner O cannot allocate there.

[The translator](src/CoD/Calls.hs) checks this one type and one
const owner contract with a single candidate and explicit labels.
It checks the concrete result at the call. The receiver can invoke the
supplied callable, save the opaque loan and return it without a product
layout. The same C++ procedure can therefore forward a controller and
offset for different products. Its demanded body still determines
which calls execute. Access to an unsupported field on the abstract
result or an attempt to allocate in O stops translation.

Unlike the [query group](#supply-the-file-request), each invocation of
the double-brace body has its own return, cleanup and lexical owner.
Captured slots keep their owners. See CoD v0.12.1
[Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access),
[Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction)
and [Specificity of input owner equalities](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#specificity-of-input-owner-equalities).

[The delivery comparison](check-delivery.py) keeps the actual
invocation and replaces the installation with an earlier call to
`read()`. The two requests delivered two copies of the bytes.
The first local return thus allowed the provider to continue.
Two inner snapshots and two uses of the outer snapshot each selected
the repeated-owner overload (29). Pairing outer and inner snapshots
of that same builder selected independent owners (11). The draft with
a single lexical owner chose 29 for that mixed pair and failed its
assertion at both optimization levels.

Separate -O0 and -O2 comparisons on the edited cfe client changed
the receiver to return the saved first loan and renamed and reordered
the explicit binders. One request ran. Another comparison substituted
[Outline in N](../compiler/Parser.cod#L4925-L4934) as the result,
retained two calls and delivered a third copy through the returned
source link. This used the Outline declaration in a temporary receiver.
Changing just the type argument to a different product with the same
layout or changing just the owner argument to N prevented emission.
Restoring the real provider on this bounded path stopped both entries
at Progress.cod 25:12 on `effect init` with no output tree.

Two clean archives of dbf16dc3 agreed on the executable
(SHA-256 `9727a3e86c8511e2660ce4388fa60d5c8501485e967c3a6d69477bb09414e5ca`),
the RequireOperand C++ tree and both inventories. Source, meaning,
launch and delivery passed twice. Each full command selected 101
files including 24 pcl and stopped before C++ at Command.cod 117:17.

## Install the parser progress state

[Progress.cod](../compiler/grammar/Progress.cod#L8-L35) installs a fresh
DiagnosticProgress for the duration of `with_progress`. The two fields
start false. Recording a local finding must leave the dependency flag
alone. After a nested read the caller needs its own edited state again.
See CoD v0.12.1 [Selecting cap members](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Modules.md#selecting-cap-members),
[Initializing a bits symbol](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#initializing-a-bits-symbol)
and [Writing a field of an installed bits value](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#writing-a-field-of-an-installed-bits-value).

At [1a8f328f](https://github.com/e-wrks/cod/tree/1a8f328f4e4c007789b41167e0c5ffd408dbc9e2/translator)
the [formed cap](src/CoD/World.hs) identifies the declaring cap's private
member and the declared payload type. The cap has no runtime instance.
[Selection](src/CoD/Calls.hs) uses the product's constructor family.
The supported grouped constructor has a single arm with Boolean inputs
and explicit writes to every Boolean field. Arm parameters receive
arguments by position. The field names determine the destination offsets.
The generated constructor returns the initialized descriptor before the
[activation](runtime/delivery.hpp) publishes it. Until then a symbolic
read still sees the preceding binding.

At [48476f64](https://github.com/e-wrks/cod/tree/48476f6432b62f25e90a6916df7f52f0d12ddd4f/translator)
the [emitter](src/CoD/Cpp.hs) reads the current binding at use and
saves the selected controller and offset before evaluating a field
assignment. The activation restores installations in reverse order
while their lexical backing is live. The translator currently accepts
one directly declared private `val` through its qualified name.
Inherited lookup and short member selections remain unsupported.

- [Delivery](check-delivery.py) keeps Progress.cod unchanged for the
  project probe. The supplied callback calls the actual progress helpers.
  The bundled probe inserts a first invocation, checks the edited local
  flag and marks dependency failure before invoking the callback again.
  The surrounding read and request bodies still use the bounded
  [comparison](#supply-the-file-request).
- [The nested comparison](check-meaning.py) receives asymmetric inputs
  and writes in reverse field order. A branch installs the inner value
  using the previous binding. The edited outer flags survive both normal
  return and checked native failure. At -O0 and -O2 the original and a
  consistent rename exited 7. Feeding the second input to both fields
  or removing the outer edit failed the assertion. An unknown member,
  a repeated destination and an unhandled arm statement each prevented
  output.

Two independent clean archives of 48476f64 agreed on the executable
(SHA-256 `1220b6acf322af196c0b3d43c7c86fd119bd3c45453fcbda2198abe86a7f8f46`),
the RequireOperand C++ tree and the two source inventories. Both passed
source, meaning, launch and delivery checks. Both complete command
entries still select 101 sources including 24 pcl and stop before
emission at Command.cod 117:17. At that revision the next operations in
read_module were its unit and diagnostic allocations.

## Place the records before collection

[read_module](../compiler/Revision.cod#L130-L141) allocates four records
inside the full callback. [new_unit](../compiler/Parser.cod#L4913) has
no input from which to infer its destination. The label in
`where [N -> N]` selects the callee's owner parameter and the actual
supplies the document owner. [diagnostic_scratch](../bundled/pcl/WorkingDiagnostics.cod#L18)
borrows the original issue readonly. The declared `owner P` lets the
callee allocate another diagnostic in the same parse run. The returned
loan allows writes to that new record. The resolutions belong to D and
the bodies to N. See CoD v0.12.1
[Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction)
and [Declaration and call clauses](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#declaration-and-call-clauses).

At [cbe3c63d](https://github.com/e-wrks/cod/tree/cbe3c63deaf9c0d75fd93a557914160b2c2ff3b7/translator)
[the delivery comparison](check-delivery.py) keeps the call of
[parse_source](https://github.com/e-wrks/cod/blob/cbe3c63deaf9c0d75fd93a557914160b2c2ff3b7/compiler/Revision.cod#L180-L187), its filename in W
and the null failed-request link in N. At the first `collect` a temporary
body copies the input bytes from I into N for the probe request. A direct
link to the input would assume that I equals N. Storing either the input
or the filename there failed translation, as did moving the resolutions
or bodies to the other's owner, omitting the unit placement, changing P
to a const owner or writing through the original loan.

The forwarded request delivered the selected project's or bundled
library's bytes. A checked failure crossed the temporary receiver's catch
to the original supplier in analyze. The temporary Bindings returned
readonly in W with the actual operators from that private world. The
outer callback returned a probe bundle in P, still usable after W retired.

In a separate comparison every allocation moved the backing. With
document, run and private world widths of 32/64/32 and 64/32/64,
the generated caller observed the 17 unit links, four resolution links
and two body links still null. The operator link led to the original root.
The scratch offset stayed 37 and the original stayed zero. Both -O0 and
-O2 returned 23 with the expected bytes on the edited bundled path.

Both clean archives of cbe3c63d produced identical executables
(SHA-256 `172ad2c8b0dd5db9cad06db4f3359af77c2bd51aabb880e75def74fa2c0f183f`),
RequireOperand C++ trees and command inventories. Both passed the
source, meaning, launch and delivery checks. The unedited commands
selected 101 sources each including 24 pcl and refused at
[Command.cod 117:17](../compiler/Command.cod#L117) before emission.
The [two groups supplied to collect](https://github.com/e-wrks/cod/blob/cbe3c63deaf9c0d75fd93a557914160b2c2ff3b7/compiler/Revision.cod#L187-L208)
were the next operation at that revision.

## Supply both collection groups

[parse_source](../compiler/Revision.cod#L200-L215) supplies two groups
to [collect](../compiler/Parser.cod#L5053-L5069). The overload with
only one group cannot receive these inputs. At
[a8e019f0](https://github.com/e-wrks/cod/tree/a8e019f067c1c300dfaaa7c82d5c117e2685188c/translator)
[the translator](src/CoD/Calls.hs) checks the headers and matches the
leading groups and ordinary inputs before checking the bodies and
consuming the result. If the ordinary arguments and group count still
leave competing candidates, this subset refuses the call. It cannot
choose from the expected cursor or a use inside a callback.

The unit establishes N. The first group can edit the supplied Request.
The second borrows Statement readonly. Passing a loan on to a procedure
that allocates requires an independent grant from the supplier.
See CoD v0.12.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access)
and [Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction).

Revision selects Request but does not name Statement. During publication
[world formation](src/CoD/World.hs) includes the storage descriptions
of checked callback inputs and their inline dependencies. The receiving
world reconnects their defining keys locally. A pointer still needs only
its target key and access. No method, spelling or extension grant comes
with this layout.

- In [the bounded delivery client](check-delivery.py) the first group
  changed `published` and forwarded the file request. The receiver
  observed the edit. The second group read 31 and 71 from the statement
  and left 71 in the captured scratch diagnostic. The receiver returned
  null in N. Skipping the edit or the second invocation failed an assertion.
- Reversing the declarations, keeping only the two-group overload or
  declaring an unrelated local Statement with Boolean fields retained
  exit 23 and the exact bundled bytes at -O0 and -O2. Removing the
  two-group overload, naming the hidden type directly, writing through
  the statement or changing the cursor owner prevented output.
- A separate client reached a hidden FileRequest through a re-export.
  A local homonym supplied no extra fields. A writable callback input
  under a const owner allowed an edit but could not be passed to an
  allocating helper. An independently hidden result lacked its layout
  in this comparison. Later work covers [records returned to an explicit
  destination](#clear-a-provider-gap-in-its-owner).

The temporary overload and groups exercise the call boundary. The
parser still needs its actual collection body, discovery and reporting.

Two clean builds of a8e019f0 agreed on the executable
(SHA-256 `d28be59e89f37e3a56c639eb49f9eb6f5bc874541140d78394d34f2b7167c95a`),
RequireOperand C++ tree and source inventories. Source, meaning,
launch and delivery passed in both. Each unedited entry selected 101
sources including 24 pcl and stopped at Command.cod 117:17 without
a generated tree.

## Keep the token through nested calls

[collect](../compiler/Parser.cod#L4876-L4898) needs two separate
allocations before the first look at its input. Pending holds twelve
null links in N. The token belongs to this invocation of collect.
[new_lexeme](../compiler/TokenReader.cod#L24-L26) constructs the
[Lexeme](../compiler/Lexer.cod#L11-L15) directly in the owner passed
as `here -> L`. The two ByteOffset writes precede the token kind in
the initializer, although the kind comes first in storage.

At [9750e61a](https://github.com/e-wrks/cod/tree/9750e61acd2ddbedaa713ace862b8978e5208e04/translator),
[the reader](src/CoD/Body.hs) distinguishes a group from a full
callback at the adjacent opening braces. [Resolution](src/CoD/Resolve.hs)
keeps the outer slots and checks a local void return for each full
callback. A return from a group inside one of these callbacks also
targets that callback. See CoD v0.12.1
[Adjacent opening braces](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#adjacent-opening-braces)
and [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access).

[The delivery comparison](check-delivery.py) edits private copies of
both source roots. It keeps the real [during](../bundled/pcl/Parsing.cod#L43-L50)
and [item](../bundled/pcl/Parsing.cod#L160-L163) headers and substitutes
a single invocation for each provider body. The inner callback sees
zero offsets and End, sets `past` to 17 and returns. The outer callback
observes 17, writes 47 and returns to collect, which sees 47.

At -O0 and -O2, moving End to ordinal one kept the expected exit 23
and exact bundled output. A separate observer forced movement, checked
the pending links under 32- and 64-bit owners and read the token after
another 65,536 lexical bytes. Changing the initial kind to Word, starting
at a nonzero past or dropping the outer edit failed an assertion. A
wrong result owner, owner label, offset brand or missing initializer
prevented translation. [The nested return comparison](check-meaning.py)
exited 7 after a group returned from its immediate supplier.

Two clean archives of 9750e61a agreed on the executable
(SHA-256 `288e79a4a5c8424c4b0a7224913dbe8b1d4e1882c0d4fdf61f8fc5bc47d116ad`),
RequireOperand C++ tree and command inventories. Source, meaning,
launch and delivery passed twice. The original commands still select
101 sources each including 24 pcl and stop before C++ output at
Command.cod 117:17. The real during needs the cut count restored
after the callback and the active input view installed during it.

## Restore the cut count

[During](../bundled/pcl/Parsing.cod#L43-L50) saves the count before it
invokes the parser. Under CoD v0.12.1
[Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#deferred-registration-and-execution)
the assignment reads the slot when the enclosing full scope drains.
At [f6ccd083](https://github.com/e-wrks/cod/tree/f6ccd0831089aca3a36a13a6e5c5ea7f8192a3c0/translator)
the checked block admits one discarded assignment from a UInt64 local
to a field of a product parameter whose binding stays fixed. The
activation keeps the referenced slot alive even across a branch exit.
The write uses the owner's current backing and the saved offset.
Reached blocks run in reverse order with installations still live.
Rebinding the parameter, nested selections such as
`session.session.cuts`, general deferred bodies and failure aggregation
remain outside this support.

In [the private delivery copy](check-delivery.py), the inner callback
changed 0 to 5. The next continuation saw 5 and collect saw 0 after
during returned. This comparison omitted view reception and installation
and used a bounded item. A separate native trace at both optimization
levels saw writes of 19, 19 and 7 before restoration and disposal on
early return and checked I/O failure. FIFO order gave 7, 19, 19 and
capturing values at registration gave three 3s. Both changes broke the
observation. Direct process exit skipped the drain.

Both clean builds of f6ccd083 agreed on the translator (SHA-256
`5a43a28316f8e47c78c869618be23bca5a277cd3fc7d1d5a471c761be9436073`),
RequireOperand C++ and both inventories. Source, meaning, launch and
delivery passed twice. Each original command selects 101 sources
including 24 pcl and stops at Command.cod 117:17 before emission.

## Receive the parser input view

[The parser](../bundled/pcl/Parsing.cod#L25-L50) needs the source
bytes and line index in S and the writable session and diagnostic in P.
CoD v0.12.1 [Lexical record results](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#lexical-record-results)
and [Lexical records](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#lexical-records)
distinguish the fixed slots from access to their targets.

At [4e4908ae](https://github.com/e-wrks/cod/tree/4e4908aee853ab4a3621e241df6a2db023d42aca/translator),
the translator resolves the view head and pairs its owner parameters
by position. It checks each target and prepares the loans once in
written order. Each label selects its declared slot. Reception binds
`current` only after the whole result arrives. The descriptors retain
owners and offsets. Naming the slots grants no allocation authority.

The [private delivery comparison](check-delivery.py) keeps the actual
borrow_input and reception. A temporary observer reads the source
and final line start, sets cuts to 2 and writes diagnostic offset 33.
The callback sees both writes. In a separate copy, reversing the
return entries, renaming both view binders and growing each backing
by 524,288 bytes after receipt preserved the exact bytes and status 23
at both optimization levels. Missing or duplicate labels, exchanged
roles, wrong target types, weakening the session to readonly and
ordinary reference reception all stopped before output.

Both clean archives agreed on the executable (SHA-256
`1833080c15e50a281dcb788c30071e07b98f31fd2ae250c88615ccbf232ae56f`),
RequireOperand C++ and inventories. Source, meaning, launch and delivery
passed twice. Each complete entry still selects 101 sources including
24 pcl and stops at Command.cod 117:17 before emission. This result
covers fixed reference fields. Installing the private view symbol and
invoking item through it remain separate steps.

## Borrow the active input

[The parser’s during procedure](../bundled/pcl/Parsing.cod#L43-L50) installs the private
`Parsing::@active` view. Under CoD v0.12.1
[Borrowing a lexical record](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#borrowing-a-lexical-record)
the installation borrows the live slots and their owner associations.
[Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction)
allows allocation in P here. S remains nonallocating even if the caller
supplies one owner for both roles.

At [7d0a1605](https://github.com/e-wrks/cod/tree/7d0a1605537d561cbde8858ccb91369a8c50b7e1/translator)
the full activation keeps the descriptors live through the drain.
Installation checks the nominal view, corresponding roles and authority
before borrowing its slots. [The delivery comparison](check-delivery.py)
keeps [item](../bundled/pcl/Parsing.cod#L160-L163) and
[succeed](../bundled/pcl/Checkpoint.cod#L63-L67). The writable session
under a const owner lost its retry link, reset error.recovery from 42
to zero and changed ConsumedFailure to EmptySuccess. The adjacent
error.offset stayed 77. The comparison bounds child before rejection.

A separate nested call used a 32-bit outer run and 64-bit inner run,
renamed and reordered the symbol owner binders and grew the backing by
262,144 bytes per edit. Each return restored the outer offset 31 before
a further edit to 43. Both counts returned to zero. At both optimization
levels normal completion returned 69 and ENOTDIR returned 57 after a
checked departure. Weakening P or demanding allocation in S refused.

**Retained owners.** At 54ff1e8c saving
`view captured := snapshot(Env::@active.cell)` before a nested
installation selected the shared-owner overload for the saved and
current cells. It returned 29 instead of 11 for both callback forms.
The symbol declaration alone cannot establish that equality. The
[corrected subset](check-meaning.py) refuses this retention before
emission, including via a returned product or a supplied group binder.
Two current reads still select 29. Saving the original lexical cell
directly selects 11 against the nested cell. See
[Specificity of input owner equalities](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#specificity-of-input-owner-equalities).

Two clean archives of 7d0a1605 agreed on the translator (SHA-256
`5a95ec48ce784e81d7e42044ab0af27328ff5bad460869a8cb8c15d6d97efc80`),
RequireOperand C++ and inventories. Source, meaning, launch and delivery
passed twice. Both original commands still select 101 sources including
24 pcl and stop at Command.cod 117:17 before emission. The public
`Parsing::@reject` and child remain the next operations.

## Return to the installing parser call

[The parser’s delivered procedure](../bundled/pcl/Parsing.cod#L70-L76)
installs the public `Parsing::@reject` for this invocation. Under CoD
v0.12.1 [Bottom-returning here symbols](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#bottom-returning-here-symbols)
a rejection makes that invocation of `delivered` return false to
`child`. Normal completion returns true. An escaping I/O failure
bypasses both answers.

At [3f6462e8](https://github.com/e-wrks/cod/tree/3f6462e8c6dd7aba0fd8c80830863d6f8e253d81/translator)
the translator follows the public symbol through the selected cap.
The private active view remains confined to its declaring scope.
The supported installation is niladic with a single-brace return
of a Boolean literal. Invocation transfers to the live activation.
Other bodies, including a second statement or a full scope, refuse
before emission. [Two nested installations](check-meaning.py) at the
same site returned through a separate unit, passed an ordinary catch,
drained a write of 37 and restored the outer handler. Both levels
exited 7. A separate caller reached the actual symbol via a renamed
selection from pcl.

[Child](../bundled/pcl/Parsing.cod#L78-L95) compares the new cursor
with its saved entry. The generated assignment retains the selected
session descriptor before evaluating the outcome. A separate probe
started at offset 1. No advance kept an earlier failure, or set
EmptyFailure on rejection without one. Advance yielded ConsumedSuccess
only on accepted input. An observer of the generated calls saw no
failed() read on advancing rejection and one on stationary rejection.
Both levels returned 7 for regular, absent and unusable paths. The
checked departure skipped the outcome checks.

Two clean archives of 3f6462e8 agreed on the executable (SHA-256
`8e9249ecd428f44e8c3ccd6e92dd831884d21bc42108395db8aeb6735f2bead5`),
RequireOperand C++ and inventories. Source, meaning, launch and delivery
passed twice. The [private delivery copy](check-delivery.py) keeps the
actual child body and bounds the supplied parser before Reader reception.
The complete commands still select 101 sources each including 24 pcl
and stop at Command.cod 117:17 before emission.

## Forward a fresh Reader

At [089e6579](https://github.com/e-wrks/cod/tree/089e6579f8d3272226caececcd6433d3242e3c6c/translator),
[reader](../compiler/grammar/reader/Reader.cod#L11-L29) calls look and
forwards the fresh result of current_reader. Under CoD v0.12.1
[Lexical record results](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#lexical-record-results),
selection precedes the comparison of the nominal view, slots and substituted
owners. The translator emits one call. The four slots retain the readonly
source in I, writable session and diagnostic in P, and writable token in L.
The producer has allocation authority in P. Writing the token requires
no such authority in L.

The [delivery comparison](check-delivery.py) keeps collect's original
scratch alive through both callbacks. With scan bounded to one token,
the received slot showed past 7, the enclosing callback saw the edit to
17 and collect saw its edit to 47. A separate private copy renamed the
producer, reordered its owner declarations and counted one invocation.
An unrelated view with identical fields, exchanged owner roles and
returning an existing named view all stopped before C++ output.
In a separate client, two Readers observed later edits to the same
token and diagnostic. Omitting the Lexeme and TokenKind selections in
that client stopped at the token slot at 089e6579. The later
[handler reader](#link-handler-and-reference-lists) carries storage
descriptions for the selected view's components.

[Look](../compiler/TokenReader.cod#L30-L34) selects move_cursor from the
effective session definition. Its [private helper](../bundled/pcl/Session.cod#L34-L43)
uses its defining scope. Starting at 1, a token with first 1 and past 7
preserved continuation, retry and recovery. Changing first to 3 moved
the cursor to 3 and cleared all three. Both preserved error offset 77
and returned 23 with the expected bytes at -O0 and -O2.

Two clean archives agreed on the translator (SHA-256
`3e1915d8f5077ed7de90e719a540af57a84fab8061ab16aa1c7e3dc3c8ab082d`),
RequireOperand C++ and both source inventories. Source, meaning, launch
and delivery passed twice. The complete commands each selected 101 files
including 24 pcl and stopped at Command.cod 117:17 before emission.

## Copy a byte span

At [9a2159de](https://github.com/e-wrks/cod/tree/9a2159de8c9b04c21e331ebe2e453b2042ccae99/translator),
[scan](../compiler/Lexer.cod#L136-L146) receives the
[ByteSpan](../bundled/pcl/IndexedSource.cod#L12) returned by skip as a
value. CoD v0.12.1 [Nominal declarations and construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#nominal-declarations-and-construction)
and [Scalar result reception](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#scalar-result-reception)
apply. For nonempty products of direct UInt64 words and brands, the
translator checks the declared result head and each field's type. It
evaluates each initializer once in written order and assembles the
copied words in declaration order. A copied word has no graph owner.

The [private load comparison](check-delivery.py) keeps the first part
of scan and bounds skip and the continuation after the early return.
Both roots continued for equal endpoints. With past written first,
the second call saved first 1 and past 3 and returned Malformed before
the continuation could replace past with 7.

A separate client renamed ByteSpan. It observed Malformed for 3/11 and
continued for 1/1 and 266/266 at -O0 and -O2, exiting 51. A ByteLength
in place of a ByteOffset, a foreign product with the same fields and
missing, duplicate or unknown fields each stopped before output. An
independent comparison made the initializer for first observe an edit
in the initializer for past. It exited 61 at both levels. Reversing
just the two evaluations in generated C++ changed both exits to 84.

A second client returned a saved copy after editing the source token.
That copy kept 1/5 while the next call saw 7/8. The client exited 63
at both levels. [TokenReader.take](../compiler/TokenReader.cod#L43-L55)
also constructs a span directly in a local val. That initializer remains
unsupported until needed.

Two clean archives of 9a2159de agreed on the executable (SHA-256
`3a629e5c82d920764fa828f7a9d74d46c5d079664218ab9735ad718933814951`),
RequireOperand C++ and both inventories. Source, meaning, launch and
delivery passed twice. The complete commands each selected 101 sources
including 24 pcl and stopped at Command.cod 117:17 before emission.

## Decode one Rune and match the result

At [0d8a2942](https://github.com/e-wrks/cod/tree/0d8a2942d126482775a8464b5da113babe262d0c/translator),
[read_rune](../bundled/pcl/RuneDecode.cod#L6-L17) distinguishes the
three outcomes of CoD v0.12.1 [Bounded input](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Parser.md#bounded-input).
The selected try_decode_utf8 operation checks both positions against
the byte array's axis and extent. It reads only within the exclusive
limit and writes the Rune slot only on success. The caller converts
the byte count to ByteLength and calls the selected [addition](../bundled/bytes/Storage.cod#L19-L22)
to obtain past. An empty range takes AtEnd before any decode.

The translator carries the complete copied sum shape separately from
the alternative names in scope. It checks direct fields against
the declaring heads and uses a tag and payload words for these temporary
values. A bare fieldless [initializer](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#nominal-declarations-and-construction)
requires no constructor overload. Each supported case reads the subject
call once and binds the selected fields by label. This covers immediate
Rune and UInt64 fields and word brands. Placing sums in movable graph
storage remains separate.

[The two private loads](check-delivery.py) keep skip, read_rune and
quoted, bounding [scan](../compiler/Lexer.cod#L136-L158) at the first
identifier test. On the bytes `23 61 ff 62 0a 78` in a separate client,
the damaged comment returned Malformed with span [2,4), including
when the limit was 4. Starting directly at 2 returned [2,3). Quoted
text kept a hash and an escaped quote. A closing triple cut short by
one byte gave Unclosed. A second bad byte after a backslash preserved
the first damaged offset.

At -O0 and -O2 a direct intrinsic client exited 71. A split scalar,
a continuation byte and an empty range left a nonzero sentinel
unchanged. U+0000 replaced it with zero. Complete 界 and 🙌 took three
and four bytes respectively. A pcl client exited 73 with fields in
reverse order, a consistently renamed alternative, or a wildcard for
an unselected case. Missing names, an unrelated homonym, duplicate
fields or cases and the wrong index brand stopped before output. An
independent client checked 96 decode ranges and 12 scans and exited
67 even after reordering alternatives and fields. Changing past to
first plus one byte changed the exit to 81.

### Keep a case payload live for deferred work

At [8d25e618](https://github.com/e-wrks/cod/tree/8d25e618543aea47a121e57e66c8c9e0dd69b34b/translator),
a UInt64 payload local could disappear at the end of its case arm.
The [repeated group](check-meaning.py) registered a write from each
of three payload slots and then increased each by 11. Only after the
third invocation should the enclosing scope read 13, 12 and 11 in
that order under [Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#deferred-registration-and-execution).
The old executable exited 9 instead of 7 at -O0. The correction
applies the same retention rule to arm bindings and ordinary
declarations. The test exited 7 at both levels, with the final count
11. Independent consecutive cases and repeated supplied groups also
left 11 with and without a separate local copy.

The first archive runs also stopped at a stale launch expectation.
A Rune result now has a checked header but cannot supply the Int32
exit status. [The launch check](check-launch.py) keeps that distinction
and uses Float64 for the still unsupported result.

Two clean archives of 0d8a2942 agreed on the executable (SHA-256
`9830188d14116ebe069e9eec10ec561f3a54e90335070bbeeed6a67031aa4236`),
RequireOperand C++ and source inventories. Both passed source, meaning,
launch and delivery. Each complete command still selected 101 files
including 24 pcl and stopped at Command.cod 117:17 before C++ emission.

## Run the production scanner

At [b6b5ab48](https://github.com/e-wrks/cod/tree/b6b5ab481f0be202afbd9eef83cf1dde3994cdba/translator),
[scan](../compiler/Lexer.cod#L136-L197) passes two predicates to
[rune_end](../bundled/pcl/RuneInput.cod#L10-L23). The first accepts a
word head. The second can also accept a digit or combining mark.
See CoD v0.12.1 [Rune predicates and lexemes](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Parser.md#rune-predicates-and-lexemes)
and [Callable selection and storage](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#callable-selection-and-storage).

The translator selects a unique method for the Rune input in the
receiving world, then requires a nonthrowing func with a Boolean result.
It follows the selected body even when the only use is a function value.
This covers direct noncapturing predicates. The C++ predicate takes only the Rune.
Any active binding is read on the invoking thread. A renamed predicate alongside a
UInt64 overload worked in either order. Exchanging the two predicates
changed the exclusive end of `x9y` from 3 to 1. Substituting a proc,
a throwing func or a UInt64 result refused translation before output.

The [character tables](../bundled/pcl/CharacterData.cod#L13-L18) use
`point / 128 * 2`. The selected operators group from the left at equal
rank under the [standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#standard-operator-vocabulary).
The translator orders the operands and checks UInt64 multiplication,
division and remainder. Overflow and zero divisors terminate the trusted
run. The last nonzero point 261183 gave class 2. Points 261184, 261247,
261248 and 1114111 gave zero, including the cutoff before a table access.

At -O0 and -O2 direct callers gave the [Unicode examples](../workloads/unicode/README.md)
their expected byte ends 7/9/15, 2/4/9 and 3/5/5. Sixteen separate token
checks included an exponent, markers and a supplementary character.
The bytes `61 32 ff 62 cc` in hex produced a word ending at 2, malformed
input at 2, a word at 3 and malformed input at 4 before the end.
[Delivery](check-delivery.py) now keeps Lexer.cod unchanged under both
load roots. The bounded collect checks a symbol name containing a
combining mark, an unexpected @ before a digit and a decimal ending at
14. This still replaces the declarations call.

Two clean archives agreed on the translator (SHA-256
`008641721e2ad8347d76d23c34c4cf479acf452871f89ae77013936dbba9f086`),
RequireOperand C++ and source lists. Both passed the source, meaning,
launch and delivery checks. Each complete command selected 101 sources
including 24 pcl and stopped at Command.cod 117:17 before emission.

## Borrow the live Reader

At [2d9a2483](https://github.com/e-wrks/cod/tree/2d9a2483609bf9ac45479245b046829a894a92b9/translator),
[collect](../compiler/Parser.cod#L4886-L4898) lends its one Reader to
[declarations](../compiler/Parser.cod#L4849-L4864). The supported slots
are fixed references. The record stays in its supplying scope while the
callee borrows its descriptors. Each descriptor retains its own
controller and offset. The nominal record, access path and owner roles
are checked before emitting the call. See CoD v0.12.1
[Lexical records](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#lexical-records)
and [Named dotted calls](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#named-dotted-calls).

Reader binds I for the source, P for both session and issue, and L for
the lexical token. The translator checks repeated roles across view
and ordinary inputs and ranks aligned methods by
[owner equalities](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#specificity-of-input-owner-equalities).
In both declaration orders an overload requiring the token's owner
returned 29 for that token. A scratch allocated in P selected the
independent overload and gave 11.

[Reader.at](../compiler/grammar/reader/Reader.cod#L36-L39) reads through
a const receiver. [Reader.advance](../compiler/grammar/reader/Reader.cod#L108-L110)
uses writable targets under const owners. A separate client advanced
over a semicolon and three spaces. Its original session reached 4 and
its token covered the word at [4,8). The session and issue came directly
from an acquired ParseRun. Its grant let the caller supply P for
[allocation](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction)
without an extra local loan. A const-owner relay could still write but
could not supply that grant. A readonly record path refused both advance
and a direct issue write. Exchanged roles, a mismatched ordinary input
and a distinct record with the same fields also refused before output.
Both session widths passed at -O0 and -O2.

The [delivery check](check-delivery.py) keeps the declaration call and
its supplied group and bounds the declarations body. It allocates a
lexeme in P and a request in N, the owner of unit and pending. With a
failure outcome, [note_syntax](../compiler/grammar/Progress.cod#L39-L44)
sets the flag before committed forwards the request. The supplier sees
that flag on entry and changes the same request. The subsequent advance
reaches the malformed comment at offset 2. The enclosing child records
ConsumedSuccess after the body restores success and returns.

Two clean archives of 2d9a2483 agreed on the executable (SHA-256
`65b7dee5c8a91034a8b219a9728f82df1ba66708115382663714e822a8a92c95`),
RequireOperand C++ and source lists. Both passed source, meaning,
launch and delivery. Each complete command selected 101 sources
including 24 pcl and stopped at Command.cod 117:17 before emission.

## Look ahead without moving the Reader

[starts_statement](../compiler/grammar/heads/publication/Publication.cod#L472-L505)
can scan beyond the first token to choose between a statement and a
declaration. At [4a9d4a9e](https://github.com/e-wrks/cod/tree/4a9d4a9e53eb67f1d199433808b379e48ff116cf/translator)
the [delivery client](check-delivery.py) calls the actual rule from
bounded declarations on the current Reader. A separate `unit sample;`
probe leaves the original token at `unit`.

[inputs](../compiler/grammar/heads/callables/Callables.cod#L84-L136)
uses two nullable links in its lexical owner. A new Surrounding can
move the backing while it still needs the old outer link for its
initializer. Rebinding waits until that value is stored. On pop the
presence arm keeps its own controller and offset so it can put the
selected node on the spare list after changing outer. The wildcard
checks presence without extracting a loan. See CoD v0.12.1
[Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#binding-access-and-placement)
and [Matching and control](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#matching-and-control).

Both `([a,b][c,d])tail` and `([a,b],[c,d])tail` reached tail. Only
the second required an input list. Direct checks at -O0 and -O2
included 4096 nested brackets, sibling reuse, braced semicolons and
mismatched or missing closes. Sixteen statement decisions preserved
the first token, including the different results for `data (+)()`
and `data (+)[T]`.

[fixed_symbol](../compiler/Families.cod#L15-L43) calls the visible
[Lexeme accessor](../compiler/Lexer.cod#L17-L19). Its short receiver
borrows a readonly product. The same implicit receiver rule retains
the array kind for Bytes. A stored field and an accessor of one name
conflict under [Member selection and receiver access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#member-selection-and-receiver-access).
At a nonzero start the operator check rejected `->` and accepted
`->+`. Renaming the accessor and its use preserved both results.
Changing only its body to measure from zero changed the exit from
73 to 86 at both levels. Missing and colliding accessors refused
translation before output.

Two clean archives agreed on the translator (SHA-256
`7e4771b54989c45f0790c5346dd00bd071134782c5c9cf1ca87e76a44b3e0b56`),
RequireOperand C++ and inventories. Both passed source, meaning, launch
and delivery. Each complete command selected 101 files including 24 pcl
and still stopped before output at Command.cod 117:17.

## Return the last chain from collect

[collect](../compiler/Parser.cod#L4876-L4910) returns the link in
`pending.latest`. It may be absent. At
[aa6e6e65](https://github.com/e-wrks/cod/tree/aa6e6e659e66f898d6b1f4916ead107df96c0676/translator)
the translator accepts an existing writable pointer to the declared
product in the declared owner. The result keeps the owner even for a
zero offset. Required reference results still require a present loan.
See CoD v0.12.1 [Declaring the result](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#declaring-the-result)
and [Stored fields](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#stored-fields).

The [delivery check](check-delivery.py) keeps
[declarations](../compiler/Parser.cod#L4849-L4864) intact. Private copies
bound the two routines it chooses. The first word takes the statement
path. The malformed comment then reaches the declaration path with
`initial` cleared. The request passes through the syntax relay, and
the original misplacement walk delivers the recorded statement after
both full callbacks. Only the project spelling contributes a chain.
The caller reads its expression span and writes a link. The bundled
spelling returns absence. The private [end_of_input](../bundled/pcl/Choice.cod#L130-L141)
keeps its cursor comparison and success arm. An early stop trips an
assertion in place of the diagnostic suffix.

Separate calls at -O0 and -O2 kept both collect and declarations
unchanged with bounded inner routines. Empty input gave EmptySuccess.
Trivia alone gave ConsumedSuccess. A first declaration saw `initial`
set. A second declaration or one following a statement saw it cleared.
A trailing semicolon caused no extra dispatch. The present and absent
cases passed. Changing the target to readonly, changing the nominal
product, or using a different declared owner even with equal actual
owners refused before emission. Returning the nullable field as a
required reference also refused despite a preceding write.

Two clean archives of aa6e6e65 agreed on the translator (SHA-256
`8cc08e48797abbaf4c3b1048787a265fd9b3dea6fcce65f4b7ddb36ed78007d5`),
RequireOperand C++ and inventories. Both passed source, meaning, launch
and delivery checks. Each complete command selected 101 files including
24 pcl and stopped before emission at Command.cod 117:17.

## Merge end-of-input expectations

At [1233312e](https://github.com/e-wrks/cod/tree/1233312e65337db50a23f0a4d97154a6cbb9214e/translator)
the [delivery check](check-delivery.py) uses
[end_of_input](../bundled/pcl/Choice.cod#L117-L141) unchanged. The
individual item readers remain bounded. On a short read, a continuation
can contribute only if the diagnostic and the hint both refer to the
current cursor. The translator evaluates the selected field once. The
null test and the presence binding use that same owner and offset.
See CoD v0.12.1 [Matching and control](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#matching-and-control).

[Recording an expectation](../bundled/pcl/WorkingDiagnostics.cod#L26-L49)
places a local spelling array in the diagnostic's owner P.
`copy_spelling` can fill it under `const owner P`. The
[merge](../bundled/pcl/WorkingDiagnostics.cod#L111-L127) reads a
readonly item and uses the caller's allocation grant to prepend a new
one. See [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#binding-access-and-placement)
and [Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction).

The [diagnostic comparison](check-meaning.py) stopped at offset 1
of two bytes. Both failures covered [1,2) and cleared the continuation.
A current hint added one copy of `a界` (97, 231, 149, 140) ahead of
EndOfInput after a further 262144 bytes were allocated in P.
A stale hint left EndOfInput alone. Its spelling also stayed empty
when explicitly supplied nonempty text. Separate clients exchanged
the 32-bit and 64-bit owners at -O0 and -O2. A wrong count brand,
a changed arm target access, writing through a readonly loan,
rebinding the array and losing the allocation grant each stopped
before emission.

Two clean archives of 1233312e agreed on the translator (SHA-256
`7fb39908a0400379c7d5a941c803ca98cce585bc3a92cfa61d869bddf6b39cdc`),
RequireOperand C++ and source inventories. Both passed source, meaning,
launch and delivery. Each command selected 101 files including 24 pcl.
The seed body reader passed the field subject at line 117 and stopped
at [Command.cod 123:22](../compiler/Command.cod#L117-L125) before
emission. It still sends a call-shaped subject to the copied sum arm
reader. [check_calls](../compiler/checking/Bodies.cod#L225) returns a
nullable link and the first arm tests for absence.

## Save a doclet before reading the publication prefix

At [77c587e0](https://github.com/e-wrks/cod/tree/77c587e07663073d29ebe01c6fe7348b2f59360f/translator)
[leading_doclet](../compiler/grammar/reader/Reader.cod#L41-L62)
recognizes a triple-quoted token. Before advancing, `retained`
supplies a ByteSpan value to `saved`. Both byte offsets are copied
in written order and mapped to the declared fields. The translator
checks the nominal product and each brand. The selected call places
its required readonly result in N. Forwarding checks the destination
role and target access. A present result can supply the nullable
doclet. The reverse conversion would lose the absence case.
See CoD v0.12.1 [Declaration and call clauses](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#declaration-and-call-clauses),
[Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction)
and [Declaring the result](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#declaring-the-result).

The [delivery comparison](check-delivery.py) keeps
[declaration](../compiler/Parser.cod#L4275-L4295) through the publication
and functor tests. Its remaining body is bounded. A separate scratch
token started at byte 2 on a triple containing `界`. The saved [2,11)
survived a further 262144 bytes in N while the token moved past a
comment to `func` at byte 16. An ordinary quoted token and an unfinished
triple returned absence without moving the token or cursor. Deciding
whether to attach the doclet still belongs to the later declaration.

Separate clients at -O0 and -O2 exchanged 32-bit and 64-bit parser
and span owners. A renamed `saved` received `past` before `first`.
A counter confirmed each initializer ran once in that order and the
stored interval was [5,17). Sixteen edits stopped before emission,
including a nullable producer for the required reference, a writable
receipt of the readonly target, another product of equal shape, wrong
placement and a repeated field.

Seven private inputs reached the same prefix through collect. The
default marker covered both words of `default export`, [0,14) alone
or [11,25) after a doclet and spaces. A quoted route after
`export from` marked a forwarding selection. A standalone export
left the selected name current. The free functor cases kept the
`functor` keyword current, including after `export`. In
`export::functor F()` the cap name stayed current and the reader
selected ProcedureRule.

Two clean archives of 77c587e0 agreed on the translator (SHA-256
`778e9009123db564c41dd337d2564bfe555272bf29a6b818d6be88b396429e82`),
RequireOperand C++ and source inventories. Both passed source, meaning,
launch and delivery checks. Both commands selected 101 files including
24 pcl and still stopped at Command.cod 123:22 before emission.

## Read the functor head and check doclet eligibility

At [da39c679](https://github.com/e-wrks/cod/tree/da39c679b929bfd1ac332604b8cbb81025bad301/translator),
[owned_head](../compiler/Parser.cod#L4199-L4215) starts with an absent
prefix in the caller's destination N. For a procedure,
[take](../compiler/TokenReader.cod#L42-L48) copies the current byte
bounds before advancing. The named value supplies the inline cap
name. The separator comes from the next token. Only a successful
`expect` lets the new prefix become current. The keyword has its
own slot in the head. See CoD v0.12.1 [Stored fields](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#stored-fields)
and [Establishing a callable result](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#establishing-a-callable-result).

The seed translator accepts [bottom-returning procedures](../compiler/TokenReader.cod#L15-L22)
whose final statement invokes a resolved niladic bottom symbol.
The [current installation](../bundled/pcl/Parsing.cod#L65-L97)
determines the departure. See [Bottom-returning here symbols](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#bottom-returning-here-symbols).
Removing the terminal invocation, using a missing member or passing
an argument withheld output. A writable local byte array may supply
the matching readonly link for a [custom message](../bundled/pcl/WorkingDiagnostics.cod#L291-L301)
in the same owner.

The [delivery comparison](check-delivery.py) keeps
[declaration through doclet eligibility](../compiler/Parser.cod#L4275-L4328)
and bounds the rest. A separate call under item kept the cap [0,6),
separator [6,8) and keyword [8,15) of `export::functor F()` through
growth. With `  界:functor F()` the failure at [5,6) skipped the
post-call assertion. Separate -O0 and -O2 clients checked the
identifier failure on `if` at [2,4), the expected `::` after the
multibyte name and the custom message for an unclosed quote.
A doclet could precede an initial `default {}` or `default export func`.
It was rejected on a standalone export and on a later defaults group.
Attachment to the unit still needs a completed initial group.

### Read the operator file

In a separate private copy the sibling transfer branch trapped if
entered and the declaration body stopped after [fixity](../compiler/Parser.cod#L3403-L3439).
The original loop read the ten rows of [cod/operators](../bundled/cod/operators/__modu__.cod)
as source. Both graph widths at -O0 and -O2 retained the declaration,
digits and operator byte intervals, associativity, next links and
last row after another 262144 bytes in N. The published count was
ten and the cursor reached the end. Further inputs exercised right
and nonassociative rows, `⊕` and a 27-digit rank. This checks the
digits' span. Rank validation belongs to a later operation.
`abc` in the rank position expected an infix rank. The fixed symbol
`->` reached [operator_span](../compiler/Families.cod#L76-L85)
and expected an infix family spelling. Neither published a row.

Two clean archives of da39c679 agreed on the translator (SHA-256
`403db13ac31b0f7c1660d44b36d4e3319ea1da60721f6511a0efc69013cc0947`),
RequireOperand C++ and source inventories. Both passed source, meaning,
launch and delivery. Each full command selected 101 files including
24 pcl and stopped at Command.cod 123:22 before emission.
The fixity comparison used the source array directly. At da39c679
the [transfer path](../compiler/Parser.cod#L3446-L3456) still needed
`r.source.size` through a view.

## Read transfer fields with a live boundary

At [baa1ddca](https://github.com/e-wrks/cod/tree/baa1ddcab2b0004949491a2a1ea826057e5cf491/translator),
[transfer_policy](../compiler/Parser.cod#L3482-L3510) supplies two full
scopes to [through_close](../compiler/grammar/reader/Reader.cod#L158-L168).
The [trailing body](https://github.com/e-wrks/cod-lang/blob/v0.12.1/design/SymbolicDynamicScope.md#inline-here-arguments)
occupies the first explicit slot. The written string goes to `close` and
the inline predicate goes to `outside`. The translator matches the
receiver, ordinary inputs and niladic slots before checking either body
against the selected result contract. Each invocation has its own
return and reads the live reader under [CoD v0.12.1, Direct lexical
access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access).
Selecting `r.source.size` through the view now retains the array's
[ByteOffset axis](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Collections.md#array-size-and-index-type).

The [delivery comparison](check-delivery.py) keeps the policy reader
and the first overload's forwarding call. A private copy bounds
`transfer_field` to a name and the second overload to two elements.
On `transfer T {using, field using "x"` the first probe returned false.
After both elements the same probe returned true, leaving the following
`using` at byte 25. A separate client checked the linked spans
[12,17) and [19,24) after a further 262144 bytes of allocation.
It distinguished the inserted [25,25) from a written `}` at [24,25).
The combined client exited 73 at -O0 and -O2 with document and parser widths
32/64 and 64/32. Nine altered inputs refused before output, including
a swapped supplier, a missing Boolean return and a ByteLength comparison.
These were incidental observations. The [current axis comparison](#acceptance-for-trusted-inputs)
checks the selected method on valid source.
The list walk, diagnostic for the missing close and qualified fields
remain separate demands.

Two clean archives of baa1ddca produced the same translator (SHA-256
`50443e94786395ee1288e2366dbd1b75f5c028a055c7567b300be846f256288c`),
RequireOperand C++ tree and source lists. Both passed source, meaning,
launch and delivery. Each full command selected 101 files including
24 pcl and stopped at Command.cod 123:22 before C++ generation.

## Run the comma loop and retain a missing close

At [4e1ea154](https://github.com/e-wrks/cod/tree/4e1ea1547ad8bd71d84a090d3b93a7742ea43692/translator),
[transfer_policy and transfer_field](../compiler/Parser.cod#L3446-L3510)
run with the original [Reader methods](../compiler/grammar/reader/Reader.cod#L142-L168)
and [pcl list loop](../bundled/pcl/Parsing.cod#L334-L399).
A comma moves the run cursor. The supplied refresh updates the
shared token before the boundary predicate runs. The caller consumes
the close. Discarding the Boolean from `commas` still executes those
operations under [CoD v0.12.1, Normal tails in a void context](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context).

[Registration](../bundled/pcl/Session.cod#L59-L66) prepends a
[snapshot](../bundled/pcl/DiagnosticStorage.cod#L31-L41).
The readonly receiver and result retain the same P. Allocation comes
from [owner P](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction).
The new root copies the scalar fields and keeps the expectation and
message links in P. In the [delivery client](check-delivery.py),
`transfer T {using, field using "x"` gave two fields, a missing
close at [25,25) and one registered diagnostic for [25,30).
After editing the live issue and allocating another 131072 bytes in P,
the saved root still pointed to the expected token byte 125 (`}`).

Separate clients exited 73 at -O0 and -O2. Six lists distinguished
`AllowEmpty` and `RequireFirst` at a close, with and without a trailing
comma and trivia. An element moving beyond the input triggered
`list_failure` at its starting offset 2 and skipped its continuation.
Ten field and policy inputs ran with document and parser widths
32/64 and 64/32. For `transfer T {a.b,c::d}`, the latest diagnostic
started at 17 and the previous one at 13 after growth. With
`xy.z extra`, the field reader kept [0,2) and left the dot current.
These observations use the compiler as a parser. Other declaration
branches and the complete commands still require separate work.

Two independent clean builds of 4e1ea154 produced identical executables
(SHA-256 `baac7f8f9f77e6cd836d76b35a1faea3dc78ab90d6e0faeaae0b06825189a893`),
RequireOperand C++ trees and source lists. Each passed delivery at
[7d787c0e](https://github.com/e-wrks/cod/blob/7d787c0e7b771fbd1aa95483e6766e978ff9e7f5/translator/check-delivery.py)
and the [source, meaning and launch checks](https://github.com/e-wrks/cod/tree/1ccce6e45097a1ef063bdb964f5fdbef5ce5e344/translator)
on that candidate. Integration at b88b9cb7 retained the same build
inputs, clients and scripts. Both complete commands selected 101 sources
including 24 pcl and stopped at Command.cod 123:22 before C++ emission.

## Keep the consumed span while the reader advances

At [6303ac52](https://github.com/e-wrks/cod/tree/6303ac524d5f391975618c769e0243bc4c72a5f2/translator),
[defaults](https://github.com/e-wrks/cod/blob/6303ac524d5f391975618c769e0243bc4c72a5f2/compiler/grammar/Selections.cod#L249-L259) reads
`r.expect("default").first` and `r.expect("}").past` directly from the
copied results. Each call runs once. The second site uses the saved
group descriptor for the write. Both the intervening `expect("{")`
and the [comma loop](../compiler/grammar/reader/Reader.cod#L142-L154)
execute with their results discarded under [CoD v0.12.1, Normal tails
in a void context](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context).
In the [delivery client](check-delivery.py) the consumed `using`
ended at 30 while the new token started at 31.

A separate client kept the [declaration reader](../compiler/Parser.cod#L4337-L4365)
through [standalone export](https://github.com/e-wrks/cod/blob/6303ac524d5f391975618c769e0243bc4c72a5f2/compiler/grammar/Selections.cod#L371-L383).
It stopped other branches and placed an unreached assertion at
`member_list`. The parser read the following data.

```cod
"""界""" default {} export X default {界, (+), var @x, proc @y, #last
 } ; export (-)
```

After another 262144 bytes of allocation in the document owner, the
doclet still covered [0,9). The empty group occupied [10,20) and the
later group [30,74). The ordinary and operator spellings began at
39 and 45, the last entry named `@y` at 62, and the exports began
at 21 and 77. This client and the shorter input ending at `export X`
both returned 73 at -O0 and -O2 for document/parser widths 32/64
and 64/32. Nested member selection remains a separate demand.

Two independent clean builds at `6303ac52` produced identical translators
(SHA-256 `eda5666d72db4cf2985cb4c4658f30f787eb7c2970def2cd01dc19c5ca02e2f0`).
Both passed the four checks above and agreed on the generated
`RequireOperand` sources and both 101-source lists including 24 pcl inputs.
Both complete commands still stop at `Command.cod:123:22` on the nullable
`check_calls` application before emitting C++.

## Keep the target of the successful supplier

In [member_list](https://github.com/e-wrks/cod/blob/6303ac524d5f391975618c769e0243bc4c72a5f2/compiler/grammar/Selections.cod#L78-L100) the wildcard
and the explicit list both produce a writable `SelectedMembers` in N.
The [call clause](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#declaration-and-call-clauses)
binds this type to T and N to O. The full callbacks keep the caller's
allocation grant. [Parsing.choose](../bundled/pcl/Parsing.cod#L97-L114)
has only `const owner O`. It can forward a loan, with no allocation
through O. Each invocation starts with an empty selection and stores
the controller and offset after each supplier returns.

Returning a target can leave a failed parser outcome. `combine` can
therefore invoke the second supplier even after the first returned
normally. If both fail, rejection skips the receipt. See [CoD v0.12.1,
Backtracking at choice](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Parser.md#backtracking-at-choice).

At `7302902f` a private declaration client kept the original member list,
`choose`, `combine`, `child` and `delivered`. It bounded unrelated branches,
replaced `label` with a call to its parser and let `ordered_choice` retry
only on empty failure, setting success before each arm. After an initial
module doclet and empty default group, `export X{..}` retained the wildcard
at [30,32). In `export X{abc, @p}` the named member at [30,33) linked
to the symbol at [35,37).

A separate client renamed `choose` and reversed the clause labels. The
two suppliers returned different rows. A write of 71 changed the first
row on immediate success and only the second after a normal return with
`EmptyFailure` and a further 131072-byte allocation. Two failures left
the receipt unexecuted. All three clients returned 73 at -O0 and -O2,
with document/parser widths 32/64 and 64/32. Restoring a checkpoint and
combining diagnostics in the original choice routine remain separate.

Two independent clean builds at `7302902f` produced identical executables
(SHA-256 `5f1f1f410908fe71fdd5f6842ecc2bab1f47735b747e88c3730d18da887cef98`).
Both passed the four checks, with matching generated `RequireOperand`
sources and 101 inputs per command including 24 pcl. Both complete entries
still stop at `Command.cod:123:22` before C++ emission.

## Prepare the selected input in written order

Consider a Rune slot `current` containing A. The decoder reads B from
`source[0]`, writes B into the slot and returns a width of one.

```cod
val saved <- before(current, try_decode_utf8(current, 0:ByteOffset, 1:ByteOffset, source))
```

The first parameter of `before` is a Rune value. The callee must receive A
even though the slot already holds B when the call begins. See [CoD
v0.12.1, Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#argument-binding-and-defaults).

At [`f77a56de`](../design/HaskellSeed.md#prepare-the-value-or-the-loan)
the expressions ran in order, but `auto&&` kept a reference to the first slot. A private addition to [RuneDecode.cod](../bundled/pcl/RuneDecode.cod)
returned 66 for the first Rune at both -O0 and -O2. Saving it explicitly
before the call returned 65. The same error occurred with a placed
record result, using `where [here -> W]` and a Boolean field recording
whether the first input was A. The comparison converted that field
to the same two exit codes.

At `9483632a` all four comparisons gave 65 with and without the explicit
save. [Call resolution](src/CoD/Calls.hs) retains each selected formal's
passing mode with its operand. [C++ emission](src/CoD/Cpp.hs) uses the
same parameter types to prepare ordinary and placed calls. A record
loan copies the controller and offset so a later write to the selected
record stays observable. A builder or a destination backing stays a
reference. A supplied callback retains its captures through the call.

The [meaning check](check-meaning.py) adds its probes to a private copy
of the bundled decoder. It checks both calls, the changed Rune and
width, and a record loan whose target changes during the next argument.

Two independent clean builds of `9483632a` gave SHA-256
`0cdefa6fa1b02d6cda8a4bdbf6d1378e86ce6fa7deae769b8b3b2dcd55242a6b`.
Both passed the source, meaning, launch and delivery checks. Generated
`RequireOperand` trees matched, as did the two 101-source inventories
including 24 pcl inputs per entry. Both complete commands still stop
at `Command.cod:123:22` before emission.

### Retry with live parser slots

At `5c49e670` the [case reader](src/CoD/Body.hs) reads the subject and
arms together. [Resolution](src/CoD/Calls.hs) uses the subject's selected
result to distinguish a copied alternative from a nullable loan. A call
can produce either. Save the result once, then test and bind from that
same value. Only the selected arm runs. See [CoD v0.12.1, Case heads and
control](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#case-heads-and-control).

The [command guard](../compiler/Command.cod#L117-L125) needs an ordinary
copied Int32. A nonzero result returns through the caller's cleanup.
Hosted exit still ends the process immediately. In the [counted comparison](check-meaning.py)
the first call returned 37 and the count stayed at one. On zero the
nullable operation raised the count to two and the selected arm returned
23 for absence or 41 for presence. A readonly result can still require
the caller to supply allocation authority for its producer.

At `e7482641` the [second supplier](../bundled/pcl/Choice.cod#L288-L309)
calls `finish()` in the outward comparison. The single-brace return
targets `supply`. It crosses the second callback and the invocation of
`choose` that registered the delayed block. As `choose` drains, the
block reads delivery and outcome before control reaches `supply`.
The activation
keeps the earlier slot and saved failure live, runs reached blocks in
reverse order, then restores installations and releases resources.
These cleanup calls have no escaping failure. The translator does not
implement a second departure during unwinding or general exception
aggregation. The inner blocks here only group local receipts into
existing owners and operations with no separate cleanup or transfer.
See [Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#deferred-registration-and-execution)
and [Backtracking at choice](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Parser.md#backtracking-at-choice).

The comparison grew the parser backing by 131072 bytes in the second
supplier. On outward return, delivered empty success retained the
earlier label. Consuming success suppressed it. In separate private
clients the ordinary continuation set cuts to 19 and outward return
left it at zero. After two consuming failures the cursor returned to
3 and the selected failure was at 9. The writable Boolean passed to
[select_choice_failure](../bundled/pcl/WorkingDiagnostics.cod) let the
caller restore the earlier recovery and expected values (13 and 81).
A tie kept the right values (11 and 82).

The private declaration client from `7302902f` now kept the original
`ordered_choice` and `label`. The wildcard remained at [30,32), and the
other list retained [30,33) followed by [35,37). Unrelated declaration
branches and the statement reader stayed bounded. These clients and
the separate target and hint comparisons returned 73 at -O0 and -O2
with both parser widths.

Two independent clean builds of `e7482641` gave SHA-256
`e566dc0b722fa14b446e3e71a97f4debbbe98198a88d4e2473f70ec2075630ed`.
Both passed source, meaning, launch and delivery checks. The generated
`RequireOperand` trees and the two inventories of 101 sources including
24 pcl inputs per command matched. Both complete entries now stop before
emission at [Command.cod line 99](../compiler/Command.cod#L99), bytes
[4594,4659). The value argument needs a copy of the borrowed gap.
The command guard above ran in the counted client only.

### Follow the entry diagnostic

[Command.check_entry](../compiler/Command.cod#L92-L103) borrows a
`ByteSpan` and passes its **value** to `unavailable`. At `d5629ca4`
the selected formal determines whether to read the word fields in the
declared layout or save the loan. Evaluate the source once at that
argument’s turn. In the [meaning check](check-meaning.py) the first
argument retained [3,11) and the nullable second argument saw [23,41)
after the third wrote to their common source. See [CoD v0.12.1, Argument
binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#argument-binding-and-defaults).

The [header walk](../compiler/Command.cod#L38-L59) can narrow a writable
link to a readonly cursor and pass either a required target or a nullable
descriptor to a pointer input. At offset zero the controller still
supplies the result owner. Allocation depends on the caller’s grant.
For example, [check_calls](../compiler/checking/Bodies.cod#L225-L233)
has authority in N when passing `entry.revision` to
[select_calls](../compiler/checking/Entries.cod#L494-L506) even though
the revision is readonly. See [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#binding-access-and-placement)
and [Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction).

At `628c932a` the [same case reader](src/CoD/Body.hs) admits a bare
label. [Selection](src/CoD/Calls.hs) resolves it against the subject's
enum declaration. The existing plain UInt8 subset assigns consecutive
codes in declaration order. Explicit codes and aliases remain outside
that subset. See [Typed enum domains](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#typed-enum-domains)
and [Matching and control](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#matching-and-control).

Separate private clients returned 73 at -O0 and -O2.

* [unsupported_method](../compiler/formation/Methods.cod#L571-L586)
  returned absence for a null family, an empty family and one present
  header. With a second method lacking a header it selected [13,17),
  retained even after unlinking. This client substituted a ByteSpan for
  the unread `MethodHeader.result` target. Constructing a stored
  `MethodType` remained open at this pin.
* [reached_file](../compiler/Project.cod#L182-L196) distinguished Project
  and Bundled at the same path `界.cod` with query bytes in another
  owner. A changed final byte, Builtin and an absent first text missed.
* A readonly input's required reference carried its caller's allocation
  grant. A counted enum subject updated the fresh result from 48 to 49
  once. The original record stayed at 41.
* The unchanged [prepare_calls](../compiler/Command.cod#L63-L79) body
  reached a temporary `prepare_bodies` returning 47 for a null gap.
  With a gap the temporary `unavailable` checked [3,11) and sent the
  reason to the real `report`. All six named outcomes and the
  `OutsideSubset` fallback produced exactly 311 stderr bytes together.
  This did not exercise location formatting or full body preparation.

Two independent clean builds of `628c932a` produced SHA-256
`12caefd730103eaf11a11295cbef8478d9a3c0c5a9541eb11b21126a84bea406`
and each passed source, meaning, launch and delivery checks. Generated
`RequireOperand` trees matched. Each command selected 101 sources
including 24 pcl. Both stop before emission at
[Bodies.cod line 24](../compiler/checking/Bodies.cod#L19-L35), column
30, on a stored alternative with a required reference.

### Read a stored method result

At `5492d73d`, [check_result](../compiler/checking/Bodies.cod#L19-L36)
sees `RegionType` through its selection of
[MethodType](../compiler/formation/Methods.cod#L19-L44). Its header
contains a required readonly link. The [local declaration](src/CoD/World.hs)
retains the fields of all 15 alternatives. Only selected names can
introduce arms. The [private layout](src/CoD/Layout.hs) supports empty
arms and required links here. The tag occupies the first byte. The
largest arm, `ArrayReference`, needs four aligned links. With 32-bit
edges this gives 20 bytes aligned to 4, and with 64-bit edges it gives
40 bytes aligned to 8. This layout is internal to the generated build.

Save the location once and read its tag. In the selected arm
`const ref field = member` binds the declared link `member` to the
local `field`, retaining its target access, controller and offset.
The [meaning check](check-meaning.py) reverses two fields in an
initializer and observes a later write through the original target.
See [CoD v0.12.1, Stored fields](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#stored-fields)
and [Matching and control](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#matching-and-control).

[application](../compiler/checking/Calls.cod#L37-L44) constructs its
result in N using the inputs’ owner. While `CallInputs` is allocated
the unfinished application retains its offset. In
[request](../compiler/checking/Bodies.cod#L95-L104) the name is a
[bits value](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#bits-payloads).
The same operation that prepares a value argument copies its two branded
offsets at the local receipt, before allocating the status and gap.

Private clients at -O0 and -O2 returned 73.

* The earlier header search now constructed a real `Int32Type` result.
  The headerless second method retained its own [13,17) name.
* The original `check_result` returned false for absence and true for
  `Int32Type` and `ArrayReference`. The region arm called
  [reached_file](../compiler/Project.cod#L182-L196). A missing file
  returned false. A temporary `check_construction` grew N and returned
  the selected field's readonly flag, which changed between calls.
  The largest alternative retained all four links through reordered
  initialization, local renaming and further growth.
* Both document widths exercised the original `application` and
  `request`. Updating the returned outcome from `OutsideSubset` to
  `InvalidStatus` was visible through `call.status_body`. Changing
  the routine name to [17,21) left both a saved local and the separately
  allocated gap at [1,5).

Two clean builds of `5492d73d` independently produced SHA-256
`3d51fb9a959f62d5c3478510d13782cf41ecd9fed8f021a83bfb5480bde66291`.
Each passed source, meaning, launch and delivery checks. The generated
`RequireOperand` trees and the two 101-source inventories matched,
including 24 pcl inputs per command. Both complete commands stop before
emission at [Bodies.cod line 154](../compiler/checking/Bodies.cod#L154),
column 31, on reference identity in the active path.

### Compare method bodies and retain the provider site

At [686979a7](https://github.com/e-wrks/cod/tree/686979a73ebc6caf034160c01be8906bb4a44215/translator),
[entered](../compiler/checking/Bodies.cod#L143-L161) checks whether the
selected body is already on this path. For these records the operands
have one nominal type and one established owner. Prepare each descriptor
once, left to right, then compare offsets. The backing can move between
selections. See CoD v0.12.1 [Reference identity](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#reference-identity)
and [Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#standard-operator-vocabulary).
The [meaning check](check-meaning.py) changes the field supplying the
first operand while preparing the second. The original selection survives.

Private clients returned 73 at -O0 and -O2. The document comparisons
used both 32-bit and 64-bit owners.

* The walk found a body at the head and another only through its parent.
  An empty path and a distinct body sharing the routine and ordinal missed.
* [check_status](../compiler/checking/Bodies.cod#L106-L136) propagated
  `MissingDefinition` from a bounded `status_body`. The selected status
  supplied the destination for a new [3,11) gap in N. An earlier loan
  still read [1,5) after replacement and growth. With no nested gap the
  fresh request kept its own [17,21) name. A repeat on the path stayed
  `OutsideSubset`. See [Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction).
* [check_provider](../compiler/checking/Resources.cod#L300-L312) ran
  through the absent names return. The other arm was replaced by a trap.
  Its invocation was the outer application, with a different callee from
  the supplied call. The outcome stayed `OutsideSubset` with no installation
  or write. The pending gap kept the outer callee and [17,21) after the
  original name changed and the owner grew. Each [LiteralReturn](../compiler/checking/Calls.cod#L141)
  stored a four-byte signed value after the expression link. Values 74
  and 1 came from typed inputs. This leaves numeric conversion in
  [Delivery](../compiler/checking/Delivery.cod#L26) separate.
* [compatible](../compiler/checking/Resources.cod#L18-L29) received
  absence from [selected_result](../compiler/checking/Calls.cod#L597-L607)
  for a missing method or header. With a handle result it used
  [same_key](../compiler/Formation.cod#L707-L709). Two distinct keys
  with equal package, filename and original name matched. Changing the
  package broke the match.

Two clean builds of `686979a7` produced SHA-256
`2a69ff718e569cd649afb232cd551debc10e5281b717ba7d2fb120865ba242fe`.
Both passed source, meaning, launch and delivery checks. The generated
`RequireOperand` trees and both 101-source inventories matched, including
24 pcl inputs per command. Both complete commands stop before generation
at [Resources.cod line 273](../compiler/checking/Resources.cod#L273),
column 34, on the explicit owner of a null field assignment.

### Clear a provider gap in its owner

At [39448c52](https://github.com/e-wrks/cod/tree/39448c52390b095983ac15114aa618d6832b6838/translator),
[finish](../compiler/checking/Resources.cod#L257-L277) writes `null in N`
through the selected `ProviderCheck`. The gap slot can change while its
target stays readonly. The new descriptor keeps the selected controller
and offset zero. A call input uses the written owner and each candidate's
pointer target and access before the usual owner matching. A null pattern
still tests presence. See CoD v0.12.1 [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#binding-access-and-placement)
and [Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#argument-binding-and-defaults).

[terminal](../compiler/checking/NativeCalls.cod#L33-L66) selects
[new_checks](../compiler/checking/Entries.cod#L17-L27) without the name
`EntryChecks`. Publication carries the placed result's storage description
and its inline dependencies. The receiver rematerializes those keys without
adding names, methods or permissions. A private comparison declared an
unrelated local `EntryChecks` containing just a count. The code still
read the original outcome and call list.

Two private clients returned 73 at -O0 and -O2 with 32-bit and 64-bit
document owners. They kept `finish`, `terminal`, `invocation` and `void_call`.
A bounded `invoke` observed the absent guard and supplied either a failure
or a single call with a void result. The native check returned true.
The failure propagated `InvalidStatus` and left [21,38) pending with no
completion. Success recorded the flush and original installation, then
cleared the gap. A saved loan still read [21,38) after growth.

The second client also ran [select_calls and statements](../compiler/checking/Entries.cod#L457-L508).
With the same bounded invocation a statement failure reached the result.
An empty list succeeded and checked that no use remained. The unused
size test was a trap. The translator reused pointer input matching for
the writable to readonly selection in [status_body](../compiler/checking/Regions.cod#L725-L734).

Two clean builds of `39448c52` produced SHA-256
`aeafbfd0a3a035e1747d4ba0daac16e93d505b5e1244315685c63a78ab945f21`.
Both passed source, meaning, launch and delivery checks. The generated
`RequireOperand` trees and both 101-source inventories matched, including
24 pcl inputs per command. Both complete commands stop before emission at
[Regions.cod line 99](../compiler/checking/Regions.cod#L99), bytes
[4896,4905), on the result of `condition`.

### Read a guard length and a literal status

At [7adc0212](https://github.com/e-wrks/cod/tree/7adc02125ade294915dffdcec9626feae1641e96/translator),
[Entries.magnitude](../compiler/checking/Entries.cod#L52-L68) reads a
bounded decimal spelling. Its third input is the caller's writable
`UInt64` slot. The selected formal takes a reference to the lexical word
while ordinary value arguments still take snapshots. The final assignment
publishes the number only after the loop succeeds. See CoD v0.12.1
[Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#argument-binding-and-defaults).

* A private client exposed [condition](../compiler/checking/Regions.cod#L18-L50)
  and bounded `invoke` to supply a text measure. The real
  [length_test](../compiler/checking/Regions.cod#L75-L94) consumed the
  equality and stored 4294967297 as a `ByteLength`. After another
  262144 bytes of growth, the enclosing `Negated` kept its prefix and
  operand. The selected `LengthEquals` kept the operation, application,
  equality use and full count. A later malformed decimal left the
  previously written word intact.
* The private [Condition](../compiler/checking/Calls.cod#L80-L89)
  layout takes the maximum extent of the arms rounded up to the strongest
  alignment. The tag is at zero. With 32-bit links the three fields start
  at 4, 8 and 12 and the word at 16. With 64-bit links they start at 8,
  16 and 24 and the word at 32. Total sizes are 24 and 40, both aligned
  to eight bytes. Recursive links carry offsets. See [Stored fields](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#stored-fields)
  and [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#graph-edges-and-backing-movement).
* [Delivery.constant_status](../compiler/checking/Delivery.cod#L11-L29)
  ran with unchanged production sources. The storage description of
  [Checking.source](../compiler/checking/Entries.cod#L28-L31) preserves
  the array, axis and element representation without adding visible
  names. For 2147483647 the returned literal linked the expression and
  stored the exact signed value. For 2147483648 `fits_status` failed
  before conversion. The result was absent with `InvalidStatus` and the
  original expression as the gap.

Both clients returned 73 at -O0 and -O2 with both document widths.
A separate direct [numeric conversion](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#numeric-conversions)
of a typed UInt64 from an effectful call reached the generated
`InexactError` at 2147483648. A temporary C++ catch at launch returned
67 at both levels. This tests the generated transfer only. The ordinary
launcher aborts on an unhandled failure. General CoD exception handling
remains incomplete.

Two clean builds of `7adc0212` produced SHA-256
`04de14cdebc4956c2171b6e1e5bbafe3b7bee8dacdf2dcdebe991613f4002fbb`.
Both passed source, meaning, launch and delivery checks. Their
`RequireOperand` trees and both 101-source inventories matched, including
24 pcl inputs per command. Neither command emitted C++. Both stopped at
[Entries.cod line 191](../compiler/checking/Entries.cod#L191), column 55,
on an explicit discard after `supply`.

### Append an input and update a request tail

At [fc7fbaf9](https://github.com/e-wrks/cod/tree/fc7fbaf9207c595d43d4e8050d3b77cff388a227/translator),
[argument](../compiler/checking/Entries.cod#L173-L219) calls
[supply](../compiler/checking/Calls.cod#L188-L199) for text. The
`:void` discards the normal result of that selected call. Preparing the
arguments and appending the node still happen once. See CoD v0.12.1
[Normal tails in a void context](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context).

A private client exposed [positional_inputs](../compiler/checking/Entries.cod#L275-L291).
After the quoted text `"界"` it supplied an integer. Walking the links
after 262144 more bytes in N found one `ImageText`, then either
`StatusLiteral` with 2147483647 or `WideLiteral` with 4294967297.
For `ProcessExit` the high value left the first item as the tail.
The result was `OutsideSubset` with the integer expression as its gap.

[DeclarationConflict](../compiler/Revision.cod#L49-L53) has two required
links. Both permit writing through to the request. Only `last` permits
rebinding. [add_request](../compiler/Project.cod#L343-L351) links the new
request through the old tail before replacing that slot.
[record_conflict](../compiler/Project.cod#L355-L388) copies the declaration
from the access record into the new row. The word snapshot used for a
bits argument also prepares this initializer before either field is stored.
See [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#binding-access-and-placement)
and [Bits payloads](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#bits-payloads).

A second private client exposed `record_conflict`, `Reached` and
`DenialPosition`. Repeating a request left the tail unchanged. After
growth, a distinct client at the same site became the last request.
The first still led to it. Changing the source declaration to [2,3)
left the saved [5,8) intact and inserted the earlier row before it.
This comparison stops before rendering.

Both clients changed publication only and returned 73 at -O0 and -O2
with 32-bit and 64-bit document owners.

Two clean builds of `fc7fbaf9` produced SHA-256
`cbf147086654042b87e72884b2824ab6c716202b697e6258994564c5dcd704c3`.
Both passed the source, meaning, launch and delivery checks. The generated
`RequireOperand` trees and both 101-source inventories matched, including
24 pcl inputs per command. Both complete commands stop before emission at
[Project.cod line 87](https://github.com/e-wrks/cod/blob/871110be452b2d0954242d84e2d68a0ba3e1f0ba/compiler/Project.cod#L87), column 35 on the group
supplied to `visit`.

### Visit diagnostics in stable order

[Project.analyze at the time](https://github.com/e-wrks/cod/blob/871110be452b2d0954242d84e2d68a0ba3e1f0ba/compiler/Project.cod#L74-L96)
supplied a single-brace group directly. Today
[report_findings](../compiler/Project.cod#L102-L110) supplies a full callback to
[DiagnosticBundle.visit](../bundled/pcl/DiagnosticBundles.cod#L137-L152).
The receiver establishes P. The group occupies the first explicit input
and receives a readonly diagnostic in P. Allocation still needs a separate
grant from the supplying scope. The call's failure destination must cover
a group after a receiver as well as one on a free call. See CoD v0.12.1
[Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access)
and [Normal tails in a void context](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context).
The visitor rebinds its cursor to the next entry once before discarding
the assignment result.

[finish_diagnostics](../bundled/pcl/DiagnosticBundles.cod#L106-L135)
puts a terminal failure snapshot before the registered history.
[sort_entries](../bundled/pcl/DiagnosticBundles.cod#L76-L103) splits that
list. Both recursive calls edit the same draft. Each yields a writable
entry under `const owner P` without granting allocation.
[merge_entries](../bundled/pcl/DiagnosticBundles.cod#L37-L74) selects
the left entry on equal offsets. Its nested Boolean cases use the same
presence operation as statement cases. Each inspects one saved descriptor
and evaluates only the selected arm.

At [f65302ca](https://github.com/e-wrks/cod/tree/f65302cab5080e6db450f4ef88cce679f3f65afc/translator)
a private caller used `fresh_run`, `finish_diagnostics` and `visit` unchanged.
An empty bundle made no calls. A report at byte 1 preceded three at byte 4.
The terminal snapshot still spanned [4,6) after the live issue moved to 77.
The two other [4,6) reports were the newer and then the older registered
targets, distinguished by identity. The caller counted all four visits
and allocated 131072 bytes in P during each one. A second comparison
hit a non-directory path during the first visit. The supplier caught
the I/O failure with one increment. A return in a subsequent visiting
group then skipped the supplier's remaining statements. Both clients
returned 73 at -O0 and -O2 with 32-bit and 64-bit parser owners.

These clients selected `ParseSession` through `DiagnosticBundles.cod`.
A separate adaptation of [Review.cod](../workloads/bundles/Review.cod#L7-L8)
with both session selections stopped on the combination of method
interpretations at `register_diagnostic`. That limitation remains open.
Both complete commands reached [append_path](../compiler/Project.cod#L20-L24)
and stopped at byte range [1262,1282) on `try_append_utf8_span` with no
generated tree. Retaining and rendering a project finding remain separate.

Two independent clean builds produced SHA-256
`c583ea65b559bb2d29a8b8bb9add13bb9f1d7fdb7f94ca420702a55e4748ed98`.
Source, meaning, launch and delivery checks passed on both. The generated
`RequireOperand` trees and both command inventories matched, with 101
sources including 24 pcl inputs per command.

### Append a byte range and remember the path

[append_path](../compiler/Project.cod#L20-L24) copies a complete name.
[path_text](../compiler/Discovery.cod#L204-L224) also appends selected
prefixes and suffixes. Each uses the privileged `std:text-storage`
operation described at the implementation boundary in CoD v0.12.1
[Choosing standard receiver members](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/BuiltinModules.md#choosing-standard-receiver-members).

The generated call prepares the builder, byte descriptor and both bounds
in order. [append_bytes](runtime/region.hpp#L230-L245) checks the range,
validates every scalar up to its exclusive end and only then appends once
by byte count. An in-range empty span succeeds without touching adjacent
bytes. Invalid bounds and invalid UTF-8 return false before any write.
A host allocation exception propagates separately. These checks follow
the earlier [valid_span comparison](https://github.com/e-wrks/cod/blob/9bf9628ac8fc7543f678946bfef8bcc8cffc5249/Seed/Runtime.lean#L284-L295).
They do not establish the endpoint rules for slicing an existing String.

The earlier [keep_text](https://github.com/e-wrks/cod/blob/009cc9b45a944d61b25126f3195059bf2f65ed0b/compiler/Project.cod#L150-L158) starts a `ReachedText` in N.
The field initializer uses the same explicit placement operation as a
nested argument. [text_bytes](https://github.com/e-wrks/cod/blob/009cc9b45a944d61b25126f3195059bf2f65ed0b/compiler/Spelling.cod#L67-L72) receives
N as W and returns the readonly target in that owner. The parent keeps
its controller and offset until the array is ready. It stores the path,
revision and previous head before publishing the new head. See v0.12.1
[Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction)
and [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#graph-edges-and-backing-movement).

The [current caller](../compiler/Project.cod#L164-L173) names the
[text bytes](../compiler/Spelling.cod#L73-L78) first. Its [allocation order](../design/Ownership.md#two-destinations-for-text_bytes)
lets the record reservation move the bytes before publication.

At [009cc9b4](https://github.com/e-wrks/cod/tree/009cc9b45a944d61b25126f3195059bf2f65ed0b/translator)
three private clients changed publication only and returned 73 at -O0 and
-O2. The first used `append_path` for `é/界`, then a renamed span operation
to append the five bytes of A, a zero byte and 界. Split and malformed
suffixes, a stray continuation, reversed bounds and an end beyond the
array all preserved the original six bytes. Empty intervals at both ends
succeeded. The second resolved `./../界.cod` relative to `lib/α/here.cod`
as `lib/界.cod` and added `/__modu__.cod` for directory requests. The third
checked `keep_text` with zero, seven and 105000 input bytes. After two
more copies both record identities, roles, paths and the revision link
were intact. The first and third clients used both actual owner widths.

Two clean builds produced SHA-256
`47d847a9ce5f7a70512d53b8bb306d49d10066d15c9010e4cbee9d0041a7ae3a`.
Both passed the source, meaning, launch and delivery suites. Generated
`RequireOperand` trees and command inventories agreed, with 101 inputs
including 24 pcl files per command. Both complete translations stopped
before emission at [Project.cod line 285](https://github.com/e-wrks/cod/blob/e468831c727271ab88ad38f064997ff24db0b353/compiler/Project.cod#L285),
column 49 on the placement of the diagnostic copy.

### Retain both diagnostic lists in the document

[keep_finding](../compiler/Project.cod#L295-L310) must keep an issue after
the parse run ends. Its unexpected span refers to bytes in the client's
revision. The two lists and their byte arrays still belong to the parser.
[retain_diagnostic](../bundled/pcl/DiagnosticStorage.cod#L99-L109) receives
a readonly diagnostic in P and places its copy in the caller's S through
the declared N role. See CoD v0.12.1 [Declaration and call clauses](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#declaration-and-call-clauses)
and [Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction).

A placed method call uses the selected receiver and the same destination
as a free call. A nested producer can take that destination directly
from the enclosing construction, even when no ordinary input names it.
[copy_expected and copy_custom](../bundled/pcl/DiagnosticStorage.cod#L50-L95)
each keep a nullable head, append in traversal order and place the
payloads in that same destination. The inner full blocks use outer
owners for the copies and update the surrounding cursors. These blocks
have no lexical allocations, delayed actions or local transfers.

At [32c196d9](https://github.com/e-wrks/cod/tree/32c196d9fb021f74692850ab806dd988b3fce176/translator)
two private clients changed only publication of `keep_finding`,
`keep_text` and `Reached`. One saved the issue directly. The other
visited a terminal snapshot through the unchanged bundle producer and
visitor. Each severed both original chains, changed the live offset and
saved a second issue. After the parser tree closed and another 500000
bytes were allocated in the document, the first issue still held [1,3).
A label preceded an end-of-input item with a present empty byte array.
The two custom messages preserved the input bytes and then `界!`.
The next issue was at 4 with neither list. It was the last finding.
There was no denied access in these runs. They do not cover attaching
a declaration note or rendering a message.

Both clients returned 73 at -O0 and -O2 for zero, seven and 105000 input
bytes with document/parser widths of 32/64 and 64/32.

Two clean builds produced SHA-256
`86fd79cd1c7d27461cea1f1c66ae102c9863a23d1611a8fa33fbd88a431746ca`.
Both passed the source, meaning, launch and delivery suites. The generated
`RequireOperand` trees and both inventories matched, with 101 inputs
including 24 pcl files per command. The complete translations stopped
before emission on the [resolve_entry call](../compiler/Revision.cod#L157)
at [7820,7852). The translator could not yet account for the declared
owner N of the [entry result](../compiler/Entry.cod#L410-L417).

### Resolve an entry in the source owner

[resolve_entry](../compiler/Entry.cod#L410-L417) receives a readonly
source and a possibly absent statement in N. Its declared `owner N`
permits allocation through the caller's grant. The source descriptor
carries the controller for [empty_names](../compiler/Formation.cod#L317-L319),
even when the statement offset is zero. [resolve_free](../compiler/Formation.cod#L501-L540)
has just the array for that role. Reading an array alone confers no such
permission. See CoD v0.12.1 [Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction).

[51aa9439](https://github.com/e-wrks/cod/tree/51aa94391d88160cbd7c02a1d4e6236b11a1e5a8/translator)
failed the meaning check at [prepend_item](../bundled/pcl/WorkingDiagnostics.cod#L33-L50).
The translator had lost the allocation grant on the writable spelling
array. [fd065888](https://github.com/e-wrks/cod/tree/fd065888138bb1d78281661bd49266a268430d02/translator)
keeps access and authority separately for records and arrays alike.
`copy_spelling` can write the array under a nonallocating owner. The
caller retains its own P and supplies the same array for readonly use.
A direct `Diagnostic.expect` comparison observed a present, empty
end-of-input spelling followed by the four bytes of the label `界!`
after 262144 more bytes in P.

Two other clients selected the unchanged compiler sources.

- [Entry](../compiler/Entry.cod#L328-L417) received a new unit's absent
  statement field, then a top-level `Return`. After clearing that field
  and growing the document by 262144 bytes, the first result still had
  no gap. The second held [3,10). This exercises the stopping rule for
  that statement. It does not execute a successful name lookup.
- [copy_methods](../compiler/formation/Methods.cod#L133-L178) returned
  absence for a missing family and a present writable record with two
  absent links for an empty family. A third call copied ordinals 5 and
  9 into a separate owner. After changes to the original records, their
  tree's disposal and 524288 more bytes in the receiving tree, the first
  header retained an Int32 result, a departure key, a readonly handle
  parameter and its binder [19,21). The second method remained the
  headerless tail. These ordinals are meaningful in the declaring
  revision of this read.

All three clients returned 73 at `-O0` and `-O2` with both owner widths.
The entry and copy comparisons used opposite widths for the two trees
in both orders. Two independent clean builds of `fd065888` produced
SHA-256 `c6f4fa59d1026ae2d5d08faef2198ca769e3a4bf27e0dcb740fc60e9a78e6478`.
Both passed source, meaning, launch and delivery checks. The generated
`RequireOperand` trees and both 101-source inventories matched, including
24 pcl inputs per command. Both complete commands stop before emission at
[Revision.cod line 209](https://github.com/e-wrks/cod/blob/05d06177df6a479b7a31fc903de260a3949b5781/compiler/Revision.cod#L209), column 33 on the
group supplied to `form`.

### Deliver a selection answer

[parse_source](../compiler/Revision.cod#L216-L225) supplies a group to
[form](../compiler/Formation.cod#L8256-L8261) with writable bindings in W
and a writable request in N. Within it, [deliver](../compiler/Discovery.cod#L410-L446)
calls another group with readonly bindings in D, a Boolean value and a
readonly file origin in D. The seed translator uses the selected formal
list to bind each group's parameters and the ordinary argument preparation
to pass them once in order. A parameter can use the supplier's existing
allocation grant in its owner. Access to the target alone grants none.
See CoD v0.12.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access).

At [f1c54567](https://github.com/e-wrks/cod/tree/f1c545676ff90195b643df82770689c29371028b/translator)
three private clients exposed [Resolution](../compiler/Discovery.cod#L95-L103)
to prepare the answers. All returned 73 at `-O0` and `-O2`, each with
N and D at 32 and 64 bits in both orders.

- The first callback saw the second answer already current. Changing
  the first answer's flag left the prepared argument true. Both borrowed
  targets still identified the originals after another 131072 bytes in D.
  The second callback saw false and an exhausted cursor.
- A conflicting provider consumed its answer without calling the group.
  The parser registered one diagnostic at [1,6) with the exact message
  `conflicting providers of a.cod: project/a.cod and bundled/a.cod`.
- A reduced `form` kept the [request walk](../compiler/Formation.cod#L7242-L7256)
  with a trap on the unused resource branch. A temporary group used
  [unresolved_selection](../compiler/Syntax.cod#L431-L436) and recorded
  changes to the destination and request in place of `select_group`.
  Both answers advanced the cursor. Only the resolved one caused writes,
  visible after growth in W. Full formation and selection remain open.

Two independent clean builds produced SHA-256
`836f968c4d78c37132a3d66462316cbb4cdeb0ae1389252da1898421112ba0c7`.
Both passed source, meaning, launch and delivery checks. The generated
`RequireOperand` trees and source inventories matched, 101 files per
command including 24 pcl files. Reading both full entries now stops at
[Revision.cod line 230](https://github.com/e-wrks/cod/blob/c14ea64541b157523d1e14c2bca546aa6d007dbc/compiler/Revision.cod#L230), column 40 on
the first double-brace predicate supplied to `group_chain`. Neither
command produced a C++ tree.

### Invoke the grouping predicates

[parse_source](../compiler/Revision.cod#L237-L240) supplies three
double-brace bodies to [group_chain](../compiler/Grouping.cod#L694-L700).
The first receives a readonly spelling in N. The next two both receive
two `ByteOffset` values. Each binds its own parameters, uses the live
captures and returns a Boolean to its invoker. The translator uses the
same argument preparation as for the void groups above. See CoD v0.12.1
[Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access).

At [8e82f706](https://github.com/e-wrks/cod/tree/8e82f706cecf6cc58b9b2a50ff0f86c82378abfc/translator)
four private clients returned 73 at `-O0` and `-O2`.

- Two clients kept the three `here` parameters and replaced the rest of
  the grouping provider with a spelling input and a sequence of calls.
  The first predicate saw the original span. One helper forwarded
  each of the next two predicates over [1,3). A captured counter went
  from 0 to 1 to 3 to 7. With empty bindings and a failed request,
  [selected_transfer](../compiler/Formation.cod#L564-L570) returned
  false while [blocked_operator](../compiler/Formation.cod#L574-L585)
  returned true for the member alias `<-`. The original `*` missed.
  [short_name](../compiler/formation/Requests.cod#L28-L39) copies the
  alias's two words into the same local that first held the member name.
  Without a failed request the other client negated the transfer test
  and observed true then false. Neither client runs full grouping or
  constructs the infix table.
- With publication marks on `Draft`, `Misplacement` and
  [new_draft](../compiler/Parser.cod#L4035-L4042), two absent pointers
  carried N for the first allocation. The declared owner supplies the
  grant independently of whether a target is present. A second draft
  received both links. Clearing the originals and growing N by 262144
  bytes kept the readonly misplacement and the writable chain. Writing
  through the latter updated the original chain at both widths.
- A focused [statement separator](../compiler/Parser.cod#L3267) client
  ran under `during` and `item`. On `=  next`,
  [expect](../compiler/grammar/reader/Reader.cod#L116-L120) consumed
  the separator and discarded the returned span. On `<-  next` the
  guard skipped that call. The next token started at 3 and 4 respectively.
  A mismatched token remained at zero and skipped the continuation.
  See CoD v0.12.1 [Source](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#L466).

Two independent clean builds of `8e82f706` produced SHA-256
`9666dd1d089aae26d8efb02b7b343d935b1a5b8346582288ed6d56e95b460ade`.
Both passed the source, meaning, launch and delivery checks. The
`RequireOperand` trees and both source inventories matched, 101 per
command including 24 pcl sources. Both complete commands stopped before
emission at [Parser.cod line 3340](../compiler/Parser.cod#L3340),
[173033,173038), on the enum case supplying the expression context.

### Choose the expression context

At [f0dfc641](https://github.com/e-wrks/cod/tree/f0dfc641d59ac6334b068b43376fca8587c2c574/translator)
statement and value cases share one arm resolver. It evaluates the
subject once and executes only the selected arm. Each arm has its own
bindings. The admitted value results are Boolean or one resolved enum
type. The [statement site](../compiler/Parser.cod#L3339-L3345) stays
available independently of the selected surrounding edge. See CoD
v0.12.1 [Typed enum domains](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#typed-enum-domains).

Four private clients returned 73 at `-O0` and `-O2`.

- Eight statement contexts used the original choice and
  [edge functions](../compiler/Parser.cod#L1784-L1800).
  `ModulePrefix` yielded `Destination` with `ModuleItem` as its host.
  `DirectItem` yielded `CaseItem` with `GroupDestination`. An instrumented
  choice counted one subject evaluation and the expected arm alone.
- The [last operand choice](../compiler/Parser.cod#L1719-L1724) ran on
  chains at both widths. A missing initial operand gave `Free`. After
  appending an operator, [last_operand](../compiler/Grouping.cod#L116-L123)
  saw the new step's absence and kept `DeferredCall`. Setting that step's
  operand to `MissingOperand` gave `Free` again. An ordinary name retained
  `Standalone` in a destination context.
- A reduced [primary](../compiler/Parser.cod#L1255-L1262) took the explicit
  operator call route under `during` and `item`. On `  ( ⊕ ) (next)` the
  second opening at 10 stayed current. [operator_name](../compiler/Grouping.cod#L137-L144)
  received the draft's N as its explicit destination. The readonly
  expression retained [2,9) and its label [4,7) after another 131072
  bytes in N at both widths.
- [value_brackets and value_list](../compiler/Parser.cod#L307-L325)
  ran with a counted advance in place of `bracket_argument`. In both
  local and return expressions a trailing full body supplies the first
  explicit formal. The separate Boolean body tests the live boundary.
  `[])` and `[a,界,])` consumed the closing bracket with zero and two
  element calls. `[a,)` returned [3,3), registered one finding and left
  the enclosing parenthesis at 3. Full operand parsing remains open.

Two independent clean builds produced SHA-256
`92af32fd4ecab0da1b8176537c14ca38d6f9cc43933c606f7a93c2ce52b0d5c4`.
Both passed the source, meaning, launch and delivery checks. The two
`RequireOperand` trees matched, as did the inventories of 101 sources
per command including 24 pcl files. Both complete commands stopped at
[Parser.cod line 733](../compiler/Parser.cod#L733), [37366,37426),
on a deferred operand. Neither produced a C++ tree.

### Report argument gaps at cleanup

At [b92aeb70](https://github.com/e-wrks/cod/tree/b92aeb70e06ee23a31b8fd6abbfbfd39b7ccdfda/translator)
the selected call retains its checked departure contract. The supported
deferred block can call a nonthrowing producer inside a nonthrowing call.
It projects the live reader and evaluates the nested call when the
registering invocation drains, including during rejection. This subset
does not combine competing failures. See CoD v0.12.1
[Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#deferred-registration-and-execution).

Four private clients exited 73 at both `-O0` and `-O2` with 32- and
64-bit document owners.

- [incomplete_argument](../compiler/Parser.cod#L550-L561) ran unchanged
  behind a publication mark. On `-> 7` it left the live `identifier`
  finding at [3,4), skipped the continuation and registered one
  `operand` at [0,2) using separate scratch and the saved arrow width.
  On `-> target` the link completed and no finding was registered.
- A reduced [postfix](../compiler/Parser.cod#L723-L747) kept the
  registration and [report_gaps](../compiler/Parser.cod#L589-L616).
  The client appended a missing argument after registration and grew
  the backing by 131072 bytes. Both normal `(,)` and rejected `(,7`
  registered one `expression` at [1,2). The latter retained the live
  issue at 2. Clearing the flag before rejection on `(,=>` or returning
  before registration on `[` left no extra finding.
- The [slice field writes](../compiler/Parser.cod#L2650-L2654) kept
  [1,4) and both original links through two local pointer clears,
  262144 more bytes and rebinding. This isolated the writes from
  the rest of pattern recognition.
- The [receipt and arm](../compiler/Parser.cod#L2694-L2709) each got
  [17,21). Changing the receipt to [10,12) left the arm intact. In a
  separate assignment the right side changed the selected receiver
  and grew the backing by 262144 bytes. The write reached the original
  receipt and left its adjacent [7,28) intact. The writer saves the
  destination before preparing the complete value. See
  [Bits payloads](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#bits-payloads).

Two clean builds produced SHA-256
`0fbfdd9d779bd7f42f3b04887b0c05667b85cda60e836cbd3c1d5300d8df14de`.
Both passed the source, meaning, launch and delivery checks. The two
`RequireOperand` trees matched, as did the inventories of 101 sources
per command including 24 pcl files. Both complete commands stopped at
[Parser.cod line 1952](../compiler/Parser.cod#L1952), [100652,100656),
on a local span update. Neither produced a C++ tree.

### Read exception names and constructor inputs

At [8943c21b](https://github.com/e-wrks/cod/tree/8943c21b623444f7ffeac69617e7349390e0e78d/translator)
the reader can extend one field of a local `ByteSpan` using its declared
word index and brand. A record constructed as an argument uses the same
writer and allocation grant as a nested field. Conditional calls share
the ordinary supplied-body path. Only the selected arm runs.

Three clients each exited 73 at `-O0` and `-O2` with both document widths.

- A private [make_exception](../compiler/Parser.cod#L1940-L1989) kept
  positional inputs, omitted causes, fresh regions and field syntax,
  and trapped any nonempty constructor input. For `BatchError`,
  `BatchError[UInt64]` and `BatchError[Batch[UInt64]]` after `exception `,
  the label stayed [10,20) and the target ended at 20, 28 and 35.
  The [type argument reader](../compiler/grammar/types/Applications.cod#L71-L123)
  ran unchanged. Its arguments remained separate from the empty positional
  list after 131072 more bytes in N. The next token was current.
- The public [quantity](../compiler/grammar/types/Applications.cod#L24-L48)
  ran without source edits on `(m * <- km <- 界) next`. Each iteration
  invoked a fresh full scope. The enclosing first and last slots carried
  the result destination N and its allocation grant through both calls.
  After another 131072 bytes the arrows were [5,7) and [11,13), the
  names [8,10) and [14,17), and the second link ended the list.
  See CoD v0.12.1 [Loop body scope](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Iteration.md#loop-body-scope).
- The [constructor](../compiler/Parser.cod#L923-L980) used a one-token
  leaf for the expression in `constructor_value` and a trap in place
  of `init_inputs`. Both `F(a,b)` and `F(,b)` returned two inputs. The
  latter registered a gap and returned early only from that element,
  leaving `b` for the second invocation. `own handle H()` succeeded with
  no inputs. `own handle H(x)` rejected at `x`, byte 13, without reaching
  the continuation. See [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access).

Two clean builds produced SHA-256
`11c69f69982695d6d01af5791f0890da477bb857723197879bf7d2e734861747`.
Both passed the source, meaning, launch and delivery checks. The two
`RequireOperand` trees matched, as did the inventories of 101 sources
per command including 24 pcl files. Both complete commands stopped at
[Parser.cod line 2851](../compiler/Parser.cod#L2851), [145664,145668),
on the absent previous catch clause. Neither produced a C++ tree.

### Link handler and reference lists

At [094a9a06](https://github.com/e-wrks/cod/tree/094a9a06af980b67994d3b2b87bd77b519ed584d/translator)
the first [catch_clause](../compiler/Parser.cod#L2802-L2835) receives
an absent previous clause in the draft's N. The pointer formal supplies
the product and access. For this unambiguous call, a stable parameter
with that same role supplies the controller at offset zero. This adds
no allocation authority and evaluates no later argument expression.
Overloaded bare null and roles without such a parameter remain outside
this comparison. See CoD v0.12.1
[Declaration and call clauses](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#declaration-and-call-clauses).

The [type reader](../compiler/grammar/targets/Targets.cod#L90) selects
`Reader`. Each receiving world gets the storage descriptions needed to
project its four slots even without selecting the targets by name.
This adds no visible spelling, method or extension grant. A local
`ref last = first` copies the descriptor into a separate rebindable
slot. See [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#binding-access-and-placement).

Two private clients ran with empty groups, trapping any statement
inside them. Each exited 73 at `-O0` and `-O2` with both document widths.
Successful receipts were inspected after 262144 more bytes in N.

- A reduced try path used [read_handlers](../compiler/Parser.cod#L2836-L2871)
  and the original clause reader. The two catches in
  `try {} catch (e) {} catch (f) {} finally {} next` kept names at
  14 and 27 and the handler list ended at 43. A typed catch kept
  `Error` at [16,21). A finalizer alone ended at 17. For `try {};`
  the parser returned a missing list at [6,6) with one registration.
  At end of input after `try {}` it rejected at 6 instead.
- A caller read the first header and passed it to the original
  [reference_group](../compiler/Parser.cod#L3019-L3049). For
  `ref a:A, bb:B, 界:C, {} next` the names started at 4, 9 and 15.
  Each callback linked the new target before moving the tail.
  The final comma occupied [20,21). Omitting it gave [21,21) with one
  registration. Both left `next` current.

Two independent clean builds produced SHA-256
`502b03e267cbb919309a5fd8b988fd41fb3980812c9ed571753dfb094985c592`.
Both passed the source, meaning, launch and delivery checks. Their
`RequireOperand` trees and inventories matched, with 101 sources per
command including 24 pcl files. Both commands stopped at
[Parser.cod 4740:49](../compiler/Parser.cod#L4740) on the inline
predicate. Neither produced a C++ tree.

### Test the statement suffix

At [fbfb2a78](https://github.com/e-wrks/cod/tree/fbfb2a78e1da5fda0e387154bbd941eabd6c66a6/translator)
supplied groups and inline calls share selection and parameter binding.
An inline predicate in a condition receives the selected input type.
Its double braces start a full scope with a fresh lexical owner and a
local return. See CoD v0.12.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access).
Three private clients exited 73 at `-O0` and `-O2`.

- The [before_statement](../compiler/Parser.cod#L4731-L4752) client
  added publication marks only. It built chains at both document widths.
  With a continuation and one unlabelled input,
  [statement_suffix](../compiler/Grouping.cod#L193-L215) passed the
  exclusive end of `界` at byte 5 to the predicate. The reader returned
  the original leading operand for `f(界)()` and `f(界 )()`, and absence
  for `f(界,)()`. A lone call without a transfer and a call with an
  extra input also missed. The newer nested chain stayed at the head.
- A reduced [declaration](../compiler/Parser.cod#L4528-L4543) read the
  inner method spelling before replacing the local span. `( [] )` and
  `([]<-)` were indexed, `(())` was not. With two leading spaces, the
  saved outer spans were [2,8), [2,8) and [2,6). A missing closing
  parenthesis rejected without returning the span.
- [factory_continues](../compiler/Parser.cod#L1994-L2014) ran inside
  `during` with a 32-bit outer parser and its own 64-bit probe.
  [during_input](../bundled/pcl/Parsing.cod#L53-L56) takes the current
  source and lines from the enclosing installation. A first attempt
  without that installation aborted. Each `null in probe` retained the
  acquired owner and offset zero. A bounded positional factory used
  `empty_parentheses` for inputs and omitted cause, fresh region and
  field syntax. The reader discarded the factory result after reading
  it. Following `throw make exception A()`, `.wrap()` and `()` continued,
  while `;` did not. An incomplete opening rejected in the probe.
  Each comparison preserved the original `throw` at [2,7), the outer
  offset and the registration count.

Two clean builds produced SHA-256
`a1397d247c3bd1d0654272e11c5d08b6a63735eb8158398f0795b8a1c4070301`.
Source, meaning, launch and delivery passed twice. The `RequireOperand`
trees and inventories matched, with 101 sources per command including
24 pcl files. Both complete commands stopped at
[Caps.cod line 199](../compiler/grammar/Caps.cod#L199), [8550,8597),
on the explicit placement of a member. Neither produced a C++ tree.

### Place the cap member

At [69892a27](https://github.com/e-wrks/cod/tree/69892a27f67b0ef3174d6ce34be44724cfe88fef/translator)
the selected header determines how the callee receives the backing.
A result-only owner needs a separate argument. In
[new_member](../compiler/grammar/Caps.cod#L95-L118), the doclet already carries
the member's owner. The explicit clause supplies that same owner even when
a free inclusion passes bare `null`. The seed translator prepares the absent
descriptor with offset zero and evaluates the remaining arguments in order,
including the final `r.take()`. See CoD v0.12.1
[Declaration and call clauses](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#declaration-and-call-clauses).

A private client used the public [cap_declaration](../compiler/grammar/Caps.cod#L230)
inside `during` and `item` with unchanged compiler and bundled sources.
It exited 73 at `-O0` and `-O2`, each with 32- and 64-bit documents and
a 64-bit parser. After another 262144 bytes in the document owner it checked
both inputs with `next` still current.

- `cap H { using @go, """doc""" export val @x:UInt64, proc @put(a:A,b:B), } next`
  kept the free inclusion name at [14,17) with no doclet. The published
  value kept its doclet at [19,28). The procedure was the last member,
  ending at 69. The cap ended at 72 with no registrations.
- `cap H { proc @put(ref a:A,ref b:B), using @go, } next` registered once
  at 17. The single-brace visitor returns from
  [check_cap_inputs](../compiler/grammar/Caps.cod#L80-L93) on the first
  unsupported parameter. The enclosing reader continued to the free
  inclusion with its name starting at 42. See
  [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access).

Two clean builds produced SHA-256
`7ed235085e4275c59a55f31097a56b2064b795122d56d339a292aa6d29d2604e`.
Source, meaning, launch and delivery passed twice. The `RequireOperand`
trees and inventories matched, with 101 sources per command including 24 pcl
files. Both complete commands stopped before C++ output at
[Selections.cod 351:83](https://github.com/e-wrks/cod/blob/69892a27f67b0ef3174d6ce34be44724cfe88fef/compiler/grammar/Selections.cod#L351) on
`where [N]` inside the request producer.

### Recover a committed item

At [bc19e73a](https://github.com/e-wrks/cod/tree/bc19e73a68caddb189e686384d20b5574bb8da1b/translator)
the seed translator reads the generic producer alongside the other
parameters of [recover_committed and recover_one](../bundled/pcl/Parsing.cod#L167-L198).
The producer returns a writable target. The other full scope receives
a copied `ByteOffset` and returns a Boolean. Both are forwarded with
the installed session and issue. Each recovery has its own selection.
The callee borrows O's controller to return absence at offset zero.
Any allocation in the producer still needs the supplier's grant.
See CoD v0.12.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access)
and [Transactional parsing state](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Parser.md#transactional-parsing-state).

A private client ran the original [with_recovery](../bundled/pcl/Choice.cod#L407-L458)
and [cut](../bundled/pcl/Parsing.cod#L58-L61) under `during` and `item`.
The producer advanced from 1 to 3 and returned the same target even when
it registered an issue at 2 and set `ConsumedFailure`. Four paths exited
73 together at `-O0` and `-O2`. The enclosing cut count returned to 17.

- Success skipped synchronization. A write through the received target changed 4 to 29.
- After a cut and failure, synchronization received 2 at cursor 3 with
  the prior registration count of one. Accepting left the cursor at 5,
  registered the failure and delivered absence. The target still held 4.
- Declining restored cursor 3 and kept one registration. Without a cut
  synchronization never ran. Both rejections skipped the receiving
  continuation and left the target at 4.

The `var cuts` alias saves the selected record descriptor once.
The augmented transfer reads and updates its current UInt64 field.
See [Declared place aliases](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#declared-place-aliases)
and [Symbolic tokens and operations](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#symbolic-tokens-and-operations).
A second client selected a count of 1, changed it to 42, rebound the
receiver and allocated another 524288 bytes. Adding 5 through the alias
left 47 in the original record and 12 in the replacement. Both levels exited 73.

Two clean builds produced SHA-256
`b8dbc9f9b845adc16e455e581ec0f082ed0476e6f3774398f97386a3dba59266`.
Source, meaning, launch and delivery passed twice. The `RequireOperand`
trees and inventories matched, with 101 sources per command including
24 pcl files. Both complete commands still stopped before output at
[Selections.cod 351:83](https://github.com/e-wrks/cod/blob/bc19e73a68caddb189e686384d20b5574bb8da1b/compiler/grammar/Selections.cod#L351).
The private producer exercised recovery independently of that selection reader.

### Read a nested selection

At [92103ed2](https://github.com/e-wrks/cod/tree/92103ed263c704fd03a267b336584e395777f600/translator)
the selected header retains the declared binder order, including type
slots. In [read_request](https://github.com/e-wrks/cod/blob/92103ed263c704fd03a267b336584e395777f600/compiler/grammar/Selections.cod#L346-L368)
the positional `where [N]` on the producer supplies the first owner of
[selection](https://github.com/e-wrks/cod/blob/92103ed263c704fd03a267b336584e395777f600/compiler/grammar/Selections.cod#L177-L226). That owner
comes from the caller's unit. The independent `const owner R` on
`ref level` allows the selector to update the enum slot without granting
allocation. See CoD v0.12.1 [Declaration and call clauses](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#declaration-and-call-clauses)
and [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#binding-access-and-placement).

An 81-unit private client called the public reader under `during` and
`item`. It supplied a false factory predicate and observed the commit
callback. Both 32- and 64-bit document owners ran with a 64-bit parser.
The unchanged compiler and pcl sources gave exit 73 at `-O0` and `-O2`.

- `using "界" { A { x }, B } using "Z" Z` copied the unquoted path [7,10)
  into the request. The callback saw the published count at one and
  the same request at the tail. After another 262144 bytes the first
  selector and member still started at 14 and 18. The next `using` was current.
- Replacing `x` with `x as @bad` registered one issue. The selection list
  stayed empty, the published count stayed zero and the callback did not
  run. [selector](https://github.com/e-wrks/cod/blob/92103ed263c704fd03a267b336584e395777f600/compiler/grammar/Selections.cod#L164-L174) restores
  its earlier level only on normal completion. After rejection
  [recover_selection](https://github.com/e-wrks/cod/blob/92103ed263c704fd03a267b336584e395777f600/compiler/grammar/Selections.cod#L302-L344) copied
  the live nested level and passed both closing braces to reach `using`.

Renaming just the producer's destination binder and its uses in a private
source copy preserved both outcomes. Replacing the live reference with
a value copy at the grouped selector call in disposable generated C++
made the next-token check exit 82 at both levels.

Two clean builds produced SHA-256
`56716b7797d372ba1b8bb361b95f605b8729703f6f77b3c197e0b42328e1d1fa`.
Source, meaning, launch and delivery passed twice. The `RequireOperand`
trees and inventories matched, with 101 sources per command including
24 pcl files. Both complete commands stopped before output at
[Vocabulary.cod 76:26](../compiler/Vocabulary.cod#L76) on `rows[row].first`.

### Index the fixity rows

[Translator f434403b](https://github.com/e-wrks/cod/tree/f434403b1f21047e3c48cf52405d63bc2ae146ea/translator)
runs [vocabulary](../compiler/Vocabulary.cod#L46-L89) and
[infix_at](../bundled/pcl/Fixities.cod#L37-L69) together. Each
[Fixities](../bundled/pcl/Fixities.cod#L7-L25) index counts rows in UInt64.
The spelling bounds inside a row count bytes in ByteOffset
([v0.12.1 Collections, Array size and index type](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Collections.md#array-size-and-index-type)).
An array carries its element layout through publication. The ordinary record
layout places first, past, rank and associativity at 0, 8, 16 and 24, with
alignment 8 and stride 32 at both edge widths.

The seed checks the extent before multiplying. It prepares the scalar fields
of the fill once in written order, even for zero rows. An indexed write
checks the index and saves the row's controller and offset before preparing
the right side. The same projection reads the table's readonly rows.

Two disposable clients exited 73 at both optimization levels (`-O0`, `-O2`)
and both ParseRun widths with unchanged compiler and pcl sources.

* After 262144 more bytes, ⊕ and ++ retained [0,3) and [3,5), opposite
  directions and ranks 1 and 0 for 1800 and 99. Lookup found 0 and 1 and
  missed + at 2. Transfer, tighter, prefix and postfix were 1, 1, 1 and 2.
* A counter observed past before first on both three-row and empty fills.
  The middle index ran once before the right side grew the owner by 524288
  bytes. After another allocation the ranks were 101, 812 and 101.
  Over those same rows, count 1 missed ! at 1 and count 3 found it at 2.

A separate C++ runtime check at both levels and widths kept 4294967297
in the second row through growth, distinguished a present empty array,
and trapped out-of-bounds indices and overflowing extents.

Two clean builds produced SHA-256
`4e5844b84cf0e6ecff130b219610f2885539816f57993b5a1e7fbbab595ca4f3`.
Source, meaning, launch and delivery passed twice. The `RequireOperand`
trees and inventories matched, with 101 sources per command including
24 pcl files. Both complete commands stopped before output at
[publish_item](../compiler/Formation.cod#L1085) on the copy into entries.

### Copy a published spelling

At [8c53fa26](https://github.com/e-wrks/cod/tree/8c53fa26d484a950f58114c4b17c0ad426f379f7/translator),
[Formation.copy](../compiler/Formation.cod#L238-L244) allocates in the
owner W already supplied by its bindings argument. The returned array
loan is readonly. The declared grant authorizes allocation
([v0.12.1 Storage, Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction)).
A nullable spelling retains that owner even at offset zero. A present
empty array still has a length header.

[copy_binding](../compiler/Formation.cod#L763-L858) also rebuilds the
parameter slots. The index is ParameterIndex and the value is SlotRole.
The translator uses octet storage for these enum codes while keeping
native byte operations specific to byte arrays.

Disposable clients added export marks to a private Formation.cod to
reach the existing bodies. Both width pairings (32 to 64 and 64 to 32)
exited 73 at `-O0` and `-O2`.

* A 65536-byte copy starting at byte 2 retained A and Z after both
  endpoints changed and the source ParseRun closed. Another copy within
  W kept the same bytes. Clearing the local pointer and allocating
  another 1048576 bytes left the stored links intact, including separate
  absent and present empty spellings.
* [publish_item](../compiler/Formation.cod#L1084-L1087) called add and
  copy_binding. After source edits, ModuleWorld disposal and another
  1048576 bytes of growth, the receiving world still had A.cod, Name,
  界 and the three roles TypeSlot, ViewOwner and Unclassified. The
  symbol @x retained [11,13). For the [copied contract](../compiler/Formation.cod#L4598-L4632),
  [contract_kind](../compiler/Formation.cod#L1325-L1336) returned Variable
  for PlainValue with spelling UInt64 and HereSymbol for EmptyExit.

Two clean builds produced SHA-256
`4117baa1976d6af8b123dd7df5316e2a0516baef2afeab1e5802f7719d45d16f`.
Source, meaning, launch and delivery passed twice. The `RequireOperand`
trees and inventories matched, with 101 sources per command including
24 pcl files. Both complete commands stopped before output at the second
supplier in [all_symbols](../compiler/Formation.cod#L5660).

### Select a public symbol

[Translator c3a59b07](https://github.com/e-wrks/cod/tree/c3a59b07d6aa8613b9d070778f3c981c475a770d/translator)
reads inline groups and full bodies in the ordinary argument list.
[all_symbols](../compiler/Formation.cod#L5641-L5668) forwards accept
first and supplies an absence handler second. Each callback keeps its
written slot and receives the parameters of that slot. A single-brace
return crosses the receiver back to the supplier. Double braces give
the invocation its own return destination
([v0.12.1 Calls, Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access)).

Disposable clients exposed private declarations with export marks only.
Each exited 73 at `-O0` and `-O2` with both offering-world widths.

* [public_member](../compiler/Formation.cod#L5498-L5542) supplied the
  original selector, defining key and requirement for public @x. Private
  @y drew no wildcard visit. Asking for @y directly passed the selector
  to the absence handler. The single-brace return left the trace at 5.
  With a full callback the continuation ran and raised it to 13.
* [bind_symbol](../compiler/Formation.cod#L5544-L5558) discarded the
  nullable result of [forward](../compiler/Formation.cod#L1753-L1791).
  After 524288 more bytes, the pending rows had one forwarded @y from
  @x with site [0,2). Both local binding lists, the admitted forwarding
  list and the original operator list stayed empty.

Two clean builds produced SHA-256
`b384c01a7fcc0f19d30230e5e5edf074e91c61130df308842a1bcf94f07fc4cd`.
Source, meaning, launch and delivery passed twice. The `RequireOperand`
trees and inventories matched, with 101 sources per command including
24 pcl files. Both complete commands stopped before output at
[record_method](../compiler/Formation.cod#L7081-L7083) on the supplied
type resolver's contract.

### Resolve a method result

[Translator ab1cb7b7](https://github.com/e-wrks/cod/tree/ab1cb7b7959a617aeb766d473d95039662578120/translator)
follows [record_method](../compiler/formation/Methods.cod#L475-L480)
through method_header and result_type. The resolver takes a copied ByteSpan
and returns a readonly MethodType in W. The method collection identifies
W at the call. Inside method_header the unnamed destination supplies
the backing and allocation grant. The placed [case subject](../compiler/formation/Methods.cod#L419)
is evaluated once. A missing result skips inputs. In typed_input,
the colon in `handle:bool` distinguishes a parameter name from the
mode in a declaration such as `handle key:Ticket in S`.

Three clients exited 73 for both widths at `-O0` and `-O2`. Each
checked the result after 524288 additional bytes of growth.

* A private copy exposed bindings, Synonyms and
  [method_type](../compiler/Formation.cod#L6832-L6857) with export marks.
  Two supplied resolvers each ran once. Int32 at [12,17) gave ordinal 7
  with an Int32Type header. Rune at [18,22) returned false and kept
  ordinal 13 and its name with no header.
* Unchanged [group_chain](../compiler/Grouping.cod#L622-L694) kept the
  right operand at [5,7) in `1 .. 22` and with ` /+ 333` added. The
  ByteOffset selected by [reduce](../compiler/Grouping.cod#L223)
  was 7 without the stride and 14 with it. The marker covered [8,10)
  and its value [11,14).
* Unchanged [output_head](../compiler/Syntax.cod#L245-L250) returned
  [3,27) directly and [12,17) through the detailed result. Both copies
  survived changes to the original fields. A later call saw the new
  [3,27) in the detail. This uses the same word copy as a value argument
  ([v0.12.1 Results and cleanup, Scalar result reception](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#scalar-result-reception)).

Two clean builds produced SHA-256
`ee7aadf5df65d4bc5dce47be976f946db43efb8922c78bd23b907483db1ecbd0`.
Source, meaning, launch and delivery passed twice. The `RequireOperand`
trees and inventories matched, with 101 sources per command including
24 pcl files. Both complete commands stopped before output on the
[inline close predicate](../bundled/pcl/Parsing.cod#L375).

## Build both production readers

At [c958a226](https://github.com/e-wrks/cod/tree/c958a226801851c6043c35ef70598879e1806816)
the seed translator generated both complete entry trees. No production,
pcl or other bundled source was edited. The [replay script](build-commands.py)
at [c4b1520d](https://github.com/e-wrks/cod/tree/c4b1520d43f169f87c29d1f42cdf8ba8d0062b46)
uses the same translator and native inputs. Follow the
[command build](../design/Building.md#run-the-seed-built-readers) after
[preparing GHC](#prepare-ghc).

### From a separated list to a diagnostic

[Parsing.separated](../bundled/pcl/Parsing.cod#L375) passes a full
Boolean callback between the forwarded element and separator hook.
The [statement translation](src/CoD/Resolve.hs) invokes the selected
overload and discards its final answer. The callback still reads the
live offset after the hook refreshes lookahead. With only a publication
mark added for the comparison, `comma_list` visited 0, 1, 2 and 1
elements on `)`, `a)`, `a,  界,   )` and a trailing comma followed by
a comment and a newline. It left the close at bytes 0, 1, 11 and 12.
See v0.12.1 [normal tails](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context).

[Line lookup](../bundled/pcl/IndexedSource.cod#L20) borrows the caller's
writable ByteOffset slot. [Location](../bundled/pcl/SourceStorage.cod)
receives two independent UInt64 values by label from one invocation.
On `界z` followed by LF the lookup gave line 1 columns 4 and 5 at
offsets 3 and 4, past 4. EOF gave line 2 column 1, past 5. A miss at
6 kept the sentinel 51. Reversing the receiving labels on a separate
`source_position` call gave line 9, column 25. Both focused clients
exited 73 at `-O0` and `-O2`. See [structural results](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#structural-results-and-receiving-lists).

[Diagnostic rendering](../bundled/pcl/Diagnostics.cod) appends decimal
digits and hex escapes from [immutable text](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/String.md#immutable-text).
The translator preserves the lexical role of a plain String slice.
The synchronous append can use its live immutable bytes directly.
[The runtime](runtime/region.hpp) bounds both endpoints and checks
scalar boundaries. Bad endpoints abort in this limited implementation.
A damaged input byte `FF` after 36 line feeds and 96 spaces produced
`__main__.cod:37:97: error`, the indented `\xFF` and `malformed UTF-8`
in both processes.

### Independent reads and their limit

Two clean Stack builds from separate archives used the locked LTS 25.3
dependencies, GHC 9.12.5, Megaparsec 9.8.3 and packaged LLVM 23.1.7.
Both yielded SHA-256
`2db08a5ea6007783e783d6f256ebae79a140a7da376dd0b7fb48d3950c7f2bf4`.
The source, meaning, launch and delivery comparisons passed twice.
The per-entry inventories and generated file hashes matched across
builds. [Separate C++ units and both C providers](units.py) linked at
`-O0` and `-O2`.

| Own entry | Selected sources | Production files read to EOF | Bytes read |
| --- | ---: | ---: | ---: |
| [cfe](../compiler/cfe/__main__.cod) | 101 | 101 | 1,327,851 |
| [cod](../compiler/cod/__main__.cod) | 101 | 101 | 1,327,833 |

Each read matched its own `sources` output, with 100 shared paths
including 24 bundled pcl files. For a Linux replay prefix each
`env -i` invocation with `strace -yy -s 4 -e openat,read,close -o LOG`
using a separate log per command. Sum positive reads by the resolved
`.cod` path on the descriptor, compare with each file length and check
the zero-byte result on the final one-byte read. A presence probe can
open a file without consuming its bytes.

Both own inputs and a separate project with `using "os" exit` and
`exit(42)` returned 1, empty stdout and exactly
`error: program preparation is not implemented` plus LF on stderr.
Changing the argument to `"x"` gave `exit needs one Int32 status` at
2:1. A missing closing parenthesis gave the expected-token diagnostic
at 3:1. [Production comparisons](../workloads/launch/commands.py) also
exercise dependency edits, failed delivery and preservation of an
existing destination.

[The driver at that revision](https://github.com/e-wrks/cod/blob/c958a226801851c6043c35ef70598879e1806816/compiler/Command.cod#L131-L160) checks for a nonempty
output path in `save`. Both modes call the same compiler. A clean read
reaches the explicit stop in `prepare_bodies`. There are still
unchecked bodies. Neither process ran the input, wrote an executable
or produced a successor.

## Place the prepared entry in the caller

[Command.prepare_calls](../compiler/Command.cod#L65-L81) matches a
nullable prepared program placed in `here`. Both a present program and
an absent result use that invocation's backing. A preliminary translation
of this case generated a reference to an undeclared C++ variable.
The old test for whether a procedure used lexical storage recognized
only particular statement shapes. The [emitter](src/CoD/Cpp.hs) now
gives each full invocation its own backing before creating cleanup
state. A single-brace group still uses the supplier's backing. A full
callback starts fresh on each invocation. See CoD v0.12.1
[owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction).

Two clean Stack builds at [c24deedd](https://github.com/e-wrks/cod/tree/c24deeddbd73ec636f4c81c93ebe51408c257d18)
matched SHA-256
`e70e96ee9bc724e430baeb6de4668dc5cb4588648a7ff914dd28c95d8e5b1781`.
The four translator comparisons passed in both archives, with identical
source inventories, RequireOperand and full generated trees. The
[correction at 582f52d6](https://github.com/e-wrks/cod/tree/582f52d69eb462d4b1731dbd7f7b2be5b78dc78c)
changed only the hosted C provider and its launch checks. The two
verified translators were reused to build the corrected commands.
The packaged C11 and C++20 comparison also passed.

The two new production sources are [Preparation](../compiler/Preparation.cod)
and [Build](../compiler/Build.cod). The corrected `-O2` processes
repeated the [per-file comparison](#independent-reads-and-their-limit)
on 103 paths each, 102 shared including 24 pcl files. Totals were
1,333,645 bytes for `cfe` and 1,333,627 for `cod`. Both self-inputs
still reach the preparation diagnostic. See [first production
publication](../design/Building.md#first-production-publication) for
the separate input that now runs.

## Carry a checked status into preparation

The [selected helper](../compiler/Preparation.cod) returns an `Int32`.
CoD v0.12.1 [Numeric conversions](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#numeric-conversions)
requires that its value fit before conversion to `UInt64`. The seed
checks for a negative value before the unsigned cast. This caller
already establishes a nonnegative literal in production checking.
General handling of `InexactError` remains outside the seed.

Two clean builds of [5685b4ef](https://github.com/e-wrks/cod/tree/5685b4efbbb3a460e848737ff5bb356a0dc4c69a)
produced SHA-256
`9f0ffbeaedcf14033b9f0380cc61ee5afc88717b0d661654cc08d208800f347d`.
The four translator suites passed in both archives. Both generated trees,
source inventories and RequireOperand output matched between builds.
The [per-file comparison](#independent-reads-and-their-limit) on the
packaged `-O2` commands found 103 sources each, including 24 pcl.
The reads consumed 1,341,498 bytes for `cfe` and 1,341,480 for `cod`.
Neither command produced a successor. The [updated comparison](https://github.com/e-wrks/cod/blob/cc5540aa8a2b723dff215581b9da32d460624641/workloads/launch/commands.py)
builds the two readers at `-O2` for the repeated project reads. Programs
they emit still link at `-O1`. See [the guarded program](../design/Building.md#keep-the-launch-count-at-execution)
for the saved and immediate results.

## Build the separate usage provider

At [fefdab98](https://github.com/e-wrks/cod/tree/fefdab98b9e219085f3fe855fa13647954d157e9)
the Haskell build inputs, configuration and pinned tools matched
[5685b4ef](#carry-a-checked-status-into-preparation). The executable
matched the recorded SHA-256. The changed [host link](units.py)
compiles a [separate provider](../tools/README.md#link-a-production-program)
for the generated image.

Run the [reader build](../design/Building.md#run-the-seed-built-readers)
in two fresh archives at `-O2`. Both generated trees, inventories,
target objects and command executables matched byte for byte.

| Artifact | SHA-256 |
| --- | --- |
| cfe | `c99509cc440ed4dc8cb8f646eb281ceda8ed89466f622a8f879b30c2703fc8bb` |
| cod | `81ee316412cc3b1bfcdb04b953f0c2b33de99ad8f2574171f5a368830618fa89` |
| StandardErrorAbi.o | `c8e81e2c29348289c590ee7ce8cd397a59937e35f112fadbf60526c9a4d076c9` |

Both pairs matched the [per-file comparison](#independent-reads-and-their-limit)
on their own 107 files including 24 pcl. Reads consumed 1,382,109 bytes
for `cfe` and 1,382,091 for `cod`. Both returned 1 without a successor.
The [saved and immediate comparison](../design/Building.md#run-the-protected-usage-branch)
exercised the shared `usage` and `report` implementations on a separate
entry with a supported continuation.

## Store target access in a method result

The production checker copies a nullable product's target access with
its key and result role. At [305879bf](https://github.com/e-wrks/cod/tree/305879bf68c9a75d60c896d297267e7bd871bc4a)
the seed uses the existing one-byte Boolean cell in a stored alternative.
The earlier seed at [5685b4ef](#carry-a-checked-status-into-preparation)
stopped at `selected_result(size)` in InputOperation.cod with the new
MethodType. Dropping that cell would lose the distinction between a
writable result of `find` and a readonly loan of the same publication.

Two clean builds with the [pinned tools](../tools/README.md) produced
SHA-256 `bce9f32ee1d54e4dcd7e01aa1e4d4ffcd31e652119cc9b9e6a7d11d3edeac521`.
Both passed the source, meaning, launch and delivery comparisons.
The command inventories, both C++ trees and RequireOperand output
matched. In a separate client three Boolean fields surrounded a required
link and a branded 4294967301. Opposite triples retained their values
while the linked cell changed from 71 to 83. Both 32- and 64-bit owners
gave 64 at `-O0` and `-O2`. Both seeds also generated identical trees
for each [publication lookup caller](../compiler/Inventory.md#bind-the-publication-lookup).
