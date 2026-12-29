# Keep both findings through a failed delivery

From the repository root after [building the seed](../README.md#run-the-first-caller), run

```sh
python3 workloads/delivery/check.py
```

[The observer](check.py) creates this file as `answer.cod` in a temporary directory.

```cod
proc answer() -> UInt64 {
    val first <- ;
    val second <- ;
    return 42
}
```

[Answer.cod](Answer.cod) reads it through [read_file](../../compiler/Files.cod).
The run owns both selected diagnostics. The read owns the source and line
index. Both remain live through `command_status`. After it returns, the
visitor still sees the two semicolons at byte ranges [43,44) and [63,64)
in that order. Only [the entry](./__main__.cod) calls `exit`.

With no host argument the executable writes the two reports at 2:18 and
3:19 to stderr. It leaves stdout empty and exits with 1. A broken pipe
gives 74. The test argument `host` runs the same caller with a previous
session already installed. The enclosing caller writes `host` and a
newline through that session after the inner one ends.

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

## Failure controls

The same generated C linked with [Fault.c](Fault.c) checks both session
identities and counts the operations through exit. The table omits the
enclosing caller’s final successful line.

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
This observer covers a single file while the parse run lives. The
[command logger](../../design/Diagnostics.md#delivery), structured findings
after a project read and the production commands remain separate work.
