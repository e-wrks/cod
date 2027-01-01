# Keep both findings through a failed delivery

The [current delivery comparison](../../translator/check-delivery.py) uses
[Fault.c](Fault.c) directly. The [original CoD client](__main__.cod) and
[retry example](retry/__main__.cod) describe the following expectations.

[The archived observer](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/delivery/check.py) wrote this input to both `answer.cod` and
`project/rates/账单.cod` in a temporary directory.

```cod
proc answer() -> UInt64 {
    val first <- ;
    val second <- ;
    return 42
}
```

## Two owners of the same findings

[Answer.cod](Answer.cod) exercises two paths. With no arguments it uses
[read_file](../../compiler/Files.cod). The parse run owns the selected
diagnostics and stays live through `command_status`.

With `project rates/账单.cod` it passes the root and entry to
[read_project](../../compiler/__modu__.cod). No dependency is needed.
The initial report builder and every parse run retire before delivery.
For each ProjectFinding, `render_finding` appends the reached filename,
the issue and any note pointing to a declaration. A whole-project
report also needs the declaration-side conflicts, which follow this
list in `render_findings`. This input has none.

Both paths make one write for 2:18 and another for 3:19. They leave
stdout empty and return 1 on successful delivery or 74 on a failed
borrow, write or flush. Only [the entry](./__main__.cod) calls `exit`.
Append `host` to either invocation to install an outer session.
It writes `host` and a newline after the inner session ends.

After delivery, including failure, both paths check the semicolons at
byte ranges [43,44) and [63,64) in order. The project visitor checks
both references to the original revision and renders each record
again in memory for a byte comparison. No further delivery occurs.
A missing entry (observer status 2) and a checked failure reading a
directory (3) never start this delivery. These codes distinguish the
inputs in the workload. They set no command policy.

In `Answer.cod`, `send_finding(item)` requests the [logging site](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#supply-the-requested-logging-site)
through the default `{{ return origin() }}`. Before writing, the
observer checks the loose package marker, the static filename
`workloads/delivery/Answer.cod` and the first byte of the call at
148:17. Changing just the call to `send_finding(item, -> site)` selects
the same byte. If the call moves, check the new position against the
source. The user messages retain their own filenames and positions.

For the definition-context comparison, change only the default in
`send_finding` to `{ origin() }` and the expected coordinates in
`check_origin` to 114:43. Rerun the same observer. Both omission and
`-> site` now select the `o` of the intrinsic in the declaration.
With that default still in place, `send_finding(item, origin())`
selects 148:36. The emitted user reports must stay byte-identical.

## Two requesting sites and one declaration

The observer also stages [Private.cod](../projects/writers/Private.cod),
[Grammar.cod](../projects/writers/Grammar.cod) and the bundled tree.
With `writers Private.cod`, the same project path through the reader
and writer now needs three writes.

1. The selection at 1:38 and its note point to the private
   `Parsing::@active` declaration at `bundled/pcl/Parsing.cod:33:10`.
2. The use through `P` at 3:43 carries its own note to that declaration.
3. `render_conflict` formats the declaration with the selection as
   the first request and the use as the additional request.

After the session ends, [Answer.cod](Answer.cod) checks the provider and
request links by identity. It compares the concatenated records with
`render_findings` on the same read, even after a write or flush failure.
[The test provider](Fault.c) checks each attempted record against
independent bytes. Failure before accepting the third leaves the two
client records visible once. Partial acceptance adds only the first
seven bytes of the declaration. Failure on flush leaves all three
buffered records undelivered. Each failure returns 74 and the outer
caller can still write `host` through its own session.

## One coordinated borrow

The [file operation](../../bundled/os/file/StandardError.cod) is private
to this integration. The host keeps descriptor 2 stable and gives this
caller exclusive use, with no buffered stdio output pending and no
independent SIGPIPE delivery. The [POSIX provider](../../bundled/os/file/StandardErrorPosix.c)
does one write per record. A positive short count can leave SIGPIPE
pending just as a broken write can. Block the signal on this thread
during the attempt, consume a newly generated signal before restoring
the mask and leave the disposition alone. A signal pending beforehand
makes the operation fail before writing. Its pending bit could belong
to the host process, the current thread or both.

Flush the session once after successful delivery. This provider has no
queued data. It cannot attest to the state of a separate buffered stream.
Disposal releases the session without closing, flushing or retrying.
A host unable to coordinate its stream this way needs a separate provider.

## Which invocation retries?

[Retry.cod](Retry.cod) supplies the same write through `middle` twice.
By [CoD v0.12.1 Source](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#adjacent-opening-braces),
`middle() {{{ … } }}` starts a full callback containing a group.
`middle() { {{ … }} }` starts a group containing a full invocation.
The leading pair fixes the callback before either close is read.
The receiver catches a failed full invocation, prints 2 and tries once
more. With a group, the failure reaches the handler around `middle`
instead. A third group escapes through `relay`, which has no checked
clause. See the [checked callback rule](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#catch-a-checked-callback-at-its-destination).

[First.c](retry/First.c) refuses the first write before accepting any
bytes. It checks that disposal precedes reacquisition. Only the second
borrow accepts `ok` and flushes. The other two refuse their first writes.
Each of the four borrows ends once and the descriptor stays open.
[The entry](retry/__main__.cod) exits successfully with stdout lines
`2`, `1`, `74`, `74` and exactly `ok` on stderr. The receiver's print
distinguishes an actual catch from a provider repeating a write.

This adds one translation pair to independent acceptance. The retry
belongs only to this observer. A real diagnostic may already be partly
visible when writing or flushing fails.

## Failure controls

The same generated C linked with [Fault.c](Fault.c) checks both session
identities and counts the operations through exit. The table covers the two-record
inputs and omits the enclosing caller’s final successful line.

| Inner operation | Bytes visible | Status |
| --- | --- | --- |
| Both writes and flush succeed | Both records | 1 |
| Acquisition or first write fails | None | 74 |
| Second write fails | First record | 74 |
| First write accepts only seven bytes | That prefix once | 74 |
| Both writes buffer successfully, then draining to a read-only descriptor fails | None | 74 |

The checked file operations follow CoD v0.11.0
[Standard streams and Logging](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ProductionFileIO.md#standard-streams-and-logging)
and exercise the failure rule in
[Compiler diagnostics through Logging](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ProductionFileIO.md#compiler-diagnostics-through-logging).
The [command logger](../../design/Diagnostics.md#delivery) and production
commands remain separate work.
