# C providers and host I/O

[Decision index](README.md) · [Native contracts](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/NativeInterop.md) · [Execution](Execution.md)

## What crossed the C boundary?

A C provider returns a Boolean through one byte. On success 0 and 1 have the two valid meanings. A byte of 2 gives `COD_NATIVE_BOUNDARY_ERROR`. A `UInt8` payload can legitimately hold 2. Check transport status before reading a [scalar result](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/NativeInterop.md#declarations-and-scalar-results). A failed transport publishes no ordinary result, even when the provider wrote its temporary.

| Resource | Obligation |
| --- | --- |
| [Managed location](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/NativeInterop.md#borrowed-locations) | Convey an offset from the actual owner, even for a leaf call. Carry access, extent, layout and loan duration. Check derived ranges and alignment. Presence and nonempty extent differ. |
| `CString` | Supply NUL-free content and a stable terminating NUL for the entire synchronous loan. CoD `String` can contain U+0000. |
| [Native handle](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/NativeInterop.md#native-handles) | Each successful owning acquisition creates one disposal obligation. Borrowing creates none. Preserve the actual lender, including a parent needed through child disposal. Roll back partial acquisition on failure. |
| [Manual C heap](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/NativeInterop.md#manual-placement-in-the-c-heap) | Preserve the allocation, access and release authority. Borrowing an interior location grants no whole-allocation release. |

A provider can call back into CoD. If the backing moves, resolve the original loan against the current base before using it again. Rebinding the variable elsewhere cannot retarget this loan. [Managed access](Ownership.md#no-early-managed-address) and a native pointer lent by a handle have different lifetime evidence.

## Reading compiler source files

**Both `cod` and `cfe` must read source files through the shared bundled file API.** This applies to the entry and every selected dependency. The [file library](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionFileIO.md#three-ways-to-use-a-file) can use general native OS operations to open, read or map bytes and release the resource. Ordinary CoD controls the [source revision, byte offsets and line index](Parsing.md#locate-a-span-in-the-read-revision).

**Forbid compiler-specific native C readers, line splitters and line-index providers.** A C helper that acquires a compiler source revision or allocates its line table still violates the rule if a CoD callback fills the entries. Do not recreate `source_index_allocate`, `source_index_fill` or their equivalents behind a wrapper.

Keep the input owner live through every byte loan. If a revision must outlive the loan, retain the required bytes under a suitable owner. Propagate [file I/O failures](#file-pipe-or-table-export) and release each acquired resource on the way out.

The [seed translator](../translator/src/CoD/Sources.hs) reads trusted
inputs with Haskell host I/O. Production uses the bundled file API.

## File, pipe or table export

In the [production I/O plan](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionFileIO.md), the same CSV arrives through a file or a pipe. Selecting B writes `{"id":"B","value":21}` to stdout. Keep progress output separate. Borrow host streams, preserve raw bytes and keep decoding independent of result ownership.

For [`ffe -`](Parsing.md#deliver-a-formatted-document), the host lends
standard input exclusively through EOF. The [POSIX provider](../bundled/os/file/StandardInputPosix.c)
fills each writable loan, retries interrupted reads and checks the total
byte count before extending it. A short positive read leaves the loan
open for another read. EOF can follow an exactly full chunk. Only the
counts survive the call. Cleanup releases the wrapper and leaves the
descriptor and its flags alone, including on failure.

The [CoD reader](../bundled/os/file/StandardInput.cod) holds 16 KiB
chunks in a private 64-bit region. This avoids the default lexical
owner’s 2³²-byte limit on the chunks, links and final EOF buffer. See
CoD v0.13.1 [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Regions.md#graph-edges-and-backing-movement).
Only after EOF does it allocate the exact result in the caller’s owner.
A second pass copies each chunk to its recorded byte offset, so the
result never needs to grow. The temporary region retires on return
or failure. A read error cannot publish a partial revision.

A mapped reader requires the opened file object to remain stable. Take no file locks. A sequential writer exposes late failures. A file builder can fill a header after writing the rows. End writable loans before installation and preserve the destination on abandonment. Reopen the export to check its row count and B's value.

Use checked [`IOException`](https://github.com/e-wrks/cod-lang/blob/v0.8.4/spec/BuiltinModules.md#standard-exceptions-and-output) for host I/O failures in concrete file operations. A CSV exporter can handle a failed write, flush or explicit completion in one place. A buffered write may succeed before completion fails. Keep the existing [`Utf8StreamOut.writeUtf8` contract](https://github.com/e-wrks/cod-lang/blob/v0.8.4/spec/libraries/String.md#building-and-rendering) when rendering through a stream. It has no checked departure and uses `Utf8WriteError` for terminal write failure.

Apply this guidance directly when designing [file APIs](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionFileIO.md#first-production-review). Seek human review only when a real caller exposes competing requirements. Receiver spelling remains open.

The standalone compiler commands [exit with status 74](Diagnostics.md#delivery) on a failed diagnostic write or final flush. Cross-release provider binary compatibility needs a separate decision.
