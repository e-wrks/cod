# Which declaration can this caller use?

[Decision index](README.md) · [CoD v0.8.3 modules](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Modules.md) · [Resolver rationale](https://github.com/e-wrks/cod-lang/blob/main/design/ModuleWorlds.md#global-registration-anti-pattern)

An adapter adds a private `Handling` conformance to `Parcel` and exports `policy`. Its call to `Parcel::minimum()` gives **130**. A client selecting `policy` from the adapter and `Parcel` from Shipment gets **100** for its own call. The two uses have one type UUID.

## Reject global registration

Caching one answer under that UUID makes the first caller decide both prices. Even two correct prices would fail to show the error if both rates happened to be 100. Trace the selection through reuse. [Check the resolver’s reasoning even when prices agree](https://github.com/e-wrks/cod-lang/blob/main/design/README.md#when-tests-cannot-settle-a-design-question).

| Question | Evidence to follow |
| --- | --- |
| Which entity? | The [defining key](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Modules.md#stable-uuid-derivation) and opaque declaration UUID. Distinguish method families and their individual definitions. |
| Who sees it? | Scope, shadowing, the selected path, published view and effective permissions. Knowing a UUID grants no binding. |
| Which meaning? | The [receiving world's contributions](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Modules.md#a-type-in-the-receiving-module-world) in their specified order. A selected body keeps the world in which its uses were resolved. |

**Never assign identity to a module.** This holds even during world formation. A visit can schedule work. Neither it nor a filename is a module identifier.

- A top-level nominal type uses the defining package UUID, the `type` tag, the original package-relative filename and the declared name. A new named declaration nested under another declaration uses that enclosing declaration's UUID with the applicable kind and name.
- Recreating a defining key restores the UUID. Renaming or re-exporting one definition preserves it. Independent top-level declarations with identical text in different files stay distinct.

Preserve the separate [member type rules](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Storage.md#values-and-member-types) after substitution. Verify [layout compatibility](Graphs.md#opening-and-publishing) independently.

## End the distinction at world formation

Only world formation can distinguish local and imported declarations. Merge contributions to one type in a world for all its aliases. Do not mutate the supplying world.

For [knowhow implementations](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Modules.md#selecting-knowhow-implementations), `import` can supply an implementation grant. `using` alone cannot. Check the head and required operations before adding a client selector. For `Bounds[T]` declaring `low` and `high`, supplying only `low` still fails.

By type, give [checking](Checking.md) only the selected facts, identities and permissions. Give [execution](Execution.md) only checked operations and prepared inputs. Exclude route flags, special local row numbers, access to both declaration tables and helpers that recover origin. Apply this to bodies, generic instantiations and delayed completion. Keep selected interpretations distinct in the fused world.

## Explaining a selection

Preserve provenance for [diagnostics](Diagnostics.md#which-source-location). Report a resolved alias with the written spelling and canonical fully qualified name. When identifying a [method](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Modules.md#method-identities-in-error-reports), give both namespaces and spellings and the full UUID of the family or definition being reported. This includes runtime errors tied to a named source use.

## Startup

[Visibility and readiness](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Modules.md#entry-and-lifetime) differ. Establish namespaces, then host facilities and eligible entry installations on fresh TLS. Order dependency prefixes and explicit `postpon` blocks by readiness, respecting each source's order. Run the entry body only after successful initialization. Drain module defers in reverse registration order across modules on normal shutdown.
