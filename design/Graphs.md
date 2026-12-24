# Transferring, publishing and reopening graphs

[Decision index](README.md) · [CoD v0.8.3 regions](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Regions.md)

A reader rebuilds the same declaration key after two fields exchange positions. The UUID matches. Reading the old image through the new offsets could silently exchange two values. Validate the layout before lending the root.

## Opening and publishing

- Check the required [layout descriptors and checksums](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Regions.md#layout-checksums) independently of nominal identity. A matching layout supplies no permission. Validate payload, roots, references and stored array counts separately.
- For [stored executable selections](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Regions.md#executable-identity-in-graph-nodes), preserve the selection and any receiver edge. Check compatibility for the required interpretations. Store behavior in a graph node by tag only. Keep a functor's receiver edge separate. Never store a native entry address in that node.
- [Publishing a private graph](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Regions.md#publishing-a-private-graph) consumes the builder at entry. Finish checks, checksum and required flush, end writable access and atomically install at a fresh name. Never overwrite an existing reader's version. Release the consumed builder once on success or ordinary failure. Respect [acquisition modes](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Regions.md#dbmr-acquisition-modes). Apply these guarantees to [package images](Packages.md#decide-whether-a-result-still-applies).
- For [migration](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Regions.md#migrating-a-dbmr-between-stable-branches), select the historical and current package views. Open the old data with the matching schema and publish a separately converted graph. Independent branches can coexist. A new layout cannot reinterpret old bytes merely because the spelling agrees.

## What does transfer change?

[Select the operation](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Transfer.md#selecting-the-operation) from the caller's operands. Evaluate the destination once before the source. Retain both places across later effects and backing changes. A bits transfer, a reference binding, an ownership transfer and a graph transfer have different permissions and outcomes. A native byte copy proves none of these permissions.

For a derived product operation follow the field policy and required operations. Keep fallback separate from overload ranking. Preserve sharing and cycles through the [transfer session](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Transfer.md#transfer-session). Check [joint initialization and failure](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Transfer.md#joint-initialization-and-failure) before exposing the result. Separate optional YAML conversion at the I/O boundary from regional allocation.

A [transfer session](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Transfer.md#transfer-session) can register a source and target before that target becomes readable. Reusing the same pair preserves sharing. A second destination for one source or a second source for one destination conflicts with the existing association. A cycle can therefore close without exposing an unfinished field.

## Launch and transfer

A [`go` launch](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Concurrency.md#launch-and-completion) requires an actual target swarm. Start the Actor on a dedicated OS thread with fresh TLS. The main process owns the swarm and child go processes borrow it. Swarm regions stay within their live swarm.

[Typed channels](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Concurrency.md#typed-messages) carry ordinary regions. Reject a swarm region even between threads in the same swarm. On an ordinary send, success supplies no acknowledgement. Check endpoint types and validate the complete received representation before publication.

Preserve cleanup on Actor completion. Concurrency targets substantial work across OS threads, processes and machines.
