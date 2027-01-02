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

## Share semantic callable signatures

After `@`, the [lexer](../compiler/Lexer.cod#L177-L180) passes `initial`
and `following` to [`rune_end`](../bundled/pcl/RuneInput.cod#L10-L23).
On `@a9界!` the helper starts at byte 1. The first predicate admits
`a`, the second admits the digit and `界`, and the symbol ends at
byte 6. Using the first predicate throughout would stop at byte 2.
Using the second throughout would accept a digit immediately after `@`.

The two arguments have the same contract, `func(Rune) -> bool`.
Preserve each argument's site, formal slot and selected operation even
when both slots receive `following`. The same distinction matters to
[`token(initial, following, "identifier")`](../workloads/context/Grammar.cod#L84).
Here the [procedure](../bundled/pcl/Parsing.cod#L224-L250) tests the head
itself and supplies the tail twice to `rune_end`. On a failed head it
records the expectation and invokes the installed rejection without
advancing or delivering a span. Only success moves the cursor to the
exclusive end and returns the span. See CoD v0.13.1
[Callable selection and storage](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#callable-selection-and-storage)
and [Rune predicates and lexemes](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#rune-predicates-and-lexemes).

### What belongs to the signature?

Follow the [six decisions](https://github.com/e-wrks/cod-lang/issues/201#issuecomment-8301447307)
and the [CoD IR design](https://github.com/e-wrks/cod-lang/blob/main/design/CoDIR.md#share-semantic-callable-signatures).
At the [boundary with the CST](https://github.com/e-wrks/cod-lang/issues/110#issuecomment-8301460313),
resolve [committed syntax](Parsing.md#share-callable-signatures) into the
receiving module world's existing definition graph. Recreate world-local
links from authorized declarations and defining keys. Never copy local
links between worlds or build a second definition graph for signatures.

Use one recursive model for ordinary functions and procedures, synchronous
`here` callbacks, action invocations, knowhow operations, function types
and functor types. Each level carries its own generic parameters, ordered
formals, result, owner relationships, requirements and effects. Preserve
observable labels, defaults, modes, presence, access and dependencies.
For example, `head` names an outer formal. Its nested Rune input is
positional. The selected function belongs to this argument at this call.

Keep the callable's permissions alongside its signature. Preserve
`func` and `proc` effect rules, the supplier activation and control
destinations of `here`, a functor's receiver, and the identity and
evidence of a knowhow operation. Check the receiver placement, cap,
lifetime and invocation promise on action storage and every rebind.
An invocation opens its own binders. Its result can borrow from an
owner distinct from the receiver's. Retain substitutions, the required
operation or selection, its interpretation and the obligations for
delivery, departures and cleanup on the checked call.

### Which variables can checking solve?

Share matching, binder correspondence, capture-avoiding substitution,
owner constraints and compatibility operations. Each judgment fixes
which variables the operation may solve.

* **Instantiation.** Infer or supply open arguments for this use. A
  call can give two independent owner parameters the same actual owner.
* **Argument passability.** In `∃[arg P, A -> P] action k:[P -> B]`,
  the continuation supplies the private witness P. Check the producer's
  established A against that P in the written direction. Inside the
  implementation P stays fixed. The second arrow belongs to the invocation.
* **Callable compatibility.** Keep promised binders rigid. Match the
  supplied roles under that correspondence and check inputs, result
  dependencies, access and effects.
* **Implementation checking.** Solve only the implementation parameters
  allowed by the fixed requirement. An implementation requiring one
  owner for both inputs cannot serve a promise allowing independent X
  and Y. The call with two different owners exposes the error.
* **Overload resolution.** Give each candidate its own open variables.
  Compare applicable candidates under the call's rules. A desired
  Boolean result cannot break a tie between Rune inputs.

Keep the existing CoD v0.13.1 [composition contracts](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Monad.md#invocation-contracts-under-composition).
For `Monad::(>>=)`, [passability](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#passability-at-an-action-parameter)
lets [`scoreAndScale`](https://github.com/e-wrks/cod-lang/blob/v0.13.1/design/ActionReceiverConstraints.md#L397-L405)
pass a fresh `Hit[G]` to a view input and then pass independent
`UInt64` bits to the next action. For `Alternative::(<|>)`,
[collect both complete published bounds](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#collecting-producer-bounds)
of compatible required readonly loans. With bounds X and Y, each
success delivers one actual owner within their union. Preserve the
target and lifetime. Independent result binders with equal bounds
need not select equal owners. Keep these checks distinct from
[overload resolution](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#overload-resolution).

### Move the existing predicate caller

At [#1450](https://github.com/e-wrks/cod/tree/eb99026f9041c28ff092572d19116371beabc08a),
[`MethodHeader` and `BodySignature`](https://github.com/e-wrks/cod/blob/eb99026f9041c28ff092572d19116371beabc08a/compiler/formation/Methods.cod#L60-L70)
share the ordered `FormalInput` list and result type representation.
The header also records procedure kind and a possible departure.
`HereType` uses `BodySignature`. For a function input,
[`typed_input`](https://github.com/e-wrks/cod/blob/eb99026f9041c28ff092572d19116371beabc08a/compiler/formation/Methods.cod#L485-L509) recognizes
a narrow unary Rune to Boolean form and records `RunePredicate`. This
tag cannot describe an arbitrary nested signature.

[`supply_function`](https://github.com/e-wrks/cod/blob/eb99026f9041c28ff092572d19116371beabc08a/compiler/checking/Calls.cod#L1699-L1729) selects
on the Rune input before checking function kind, departure and Boolean
result. It saves the use and method. [Invocation through the slot](https://github.com/e-wrks/cod/blob/eb99026f9041c28ff092572d19116371beabc08a/compiler/checking/Scalars.cod#L812-L832)
checks operands against that selection. [Preparation](https://github.com/e-wrks/cod/blob/eb99026f9041c28ff092572d19116371beabc08a/compiler/Values.cod#L400-L405)
requires the selected function for a closed predicate argument.
When another function shape needs this path, let the formal refer to
its nested signature and use the shared compatibility check. Compare
each selected method and slot through preparation, including a relay
and two identical selections. Keep the closed representation wherever
the resolved contract justifies it. The earlier
[production observer](../compiler/Inventory.md#follow-the-selected-rune-predicates)
checked slot identity at its own revision.

The following private seed comparisons used #1450 sources, seed
`bde5ba90` and packaged Clang++ at `-O0`.

| Caller | Observation |
| --- | --- |
| Unmodified `scan` | `@a9界!` gave `SymbolName` over [0,6). `@9界!` gave `Unexpected` over [0,1). |
| Unmodified `rune_end` on `a9界!` | From 0, `initial, following` ended at 5 and the swapped pair at 1. From 1, the original pair stopped at 1 and `following, following` ended at 5. |
| Original three-input `token` | Translation stopped at [Parsing.cod:231:44](https://github.com/e-wrks/cod/blob/eb99026f9041c28ff092572d19116371beabc08a/bundled/pcl/Parsing.cod#L231) on `past` in `val end <- past`. The renamed field first matters when extracting the decoded end for the diagnostic width and the start of the tail. |
| Adapted `token` only | In a disposable copy, name the outer end `stop` and bind the field directly with `val past <-`. With 32- and 64-bit parse regions the same four calls delivered [0,5), [0,1), empty failure at 1 with unexpected span [1,2), then [1,5). |

These runs exercise seed translation. Revisit renamed fields when a
selected build needs this arm, then repeat with the original `token`.

Separately, the
[CoD¹ graph](https://github.com/e-wrks/cod-lang/blob/28353eac95a6c607df69fc81d266281cd66a99b1/ir/Graph.lean#L230-L254)
already reuses `Signature` for function and `here` inputs and for action
and functor invocations. The parameter-level witness still needs an
explicit account. Track data coverage, executable reference behavior
and production verification independently. Production can choose its
own storage. No Lean build, proof or upfront migration gates
[independent self-hosting](Bootstrap.md#what-each-build-establishes).

### Follow a function type through preparation

The [first joint review](https://github.com/e-wrks/cod-lang/blob/main/design/CoDIR.md#first-joint-review-of-callable-signatures)
starts with the two [`rune_end` arguments](../compiler/Lexer.cod#L160-L178).
The outer declaration names `head` and `tail`. Each nested
`func(Rune) -> bool` has one unnamed formal whose type site is the
written `Rune`. The name `r` in an implementation belongs to that
implementation alone. Follow each use through migration.

| Where is the contract used? | What must survive? |
| --- | --- |
| [Function types](../compiler/grammar/types/Summaries.cod), fields, symbols and cap members | The [function type reader](Parsing.md#retain-the-functions-positional-input) now stores each positional input as a `Parameter` and every result as a `ResultContract`. It retains the parentheses, arrow, output extent and departures. The symbol receiver stays outside the result. |
| [Formation](../compiler/Formation.cod) and [method headers](../compiler/formation/Methods.cod) | `complete_function` and `function_contract` validate and copy the supported symbol spelling. The symbol's `FunctionValue` describes its contract. For a method input, resolve the nested targets in the receiving world. Derive `RunePredicate` only for the supported closed form. Preserve the outer label on each `FormalInput`. |
| [Call checking](../compiler/checking/Calls.cod) and [invocation](../compiler/checking/Scalars.cod) | Keep each written argument, its ordered formal link and its selected `FunctionValue` with the use and method. Follow the holder on a relay. The same selected method in both slots still leaves two links. |
| [Preparation](../compiler/Values.cod) | Consume each established selection. A closed argument can omit a runtime slot. Never look up a predicate again by name or reuse a body specialized for a different selection. |

In [the first migration](https://github.com/e-wrks/cod/commit/60c880f7a809e64daf92301aa5deb57368b427b0),
`typed_input` checks the positional role and resolves the one plain
input and plain result before recording `RunePredicate`. A missing
type, marked result, nested signature or departure cannot qualify.
The two outer `FormalInput` links keep their separate labels.

Use the [Spelling predicates](../workloads/predicates/Spelling.cod)
for the [same comparison as CoD¹](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#which-predicate-gets-the-first-rune).
Here `initial` accepts only 界 and `following` only 🚀. On `!界🚀🚀界`
over [1,15), the expected ends are 12 for the written order, 1 for
the swapped order and 4 for two copies of `initial`. Check the actual
slots and selections as well as the ends. Swapping two links to the
same method can leave the end unchanged. Keep these expectations
separate from the lexer's character classes and from verified
production execution.

At `60c880f7` a private assertion client with the fixture's two predicate
bodies and `text_bytes` gave all three ends under seed `bde5ba90`.
The original [driver](../workloads/predicates/__main__.cod) stops in
the seed at `7:8` on `@print`. Replacing the print with an exit still
stops at `6:7` in the named reception. The direct comparison bypasses
both operations. The [reference graph](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#which-predicate-gets-the-first-rune)
and the production selection and preparation checks each require
their own evidence.

The [first loan comparison](#follow-a-diagnostic-through-a-visitor)
kept the existing invocation arity. The [ordered input comparison](#keep-every-input-of-a-synchronous-body)
extends formation and copying before the checker or executable
can bind several actuals to one supplied body.

### Follow a producer through request recovery

[`read_request`](../compiler/grammar/Selections.cod#L358-L381) supplies
two full callback bodies from one activation. Keep distinct supply
records for the two bodies. Each returns to its own invocation. Keep
the original supplier, actual owner and return and rejection
destinations across the [relay](../bundled/pcl/Parsing.cod#L167-L199).
See CoD v0.13.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [Committing to a production](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#committing-to-a-production).

From the [two result sites](Parsing.md#keep-the-producer-and-recovery-results-separate),
[`producer_input`](../compiler/formation/Methods.cod) checks the
niladic producer's product, owner role and access against the enclosing
method. Its `BodySignature` carries a required loan even when the
`MethodHeader` allows null. Check the synchronizer's branded parameter
and Boolean result independently. Follow [both substitutions](../compiler/Inventory.md#relay-the-recovery-callbacks)
through the relay. The run and diagnostic in P must never furnish the
owner of the request in N.

* Ordinary success links the returned request once, increments the
  visible and published counters and calls the committed consumer.
* A producer can return a draft while reporting failure. Clear it
  before synchronization. Successful recovery delivers null and
  registers the original diagnostic once. Nothing is linked.
* Rejection leaves the previous receiving slot alone. Neither path
  restores the speculative registration made inside the failed item.

In [Recovery](../workloads/context/Recovery.cod), retry is at byte 2,
the original diagnostic at 3 and synchronization starts at 4. A
private seed client at `cddd5b5f` checked both region widths. On
success the cursor reached 6 with reports at 1, 3 and 5. On refusal
the previous target survived by identity, the cursor returned to 2
and reports remained at 1 and 3. The original byte array expression
stopped in seed `bde5ba90` at `UInt8`. With `text_bytes` and
`source_lines`, direct assignment still stopped at the comma in
`where [ByteSpan -> T, N -> O]`. The private client received each
call in a typed nullable local before assigning the live slot. The
callback bodies were unchanged. Keep this adapted result separate
from the production comparison of the actual request reader.

In the joint review at [cddd5b5f](https://github.com/e-wrks/cod/commit/cddd5b5f900d58999fe292c3ddfe694065f9f9e2),
the shortened production reader reproduced the [previous saved
image](https://github.com/e-wrks/cod/pull/1455#pullrequestreview-6588830899)
and passed 69 runs. At each of `-O0` and `-O2`, 105 comparisons
followed the live slot, the two supply records and the same forwarded
destination. Another 54 at each level compared actual offsets. Between
two successes, one or two synchronized groups delivered one or two
zeros. The next nonzero target matched its own producer and differed
from the first. Refusal at EOF traversed both rejection transfers
without another normal delivery. This checks the shortened reader.
Full program preparation remains pending.

### Follow a diagnostic through a visitor

Two diagnostics at one byte offset can describe the same denied name.
Only one can be the target selected by a given registration. In
[`report_findings`](../compiler/Project.cod#L99-L110), keep that target
live until [`reported`](../compiler/Project.cod#L235-L257) compares
`saved is error`. The project also needs a copy that survives the
[parse run](../compiler/Project.cod#L81-L97). Comparing the copy
would lose the match. Keeping the original in the project would
leave a dangling loan.

#### Which parts of the signatures agree?

At [#1459](https://github.com/e-wrks/cod/tree/ee8d1a6389dcb0607ddc8e87b5fb4b7019bbbab2),
both [`collect_issue`](../bundled/pcl/DiagnosticBundles.cod#L24-L28)
and [`visit`'s `here observe`](../bundled/pcl/DiagnosticBundles.cod#L137-L152)
take `ref issue:const Diagnostic in P`. In the receiving world's
[method graph](../compiler/formation/Methods.cod), compare these
two `FormalInput` nodes.

| Signature | Position of `issue` | Required target | Binder in the enclosing declaration | Allocation through this role |
| --- | --- | --- | --- | --- |
| Ordinary `collect_issue` | Second, after `draft` | Readonly `Diagnostic` | Its own `owner P` | Yes, for the new entry |
| `observe` inside `visit` | First and only input of the nested body | Readonly `Diagnostic` | `visit`'s `const owner P` | No |

See CoD v0.13.1 [Root access and owner roles](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Regions.md#root-access-and-owner-roles)
and [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).
The outer `MethodHeader` for `visit` takes a `HereType` named
`observe`. Its `BodySignature` returns void. The supplied head binds
`error` to the invocation argument. Keep all three labels in their
own roles.

[Methods](../compiler/formation/Methods.cod) builds one unlinked
formal with `new_formal` from the resolved target, label, access,
allocation requirement and local binder site. Only `append_formal`
links slots to a header. `typed_input` keeps ordinary mode and native
checks. `callback_input` resolves one slot. The signature determines
which slots can be combined. Each callable keeps its own result,
permission and departure checks. See the [required producer
and nullable recovery comparison](#follow-a-producer-through-request-recovery).

`copy_header` walks in declaration order. It shares `copy_formal`
with `copy_parameter` to copy the label and binder and use `copy_type`
recursively for the target in the receiving world. A niladic callback
has no slot. At [#1463](https://github.com/e-wrks/cod/blob/37e03f9c027a5b5bdc1b33f2917c4ed23532c270/compiler/formation/Methods.cod#L267-L276)
a written second input withheld the header and the copy asserted
that its single input ended the list. The two loans in
[`form`](https://github.com/e-wrks/cod/blob/37e03f9c027a5b5bdc1b33f2917c4ed23532c270/compiler/Formation.cod#L8288)
motivate [copying the full list](#keep-every-input-of-a-synchronous-body).

For the [second joint review](https://github.com/e-wrks/cod-lang/blob/0ccbbaed157de4d016c98999d6bbdbdcfa9a100b/design/CoDIR.md#second-joint-review-of-callable-signatures),
a disposable [f79c84b6](https://github.com/e-wrks/cod/tree/f79c84b6c832d899adff5a76c613cff706da5462)
client read the complete bundled `DiagnosticBundles.cod` and used
a bounded resolver for the product names and void. It recorded
`collect_issue` and `visit`, merged both into a fresh world and
inspected the headers after releasing the donor. Both 32 to 64
and 64 to 32 bit transfers kept the order, labels, readonly targets,
binder sites and different grants above. Adding a second `Diagnostic`
input then left the member without a header.
This exercises formation and copying. Invocation and publication of
a retained finding require the separate checks below.

#### Which owner and target reach the call?

* [Match the call](../compiler/checking/Calls.cod) before attaching
  the winning formals. Check the supplied head's arity against the
  selected body. For a relayed product argument, `relay_matches`
  and `same_callback` compare the product, permissions and corresponding actual loans.
  A repeated letter P establishes no correspondence across headers.
* At `observe(issue)`, [`reference_argument`](../compiler/checking/Installations.cod)
  checks the matched field's saved slot. `argument_role` checks the
  local owner and `accepts_match` checks the target key, access and
  allocation grant. Follow `supplied_owner` back to the supplier.
  `received_formal` substitutes that local owner role while preserving
  the selected formal's label, target type and permissions. The
  [received loan](../compiler/checking/Installations.cod#L416-L444)
  carries the actual target. Re-lending it to `keep_finding` must
  pass `accepts_received` without gaining rights from the owner witness.
* Preserve the live `report_findings` activation and its `session`,
  `reached`, `client` and `messages` slots. The full callback has
  its own return and cleanup. Only normal completion resumes the
  visitor at the advance to `entry.next`. Preparation uses the
  checked supply and argument for that invocation.

Use the project owner's name S in `report_findings`. Its actual
owner is N in `analyze`. Read each mapping below in the called
declaration's own scope.

| Call | Binding and delivery |
| --- | --- |
| [`keep_finding`](../compiler/Project.cod#L295-L310) | P holds the session and selected error. S holds the client and receives the linked finding and any declaration note. |
| [`error.retain_diagnostic() where [S -> N]`](../bundled/pcl/DiagnosticStorage.cod#L97-L109) | The receiver borrows from P. The result binder N receives project S. Copy both detail lists and their bytes in order. Keep the source revision for the unexpected span. |
| [`render_finding`](../compiler/Project.cod#L329-L339) calling [`render_diagnostic`](../bundled/pcl/Diagnostics.cod#L212-L240) | The renderer's P receives project S for the retained issue. Its separate S also receives project S for source and lines. O receives M for the builder. |

#### What should the joint review observe?

Use [two distinct issues at one offset](../compiler/Inventory.md#identify-the-registered-diagnostic).
Check bundle order, terminal failure first on a tie, then newer
registrations before older ones. Only the matching registration gets
the note. After P retires, inspect the [retained lists](../compiler/Inventory.md#retain-both-diagnostic-lists)
and [render from the document](../compiler/Project.cod#L443-L457).

Separately set the middle issue's `unexpected_past` beyond the source
size. When rendering starts, the current finding is already linked.
Earlier output and the current filename and colon remain in the builder.
The renderer returns false before writing the position. The callback's
assertion stops the visit before the next entry. Observe the prefix
at failure, independently of any command's delivery to stderr.

The [six bounded lookup variants](../compiler/Inventory.md#lend-the-local-source-position-and-past-offset)
at #1459 keep `report_findings` and `keep_finding` intact. They
shorten `render_finding` and the lookup. The [coordinate comparison](../compiler/Inventory.md#render-both-locations-through-the-visitor)
keeps both intact. It reaches the error heading, reuses the retained
findings after P retires and observes the refusal prefix inside the
visitor. The [source-line comparison](../compiler/Inventory.md#pass-the-selected-line-start-to-the-renderer)
continues through the visible bytes and newline. The [list comparison](../compiler/Inventory.md#render-distinct-custom-messages)
also renders the custom messages. The [complete diagnostic](../compiler/Inventory.md#render-the-complete-diagnostic-in-the-visitor)
keeps the original expected-item walk and both newline sites.
[Document replay](../compiler/Inventory.md#render-conflicts-after-publication)
now delivers the retained findings followed by supplied conflict
rows after the parse owner retires. Formation of those rows in
the full reader and complete command delivery remain open.
The [joint design](https://github.com/e-wrks/cod-lang/blob/main/design/CoDIR.md#share-semantic-callable-signatures)
and any reference proofs add no bootstrap prerequisite.

### Keep every input of a synchronous body

[`parse_source`](../compiler/Revision.cod#L217-L226) supplies two
nested bodies. For a file selection,
[`form`](../compiler/Formation.cod#L8443) calls `from_file(scope, select)`.
[`deliver`](../compiler/Discovery.cod#L411-L435) consumes the corresponding
resolution before it calls `found(entries, answer.parent, origin)` on
the available path. Even an unresolved selection must consume its
answer. Only the call to `select_group` is conditional on that selection.

| Body | Input in declaration order | What the signature must retain |
| --- | --- | --- |
| `from_file` | `dest`, `request` | Writable loans of `Bindings` in W and `Request` in N. Each role has its own allocation grant. |
| `found` | `entries`, `parent`, `origin` | Readonly loans of `Bindings` and `FileOrigin` under the same const owner D, with an independent Boolean value between them. |

The two `Bindings` inputs use different roles and access. The two
D loans share a binder but designate different targets. Matching by
type or binder alone loses a distinction in each example. Preserve
the labels of the declared inputs separately from the names at a
literal head. See CoD v0.14.0 [Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.14.0/spec/Calls.md#argument-binding-and-defaults)
and [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.14.0/spec/Calls.md#direct-lexical-access).

[Formation](../compiler/formation/Methods.cod) resolves each parameter
into a fresh unlinked formal. For a void body it accepts the supported
product references and plain Boolean values in order. A local head and
tail keep the list private until the last slot succeeds. An unsupported
tail leaves the method in the family without a usable header. Only
the empty input list denotes a niladic body. A Boolean result still
allows at most one branded word. The required loan producer in
[recovery](#follow-a-producer-through-request-recovery) remains niladic.
`copy_parameter` uses `copy_formal` recursively for every slot in the
receiving world. There is no additional method header on `HereType`.

[The arity checks](https://github.com/e-wrks/cod/commit/92fe1b1b9872364cb0f7c42356afc739c6aecd46)
precede wider formation. [Call selection](../compiler/checking/Calls.cod)
checks both the signature and the literal head, or both signatures on
a relay. A matching first input cannot excuse an extra tail on either
side. [Received loans and void invocations](../compiler/checking/Installations.cod)
and [Boolean invocations](../compiler/checking/Scalars.cod) with one
argument require that it be the last. [Entry](../compiler/Entry.cod#L97-L127)
and [group preparation](../compiler/GroupCalls.cod#L245-L260) already
withhold longer lists.

At [a9c5fa8b](https://github.com/e-wrks/cod/commit/a9c5fa8b25ed617d255d48a7e401a0ee282a2bde)
a disposable seed client read both extracted headers with local type
declarations and empty bodies. It used `read_module` to publish each
family, retired the donor and read the imported method through the
client's free use after the publication tables retired. All four
combinations of 32- and 64-bit document owners preserved order,
labels, product keys, binder spans, access and allocation grants.
Niladic and unary controls kept their arity. Replacing `request` by
a String or `origin` by a UInt64 left no usable header. These 24
observations passed at both packaged optimization levels. The calls
in the client expose name resolution only.

Separate private clients exposed the existing matching operations.
A relay used corresponding owner inputs and the same first
`Diagnostic` loan. Adding a Boolean or another loan to either or
both signatures withheld the match. Removing just the two tail
checks let those comparisons pass. The literal comparison varied
zero, one and two inputs independently on each side. Only matching
niladic and unary pairs passed. These are checks of the matching
operations with prepared arguments. They do not execute a relay.

At [eeb7f7b1](https://github.com/e-wrks/cod/commit/eeb7f7b1dee796668c4c29772e0b872bc04da3f8)
the 24 publication checks repeated at both levels after the
[spelling change](../compiler/Inventory.md#copy-the-selected-spelling-into-each-table).
The [verified seed](../translator/README.md#replay-symbolic-bindings)
built both commands at packaged `-O2`. Each selected 137 sources
including 24 pcl files, 2,597,829 bytes for `cfe` and 2,597,811 for
`cod`. Both reached pending program preparation on their own sources
with status 1, empty stdout and no successor.

### Follow the ordered inputs through delivery

What happens if the first selection in a file can see a private name
and the next cannot? The [third joint review](https://github.com/e-wrks/cod-lang/blob/main/design/CoDIR.md#third-joint-review-of-callable-signatures)
follows the [current answer](https://github.com/e-wrks/cod-lang/issues/201#issuecomment-8308203632)
through two nested calls. The same leaf can supply both selections.
Reusing the first call's permission would admit the second.

[Discovery](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/Discovery.cod#L338-L388) records one answer
per file request. It computes `parent` for that edge from the relative
path, package and selecting parent. In [`parse_source`](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/Revision.cod#L217-L226)
follow these bindings through the two single-brace groups.

| Invocation | Checked actual → supplied local | Use in the live invocation |
| --- | --- | --- |
| [`from_file`](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/Formation.cod#L8465-L8477) | `scope` → `dest`, `select` → `request` | Keep both writable targets and their respective W and N grants. Pass the current request to `deliver`. |
| [`found`](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/Discovery.cod#L411-L435) | `entries` → `entries`, `answer.parent` → `parent`, `origin` → `origin` | Borrow this answer's bindings and file origin as distinct readonly targets under D. Save the Boolean by value between them. |
| [`select_group`](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/Formation.cod#L3209-L3216) | Inner entries, outer destination, source, outer request, inner Boolean, origin package and path, run and scratch | Update the receiving scope. The request is read through a const owner here. The origin identifies the selected file. |

`deliver` checks the path span and advances `pending.current` to
`answer.next` exactly once before dispatch. A failed provider consumes
the answer without calling `found`. An available provider calls `found`
even for an [unresolved selector](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/Syntax.cod#L465-L473).
Only then can the inner body skip selection. Moving the test ahead
of `deliver` would leave the wrong answer for the next request.
Reading the Boolean from the advanced cursor would use that next
answer's permission or read past the end.

#### Bind each actual to its own slot

[Signature publication](#keep-every-input-of-a-synchronous-body) ends
before any invocation. The production steps below start from
[`fd8016db`](https://github.com/e-wrks/cod/tree/fd8016db90e0a5e2baaf29d709b5051c43ae423a).
Keep the existing arity checks until each path can carry the whole
list. Start with a void group that calls an ordinary helper and falls
through. Retain the niladic and unary cases, including [recovery](#follow-a-producer-through-request-recovery).

1. **Match the complete list.** Ordinary positional calls already keep
   [ordered actuals](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/checking/Calls.cod#L39-L60).
   [`applicable`](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/checking/Calls.cod#L1689-L1724) checks both
   ends before `receive` links each actual to the selected formal.
   Share the traversal and applicable value and loan checks. A body
   invocation already has its selected `BodySignature`. Keep
   [`BodyInvocation.input`](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/checking/Calls.cod#L302-L306)
   for the supplied body. Extend [`supplied_call`](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/checking/Installations.cod#L509-L541)
   from a single `argument` to this invocation's ordered arguments. Preserve each
   expression site, its delivery and the exact formal. Check the whole
   [literal head](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/Entry.cod#L97-L125) or both signatures
   of a [relay](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/checking/Calls.cod#L1517-L1551), including
   corresponding owner roles. Withhold a mismatch even after a valid
   prefix. A relay keeps the [original supplier and captures](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/checking/Locals.cod#L747-L781).
2. **Receive in the supplying scope.** In [`group_actions`](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/checking/Sequence.cod#L2163-L2225)
   pair each checked argument with the corresponding literal binder
   and a fresh `ValueSlot`. The formal label and local name may differ.
   Evolve `Computation.parameter` with `BodyInvocation.argument`.
   Retain this correspondence in invocation order even though
   [local binding](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/checking/Scalars.cod#L57-L65) prepends
   slots. Ordinary [`formal`](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/checking/Calls.cod#L134-L148)
   already finds a slot by actual identity. For a [received loan](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/checking/Installations.cod#L417-L446)
   pass the matched formal to `received_formal` instead of taking
   `body.first`. Express its owner in the supplying activation while
   preserving target, access and grant. Check the Boolean as a value.
   A shared D role identifies neither target by itself.
3. **Prepare the checked call.** Check [body admission](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/GroupCalls.cod#L244-L261)
   and update [slot preparation](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/Values.cod#L371-L471)
   and [`invoke_body`](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/Values.cod#L2799-L2842) together.
   Share [ordinary operand ordering](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/Values.cod#L812-L861)
   and check for leftover formals or arguments. Evaluate once in
   written order. Preserve each loan's controller and offset through
   movement. Keep explicit arguments separate from the [saved supply](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/Values.cod#L4890-L4949).
   Check the helper's observed targets, Boolean and writes in emitted
   code independently of the checked slot links.

Next admit the nested callback operand, then the conditional in
[`found`](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/Revision.cod#L218-L224). The [single-brace check](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/checking/Sequence.cod#L2108-L2159)
currently admits only simple calls. A [captured parameter](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/checking/Locals.cod#L164-L184)
must belong to the particular enclosing invocation and its supplier.
In preparation [`supplied_here`](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/Values.cod#L4743-L4761)
checks the active supply, supplier and computation together.
Check membership by slot identity for both `dest` and `request`.
Exercise a second invocation of the same literal with a different
request. Preserve the live lexical source, pending answers and
diagnostic state. [Effects](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/checking/Bodies.cod#L892-L934)
follow the invocation path. Normal fallthrough resumes the invoker.
Keep supplier-directed return, exception propagation and cleanup
destinations through both groups. A full `{{ … }}` body has its own
return and cleanup. See CoD v0.14.0 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.14.0/spec/Calls.md#direct-lexical-access).

#### Compare successive permissions

The [parent interface](../workloads/projects/graph/grammar/signatures/__modu__.cod)
can select the private `identify` as `signature_id`. The [ordinary client](../workloads/projects/graph/Private.cod)
can select the re-export through `./grammar` and still fails on its own
direct path. See CoD v0.14.0 [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.14.0/spec/Modules.md#public-selectors).

At `fd8016db` the [verified seed](../translator/README.md#replay-symbolic-bindings)
built both commands at packaged `-O2`. With just the first line of
`Private.cod` as the graph's `__main__.cod`, both reached pending
program preparation. With both lines they required a published name
at `2:39`. The [original graph entry](../workloads/projects/graph/__main__.cod)
separately stopped at entry name resolution at `4:1`. The [project
reader workload](../workloads/projects/__main__.cod#L45-L47) checks
the read itself and uses the original filenames.

A disposable seed-built `cfe` at `-O0` marked the advance, failed
provider branch, entry to `found` with its Boolean and call to
`select_group`. In one parent interface a relative private leaf and
an ordinary public helper gave true then false. Reversing the lines
reversed the bits. Each answer advanced once and selected once.
A damaged provider advanced without entry. An available provider
with `using "./Leaf.cod" unit(k)()` advanced and entered without
selection. Both were followed by a successful selection. Removing
the markers left the same diagnostics as both unmodified commands.
These observations exercise the seed's execution of the reader.

The [CoD¹ example](https://github.com/e-wrks/cod-lang/blob/3bd694bc833ecac67c7d5ebf86b2457d2cac2a0a/ir/Coverage.md#which-answer-reaches-the-nested-body)
starts with selected signatures and prepared arguments. It checks the
two handoffs up to the inputs of `select_group`. Actual private lookup,
production checking and emitted delivery each need their own evidence.
None of the reference work gates independent self-hosting.
Later [`group_chain`](https://github.com/e-wrks/cod/blob/fd8016db90e0a5e2baaf29d709b5051c43ae423a/compiler/Grouping.cod#L694-L699)
can distinguish `transfers` from `blocked` even with identical
signatures, and `first` from `past` within each pair of byte offsets.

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
