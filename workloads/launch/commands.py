"""Run both production readers with a verified seed translator from the same checkout."""

import os
import shutil
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "translator"))
from units import build_command


PENDING = b"error: program preparation is not implemented\n"
DAMAGED = rb"""billing/__modu__.cod:2:18: error
      val first <- ;
  unexpected ";"
  expected label "initializer"
billing/__modu__.cod:3:19: error
      val second <- ;
  unexpected ";"
  expected label "initializer"
__main__.cod:1:1: error
  using \"billing\" rate
  Dependency failed through billing/__modu__.cod
"""


def check(seed, cmd, work):
    binary, entry = build_command(Path(seed).resolve(), cmd, work, "-O2")
    output = work / "successor"
    args = [output] if cmd == "cfe" else []
    project = work / "project"
    provider = project / "billing/__modu__.cod"
    provider.parent.mkdir(parents=True)
    main = project / "__main__.cod"
    main.write_bytes(
        b'using "billing" rate\nsymbol from "std:io" @print\nbehave @print(rate())\n'
    )

    def expect(expected, root=project, path="__main__.cod", *, fail_delivery=False, bundle="bundled"):
        prior = output.stat() if output.exists() else None
        # A read-only descriptor refuses the write even with a valid path.
        with open(os.devnull, "rb") as reader:
            result = subprocess.run(
                [binary, root, path, bundle, *args], env={}, stdout=subprocess.PIPE,
                stderr=reader if fail_delivery else subprocess.PIPE,
            )
        wanted = (74, b"", None) if fail_delivery else (1, b"", expected)
        if (result.returncode, result.stdout, result.stderr) != wanted:
            raise SystemExit(f"{result!r}, expected {wanted!r}")
        if prior is None:
            if os.path.lexists(output):
                raise SystemExit("a failed command created an output")
        else:
            current = output.stat()
            if (not os.path.samestat(prior, current) or prior.st_ctime_ns != current.st_ctime_ns
                    or output.read_bytes() != b"#!/bin/sh\necho stale\n"):
                raise SystemExit("a failed command touched the previous executable")

    body = Path("compiler/Command.cod").read_bytes()

    def unsupported(text, token, reason="status body checking unavailable here", start=b"proc compile("):
        at = text.index(token, text.index(start))
        row = text.count(b"\n", 0, at) + 1
        column = at - text.rindex(b"\n", 0, at)
        return f"compiler/Command.cod:{row}:{column}: error: {reason}\n".encode()

    # Both early reports return through the caller's owner. Two false
    # guards, the protected read and its diagnostic branch reach
    # the matching field. Only presence supplies the entry reference.
    # The other exit calls usage. Follow its three writes and immutable
    # text into report. The result owner for the bytes is the lexical
    # owner supplied to W. Both delivery statuses must check.
    expect(PENDING, ".", entry)

    # The provider must cover constructor failure itself. A matching
    # catch around the outer call cannot make that declaration valid.
    library = work / "library"
    shutil.copytree("bundled", library)
    stream = library / "os/file/StandardError.cod"
    source = stream.read_bytes()
    stream.write_bytes(source.replace(b"void throws IOException {", b"void {"))
    site = b"bundled/os/file/StandardError.cod:25:28: error: "
    expect(site + b"checked departure handling unavailable here\n", ".", entry, bundle=library)
    stream.write_bytes(source.replace(b"@destination:own handle StandardError;", b"@destination:own handle Other;")
                       + b"\nhandle type Other\n")
    expect(site + b"installed handle type mismatch\n", ".", entry, bundle=library)

    # Only the use of the paired formal invokes the supplied body.
    # A free procedure with the same shape must leave it untouched.
    stream.write_bytes(source.replace(b"deliver()", b"forward()"))
    expect(PENDING, ".", entry, bundle=library)
    stream.write_bytes(source.replace(b"    deliver()", b"    other()") + b"\nproc other() -> void {}\n")
    expect(b"bundled/os/file/StandardError.cod:26:5: error: provider body checking unavailable here\n",
           ".", entry, bundle=library)

    # A second symbol of the same type has no installation. Both
    # native calls must borrow the one active handle. The second
    # owner on the write belongs to the lexical bytes.
    write = b"bundled/os/file/StandardError.cod:18:5: error: "
    flush = b"bundled/os/file/StandardError.cod:27:5: error: "
    for operation, location in ((b"error_write(", write), (b"error_flush(", flush)):
        stream.write_bytes(source.replace(operation + b"@destination", operation + b"@other")
                           + b"\nsymbol @other:own handle StandardError;\n")
        expect(location + b"provider body checking unavailable here\n", ".", entry, bundle=library)
    stream.write_bytes(source.replace(b"data:const FileBytes in T)", b"data:const FileBytes in S)", 1)
                       .replace(b"const owner S, const owner T", b"const owner S"))
    expect(write + b"no applicable free method\n", ".", entry, bundle=library)
    # The checked write belongs to send before the grouping body
    # can propagate send's departure to the catch in report.
    stream.write_bytes(source.replace(b") -> void throws IOException ", b") -> void ", 1))
    expect(write + b"checked departure handling unavailable here\n", ".", entry, bundle=library)
    stream.write_bytes(source)

    # Both commands give a writable Document to the private compile
    # call. Read the same callers with a changed field or formal.
    edited = work / "source"
    shutil.copytree("compiler", edited / "compiler")
    revision = edited / "compiler/Revision.cod"
    command = edited / "compiler/Command.cod"
    declaration = revision.read_bytes()
    # The first pending statement belongs to the selected call's body.
    redirected = body.replace(b"send(bytes)", b"relay(bytes)")
    redirected += "\nproc relay(data:const SourceBytes in A) -> void throws IOException ∀[const owner A] { send(data) }\n".encode()
    command.write_bytes(redirected)
    expect(unsupported(redirected, b"send(data)", "provider body checking unavailable here", b"proc relay("), edited, entry)

    # The supplied body borrows the local bytes. The handler's status
    # needs checking even on a run where the actual write succeeds.
    wrong = body.replace(b"send(bytes)", b"send(text)")
    command.write_bytes(wrong)
    expect(unsupported(wrong, b"send(text)", "no applicable free method", b"proc report("), edited, entry)
    wrong = body.replace(b"return 74", b"return 2147483648", 1)
    command.write_bytes(wrong)
    expect(unsupported(wrong, b"2147483648", "expected an Int32 result", b"proc report("), edited, entry)
    # A trailing body supplies the first slot even when a positional
    # input is written earlier. Reversing the formals must fail.
    counted = body.replace(b"with_stderr()", b"counted(7)")
    counted += b"\nproc counted(here deliver() -> void, count:UInt64) -> void throws IOException { deliver() }\n"
    command.write_bytes(counted)
    expect(unsupported(counted, b"deliver()", "provider body checking unavailable here", b"{ deliver()"), edited, entry)
    reversed_slots = counted.replace(b"here deliver() -> void, count:UInt64", b"count:UInt64, here deliver() -> void")
    command.write_bytes(reversed_slots)
    expect(unsupported(reversed_slots, b"counted(7)", "no applicable free method", b"proc report("), edited, entry)
    # T supplies the incoming text loan. It cannot stand in for W.
    changed = body.replace(b"text_bytes(text) where [here -> W]", b"text_bytes(text) where [here -> T]")
    command.write_bytes(changed)
    expect(unsupported(changed, b"text_bytes(text)", start=b"proc report("), edited, entry)
    # A result role can also occur on an input. The acquired document
    # and compile's own lexical scope cannot both supply one role.
    begin = body.index(b"    const ref messages", body.index(b"proc compile("))
    end = body.index(b"export proc save(", begin)
    for role, binders in (("W", "owner W"), ("P", "owner W, owner P")):
        probe = f"""    const ref bytes = from_doc(project) where [here -> W]
    return 1
}}

func from_doc(project:Document in {role}) -> ref const SourceBytes in W ∀[{binders}] {{
    return text_bytes("x") where [here -> W]
}}

"""
        changed = body[:begin] + probe.encode() + body[end:]
        command.write_bytes(changed)
        expect(unsupported(changed, b"from_doc(project)") if role == "W" else PENDING, edited, entry)
    changed = body.replace(b"message.append(form)", b"message.missing(form)")
    command.write_bytes(changed)
    expect(unsupported(changed, b"message.missing", "no applicable receiver method", b"proc usage("), edited, entry)
    command.write_bytes(body.replace(b"message.append(form)", b"message.append(message)"))
    expect(PENDING, edited, entry)
    command.write_bytes(body)
    at = body.index(b"return compile(", body.index(b"export proc " + (b"save" if cmd == "cfe" else b"run")))
    line = body.count(b"\n", 0, at) + 1
    mismatch = f"compiler/Command.cod:{line}:12: error: no applicable free method\n".encode()
    revision.write_bytes(declaration.replace(b"ref root:Document", b"ref root:const Document"))
    expect(mismatch, edited, entry)
    revision.write_bytes(declaration.replace(b"findings = null; conflicts = null", b"findings = null; findings = null"))
    offset = body.index(b"new_tree(64)", body.index(b"export proc " + (b"save" if cmd == "cfe" else b"run")))
    row = body.count(b"\n", 0, offset) + 1
    column = offset - body.rindex(b"\n", 0, offset)
    missing = f"compiler/Command.cod:{row}:{column}: error: region initializer checking unavailable here\n".encode()
    expect(missing, edited, entry)
    revision.write_bytes(declaration)
    command.write_bytes(body.replace(b", Document, ReachedText", b", ReachedText") +
                        b"\ndata Document { dummy:UInt64 }\n")
    expect(mismatch, edited, entry)
    # Field selection depends on the current slot, its declared
    # target and the owner of the actual Document loan.
    for wrong in (
        body.replace(b"project.texts", b"project.findings"),
        body.replace(b"entry_text:const ReachedText in N", b"entry_text:const ReachedText in R"),
        body.replace(b"Document, ReachedText, Revision", b"Document, Revision")
        + b"\ndata ReachedText { dummy:UInt64 }\n",
    ):
        command.write_bytes(wrong)
        expect(unsupported(wrong, b"project."), edited, entry)
    revision.write_bytes(declaration.replace(b"ptr texts:const ReachedText", b"ptr records:const ReachedText")
                         .replace(b"texts = null", b"records = null"))
    project_api = edited / "compiler/Project.cod"
    api = project_api.read_bytes()
    project_api.write_bytes(api.replace(b"texts = ", b"records = "))
    renamed_field = body.replace(b"project.texts", b"project.records")
    command.write_bytes(renamed_field)
    expect(PENDING, edited, entry)
    revision.write_bytes(declaration)
    project_api.write_bytes(api)
    # The reference from the presence arm cannot satisfy a writable
    # formal. Selection precedes the Int32 demand on the result.
    for before, after, reason in (
        ("entry:const ReachedText in N) -> Int32 ∀[const owner N]",
         "entry:ReachedText in N) -> Int32 ∀[owner N]", "no applicable free method"),
        ("entry:const ReachedText in N) -> Int32", "entry:const ReachedText in N) -> bool",
         "expected an Int32 result"),
    ):
        wrong = body.replace(b"check_entry(" + before.encode(), b"check_entry(" + after.encode())
        command.write_bytes(wrong)
        expect(unsupported(wrong, b"check_entry(entry_text)", reason), edited, entry)
    wrong = body.replace(b"check_entry(entry_text)\n            if (status != 0) return status",
                         b"check_entry(entry_text)\n            if (status != 0) return entry_text")
    command.write_bytes(wrong)
    expect(unsupported(wrong, b"status != 0"), edited, entry)
    # Narrowing both the caller and read_project leaves a valid read
    # call. The readonly entry still needs allocation authority to
    # request the checks in the tree from check_calls.
    role = b"owner B, owner N"
    restricted = b"owner B, const owner N"
    wrong = body.replace(role, restricted)
    command.write_bytes(wrong)
    project_api.write_bytes(api.replace(role, restricted))
    expect(unsupported(wrong, b"check_calls(entry_text)", "no applicable free method"), edited, entry)
    project_api.write_bytes(api)
    wrong = body.replace(b"inputs:const EntryChecks in N ->", b"inputs:const EntryChecks in B ->")
    command.write_bytes(wrong)
    expect(unsupported(wrong, b"check_calls(entry_text)"), edited, entry)
    wrong = body.replace(b"prepare_calls(inputs, entry_text, output)", b"prepare_calls(entry_text, inputs, output)")
    command.write_bytes(wrong)
    expect(unsupported(wrong, b"prepare_calls(entry_text, inputs, output)", "no applicable free method"), edited, entry)
    # A valid left test cannot hide an invalid right operand.
    wrong = body.replace(b"utf8_size(bundled)", b"utf8_size(project)")
    command.write_bytes(wrong)
    expect(unsupported(wrong, b"utf8_size(project)", "no applicable free method"), edited, entry)
    command.write_bytes(body)
    discovery = edited / "compiler/Discovery.cod"
    provider_text = discovery.read_bytes()
    declaration_head = b"func command_entry(path:const String in T) -> bool"
    discovery.write_bytes(provider_text.replace(declaration_head, declaration_head[:-4] + b"Int32"))
    expect(unsupported(body, b"command_entry(entry)", "expected a bool result"), edited, entry)
    discovery.write_bytes(provider_text)
    # The name alone cannot grant an empty workspace constructor.
    other = body.replace(b'using "string/Builder.cod" StringBuilder', b'data StringBuilder { storage:UInt64 }')
    command.write_bytes(other)
    expect(unsupported(other, b"make StringBuilder()"), edited, entry)
    # The product and field keys are independent. Same storage cannot
    # satisfy the builder parameter of another product.
    lookalike = body.replace(b'using "string/Builder.cod" StringBuilder',
                             b'using "std:text-storage" Utf8BuilderStorage\ndata StringBuilder { storage:Utf8BuilderStorage }')
    read = b"read_project(root"
    command.write_bytes(lookalike)
    expect(unsupported(lookalike, read, "no applicable free method"), edited, entry)
    # A lookalike exception cannot cover the selected read's departure.
    foreign = body.replace(b'using "std:exceptions" IOException', b'data IOException { code:UInt64 }')
    command.write_bytes(foreign)
    if args:
        # Only save calls report before checking compile. Restore its
        # handler separately to observe the project read in both commands.
        expect(unsupported(foreign, b"with_stderr()", "checked departure handling unavailable here",
                           b"proc report("), edited, entry)
        foreign = foreign.replace(b"data IOException", b'using "std:exceptions" IOException as DeliveryFailure\n'
                                  b'data IOException')
        command.write_bytes(foreign.replace(b"failure:const IOException", b"failure:const DeliveryFailure", 1))
    expect(unsupported(foreign, read, "checked departure handling unavailable here"), edited, entry)
    command.write_bytes(body)
    # The tree and workspace have different owners. Requiring one
    # shared owner makes this particular call inapplicable.
    distinct = "messages:StringBuilder in M)\n    -> bool throws IOException ∀[const owner R, const owner T, const owner B, owner N, owner M]"
    common = distinct.replace("in M)", "in N)").replace(", owner M]", "]")
    project_api.write_bytes(api.replace(distinct.encode(), common.encode()))
    expect(unsupported(body, read, "no applicable free method"), edited, entry)
    project_api.write_bytes(api)
    # The tree loan cannot supply the builder. A materialized String
    # cannot be passed as a CString even when report accepts literals.
    prefix, compile_body = body.split(b"proc compile(", 1)
    compile_body = b"proc compile(" + compile_body
    wrong = prefix + compile_body.replace(b"make String(messages)", b"make String(project)")
    command.write_bytes(wrong)
    expect(unsupported(wrong, b"make String(project)"), edited, entry)
    wrong = prefix + compile_body.replace(b"return report(text)", b"return narrow(text)")
    wrong += "\nproc narrow(value:const CString in A) -> Int32 ∀[const owner A] { return 1 }\n".encode()
    command.write_bytes(wrong)
    expect(unsupported(wrong, b"narrow(text)", "no applicable free method"), edited, entry)
    command.write_bytes(body)
    expect(PENDING, edited, entry)
    expect(b"error: expected a project-relative __main__.cod entry\n", path="../__main__.cod")
    expect(b"missing/__main__.cod: missing entry\n", path="missing/__main__.cod")
    # The client needs only the contract. Its handler is local. Each
    # spelling ends before a new procedure, without a semicolon.
    fees = work / "fees"
    fees.mkdir()
    (fees / "__main__.cod").write_text(
        'symbol from "./Fees.cod" @quote\n'
        'proc total() -> UInt64 {\n'
        '    effect @quote(n:UInt64) -> UInt64 { return n }\n'
        '    return behave @quote(42)\n'
        '}\n'
    )
    for header in ("export symbol @quote:proc(n:UInt64) -> UInt64",
                   "proc @quote(n:UInt64) -> UInt64\nexport symbol @quote"):
        (fees / "Fees.cod").write_text(header + "\nproc later() -> UInt64 { return 1 }\n")
        expect(PENDING, fees)

    # Selecting the family needs more than the public contract.
    client = fees / "__main__.cod"
    client.write_text('using "./Fees.cod" proc @quote\n')
    expect(rb"""__main__.cod:1:25: error
  using \"./Fees.cod\" proc @quote
  unexpected "@quote"
  expected label "visible procedure family"
""", fees)

    # The first method requires a named import of a public family.
    method = "proc @quote(n:UInt64) -> UInt64 { return n }\n"
    refused = b"""__main__.cod:2:6: error
  proc @quote(n:UInt64) -> UInt64 { return n }
  unexpected "@quote"
  expected label "permission to extend @quote from Fees.cod Billing::@quote"
"""
    for header in ("symbol @quote:proc(n:UInt64) -> UInt64", "proc @quote(n:UInt64) -> UInt64"):
        (fees / "Fees.cod").write_text("export cap Billing { export " + header + " }\n")
        client.write_text('import "./Fees.cod" Billing { @quote }\n' + method)
        expect(PENDING if header.startswith("proc") else refused, fees)
        client.write_text('import "./Fees.cod" Billing {..}\n' + method)
        expect(refused, fees)

    # Two caps carry the same symbol. Only one default brings its family.
    (fees / "Fees.cod").write_text(
        'export proc @quote(n:UInt64) -> UInt64\n'
        'export cap Both { using @quote }\n'
    )
    (fees / "Bridge.cod").write_text(
        'symbol from "./Fees.cod" @quote\n'
        'export cap Contract { using @quote }\n'
        'export import "./Fees.cod" Both\n'
        'default { Contract { @quote }, Both { @quote } }\n'
    )
    client.write_text('import "./Bridge.cod";\nexport proc @quote\n')
    expect(PENDING, fees)
    client.write_text('import "./Bridge.cod";\n' + method)
    expect(refused.replace(b"Billing::", b""), fees)

    provider.write_text("export func rate() -> UInt64 { return 42 }\n")
    expect(PENDING)
    output.write_bytes(b"#!/bin/sh\necho stale\n")
    output.chmod(0o755)
    expect(PENDING)
    expect(PENDING, fail_delivery=True)
    original = main.read_bytes()
    main.write_bytes(original.replace(b"rate()", b"absent()"))
    expect(b"__main__.cod:3:15: error: entry name resolution unavailable here\n")
    main.write_bytes(original.replace(b"behave", b"val rate <- 8\nbehave"))
    expect(b"__main__.cod:3:1: error: entry name resolution unavailable here\n")
    main.write_bytes(original)
    provider.write_bytes(b"export func rate() -> UInt64 {\n    val first <- ;\n    val second <- ;\n    return 42\n}\n")
    expect(DAMAGED)
    expect(DAMAGED, fail_delivery=True)
    provider.unlink()
    provider.mkdir()
    expect(b"error: cannot read project\n")
    provider.rmdir()
    provider.write_text("export func rate() -> UInt64 { return 43 }\n")
    expect(PENDING)
    main.write_bytes(original.replace(b" rate\n", b" rate as amount\n").replace(b"rate()", b"amount()"))
    expect(PENDING)
    provider.write_bytes(provider.read_bytes() + b"export func rate(n:UInt64) -> UInt64 { return n }\n")
    expect(PENDING)
    # The selected definition determines the departure even under an alias.
    plain = provider.read_bytes()
    provider.write_bytes(b'using "std:exceptions" IOException as Trouble\n' +
                         plain.replace(b"rate() -> UInt64", b"rate() -> UInt64 throws Trouble"))
    expect(b"__main__.cod:3:15: error: checked departure handling unavailable here\n")
    provider.write_bytes(plain)
    renamed = main.read_bytes()
    for number in (b"64", b"18446744073709551615"):
        main.write_bytes(renamed.replace(b"amount()", b"amount(" + number + b")"))
        expect(PENDING)
    main.write_bytes(renamed.replace(b"amount()", b'amount("64")'))
    expect(b"__main__.cod:3:15: error: no applicable free method\n")
    main.write_bytes(renamed)
    provider.write_bytes(provider.read_bytes() + b"export func rate(n:UInt32) -> UInt32 { return n }\n")
    unsupported = b"billing/__modu__.cod:3:13: error: unsupported free method header\n"
    expect(unsupported)
    expect(unsupported, fail_delivery=True)
    # A parsed method group remains a candidate even when the ordinary
    # sibling would satisfy the aliased call on its own.
    ordinary = b"export func rate() -> UInt64 { return 42 }\n"
    group = b"export func rate(n:UInt64) -> UInt64 of { (0:UInt64) => 7; (n:UInt64) => { n } }\n"
    provider.write_bytes(ordinary)
    expect(PENDING)
    for row, declarations in [(1, group + ordinary), (2, ordinary + group)]:
        provider.write_bytes(declarations)
        expect(f"billing/__modu__.cod:{row}:13: error: unsupported free method header\n".encode())

    # Preserve the inline annotation until checking can honor it. A
    # trailing head already stops at the call before installing a name.
    relay = ('using "os" exit\n'
             'proc relay(here act(v:UInt64) -> Int32) -> Int32 { return act(7) }\n')
    main.write_text(relay + 'exit(relay((v:UInt64) => { 7 }))\n')
    expect(b"__main__.cod:3:14: error: entry name resolution unavailable here\n")
    main.write_text(relay + 'exit(relay() (v:UInt64) => { 7 })\n')
    expect(b"__main__.cod:3:6: error: entry name resolution unavailable here\n")
    # The result demanded by exit cannot select between overloads.
    same = ("export proc price(x:const String in X, y:const CString in X) -> Int32 "
            "∀[const owner X] { return 0 }\n")
    separate = same.replace("in X)", "in Y)").replace("owner X]", "owner X, const owner Y]")
    imports = 'using "os" { argv, exit }\nusing "billing" price as quote\n'
    both = imports + 'exit(quote(argv[1], argv[2]))\n'
    mixed = imports + 'exit(quote("path", argv[2]))\n'
    provider.write_text(same)
    main.write_text(both)
    expect(PENDING)
    # Check the selected definition after renaming it. Only the
    # literal outside Int32 should fail, at the producer's operand.
    provider.write_text(same.replace("return 0", "return 2147483647"))
    expect(PENDING)
    bad = same.replace("return 0", "return 2147483648")
    provider.write_text(bad)
    column = bad.encode().index(b"2147483648") + 1
    expect(f"billing/__modu__.cod:1:{column}: error: expected an Int32 result\n".encode())
    provider.write_text(same)
    main.write_text(mixed)
    expect(b"__main__.cod:3:6: error: no applicable free method\n")
    for group in (same + separate, separate + same):
        provider.write_text(group)
        main.write_text(mixed)
        expect(PENDING)
        main.write_text(both)
        expect(b"__main__.cod:3:6: error: free method ranking unavailable here\n")
    provider.write_text(separate.replace("Int32", "UInt64"))
    expect(b"__main__.cod:3:1: error: exit needs one Int32 status\n")
    # Negating the same equality cannot give the true branch an exact size.
    main.write_bytes(
        b'using "os" { argv, exit }\nusing "cod/operators" (==)\n'
        b'if (argv.size != 2) { exit(0) }\n'
    )
    expect(b"__main__.cod:3:5: error: entry operand checking unavailable here\n")
    # The same spelling on a local family supplies no builtin equality.
    main.write_bytes(
        b'using "os" { argv, exit }\n'
        b'infix left 1200 (==) func (==)(a:T,b:T) -> T { return a }\n'
        b'if (argv.size == 2) { exit(0) }\n'
    )
    expect(b"__main__.cod:3:5: error: entry operand checking unavailable here\n")
    # A flattened list with a single exit does not prove it is unconditional.
    main.write_bytes(b'using "os" { argv, exit }\nusing "cod/operators" (==)\n'
                     b'if (argv.size == 2) { exit(23) }\n')
    expect(PENDING)
    main.write_bytes(b'proc exit(n:UInt64) -> void {}\nexit(23)\n')
    expect(PENDING)
    bridge = project / "Bridge.cod"
    forward = b'export from "os" { exit as stop }\n'
    main.write_bytes(b'using "./Bridge.cod" stop\nstop(23)\n')
    bridge.write_bytes(forward + b'using "os" exit\nexit(17)\n')
    expect(PENDING)

    probe = edited / "__main__.cod"
    probe.write_text('using "os" { argv, exit }\nusing "cod/operators" (==)\n'
                     'using "compiler/Command.cod" usage as help\n'
                     'if (argv.size == 2) { exit(42) }\nexit(help("cfe ROOT ENTRY BUNDLED OUTPUT"))\n')
    # A selected declaration alone cannot justify the generated write.
    spelling = edited / "compiler/Spelling.cod"
    original_copy = spelling.read_bytes()
    changed = original_copy.replace(b"utf8_byte(text, i:UInt64) }\n    return bytes",
                                    b"utf8_byte(text, 0:UInt64) }\n    return bytes")
    if changed == original_copy:
        raise SystemExit("missed the text_bytes copy")
    spelling.write_bytes(changed)
    expect(PENDING, edited)
    spelling.write_bytes(original_copy)

    def silent(argv, status):
        result = subprocess.run(argv, env={}, capture_output=True)
        if (result.returncode, result.stdout, result.stderr) != (status, b"", b""):
            raise SystemExit(f"{result!r}, expected silent status {status}")

    # Keep compilation success distinct from the program returning 1.
    bridge.write_bytes(forward)
    for status in (23, 1, 42):
        if status != 23:
            main.write_text(f'using "os" exit as finish\nfinish({status})\n')
        silent([binary, project, main.name, "bundled", *args], 0 if args else status)
        if args:
            silent([output], status)
        elif output.read_bytes() != b"#!/bin/sh\necho stale\n":
            raise SystemExit("immediate execution changed a saved image")

    # The checker records a nested application before its outer exit.
    # Move it across the branch boundary. Count even an empty argument.
    helper = project / "Helper.cod"
    helper.write_text('export func answer() -> Int32 { return 83 }\n')
    use = ('using "./Helper.cod" answer as code\nusing "os" { argv, exit }\n'
           'using "cod/operators" (==)\n')
    for count, yes, no, alone, extra in (
            (2, "code()", "23", 23, 83),
            (2, "61", "code()", 83, 61),
            (4294967297, "61", "code()", 83, 83)):
        main.write_text(use + f'if (argv.size == {count}) {{ exit({yes}) }}\nexit({no})\n')
        silent([binary, project, main.name, "bundled", *args], 0 if args else alone)
        if args:
            silent([output], alone)
            silent([output, ""], extra)
    if args:
        # Fail the final rename. A directory cannot be replaced by a file.
        directory = work / "directory"
        directory.mkdir()
        failed_save = [binary, project, main.name, "bundled", directory]
        result = subprocess.run(failed_save, env={}, capture_output=True)
        if (result.returncode, result.stdout, result.stderr) != (
                1, b"", b"error: cannot build or launch program\n") or not directory.is_dir():
            raise SystemExit(result)
        # The temporary bitcode can acquire descriptor 2. It must be
        # closed before reporting the failed publication.
        closed = subprocess.run(failed_save, env={}, stdout=subprocess.PIPE,
                                preexec_fn=lambda: os.close(2))
        if closed.returncode != 74 or closed.stdout:
            raise SystemExit(closed)
        if list(work.glob(".cod-*")):
            raise SystemExit("left an unpublished image")
    def delivered(argv, status, data, closed=False):
        result = subprocess.run(argv, env={}, capture_output=True,
                                preexec_fn=(lambda: os.close(2)) if closed else None)
        if (result.returncode, result.stdout, result.stderr) != (status, b"", data):
            raise SystemExit(f"{result!r}, expected {status} and {data!r}")

    launch = [binary, edited, probe.name, "bundled", *args]
    if args:
        silent(launch, 0)
        delivered([output, ""], 42, b"", closed=True)
    image = [output] if args else launch
    delivered(image, 1, b"usage: cfe ROOT ENTRY BUNDLED OUTPUT\n")
    delivered(image, 74, b"", closed=True)
    # The compiler must use the actual member inputs and handler literals.
    command.write_bytes(body.replace(b'usage: ', b'args: ')
                        .replace(b'return 74', b'return 71', 1)
                        .replace(b'return 1\n}', b'return 17\n}', 1))
    probe.write_text(probe.read_text().replace("cfe ROOT ENTRY BUNDLED OUTPUT", "two 界"))
    if args:
        silent(launch, 0)
    delivered(image, 17, "args: two 界\n".encode())
    delivered(image, 71, b"", closed=True)
    if args:
        # Keep compile through the protected read and its handler. Bound
        # analyze after the parse run and line table, and the callers
        # after load and try. Keep both notifications and the actual load.
        before, tail = body.split(b"    case project.texts of", 1)
        project_source = edited / "compiler/Project.cod"
        original = project_source.read_bytes()
        trimmed = original
        start = trimmed.index(b"    const ref reports = read_module", trimmed.index(b"proc analyze("))
        end = trimmed.index(b"\n}", start)
        trimmed = trimmed[:start] + b"    return true" + trimmed[end:]
        start = trimmed.index(b"    case dest.revision of", trimmed.index(b"export proc read_project"))
        end = trimmed.index(b"    return clean", start)
        project_source.write_bytes(trimmed[:start] + trimmed[end:])
        local = work / "local"
        installed = work / "installed"
        leaf = "界/__main__.cod"
        for directory in (local, installed):
            (directory / "界").mkdir(parents=True)
        (installed / leaf).write_bytes(b"installed")
        target = local / leaf
        invalid = b"error: expected a project-relative __main__.cod entry\n"
        bounded = before + b"    return 37\n}\n\nexport proc save(" + tail.split(b"export proc save(", 1)[1]
        missing = b"error: missing executable path\n"
        roots = b"error: missing source root\n"
        for name, extra in (("cfe", ["out"]), ("cod", [])):
            save = [binary, edited, f"compiler/{name}/__main__.cod", "bundled", output]
            for width in (32, 64):
                command.write_bytes(bounded.replace(b"new_tree(64)", f"new_tree({width})".encode()))
                silent(save, 0)
                if name == "cfe":
                    delivered([output], 1, b"usage: cfe ROOT ENTRY BUNDLED OUTPUT\n")
                    delivered([output, "", "y", "", ""], 1, missing)
                    delivered([output, "x", "y", "z", ""], 74, b"", closed=True)
                delivered([output, "", "y", "z", *extra], 1, roots)
                delivered([output, "x", "y", "", *extra], 1, roots)
                delivered([output, "x", "y", "", *extra], 74, b"", closed=True)
                request = [output, local, leaf, installed, *extra]
                delivered(request, 1, b"")
                delivered(request, 74, b"", closed=True)
                target.mkdir()
                delivered(request, 1, b"error: cannot read project\n")
                delivered(request, 74, b"", closed=True)
                target.rmdir()
                for contents in (b"", bytes(range(256)) * 1024):
                    target.write_bytes(contents)
                    delivered(request, 37, b"", closed=True)
                target.unlink()
                for path in ("", "a/", "a/.", "..", "a\\__main__.cod", "a//__main__.cod", "__Main__.cod"):
                    delivered([output, "x", path, "z", *extra], 1, invalid)
                delivered([output, "x", "a/", "z", *extra], 74, b"", closed=True)
                if width == 32:
                    # The document and lexical Sources have the same edge.
                    # Use the bytes after indexing, when storage can have moved.
                    literal = project_source.read_bytes()
                    line = b"    const ref lines = source_lines(source) where [N -> B]\n"
                    if literal.count(line + b"    return true") != 1:
                        raise SystemExit("missed the analysis result")
                    project_source.write_bytes(literal.replace(
                        line + b"    return true", line + b"    return source.size == 7:ByteOffset"))
                    silent(save, 0)
                    target.write_bytes("界\r\nX\n".encode())
                    delivered(request, 37, b"", closed=True)
                    target.write_bytes(b"ab\r\nX\n")
                    delivered(request, 1, b"")
                    delivered(request, 74, b"", closed=True)

                    # The project entry is still present. Probe the same
                    # relative name under the other root through analyze.
                    project_source.write_bytes(literal.replace(
                        line + b"    return true",
                        line + b"    return probe(root, bundled, path, ProbeBundled:Demand)"))
                    silent(save, 0)
                    candidate = installed / leaf
                    delivered(request, 37, b"", closed=True)
                    candidate.write_bytes(b"")
                    delivered(request, 37, b"", closed=True)
                    candidate.unlink()
                    delivered(request, 1, b"")
                    candidate.mkdir()
                    delivered(request, 1, b"error: cannot read project\n")
                    delivered(request, 74, b"", closed=True)
                    candidate.rmdir()
                    candidate.write_bytes(b"installed")
                    target.unlink()
                    project_source.write_bytes(literal)
        target.touch()
        (local / "界/start.cod").touch()
        # Jump back before the test. Reusing the first true answer
        # runs a fourth trip, skipping the loop leaves ticks at zero.
        marker = b"    val segment <- start"
        counted = provider_text.replace(marker, marker + b"""
    val ticks <- 0:UInt64
    while (ticks != 3:UInt64) {
        if (ticks == 3:UInt64) return false
        ticks <- ticks + 1:UInt64
    }
    if (ticks != 3:UInt64) return false""", 1)
        if counted == provider_text:
            raise SystemExit("missed the path loop probe")
        discovery.write_bytes(counted)
        silent(save, 0)
        delivered([output, local, "界/__main__.cod", installed], 37, b"")
        # A grouped receiver retains the pointer as well as the byte count.
        grouped = provider_text.replace(b"if (source[i] == 92", b"if ((source)[i] == 92")
        if grouped == provider_text:
            raise SystemExit("missed the first path byte test")
        discovery.write_bytes(grouped)
        silent(save, 0)
        delivered([output, local, "界/__main__.cod", installed], 37, b"")
        delivered([output, "x", "a\\__main__.cod", "z"], 1, invalid)
        # Change just the comparison literal in the selected definition.
        discovery.write_bytes(provider_text.replace(b'"__main__.cod"', b'"start.cod"'))
        silent(save, 0)
        delivered([output, local, "界/start.cod", installed], 37, b"")
        delivered([output, local, "界/__main__.cod", installed], 1, invalid)
        discovery.write_bytes(provider_text)
        # The same selected report runs in independent sibling branches.
        # One UTF-8 scalar measures three bytes. The first true test wins.
        acquire = b"    own region tree:SyntaxTree <- new_tree(64)"
        command.write_bytes(bounded.replace(b"utf8_size(output) == 0", b"utf8_size(output) == 3")
                            .replace(acquire, b'    if (utf8_size(root) == 0) return report("root!\\n")\n'
                                     + acquire, 1))
        silent([binary, edited, "compiler/cfe/__main__.cod", "bundled", output], 0)
        delivered([output, "", "y", "z", "界"], 1, missing)
        delivered([output, "", "y", "z", "a"], 1, b"root!\n")
        delivered([output, local, leaf, installed, ""], 37, b"")
        project_source.write_bytes(original)
        command.write_bytes(body)
    print(cmd, "read its sources, preserved failures and delivered checked exits and usage")


if __name__ == "__main__":
    for command in ("cfe", "cod"):
        with TemporaryDirectory() as directory:
            check(sys.argv[1], command, Path(directory))
