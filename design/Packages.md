# Selecting sources and reusing work

[Decision index](README.md) · [Project layout](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/CodProjectStructureAndPkgMgmt.md#default-production-project-layout) · [Cache policy](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ProductionCompilerRoadmap.md#package-cache)

Build the [billing caller](Building.md) against a managed dependency. Save a copy of the executable. Change the dependency, then select a worktree with an uncommitted edit.

| Selected billing source | Both new executions | Old saved program |
| --- | ---: | ---: |
| Original managed commit | 42 | 42 |
| New managed commit | 43 | 42 |
| Manual worktree | 44 | 42 |

## Resolve the dictionary before reading its implementation

[Billing and Reports](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/CodProjectStructureAndPkgMgmt.md#one-dictionary-for-billing-and-reports)
share one dictionary. Billing writes `using "containers/dict" dict`.
Reports writes `using "containers" dict`. The application selects
FastDict directly. FastDict declares that it replaces the bundled
`containers/dict` package. Both commands must read the aggregate and
reach FastDict through both routes. Neither library needs an edit.

The [aggregate](../bundled/containers/__modu__.cod) also publishes
`KeyedStore` from [Store.cod](../bundled/containers/Store.cod). Dropping
the dictionary's old dependency on storage cannot drop that independent
route. Conversely, an allocator needed only by the displaced dictionary
must disappear, including its native inputs and initializers. A resolver
that loads both dictionaries and picks one during selection has already
expanded the wrong graph.

### What the resolver needs

The first shared-reader exercise supplies package facts in memory. Give
the resolver the top-level direct selections and each package's identity,
declared targets, dependencies, exposures, module inventory and source
location for this build. A worktree changes where to read one Git
identity. Two stable branches at the same commit remain distinct.
Keep the evidence for each route even when several lead to one file.

1. Apply [CoD v0.11.0 Modules § Package replacement](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#package-replacement)
   to the direct selections together. Count a repeated provider once.
   Reject competing active claims, a builtin target, self-replacement,
   cycles and chains. Never choose by order.
2. Redirect each dependency before expanding it. Follow the actual
   provider's dependencies and reject a dependency back to itself through
   its target. Keep the requested identity, the resolved identity and
   the route that made it eligible. Exclude displaced sources, cached
   results, native inputs and startup work.
3. Check competing exposures in the requesting context. An alias-only
   branch does not compete in ordinary lookup. An alias to a displaced
   package follows the replacement. Use the provider's own context for
   its internal requests. No edge adds permission to extend a family.
4. At a committed request, preserve the written site. Distinguish a
   [file, namespace entry, relative request or resource](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#selecting-a-module).
   A relative request stays inside its package. For an eligible logical
   module use the selected provider's inventory. Read one revision per
   actual package and logical filename through the [bundled file API](Native.md#reading-compiler-source-files).
   Preserve the outcome observed at each use, including failure. Keep
   [access evidence](CoDIR.md#when-the-provider-or-route-changes) separate
   from shared content.

| Application edit | Observable result |
| --- | --- |
| Select FastDict directly and through Billing | Both clients reach the same definition. No shadow warning. Keep the aggregate's storage dependency. |
| Remove the direct selection | A transitive claim activates nothing. If FastDict and the default compete, name both routes and explain the missing direct selection. Keep disjoint exposures usable. |
| Select CompactDict as another direct claimant | Report both providers and the common target even when their files differ. |
| Omit the requested module from active FastDict | Diagnose the request in Billing and the aggregate's own request. Never probe the displaced dictionary, even after a read or checking failure. |
| Switch one Git branch while retaining another via an alias | Revalidate affected routes. An unchanged checkout path proves nothing about identity. |

The existing two-root call should supply a loose project and the
distributed catalog with no activated replacement. It must enforce the
same conflict rules. The shared reader still discovers source requests
as they commit. A package plan does not require a source prescan.

[Main's two Math routes](../workloads/projects/README.md#follow-a-file-request-after-the-read)
already preserve the requesting site and observed outcome after the
reader returns. Today's join by root category and path cannot distinguish
two stable branches. Preserve the route through the requested package
even when both uses lead to one actual text. Use the same resolved origin
for linked access errors, including the definition in a valid provider.

### What the dictionary exercise established

A disposable version of the shared [project reader](../compiler/Project.cod)
used in-memory package facts and the ordinary bundled file API. Billing
and Reports each exported the `dict` they selected above. The entry
selected both and also selected `KeyedStore` from the aggregate.
FastDict supplied the [dictionary source](../bundled/containers/dict/__modu__.cod)
with one extra requirement, `using "Support.cod" Marker`. Only its
dependency context provided that module.

Both request orders gave the following results. The post-read visitor
could see the requested target and actual provider at Billing's
selection and at the aggregate's forwarding site.

| Edit | What the author sees | Files reached |
| --- | --- | --- |
| Activate FastDict | The two exports agree. The requests at Billing 1:8 and [containers 27:14](../bundled/containers/__modu__.cod#L27) both identify `containers/dict` through FastDict. | One dictionary, one Support and one Store. The old dictionary's exclusive dependency stayed unexpanded. |
| Omit the dictionary module from FastDict's inventory but leave its file on disk | Both sites report that FastDict replaces `containers/dict` but does not supply the requested module. | Neither dictionary file was opened. Neither site has a revision. |
| Remove the listed source file | Both sites identify FastDict and the missing listed source. | One attempted read, no dictionary revision. |
| Put `val independent <- ;` in that source | The initializer finding belongs to FastDict. Both clients can follow their dependency failure. | One failed dictionary revision. Repairing it restores both routes. |
| Give only the displaced package access to Support | The request for Support fails in FastDict. | Both routes reach the failed provider. No fallback. |

A misspelled `export dic` in Billing still produced its own finding.
A transitive claim alone left the old dictionary in use when FastDict
was visible only by alias. Exposing both providers to Billing instead
failed preparation. The exercise also refused competing direct claims,
chains, cycles, a builtin target, self-replacement and a provider
depending back on itself through its target. Those refusals tested the
decision before entry, without implementing author-facing manifest
diagnostics.

A third consumer selected a second copy of the same dictionary bytes
in its own context. Both definitions could be received under different
names. Selecting both as `dict` conflicted. The exercise used distinct
package objects and distinct source paths. Those paths cannot tell
whether a worktree moved or two stable branches point to one commit.
That requires the [actual package identity](#select-before-looking-in-the-cache).
The copied names in the visitor establish no authority to reuse an
interpretation. The trial adds no supported package input or installation
format.

The [Iterable edit](../workloads/projects/writers/Interfaces.cod) exercises the
other half of [route validation](CoDIR.md#when-the-provider-or-route-changes)
in the ordinary reader. Direct, interfaces and aggregate selections
reach one `cod/lang` file. Withdrawing the aggregate re-export breaks
that route even when the entry also selects Iterable directly.
Replacing the interfaces re-export with a lookalike breaks the
[String conformance](../bundled/string/__modu__.cod). The builtin
declaration did not change in either edit.

### Migrate the current readers

On [114fb060](https://github.com/e-wrks/cod/tree/114fb060), add just
`pcl/Parsing.cod` containing `export cap Parsing {}` to a project with
this entry.

```cod
using "pcl/Parsing.cod" Parsing as Local
using "pcl" Parsing as Stock
symbol from "std:io" @print
behave @print(42:UInt64)
```

The [seed](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/Main.lean) warned and printed 42. [Project](../compiler/Project.cod)
warned and retained both Parsing texts. Replacing the first two lines
with `using "ordering/Scalar.cod" Ordering as Local` and supplying
`export data Ordering { value:UInt64 }` at that path also succeeded
with a warning, reaching only the project Scalar file. Both observations
held at -O0 and -O2 with the verified Lean 4.37.1 seed. They exercise
[the v0.10.0 fallback](https://github.com/e-wrks/cod-lang/blob/v0.10.0/spec/Modules.md#selecting-a-module).

Under v0.11.0 the Parsing paths compete. Identify the project route and
the bundled `pcl` route at the conflicting path. If an active replacement
supplies only Parsing.cod, the second selection fails at `"pcl"` because
the replacement lacks its entry. Scalar is a builtin takeover even if
the project offers a compatible definition. Refuse it without granting
intrinsic access. Keep these controls in both readers as the existing
[seed](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh) and [project](../workloads/projects/prepare.sh)
fixtures migrate.

* Give the [19 bundled keys](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#bundled-package-identities)
  distinct identities. Keep all pcl children together. Select the
  individual collections, interfaces and shared storage from the
  aggregate by dependency. Change cross-package relative paths in the
  implementations too. Keep HashIndex's access to Backing and Reuse
  within storage, and the diagnostics adapter's relative access to
  PathComponents within `os/path`.
* Preserve [builtin identities](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#intrinsic-dependencies)
  independently of the distribution directory. Select
  `ordering/Scalar.cod` from the ordinary comparison library by dependency.
  Place UUID and Iterable with their required operations in `cod/lang`
  and re-export them through the ordinary libraries. No replacement can
  change the contracts used by source locations, array iteration or the
  standard equality fallback.
* Check the actual [seed lookup](../translator/src/CoD/Sources.hs) and [production acquisition](../compiler/Discovery.cod)
  independently. Track production syntax, executable seed coverage,
  integrated command behavior and independent builds separately. Neither
  a clean read nor a current source role establishes builtin authority.

**Earlier two-root comparison.** The [Lean seed](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/Main.lean) and
[shared reader](../compiler/Discovery.cod) refused conflicting
candidates and the checked builtin takeovers at requested logical paths.
The [ordering vocabulary](../bundled/ordering/Vocabulary.cod) and
[collection aggregate](../bundled/containers/__modu__.cod) use logical
requests across the affected boundaries. The readers still distinguish
roots and a limited set of builtin files. They cannot establish conflict
freedom over complete package inventories, distinguish all installed
package boundaries or activate FastDict.

**Next review.** Check a real resolver supplying identities and access
routes before choosing a durable representation, lookup index or
acquisition strategy. Manifest encoding, dependency alias syntax and
installation remain open.
Persistent reuse follows the delivery order below.

## Select before looking in the cache

The project directory is the source and namespace root. Choose the entry's `__main__.cod`. Selecting the corresponding library resolves `__modu__.cod` without running the command. Keep private helpers behind their permitted paths. Follow [entry selection](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#project-roots-and-entry-files) and include native providers, resources and project metadata among the inputs.

Apply the choice to each dependency, including transitive dependencies. An unrelated cached checkout cannot introduce a binding or ambiguity.

- **Active package and manual dependencies.** Read the current files on every invocation. Parse and check reached modules afresh. Read and write no persistent compiler cache for those packages. Use a selected worktree for a retained package even when a cached revision exists. Leave the managed copy and developer's worktree untouched. Keep temporary build products outside the project and discard them after use. Share completed work within the invocation where valid.
- **Managed Git dependencies.** Both commands use `~/.cache/cod/`. Keep a local checkout and one current intermediate DBMR per [package UUID](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#git-package-identity-and-local-worktree-dependencies). The key uses the canonical repository URL and stable branch. Record the resolved commit in the image. Two branches at one commit remain separate. Regenerate the whole package when the selected commit changes, including rollback. A loose source requires no invented package identity.

### Select the production schema beside an experiment

An agent is [trying a new inspection model for edition E42](https://github.com/e-wrks/cod-lang/blob/main/design/DomainLanguageDesign.md#trying-a-new-ontology-against-production-data).
The stable system keeps serving orders. The agent edits a schema, its
queries and a small migration program in the active worktree. Running
that entry on demand should require neither publishing the edits nor
installing a different schema for production.

The [two selections](https://github.com/e-wrks/cod-lang/blob/main/design/CodProjectStructureAndPkgMgmt.md#keeping-production-and-experiments-in-one-build)
use two distinct compatibility lines of one Git repository. A temporary
checkout branch cannot create that distinction. Apply replacement, then
resolve the [dependency alias](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#dependency-aliases-for-coexisting-branches)
`stable` to the managed production package. Resolve that package's own
requests in its dependency context. Ordinary lookup sees the experiment.
The entry can rename either export without changing a defining identity.

| Edit between runs | Expected observation |
| --- | --- |
| Add a position to the experimental inspection record without committing | Read the edit on the next invocation. The stable reader still opens the same production revision. A compiler cache entry cannot hide the edit. |
| Rename only the dependency alias and its uses | Resolve the same production types and saved callable selections, including those from private dependencies. The experimental record stays distinct. |
| Remove a module from the selected production package | Diagnose the missing selection even if the experimental worktree contains a file of that name. |
| Abandon the experiment | Production keeps serving the selected revision. No candidate or compiler cache refresh can change that choice. |

Keep the compiler's intermediate package image separate from the
[application DBMR](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Regions.md#migrating-a-dbmr-between-stable-branches).
For a repeatable trial the agent records the production data revision,
resolved package revisions and actual worktree edits. The ordinary CoD
program maps the data into a fresh candidate. First validate the business
answers on a small batch. Then verify the mapping, indexes, provenance,
sharing and costs at production scale. [Adoption](https://github.com/e-wrks/cod-lang/blob/main/design/ConstructionAndAcquisition.md#keeping-a-stable-database-in-service)
is a separate decision.

This is a resolver design example. It leaves alias spelling and metadata
open and assumes no support for loading incompatible revisions of a
single defining identity together.

## Decide whether a result still applies

Check actual dependencies, [interpretation](ModuleWorlds.md), compiler and grammar versions, relevant options, target and ABI. Recompute when evidence is missing or differs. A valid package identity alone cannot justify a hit. Keep live LLVM handles and process addresses out of persistent results. An image neither grants visibility nor fixes an LLVM partition.

Treat missing, incomplete or incompatible images as misses. [Validate before typed access](Graphs.md#opening-and-publishing). Build privately, publish under a fresh name, then switch the current selection. Existing readers can finish. Failed refresh leaves the previous file intact and ineligible for changed inputs.

**Delivery order.** Persistent production compiler cache use starts
after self-hosting. [Retaining a dependency for its consumers](CompilerState.md#keep-a-request-connected-to-the-revision-it-read)
already matters within one compilation. When a compatible managed image
supplies revision facts, a caller's private-name error belongs to the
session. Even the finding displayed at the definition must leave the
image clean and reusable by another caller. Keep the evidence for cache
compatibility separate from those session findings. Test with a second
clean session and a repaired caller against the same image. The current
file reader cannot establish persistent cache behavior.

The intermediate contents, naming and eviction policy remain open. Measure package edit costs before considering finer invalidation.
