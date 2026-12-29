# Bundled CoD sources

A diagnostic caller selects [`pcl`](pcl/README.md) to locate a byte in a live
source revision. See [the native examples](../workloads/README.md#run-the-first-caller)
for what the independent Lean seed can build. A file in this directory can
still need language features, exports or host operations beyond that coverage.

The starting inventory is the [CoD library tree at d501a477](https://github.com/e-wrks/cod-seed/tree/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/booter/library).
Production owns the sources here. Builds use this tree directly. The current
language contract is [CoD v0.11.0](https://github.com/e-wrks/cod-lang/tree/v0.11.0/spec).

| Area | What to follow in the source |
| --- | --- |
| [Byte storage](bytes/Storage.cod) | [FileBytes](os/file/Storage.cod) and [SourceBytes](pcl/SourceStorage.cod) name the same array. [PathBytes](os/path/PathStorage.cod) remains a separate type. |
| [pcl](pcl/README.md) | The production [line index](pcl/SourceStorage.cod) feeds positioning, recovery and rendering. The entry publishes selections as native clients exercise them. |
| [cod/operators](cod/operators/__modu__.cod) and [ordering](ordering/__modu__.cod) | Keep the intrinsic fixities in one catalog. [Eq](cod/operators/Vocabulary.cod) requires the existing equality family. The two [comparison defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Ordering.md#relations-between-the-four-heads) apply only after ordinary selection. Library clients select the child while publishing Eq from the catalog entry remains pending. |
| [containers](containers/__modu__.cod) and [cod/lang](cod/lang/__modu__.cod) | The interfaces, collections, reuse policy and zip use their actual owners. [Array iteration](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Collections.md#array-iteration) is builtin for every readable array. No Rune-specific conformance is needed. |
| [string](string/__modu__.cod) and [ASCII](ASCII/__modu__.cod) | The [builder child](string/Builder.cod) supplies the writer contract and concrete builder to the [message client](../workloads/builder/README.md). The [output child](string/Output.cod) supplies scoped writing and [UInt64 and String rendering](../workloads/display/README.md). Collectors, traversal and `++` still need the complete entry. ASCII names denote byte values. The [storage operations](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/BuiltinModules.md) need compiler support. |
| [monad](monad/__modu__.cod) | [Monad and Alternative](monad/Operations.cod) own the operation identities for bind and choice. [Parser rules](pcl/Rules.cod) supply implementations. |
| [os/file](os/file/Input.cod) | [Read a regular file](../workloads/files/README.md) using a private handle and the [POSIX provider](os/file/InputPosix.c). Only an absent candidate yields null. |
| [os/path](os/path/__modu__.cod) and [uuid](uuid/__modu__.cod) | [cod/lang](cod/lang/__modu__.cod) declares UUID and its constructor. The library re-exports that type and contributes equality, hashing and display. Path joining extends the selected division family. Path lookup and UUID generation require [path](os/path/PathPrimitives.cod) and [random byte](uuid/Entropy.cod) host operations. |
| [os](os/__modu__.cod) and [runtime](runtime/__modu__.cod) | These entries mark [host facilities](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/BuiltinModules.md#host-modules). They contain no host implementations. |

The private named array `SourceOctets` in `pcl/SourceStorage.cod` was
replaced by `Bytes` in `bytes/Storage.cod`. The original filename and name
in its unreleased [defining key](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#declaration-identities)
both changed. The public synonym `SourceBytes` stays in its original file.
The file library can supply the same bytes to an [indexed source](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#parser-library-api)
without depending on pcl.

[Output.cod](string/Output.cod) now defines the reference symbol `@sout`
and both heads of `emit`. Moving these from the [string entry](string/__modu__.cod)
changes their unreleased [defining keys](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#declaration-identities).
The entry re-exports the symbol and family. The [field writer](../workloads/output/README.md)
selects the child directly.

The [bootstrap](../design/Bootstrap.md) remains independent. The compiler
supplies intrinsic identities, including the remaining `cod/lang` operations,
and must diagnose unsupported selections. The historical compiler and its
native providers are outside the build.
