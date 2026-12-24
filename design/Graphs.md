# Transferring, publishing and reopening graphs

[Decision index](README.md) · [CoD v0.8.3 regions](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Regions.md)

A reader rebuilds the same declaration key after two fields exchange positions. The UUID matches. Reading the old image through the new offsets could silently exchange two values. Validate the layout before lending the root.

## Opening and publishing

- Check the required [layout descriptors and checksums](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Regions.md#layout-checksums) independently of nominal identity. A matching layout supplies no permission. Validate payload, roots, references and stored array counts separately.
- For [stored executable selections](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Regions.md#executable-identity-in-graph-nodes), check compatibility for the required interpretations. Store executable identity in the node by tag only. Keep a functor's receiver edge separate. Never store a native entry address in that node.
- [Publishing a private graph](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Regions.md#publishing-a-private-graph) consumes the builder at entry. Finish checks, checksum and required flush, end writable access and atomically install at a fresh name. Never overwrite an existing reader's version. Release the consumed builder once on success or ordinary failure. Respect [acquisition modes](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Regions.md#dbmr-acquisition-modes). Apply these guarantees to [package images](Packages.md#decide-whether-a-result-still-applies).
- For [migration](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Regions.md#migrating-a-dbmr-between-stable-branches), select the historical and current package views. Open the old data with the matching schema and publish a separately converted graph. Independent branches can coexist. A new layout cannot reinterpret old bytes merely because the spelling agrees.

### One publication call across platforms

Preserve [`publish(region, filename)` in CoD v0.8.5](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Regions.md#publishing-a-private-graph). The [working specification](https://github.com/e-wrks/cod-lang/blob/main/spec/Regions.md#publishing-a-private-graph) names three optional `bool` parameters. Accept `linux_fsync_parent`, `macos_full_fsync` and `windows_write_through` together in one signature on every target. Never filter the signature or argument checks by build host or target, including during a cross-build.

Prepare every explicit argument [once in written order](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#argument-binding-and-defaults). Only the native provider selects which values govern its operations. On Linux, [`choose_policy() -> windows_write_through`](https://github.com/e-wrks/cod-lang/blob/main/design/ConstructionAndAcquisition.md#platform-options-for-publication) can fail before the call takes the owner. Omitting its evaluation could install a graph instead. Keep the native guarantees separate. The defaults remain open.

### When publication succeeds and synchronization fails

CoD v0.8.5 defines [successful atomic installation of the fresh name](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Regions.md#publishing-a-private-graph) as the publication point. Use that outcome to select the [standard exception](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/BuiltinModules.md#standard-exceptions-and-output).

| A native operation reports the same quota refusal | Required outcome |
| --- | --- |
| The private image flush or the installation itself fails | Raise unchecked `DiskSpaceExhaustedError`. This attempt installed nothing. |
| Installation succeeded and the following directory sync fails | Raise checked `PostPublishSyncException`, a subtype of `IOException`. Preserve the installed image. |

Classify **every** synchronization failure after successful installation by this rule, including space exhaustion and ordinary I/O faults. Capture the original native error information, including its code when supplied, before cleanup can overwrite it. Release the consumed builder once. Leave an installed image in place. A later lookup cannot tell which competing writer installed it.

At delivery, exercise both failure points with the same native error. Verify the specific handler sees the original error, a general `IOException` handler also covers the subtype, and another reader can open the complete image after the sync failure. Keep private staging cleanup failures separate.

## What does transfer change?

[Select the operation](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Transfer.md#selecting-the-operation) from the caller's operands. Evaluate the destination once before the source. Retain both places across later effects and backing changes. A bits transfer, a reference binding, an ownership transfer and a graph transfer have different permissions and outcomes. A native byte copy proves none of these permissions.

For a derived product operation follow the field policy and required operations. Keep fallback separate from overload ranking. Check [joint initialization and failure](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Transfer.md#joint-initialization-and-failure) before exposing the result. Separate optional YAML conversion at the I/O boundary from regional allocation.

A [transfer session](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Transfer.md#transfer-session) can register a source and target before that target becomes readable. Reusing the same pair preserves sharing. A second destination for one source or a second source for one destination conflicts with the existing association. A cycle can therefore close without exposing an unfinished field.

## Launch and transfer

A [`go` launch](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Concurrency.md#launch-and-completion) requires an actual target swarm. Start the Actor on a dedicated OS thread with fresh TLS. The main process owns the swarm and child go processes borrow it. Swarm regions stay within their live swarm.

[Typed channels](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Concurrency.md#typed-messages) carry ordinary regions. Reject a swarm region even between threads in the same swarm. On an ordinary send, success supplies no acknowledgement. Check endpoint types and validate the complete received representation before publication.

Preserve cleanup on Actor completion. Concurrency targets substantial work across OS threads, processes and machines.
