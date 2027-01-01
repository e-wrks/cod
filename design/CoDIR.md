# From a selected declaration to an executable

[Decision index](README.md) · [CoD v0.11.0 IR plan](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/CoDIR.md) · [Two commands](Building.md#one-compiler-two-entries)

A client selects a tariff under a new spelling. The tariff adds a method
to the procedure family for `@quote`. A second client knows only the
symbol and calls `behave @quote(shipment)`. Can startup install the
tariff? Which definition should a diagnostic identify? Could withdrawing
the re-export change the answer while leaving the tariff itself intact?

Start with [coverage of the CoD¹ IR data types](https://github.com/e-wrks/cod-lang/blob/main/design/CoDIR.md#coverage-and-order-of-work).
Can a developer trace both aliases to the same effective definition and
still find the publication that granted each use? A data type that keeps
only the final target loses the evidence needed to diagnose a withdrawn
re-export. Keep production storage and algorithms here.

Develop reference operations and proofs just ahead of the corresponding
production work. The [runnable billing case](https://github.com/e-wrks/cod-lang/pull/211)
illustrates a fault to check. Selecting the first method in the world can
charge 10 from an unrelated tariff. Selecting the oldest handler can charge
10 from the carrier while a local tariff is active. Under
[v0.11.0 procedure call forms](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#procedure-call-forms)
the engine's `behave` reaches the local method and a lexical call still
reaches the carrier. Check those identities independently in production.
Reference proofs leave compiler formation and lowering to verify.

This is a delivery plan for the compiler shared by `cod` and `cfe`.
The production reader already connects located requests to [formation](../compiler/Formation.cod).
The earlier Lean seed executed a subset of the calls. The Haskell seed
translator must enforce [world isolation](CompilerState.md#one-region-per-module-world)
and the [two definition forms](ModuleWorlds.md#end-the-distinction-at-world-formation)
in its own implementation. Neither translator supplies a completed
production semantic graph or depends on this reference. The design lead reviews every PR.
Bring material choices to the lead while alternatives remain open for
human review, before merge or any dependent implementation.

## Start at publication

Today `same_key` compares package category, filename and original name.
`same_head` also distinguishes kind and declaring or argument information.
`publish` copies eligible facts into the discovery owner. `select_group`
prepares each request privately before admission. These give the
first consumer for defining identities. Two packages can supply identical
`sales/Row.cod` files. A project or bundled category cannot tell two Git
packages apart. Conversely, two spellings of one selection must agree.

Use the actual [uuid library](../bundled/uuid/__modu__.cod) in the
compiler. Under v0.11.0 its public UUID comes from the
[builtin catalog](../bundled/cod/lang/__modu__.cod). The first build trial used the
library selection below. [Identities.cod](../compiler/Identities.cod)
now defines and publishes the five roles from the same product selected
directly through `cod/lang`. The reader namespace does not forward them.

```cod
using "uuid"
type PackageId =: UUID
type TypeId =: UUID
type SymbolId =: UUID
type FamilyId =: UUID
type MethodId =: UUID

func first_word(id:TypeId) -> UInt64 { return id.high }
```

Keep each defining ID fixed after formation. Give readers readonly access.
Use the two words as specified by [UUID](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/UUID.md#public-module).
A brand distinguishes roles. It establishes neither authenticity nor access.

### What runs today

[Issued.cod](../workloads/projects/types/Issued.cod) selects `TypeId` from
the compiler, constructs it by the UUID labels and passes it by value
to its own `first_word`. The seed distinguishes that argument from both
`UUID` and `SymbolId`. This exercises nominal types before key creation.
Formation still uses the source facts above. It does not generate or
publish stable keys yet. The ordinary library's default selection and
full native dependencies remain separate work.

On the compiler sources at `7e732e1`, the bundled file API and
`read_project` accepted the declarations with omitted, explicit, grouped
and aliased UUID selection and `make TypeId(7 -> low, 3 -> high)`.
They also read the TypeId field pattern, a mismatched SymbolId argument
and a sum backing. Those last two require rejection during checking.
The [same_id caller](../workloads/projects/types/RequestId.cod) reads both
constructor orders. In isolation, selecting UUID alone leaves its bare
`==` unbound. Selecting the operator too or using the defaults succeeds.

The verified Lean 4.37.1 seed from `0f1c34a` (both builds `1020e8ca`)
stopped at the first name of the bundled default group, 2:11. Isolating
the backing declaration locally with its two fields reached the seed's
UInt64 restriction at the UUID in `type TypeId =: UUID`. Neither trial
executed the constructor. The production reader at that revision also lost a following
initializer error after `type Ends =: Pair[UInt64]`. It expected a transfer
marker at the next declaration. [Applied backing syntax](../workloads/projects/types/Brand.cod)
now reads independently of deciding whether the backing is bits.

### Delivery checks

1. Build the actual compiler caller and its selected library dependencies
   with the seed. Exercise default and explicit selection. Publish the
   grouped UUID constructor explicitly alongside the product in
   `cod/lang`. The [projects caller](../workloads/projects/README.md#keep-constructor-labels-separate-from-arm-names)
   now executes both argument orders through that direct selection.
   The reader follows the library re-export, retains the group separately
   and excludes it from free families in `collect_routine`. Native seed
   translation of the complete library and production checking of the
   public constructor contract remain open. Keep a private constructor
   inaccessible through a public type, an alias and a brand.
2. Exercise [bits product brands](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#nominal-brands-of-bits-products)
   and [derived methods](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#methods-of-a-nominal-brand).
   Require high 3 and low 7 by field and pattern, with public labels
   distinct from arm names. Reserve once before evaluating the written
   operands, each once in order. Keep the original family and method
   when adapting the destination. Compare an explicit brand operation
   with a derived one. Preserve explicit parameter types and restricted
   fields. Read a converted UUID after editing the source. Check the
   reverse conversion and reject a direct sibling conversion, a swapped
   ID argument and a pattern on the wrong subject.
3. After substitution admit `Pair[UInt64]` and a bits product containing
   a bits sum. Check both active alternatives after conversion. Refuse
   a sum as the backing itself, a stored loan and a product requiring
   cleanup. A private field still participates in this decision.
4. Integrate the typed identities into publication and selection. Compare
   independently recreated keys and the changed keys below. Record syntax
   and spans, executed seed clients including `same_id`, integrated use,
   two independent clean builds and end-to-end acceptance separately.
   A syntax success cannot substitute for any later result.

## Commit the selected group together

The [all-or-none rule](CompilerState.md#keep-a-request-connected-to-the-revision-it-read)
applies to changes in the receiving world. Three boundaries matter.

* A rejected selector parse links no request.
* A completed provider with errors cannot supply a public table.
* Even with a real request and a healthy provider, a semantic rejection
  must leave the receiving interpretation unchanged.

At `f8fda12` the last boundary failed. Put these selections before the
[score body](../workloads/projects/graph/Main.cod).

```cod
using "low/Math.cod" { (⊗), Absent }
using "high/Math.cod" (⊗)
using "cod/operators" (+)
```

The read fails. After the run, the [score visitor](../workloads/worlds/Score.cod)
on the retained syntax gives 14 using the rejected rank 1450. Reversing
the first group still gives 14. Selecting only `Absent` first gives the
required 10 using rank 1550. With providers reversed the rejected group
gives 10 instead of 14. A conflict report about both written names alone
would not prove which rank was admitted.

**What the receiving world keeps.** The [retained comparison](../workloads/worlds/README.md#reject-a-complete-selection-during-formation)
now gives 10. A selection of `X` by `using` followed by a rejected
`import` of `{ X, Absent }` must also leave X without an extension
grant. Dropping only the new names would still allow that extension.

[Formation](../compiler/Formation.cod) prepares the new names in a
private list in the receiving region. Each candidate sees prior admissions
and the earlier candidates of this request. A second spelling of an
existing definition can bring new parents or visible operations.
Prepare the links and changes to earlier rows before joining anything.
This keeps permission changes at the selection sites. A maintainer
adding another contribution can review its effect there without
adding rollback to every shared writer, including those used for local
declarations. No consumer needs to see intermediate writes.

After validation, join the prepared parents in order, apply the grants,
share operation visibility across the receiving aliases and link the
new entries and ranks. No allocation or diagnostic remains in that
join. A reservation failure during preparation cannot expose a partial
update. An `export from` has its own outgoing list. It contributes no
local facts. The same admission rule covers defaults and all entries.

On refusal, diagnostic checks may consult the candidates after ordinary
lookup fails. For example, misspell `Alternative` as `Alternativ` in
[Rules.cod](../bundled/pcl/Rules.cod). The rejected import explains
the missing extendible `Monad`. It offers no evidence for an import of
`Alternative`. Keep the selector error, the unselected head error and
any independent error in the body. A diagnostic may identify a hidden
cap member through a refused alias. Competing aliases cannot identify a
unique target. A real later binding takes precedence. Keep conflicting
written forwards available for comparison with local publications.
None of these checks can install a candidate, make it public or supply a
rank. Carry this distinction into the local identity records.

## When the provider or route changes

Follow the [application selecting FastDict](Packages.md#resolve-the-dictionary-before-reading-its-implementation).
Compare these two edits before using a saved interpretation for either
command.

| Change | What stays fixed | What must be checked again |
| --- | --- | --- |
| FastDict replaces the bundled dictionary at the same logical filename | The written selections in Billing and Reports and the builtin UUID key type | Derive the dictionary identity from FastDict. Recheck both clients, including the aggregate route, applicable implementations, startup requirements and persisted tags and layouts. |
| The aggregate changes or withdraws its re-export of Iterable | The builtin declaration in `cod/lang/__modu__.cod` | Validate the route through the aggregate and its interfaces provider. A withdrawal invalidates that use even if another client can still select Iterable directly. |

[The worked identities](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/CodProjectStructureAndPkgMgmt.md#what-changes-when-the-provider-changes)
give independent expectations. For `containers/dict/__modu__.cod` and
`dict`, the bundled type family is `32227575-43f5-8019-8f7c-2fda3ce235ee`.
The example FastDict repository on branch `stable` gives
`6dbfb6ab-c88a-8e4c-ad9a-14d00c4cb470`. The aggregate and direct use
must agree within each build. Neither filename nor layout equality
preserves a displaced key. Recompute contributions under the selected
provider and their actual defining packages. A re-export preserves
the original definition.

Keep the route that justified each use beside the resolved content.
Sharing a read by actual package and filename cannot merge permissions
or erase the interpretation fixed in a helper. Revalidate access even
for unchanged `Verbatim` content. Apply `SamePackage` relative to
the package containing each reference. [World formation](#what-crosses-the-checking-boundary)
keeps both paths out of overload resolution and emission.

Regenerate artifacts that depend on the v0.10.0 common bundled catalog
identity, the old homes of UUID or Iterable, or obsolete selection
routes. Invalidate dependent meanings conservatively, including cycles.
Confirm layout compatibility independently before admitting stored data.
This migration does not require a persistent cache or cross-region graph
references.

## Keep identity and permission separate

Follow [Stable UUID derivation](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#stable-uuid-derivation)
and [Method definition keys](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#method-definition-keys).
A local graph reference connects records in one interpretation.
For loose input without a package identity it is sufficient for this
compilation. Publish no stable IDs from such a read. The first real
[Git package](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#git-package-identity-and-local-worktree-dependencies)
needs the resolver's canonical repository URL and exact stable branch.
Neither can be inferred from a source path, fetch URL or checkout commit.
Use the resulting package ID and logical defining filename. There is no
module ID. Changing checkout location, selector spelling or alias order
must preserve the key. Changing the stable branch or defining filename
can change it. Verify independently produced artifacts against the
required [layout checksum](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Regions.md#layout-checksums)
before using their layouts, even when the type ID agrees.

| Operation | Required evidence | Counterexample |
| --- | --- | --- |
| Declare the symbol | SymbolId S and its typed contract, including shared owners and access | An empty family has no method from which to recover the contract. |
| Form its lexical family | FamilyId F = `D(S, "family")` even when empty, with the naming symbol | Both declaration forms must yield the same S and F. A variable holding a function and a synchronous exit have no such F. |
| Contribute a method | `D(P, "method", filename, F, context, inputs)` from the contributing definition | Renaming the provider's selection leaves F intact. Moving the definition changes its MethodId. |
| Select only the symbol | Identity and contract for dynamic invocation | A sibling importing the family must never enable a bare call or extension here. |

Check [earlier interfaces](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#compatibility-of-symbolic-procedure-keys)
for stale F and dependent method keys. Rebuild affected results. An
unchanged method key can still accompany changed behavior or requirements.

For a [method diagnostic](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#method-identities-in-error-reports),
retain the namespace and spelling at the use, the defining namespace and
spelling including its declaring head, and the full UUID of the identified
family or method. Distinguish alternatives and the generic use from its
instantiation. For a known inaccessible declaration report both endpoints
in their [own revisions](CompilerState.md#keep-a-request-connected-to-the-revision-it-read).
An unresolved spelling has no invented target. Keep the session's errors
out of reusable facts.

## Resolve each relationship in its world

Build each world's definitions directly in its CoD IR as the world forms
from [shared syntax](Parsing.md#format-one-revision). Keep temporary indexes
for lookup without maintaining a second full graph of definitions. Distinguish
a relationship still pending, a failed resolution with a finding and a
legitimate absence. For example, a family awaiting a contribution differs
from an inaccessible family and from a complete family with no methods.

At completion each required relationship is a local `ref` in the
[world's region](CompilerState.md#one-region-per-module-world). A partial
syntax node can still lack a target. Represent generic requirements and
dynamic invocations as explicit resolved alternatives. A checked generic
use names its required operation before substitution. Preserve ordered
arguments, modes and binder correspondence on applied types. A dynamic
invocation records the symbol contract and required binding operation even
when the active handler is known only at execution. Preserve origins through
checking and lowering. [Display records](CompilerState.md#display-the-source-modules-answer)
cannot supply any of these edges.

Both Parcel spelling rows in [one world](ModuleWorlds.md#one-world-two-aliases)
refer to the same local type identity. The effective family under the two
spellings has one definition. A call to a selected predecessor through
`default` retains the checked predecessor operation. Resolving it through
the latest family again could call the override recursively. Similarly,
the private helper's call keeps the interpretation checked in its own
world. In the fused program the helper and the client can reach different
checked operations for the same declaration ID. Exercise both in one run,
including the helper after a second client selection. Do not add a second
Parcel identity to the receiving world to distinguish these calls.

The [command calls](../compiler/Inventory.md#grouped-bodies-of-selected-methods)
currently use a defining file and a read-local ordinal to reach the
retained routine after selection. This works for ordinary free methods
contributed in the family's defining file. An extension would need its
own declaring context. Moving a declaration or inserting an unsupported
sibling can change the ordinal. Keep that link confined to one read.

**First representation review.** Exercise the complete `Elaborated` case
for a type and a family first. The other case, `Verbatim`, must reach
one validated unchanged meaning. Compare local elaboration with this
sharing on an unchanged large dependency and an edited alias chain.
Copying costs bytes and reconnection work. Sharing needs validation,
a separate borrow and the access evidence below. If the destination is
ambiguous, elaborate. No ordinary DCG edge may leave its region. Escalate
any apparent need for one before proceeding.

For A defining, B extending, C forwarding and D selecting, keep D's access
evidence through C, including B's grant. A publication-only forward gives
C no local grant. The direct content path ends at B. Withdraw C's export
and D must fail even if B is unchanged. Express `SamePackage` relative to
the containing reference. When copying from P to Q, expand a local P
destination to named P and collapse a named Q destination to local Q.
Reading in place changes neither. D and B can both be in Q while access
still depends on C in P.

### What crosses the checking boundary

[World formation](ModuleWorlds.md#end-the-distinction-at-world-formation)
owns the storage choice. Its resolver alone follows the checked content
path under the destination borrow. Retain access provenance for validation
and the diagnostic consumer. A use site can identify the evidence to
report without exposing a route lookup to overload resolution.

Give the checker the same types for resolved local relationships,
available candidates, contracts and permissions in either storage case.
Exclude both paths, original versus selected package and storage case
from these inputs. A delayed generic use receives the established
requirement, binder and substitutions in its interpretation. It cannot
reopen a selection by spelling. Give emission only checked operations
with their preparation and location evidence. Neither consumer gets a
source route that can choose a body.

Make the comparison before applicability. A resolver that chooses a
method by path and then hides the path behind a common result type
already made the wrong choice. Vary the forwarding chain and storage
while holding permission and meaning fixed. Compare the candidates
and constraints entering checking, then the chosen operation and the
lowered call, including an instantiation in another file. Withdraw
permission separately and require failure at the actual use.

**Reuse review.** Prefer conservative re-elaboration over applying patches
at a call. Combine both Parcel views before checking either alias. Expect
130 for both with Handling first and 200 for both with Peak first. Keep
the private policy at 130 alongside the client's 100. Preserve original
ancestry and any selected predecessor. Propagate a change upwards through
dependent meanings, including derived behavior, transitive requirements
and already visited callers in cycles. Establish independent signatures
first. A cycle cannot prove its own missing premise. Stop at an unchanged
identity-only dependency or an independently fixed meaning. Measure a
large recursive group before proposing finer reuse.

Keep the physical identity table, any additional canonical pattern
encoding, and the schedule for invalidating dependent meanings open.
Before choosing, compare repeated aliases under growth, independently
produced method keys under binder renaming, and an edit through a cycle.
Measure work and peak bytes alongside identity and permission outcomes.

## What does the call still need?

At `desk.quote(load())`, name resolution identifies the family in the
caller's world. Module selection can bring contributions to that family.
For calls with or without a receiver, **overload resolution**
determines which methods apply and whether there is a unique winner
under this call form's priorities. Method selection and method dispatch
must agree for the same interpretation and call facts, in both commands.

| What is known about the shipping desk and parcel? | What the compiler must preserve |
| --- | --- |
| The desk is a ShippingDesk and the parcel is a Crate. | **Method selection** settles the method at compile time. Even a constant result of 15 requires the effects of `load()`. If it fails, no method runs. |
| Only the desk is known. A Letter costs 2, a Crate 15. | Check coverage and uniqueness for the admitted cases. Prepare **method dispatch** to use the concrete type of the already evaluated parcel at runtime. A tie for the same facts is a static error. |
| The known method accesses two polymorphic fields. | Within that method, **micro-dispatch** may still use runtime evidence for an individual field operation. A native specialization keeps the same `MethodId`. |

For the [production commands](../compiler/Inventory.md#free-method-headers-for-command-entries),
formation carries each ordinary free method's supported inputs and
result out of the declaring world. The caller needs a complete candidate
set. Dropping an unsupported sibling could manufacture a unique winner.
Retain its site and stop before selection.

The [document loan](../compiler/Inventory.md#the-document-loan-in-both-commands)
shows why a list of selected calls alone cannot describe execution.
The early return leaves without acquiring a region. The normal result
of the initializer introduces the local owner. The loan and the release
refer to that same acquisition. The region return connects its status
producer to the release. Lowering must save the status before release
and wait for cleanup before delivering it. Failure of the initializer
belongs to the producer until the owner reaches the caller.

A reader can already group a call without settling any method. In the
[operator edit](../workloads/worlds/README.md), module selection brings
the family and its rank into the world. The rank determines how to group
`a ⊗ b + c`. Checking the operands comes later. Likewise a qualified
knowhow operation fixes the family but supplies no implementation
evidence. Keep [knowhow resolution](Checking.md) and the permissions
for [using a place](Ownership.md) explicit.

For the tariff, `behave @quote(shipment)` first needs the active handler
family. The symbol identifies the binding to consult. The family's
methods supply the candidates for the call. Even if one method wins for
every shipment here, startup still needs the family's outstanding
requirements. Verify that adding a sibling with an unmet requirement
can prevent activation without changing that winner.

The [released call rules](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults)
remain the contract. Use the terminology in
[From a name to a call](https://github.com/e-wrks/cod-lang/blob/v0.11.0/docs/Glossary.md#from-a-name-to-a-call),
[Overload resolution](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#overload-resolution)
and [From module worlds to execution](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/CoDIR.md#from-module-worlds-to-execution).

## Carry the checked program to both commands

The [retired Core pilot](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/CorePilot.md#what-belongs-in-core) started with a prepared
booter graph here. Follow a call through the same emission operations the
production compiler needs. The compiler still has to establish these facts
from its sources.

[Replay](../workloads/projects/writers/Replay.cod), [ReplayBits](../workloads/projects/writers/ReplayBits.cod)
and [checkSupply](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/Seed/Supply.lean) exercise the seed's closed subset.
Its local links and single-method trials cannot establish production
fusion or an actor runtime. Keep these checks at the next boundaries.

* [Check the imported helper](ModuleWorlds.md#check-an-imported-helper-before-fusion)
  while forming and checking the module world. During fusion, explicitly
  connect each use to its established target. Preserve any required
  runtime dispatch and its previously determined alternatives.
* Retain every required interpretation in the fused world. A declaration
  ID alone cannot select a body. At each use subtract definitely supplied
  bindings before taking the family-wide union across methods, calls and
  cleanup. Check eligibility again when that union changes.
* Follow [Entry and lifetime](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#entry-and-lifetime).
  Supply the host first and test eligible entry families against fresh
  defaults without retry. Run each dependency prefix once. Preserve each
  module's ordered `postpon` blocks including the entry's. Test A1, B1,
  A2 against an indivisible A1+A2 and check readiness on each continuing
  catch path. Run the entry body last and drain defers in reverse order.
* Keep live TLS per actor. Compare a bare lexical call, repeated
  `perform` at captured level 10 and `behave` at current level 20.
  Replay editable bits afresh, preserve ref targets and access, and
  restore on abrupt exit. An anonymous handler leaves the lexical family
  intact. A worker starts fresh.
* Prepare independent points of micro-dispatch for the two fields.
  Rejoin the same body after each operation. Require joint evidence
  where a conversion uses both fields. Compare
  generated size and preparation time with whole-method duplication before
  settling the lowering strategy. Keep source scopes,
  revisions, deferred registration and execution sites and the defining
  activation of forwarded callbacks for DWARF and LLDB. Distinguish two
  recursive activations at the same span after backing growth.
* Lower the [checked operations](Execution.md#preserve-the-checked-choice)
  to verified LLVM bitcode and link with matching Clang, initially at
  `-O1`. For `cod`, measure edit to first execution. For `cfe`, measure
  build cost, size and repeated runtime without running the output during
  the build. Both must finish diagnostic delivery before launch or
  publication.

[Persistent managed-package reuse](Packages.md#decide-whether-a-result-still-applies)
follows self-hosting. Start with whole-package regeneration and rebuild
active and manual dependencies from source. Keep semantic inputs such as
quoted blocks and the revision evidence later consumers need. Exclude
parse scratch, live activations, backend handles and caller findings.
Reopen a compatible immutable image after a failed client and require
a clean second session. Compare acquisition, checking, lowering, peak
storage and disposal before proposing a cache representation.
