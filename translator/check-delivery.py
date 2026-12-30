"""Link the selected C leaves and observe the installed writer on each path."""

import os
import shutil
from pathlib import Path
import subprocess
import sys
import tempfile

import units


ROOT = Path(__file__).resolve().parent.parent
DRIVER = ROOT / "tools/llvm"
RUNTIME = ROOT / "translator/runtime"
EXE = Path(sys.argv[1]).resolve(strict=True)

USAGE = '''using "compiler/Command.cod" usage
using "os" { argv, exit }
exit(usage(argv[1]))
'''

# The same symbol has two live installations. The outer call must use
# the first session after any checked departure from the second.
NESTED = r'''using "compiler/Spelling.cod" text_bytes
using "os/file/StandardError.cod" { with_stderr, send }
using "std:exceptions" IOException
using "os" exit
proc inner() -> void {
    try {
        with_stderr() {
            const ref bytes = text_bytes("inner record") where [here -> W]
            send(bytes)
        }
    }
    catch (failure:const IOException) {}
}
proc outer() -> Int32 {
    const ref bytes = text_bytes("host\n") where [here -> W]
    try { with_stderr() { inner(); send(bytes) } }
    catch (failure:const IOException) { return 74 }
    return 1
}
exit(outer())
'''

# Only an exception escaping the originally supplied group bypasses
# both intervening catches. The receiver still handles its own failures.
GROUP = '''using "compiler/Files.cod" file_present
using "compiler/Spelling.cod" text_bytes
using "os/file/StandardError.cod" { with_stderr, send }
using "std:exceptions" IOException
using "cod/operators" (==)
using "os" { argv, exit }
proc around(here run() -> void) -> void {
    try { run() } catch (inside:const IOException) {}
}
proc forward(here next() -> void) -> void {
    try { around(next) } catch (forwarded:const IOException) {}
}
proc writer(here offer() -> void) -> void {
    try { with_stderr() { offer() } } catch (receiver:const IOException) {}
}
proc inspect(path:const String in T) -> Int32 ∀[const owner T] {
    try {
        if (argv.size == 2) { forward() { val exists <- file_present(path) } }
        if (argv.size == 3) {
            around() {
                try { val exists <- file_present(path) } catch (local:const IOException) {}
            }
        }
        if (argv.size == 4) {
            const ref bytes = text_bytes(path) where [here -> W]
            writer() { send(bytes) }
        }
    } catch (outside:const IOException) { return 74 }
    return 13
}
exit(inspect(argv[1]))
'''


# Only a comma at the top level separates inputs. The second bracket
# group reuses the first group's node. Both scans must reach tail.
LOOKAHEAD = '''using "compiler/grammar/heads/callables" requires_input_list
using "compiler/grammar/heads/publication" starts_statement
using "compiler/Families.cod" { operator_call, NameSite }
using "compiler/Spelling.cod" text_bytes
using "compiler/TokenReader.cod" new_lexeme
using "compiler/Lexer.cod" { scan, spells }
using "bytes" ByteOffset
using "os" exit
proc check() -> Int32 {
    const ref token = new_lexeme() where [here -> L]
    const ref siblings = text_bytes("([a,b][c,d])tail") where [here -> W]
    scan(siblings, 0:ByteOffset, siblings.size, token)
    assert !requires_input_list(siblings, token)
    assert spells(siblings, token, "tail")
    const ref separate = text_bytes("([a,b],[c,d])tail") where [here -> W]
    scan(separate, 0:ByteOffset, separate.size, token)
    assert requires_input_list(separate, token)
    assert spells(separate, token, "tail")
    const ref unit_name = text_bytes("unit sample;") where [here -> W]
    scan(unit_name, 0:ByteOffset, unit_name.size, token)
    assert !starts_statement(unit_name, token)
    assert spells(unit_name, token, "unit")
    const ref ops = text_bytes("  ->)(  ->+)(") where [here -> W]
    scan(ops, 2:ByteOffset, ops.size, token)
    assert !operator_call(FreeFamily:NameSite, ops, token)
    scan(ops, 8:ByteOffset, ops.size, token)
    assert operator_call(FreeFamily:NameSite, ops, token)
    return 73
}
exit(check())
'''


def build(root, source, provider, level, entry="__main__.cod"):
    if source is not None:
        (root / entry).write_text(source, encoding="utf-8")
    tree = root / "generated"
    if tree.exists():
        shutil.rmtree(tree)
    subprocess.run([EXE, "cpp", root, entry, tree], env={}, check=True)
    flags = ["-pthread", level, "-Wall", "-Wextra", "-Werror"]
    program = root / "program"
    objects = []
    for unit in (provider if isinstance(provider, tuple) else (provider,)):
        obj = root / (Path(unit).stem + ".o")
        subprocess.run([DRIVER, "cc", "-std=c11", *flags, "-D_POSIX_C_SOURCE=200809L",
                        "-include", RUNTIME / "cod_native.h", "-include", "string.h",
                        "-c", ROOT / unit, "-o", obj], check=True)
        objects.append(obj)
    units.link(tree, program, flags, objects)
    return program


def expect(run, status, data):
    if run.returncode != status or run.stdout or run.stderr != data:
        raise SystemExit(f"expected {(status, data)}, got {run}")


with tempfile.TemporaryDirectory() as work:
    root = Path(work)
    for name in ("compiler", "bundled"):
        (root / name).symlink_to(ROOT / name)
    for level in ("-O0", "-O2"):
        lookahead = build(root, LOOKAHEAD, (), level)
        expect(subprocess.run([lookahead], capture_output=True, env={}), 73, b"")
        print(level, "nested inputs, statement lookahead and operator extent passed")
        group = build(root, GROUP, ("bundled/os/file/InputPosix.c",
                                    "bundled/os/file/StandardErrorPosix.c"), level)
        regular = root / "__main__.cod"
        invalid = regular / "child"
        for args, status in (([regular], 13), ([invalid], 74), ([invalid, ""], 13)):
            expect(subprocess.run([group, *args], capture_output=True, env={}), status, b"")
        writer = [group, "supplied", "", ""]
        expect(subprocess.run(writer, capture_output=True, env={}), 13, b"supplied")
        with open("/dev/full", "wb") as full:
            expect(subprocess.run(writer, stdout=subprocess.PIPE, stderr=full, env={}), 74, None)
        expect(subprocess.run(writer, stdout=subprocess.PIPE,
                              preexec_fn=lambda: os.close(2), env={}), 13, None)
        print(level, "supplied group, local and receiver handlers passed")
        command = build(root, USAGE, "bundled/os/file/StandardErrorPosix.c", level)
        for form in ("cfe ROOT ENTRY BUNDLED OUTPUT", "cod ROOT ENTRY BUNDLED", "", "a界🙌"):
            expect(subprocess.run([command, form], capture_output=True, env={}),
                   1, b"usage: " + form.encode() + b"\n")

        expect(subprocess.run([command, "closed"], stdout=subprocess.PIPE,
                              preexec_fn=lambda: os.close(2), env={}), 74, None)
        reader, writer = os.pipe()
        os.close(reader)
        with os.fdopen(writer, "wb") as pipe:
            expect(subprocess.run([command, "broken"], stdout=subprocess.PIPE,
                                  stderr=pipe, env={}), 74, None)

        nested = build(root, NESTED, "workloads/delivery/Fault.c", level)
        for mode, sent in (("none", b"inner record"), ("acquire", b""), ("first", b""),
                           ("partial", b"inner r"), ("flush", b"")):
            env = dict(FAULT=mode, REPORT_COUNT="1", REPORT_1="inner record")
            expect(subprocess.run([nested], capture_output=True, env=env), 1, sent + b"host\n")
        print(level, "usage bytes, checked I/O and nested restoration passed")

# Retain both guards, the actual protected call and its handler. The test
# read treats root as a file candidate and uses the real bundled probe.
# Replace the subsequent project match with two observable continuations.
with tempfile.TemporaryDirectory() as work:
    root = Path(work)
    shutil.copytree(ROOT / "bundled", root / "bundled")
    shutil.copytree(ROOT / "compiler", root / "compiler")
    path = root / "compiler/Command.cod"
    command = path.read_text(encoding="utf-8")
    start = command.index("    case project.texts", command.index("proc compile("))
    end = command.index("\n}", start)
    client = command[:start] + "    if (utf8_size(entry) == 12) return 17\n    return 23" + command[end:]
    if client.count("new_tree(64)") != 2:
        raise SystemExit("missing tree acquisitions")
    project = root / "compiler/Project.cod"
    original = project.read_text(encoding="utf-8")
    probe = original.index("    const ref sources", original.index("proc read_project("))
    stop = original.index("\n}", probe)
    project.write_text(original[:probe] + r'''    if (file_present(root)) return true
    messages.append("missing ")
    messages.append(entry)
    return false''' + original[stop:], encoding="utf-8")
    empty = root / "界"
    empty.touch()
    missing = root / "absent"
    dangling = root / "dangling"
    dangling.symlink_to(missing)
    for width in (32, 64):
        path.write_text(client.replace("new_tree(64)", f"new_tree({width})"), encoding="utf-8")
        for name, tail in (("cod", []), ("cfe", ["output"])):
            program = build(root, None, ("bundled/os/file/StandardErrorPosix.c",
                                         "bundled/os/file/InputPosix.c"), "-O2",
                            f"compiler/{name}/__main__.cod")

            def launch(directory, entry, bundled, status, message=b""):
                expect(subprocess.run([program, directory, entry, bundled, *tail],
                                      capture_output=True, env={}), status, message)

            for entry, status in (("__main__.cod", 17), ("界/__main__.cod", 23),
                                  (".../__main__.cod", 23), ("a/.b/__main__.cod", 23)):
                launch(empty, entry, "bundle", status)
            launch(project, "__main__.cod", "bundle", 17)
            launch(missing, "界/__main__.cod", "bundle", 1, "missing 界/__main__.cod".encode())
            for bad in (root, dangling, empty / "child"):
                launch(bad, "__main__.cod", "bundle", 1, b"error: cannot read project\n")
            for bad in (missing, root):
                expect(subprocess.run([program, bad, "__main__.cod", "bundle", *tail],
                                      stdout=subprocess.PIPE, env={}, preexec_fn=lambda: os.close(2)),
                       74, None)
            for entry in ("", "/", "__main__.cod/", "a//__main__.cod", "/__main__.cod",
                          "./__main__.cod", "a/../__main__.cod", "a\\b/__main__.cod",
                          "a/.", "a/..", "__MAIN__.cod", "b/__main__.coD"):
                launch("root", entry, "bundle", 1, b"error: expected a project-relative __main__.cod entry\n")
            for directory, bundle in (("", "bundle"), ("root", ""), ("", "")):
                launch(directory, "", bundle, 1, b"error: missing source root\n")
            if name == "cfe":
                expect(subprocess.run([program, "", "", "", ""],
                                      capture_output=True, env={}), 1, b"error: missing executable path\n")
            suffix = b" OUTPUT" if tail else b""
            expect(subprocess.run([program], capture_output=True, env={}),
                   1, b"usage: " + name.encode() + b" ROOT ENTRY BUNDLED" + suffix + b"\n")
        print(width, "command guards, file presence and protected outcomes passed")

    # Two real reads in the document owner. Resolving the first result
    # only after the much larger allocation exposes a stale data pointer.
    reader = original[:probe] + '''    ptr first:const SourceBytes in N = read_bytes(root) where [N -> N]
    case first of {
        null -> {
            messages.append("absent")
            return false
        };
        ref source:const SourceBytes in N -> {
            ptr later:const SourceBytes in N = read_bytes(bundled) where [N -> N]
            with_stderr() { send(source) }
            return true
        }
    }''' + original[stop:]
    provider = 'using "bytes" ByteOffset'
    assert reader.count(provider) == 1
    project.write_text(reader.replace(provider, provider + '\nusing "os/file/StandardError.cod" { with_stderr, send }'),
                       encoding="utf-8")
    sample = root / "binary"
    sample.write_bytes(bytes(range(256)) + "界🙌".encode())
    later = root / "large"
    later.write_bytes(bytes(range(256)) * 257)
    for width in (32, 64):
        path.write_text(client.replace("new_tree(64)", f"new_tree({width})"), encoding="utf-8")
        for name, tail in (("cod", []), ("cfe", ["output"])):
            program = build(root, None, ("bundled/os/file/StandardErrorPosix.c",
                                         "bundled/os/file/InputPosix.c"), "-O2",
                            f"compiler/{name}/__main__.cod")
            for candidate in (empty, sample, ROOT / f"compiler/{name}/__main__.cod"):
                expect(subprocess.run([program, candidate, "__main__.cod", later, *tail],
                                      capture_output=True, env={}), 17, candidate.read_bytes())
            expect(subprocess.run([program, missing, "__main__.cod", later, *tail],
                                  capture_output=True, env={}), 1, b"absent")
            expect(subprocess.run([program, sample, "__main__.cod", root, *tail],
                                  capture_output=True, env={}), 1, b"error: cannot read project\n")
        print(width, "exact reads after growth in the document owner passed")

    # Keep analyze through read_module and the call of parse_source.
    # Exercise collect's two groups, return in W before that world retires,
    # then inspect the result in P after retirement.
    revision = root / "compiler/Revision.cod"
    module = revision.read_text(encoding="utf-8")
    start = module.index("        val usable", module.index("proc read_module("))
    end = module.index("\n    }}", start)
    bounded = module[:start] + """        const ref inside = make String(builder)
        const ref other = make String(builder)
        assert price(inside, other) == 29:UInt64
        assert price(outside, inside) == 11:UInt64
        assert price(outside, outside) == 29:UInt64
        assert reported_here()
        const ref result = make DiagnosticBundle in P { size <- 43; first = null }
        assert scratch.offset == 71:ByteOffset
        assert issue.offset == 0
        return result""" + module[end:]
    start = bounded.index("    ptr cursor:Chain in N = collect(", bounded.index("proc parse_source("))
    end = bounded.index("\n}", start)
    # The request needs bytes in N. Neither source in I nor file in W
    # supplies that link. Forward the original group through both calls.
    bounded = bounded[:start] + """    assert scratch.unexpected == (NoUnexpected:UnexpectedKind)
    scratch.offset <- 37:ByteOffset
    assert issue.offset == 0
    assert dependency_failed() == reported_here()
    ptr cursor:Chain in N = collect((request) => {
        assert reported_here()
        assert !request.published
        request.published <- true
        check_placement(request)
        const ref bytes = copy_span(source, 0:ByteOffset, source.size) where [N -> S]
        const ref query = make FileRequest in N { path = bytes; demand <- ReadProject:Demand }
        try { request_file(query) } catch (receiver:const IOException) {}
    }, (entry) => {
        assert entry.first == 31:ByteOffset
        scratch.offset <- entry.past
    }, unit, source, lines, run, issue)
    assert scratch.offset == 71:ByteOffset
    case cursor of {
        null -> { assert source[0:ByteOffset] == 98 }
        ref link:Chain in N -> {
            assert source[0:ByteOffset] == 112
            assert link.result.past == 1:ByteOffset
            link.value = link.result
        }
    }
    const ref selected = make Bindings in W {
        bundles = null; first = null; fresh = null; forwarded = null; operators = rows
        rejected = null; blocked = null; denied = null; private_names = null
    }
    return selected""" + bounded[end:]
    bounded = bounded.replace("Unit, Request,", "Unit, Expression, Request,")
    bounded = bounded.replace("text_bytes, copy_bytes }", "text_bytes, copy_bytes, copy_span }")
    # Keep both declarations. Only the selected overload has a bounded body.
    parser = root / "compiler/Parser.cod"
    code = parser.read_text(encoding="utf-8")
    code = code.replace('using "pcl/Parsing.cod" { item,', 'using "pcl/Parsing.cod" { probe_active, inspect, item,')
    code = code.replace("    during(source, lines, run, issue) {{", "    during(source, lines, run, issue) {{\n        probe_active()")
    # Keep the loop intact. Only the project spelling contributes a
    # chain. Both first words advance to a malformed comment.
    body = code.index("    const ref draft", code.index("proc module_statement("))
    code = code[:body] + """    assert token.first == 0
    assert token.past == 1:ByteOffset
    assert token.kind == (Word:TokenKind)
    if (spells(source, token, "p")) {
        const ref result = make Expression in N {
            kind <- Ungrouped:ExpressionKind; first <- token.first; past <- token.past
            label = null; placement = null; manager = null; access = null; child = null
            arguments = null; clause = null; operation = null; alternatives = null
            arms = null; made = null; options = null; type_arguments = null
            qualification = null; literal = null
        }
        const ref chain = make Chain in N {
            edge <- ModuleItem:Edge; split = null; result = result; value = null
            first = null; last = null; top = null; previous = pending.latest
        }
        pending.latest = chain
    } else { assert spells(source, token, "b") }
    advance(source, run, token)
""" + code[code.index("\n}", body):]
    # Observe the original policy reader and the frozen diagnostic in P.
    code = code.replace('using "pcl" {', 'using "pcl/Session.cod" RegisteredDiagnostic\nusing "pcl" {')
    code = code.replace("Diagnostic, Expectation,", "Diagnostic, Expectation, ExpectedItem, UnexpectedKind,")
    # Probe positive and negative tokens with their own session and scratch.
    code = code.replace('using "./Spelling.cod" {', 'using "./Spelling.cod" { text_bytes,')
    code = code.replace('using "./Lexer.cod" {', 'using "./SourcePosition.cod" source_lines\nusing "./Lexer.cod" {')
    code += """
proc check_close(bytes:const SourceBytes in S) -> void ∀[const owner S] {
    assert bytes.size == 1:ByteOffset
    assert bytes[0:ByteOffset] == 125:UInt8
}
proc inspect_history(run:ParseSession in P, issue:Diagnostic in P) -> void ∀[owner P] {
    assert run.state.registered == 1:UInt64
    issue.offset <- 17:ByteOffset
    issue.expected = null
    const ref growth = make SourceBytes(131072:ByteOffset, 0:UInt8) in P
    assert growth.size == 131072:ByteOffset
    case run.history of {
        null -> { assert false }
        ref entry:const RegisteredDiagnostic in P -> {
            case entry.previous of { null -> {}; _ -> { assert false } }
            case entry.issue of {
                null -> { assert false }
                ref saved:const Diagnostic in P -> {
                    assert saved.offset == 25:ByteOffset
                    assert saved.unexpected == (UnexpectedBytes:UnexpectedKind)
                    assert saved.unexpected_past == 30:ByteOffset
                    case saved.expected of {
                        null -> { assert false }
                        ref expected:const ExpectedItem in P -> {
                            assert expected.kind == (Token:Expectation)
                            check_close(expected.bytes)
                        }
                    }
                }
            }
        }
    }
}
proc probe_transfer(unit:Unit in N, pending:Pending in N, text:const String in T)
    -> void ∀[owner N, const owner T] {
    own region scratch:ParseRun <- fresh_run(32)
    const ref source = text_bytes(text) where [here -> W]
    const ref token = new_lexeme() where [here -> L]
    view row := reader(source, scratch.session, scratch.issue, token)
    assert row.source.size == 34:ByteOffset
    const ref lines = source_lines(source) where [here -> B]
    during(source, lines, scratch.session, scratch.issue) {{
        item() {{
            transfer_policy(row, unit, pending)
            assert row.at("using")
            assert token.first == 25:ByteOffset
            # The projection belongs to the consumed token, before the space.
            val past <- row.expect("using").past
            assert past == 30:ByteOffset
            assert token.first == 31:ByteOffset
        }}
    }}
    inspect_history(scratch.session, scratch.issue)
    case pending.last_policy of {
        null -> { assert false }
        ref policy:TransferPolicy in N -> {
            assert policy.closing.first == 25:ByteOffset
            assert policy.closing.past == 25:ByteOffset
            case policy.fields of {
                null -> { assert false }
                ref field:TransferField in N -> {
                    assert field.spelling.first == 12:ByteOffset
                    case field.next of {
                        null -> { assert false }
                        ref second:TransferField in N -> { assert second.spelling.first == 19:ByteOffset }
                    }
                }
            }
        }
    }
}
proc probe_rule(unit:Unit in N, text:const String in T, good:bool) -> void ∀[owner N, const owner T] {
    own region scratch:ParseRun <- fresh_run(32)
    const ref source = text_bytes(text) where [here -> W]
    const ref lines = source_lines(source) where [here -> B]
    const ref token = new_lexeme() where [here -> L]
    look(source, scratch.session, token)
    during(source, lines, scratch.session, scratch.issue) {{
        item() {{
            const ref head = owned_head(true, 0:ByteOffset, 0:ByteOffset,
                source, scratch.session, scratch.issue, token) where [N -> N]
            assert good
            const ref more = make SourceBytes(131072:ByteOffset, 0:UInt8) in N
            assert more.size == 131072:ByteOffset
            assert head.keyword.first == 8:ByteOffset
            assert head.keyword.past == 15:ByteOffset
            case head.default_export of { null -> {}; _ -> { assert false } }
            case head.prefix of {
                null -> { assert false }
                ref prefix:const RulePrefix in N -> {
                    assert prefix.cap_name.first == 0:ByteOffset
                    assert prefix.cap_name.past == 6:ByteOffset
                    assert prefix.separator.first == 6:ByteOffset
                    assert prefix.separator.past == 8:ByteOffset
                }
            }
        }}
    }}
    if (good) { assert scratch.session.outcome == (ConsumedSuccess:ParseOutcome) }
    else {
        assert scratch.session.outcome == (ConsumedFailure:ParseOutcome)
        assert scratch.issue.offset == 5:ByteOffset
        assert scratch.issue.unexpected_past == 6:ByteOffset
    }
}
proc probe_doclet(session:ParseSession in P, unit:Unit in N, text:const String in T, expected:bool)
    -> void ∀[owner P, owner N, const owner T] {
    const ref source = text_bytes(text) where [here -> W]
    const ref token = new_lexeme() where [here -> L]
    session.state.offset <- 0:ByteOffset
    look(source, session, token)
    val first <- token.first
    val past <- token.past
    ptr doclet:const ByteSpan in N = leading_doclet(source, session, token) where [N -> N]
    const ref moved = make SourceBytes(262144:ByteOffset, 19:UInt8) in N
    assert moved.size == 262144:ByteOffset
    case doclet of {
        null -> {
            assert !expected
            assert first == token.first
            assert past == token.past
            assert session.state.offset == first
        }
        ref item:const ByteSpan in N -> {
            assert expected
            assert item.first == 2:ByteOffset
            assert item.past == 11:ByteOffset
            assert spells(source, token, "func")
            assert token.first == 16:ByteOffset
            assert session.state.offset == token.first
        }
    }
}
"""
    # The syntax note must precede committed, before discovery.
    body = code.index('    if (default_list)', code.index("proc declaration("))
    code = code[:body] + r"""    assert !initial
    case doclet of { null -> {}; _ -> { assert false } }
    assert first == 2:ByteOffset
    assert default_past == first
    assert export_first == first
    assert export_past == r.token.past
    assert !published && !forward && !owned && !cap_rule
    probe_transfer(unit, pending, "transfer T {using, field using \"x\"")
    probe_rule(unit, "export::functor F()", true)
    probe_rule(unit, "  界:functor F()", false)
    own region scratch:ParseRun <- fresh_run(32)
    probe_doclet(scratch.session, unit, "  \"\"\"界\"\"\" # x\nfunc f()", true)
    probe_doclet(scratch.session, unit, "  \"界\" func f()", false)
    probe_doclet(scratch.session, unit, "  \"\"\"界", false)
    inspect(r.run)
    assert r.issue.offset == 33:ByteOffset
    r.issue.offset <- 0:ByteOffset
    assert r.run.cuts == 2:UInt64
    r.run.cuts <- 5:UInt64
    const ref extra = new_lexeme() where [P -> L]
    assert extra.past == 0
    const ref ticket = make Request in N {
        path <- make ByteSpan { first <- 0:ByteOffset; past <- 1:ByteOffset }
        extend <- false; published <- false; first = null; last = null; next = null
    }
    const ref item = make Statement in N {
        kind <- Assertion:StatementKind; first <- 31:ByteOffset; past <- 71:ByteOffset
        qualification = null; raw = null; binding = null; target = null; value = null
        receipt = null; transfer = null; installation = null; placement = null
        alias = null; borrow = null; holder = null; slots = null; group = null
        alternative = null; arms = null; handlers = null; cause = null; fresh = null
        fields = null; next = null
    }
    const ref misplaced = make Misplacement in N { item = item; prior = pending.misplaced }
    pending.misplaced = misplaced
    r.run.outcome <- ConsumedFailure:ParseOutcome
    committed(ticket)
    assert ticket.published
    assert r.token.first == 2:ByteOffset
    assert r.token.kind == (Malformed:TokenKind)
    assert !r.at(";")
    r.advance()
    r.run.outcome <- EmptySuccess:ParseOutcome
""" + code[code.index("\n}", body):]
    first = code.index("            view r := reader", code.index("here misplaced(", code.index("export proc collect(")))
    start = code.index("\n", code.index("}, r, unit, pending)", first)) + 1
    end = code.index("    ptr cursor:const Misplacement", start)
    parser.write_text(code[:first] + """            assert token.first == 0
            assert token.past == 0
""" + code[first:start] + """            inspect(r.run)
            assert issue.offset == 0
            assert run.cuts == 5:UInt64
            assert r.token.kind == (End:TokenKind)
            scan(source, 1:ByteOffset, source.size, token)
            assert r.token.first == 2:ByteOffset
            assert source[r.token.past] == 10
            assert r.token.kind == (Malformed:TokenKind)
            scan(source, 1:ByteOffset, 4:ByteOffset, token)
            assert r.token.first == 2:ByteOffset
            assert r.token.past == 4:ByteOffset
            assert r.token.kind == (Malformed:TokenKind)
            scan(source, 2:ByteOffset, source.size, token)
            assert r.token.first == 2:ByteOffset
            assert r.token.past == 3:ByteOffset
            assert r.token.kind == (Malformed:TokenKind)
            scan(source, 3:ByteOffset, source.size, token)
            assert token.kind == (SymbolName:TokenKind)
            assert token.past == 7:ByteOffset
            scan(source, 7:ByteOffset, source.size, token)
            assert token.kind == (Unexpected:TokenKind)
            assert token.past == 8:ByteOffset
            scan(source, 8:ByteOffset, source.size, token)
            assert token.kind == (Decimal:TokenKind)
            assert token.past == 14:ByteOffset
            scan(source, source.size, source.size, token)
            assert r.token.first == source.size
            assert r.token.past == source.size
            assert r.token.kind == (End:TokenKind)
            r.token.past <- 17:ByteOffset
            return;
        }}
        assert run.outcome == (ConsumedSuccess:ParseOutcome)
        assert run.cuts == 5:UInt64
        assert token.past == 17:ByteOffset
        token.past <- 47:ByteOffset
        return;
    }}
    assert run.cuts == 0
    assert token.past == 47:ByteOffset
""" + code[end:], encoding="utf-8")
    # Keep the actual interfaces and the two full callbacks. Each local
    # return must let the enclosing caller observe the same token.
    parsing = root / "bundled/pcl/Parsing.cod"
    code = parsing.read_text(encoding="utf-8")
    # The supplied parser body checks the reset session on entry.
    # The actual advance then makes child record ConsumedSuccess.
    code = code.replace('using "./Diagnostics.cod"', 'using "./DiagnosticStorage.cod" ExpectedItem\nusing "./Diagnostics.cod"')
    code += """
export proc probe_active() -> void {
    observe(Parsing::@active.source, Parsing::@active.lines,
            Parsing::@active.run, Parsing::@active.issue)
}
proc observe(source:const SourceBytes in I, lines:const SourceLines in I,
             run:ParseSession in P, issue:Diagnostic in P) -> void ∀[const owner I, owner P] {
    assert lines.size == 3
    assert lines[2] == source.size
    assert run.cuts == 0
    run.state.offset <- 0:ByteOffset
    run.cuts <- 2:UInt64
    issue.offset <- 33:ByteOffset
    const ref bytes = sample() where [P -> D]
    prepare(run, bytes)
}
func sample() -> ref const SourceBytes in D ∀[owner D] {
    const ref bytes = make SourceBytes(3:ByteOffset, 17) in D
    return bytes
}
proc prepare(run:ParseSession in P, bytes:const SourceBytes in P) -> void ∀[owner P] {
    const ref retry = make ExpectedItem in P { kind <- Token:Expectation; bytes = bytes; next = null }
    run.retry = retry
    run.error.recovery <- 42:ByteOffset
    run.error.offset <- 77:ByteOffset
    run.outcome <- ConsumedFailure:ParseOutcome
}
export proc inspect(run:ParseSession in P) -> void ∀[const owner P] {
    ptr cursor:const ExpectedItem in P = run.retry
    case cursor of { null -> {}; ref value:const ExpectedItem in P -> { assert false } }
    assert run.error.recovery == 0
    assert run.error.offset == 77:ByteOffset
    assert run.outcome == (EmptySuccess:ParseOutcome)
}
"""
    parsing.write_text(code, encoding="utf-8")
    # Snapshots of the same builder can have distinct lexical owners.
    before = bounded.index("    return with_progress()", bounded.index("proc read_module("))
    bounded = bounded[:before] + """    const ref builder = make StringBuilder()
    const ref outside = make String(builder)
""" + bounded[before:] + """
func price(x:const String in X, y:const String in Y) -> UInt64 ∀[const owner X, const owner Y] { return 11 }
func price(x:const String in X, y:const String in X) -> UInt64 ∀[const owner X] { return 29 }
proc check_placement(request:Request in N) -> void ∀[owner N] {
    const ref extra = make Bodies in N { first = null; last = null }
    assert request.published
}
"""
    bounded = bounded.replace('using "bytes"', 'using "pcl" UnexpectedKind\nusing "string/Builder.cod" StringBuilder\nusing "bytes"')
    # Keep with_progress intact for the real entry. In the bundled probe
    # the first callback must return locally so the second one can run.
    progress = root / "compiler/grammar/Progress.cod"
    provider_body = progress.read_text(encoding="utf-8")
    install = "effect init Grammar::@diag_progress_state(false, false)"
    assert provider_body.count(install) == 1

    bounded = bounded.replace("SourceRole, FileRequest,", "SourceRole, Demand, FileRequest,")
    revision.write_text(bounded.replace('using "bytes"', 'using "std:exceptions" IOException\nusing "bytes"'),
                        encoding="utf-8")
    start = original.index("    const ref text", original.index("proc request("))
    end = original.index("\n}", start)
    original = original[:start] + """    const ref extra = text_bytes(root) where [S -> W]
    assert query.demand == (ReadProject:Demand)
    if (utf8_size(bundled) == 1) { val present <- file_present(bundled) }
    with_stderr() { send(query.path) }""" + original[end:]
    probe = original.index("    const ref sources", original.index("proc read_project("))
    stop = original.index("\n}", probe)
    reports = original.index("    val rendered", original.index("proc analyze("))
    after = original.index("\n}", reports)
    link = original.index("    case dest.revision of", probe)
    reader = original[:reports] + '''    assert lines.size == 3
    assert lines[0] == 0
    assert lines[1] == START
    assert lines[2] == source.size
    assert run.session.state.offset == source.size
    assert run.session.hints.expected == 0
    assert run.issue.unexpected == (NoUnexpected:UnexpectedKind)
    assert reports.size == 43
    return true''' + original[after:link] + '''    if (!clean) messages.append("missing")
    return clean''' + original[stop:]
    reader = reader.replace(provider, provider + '\nusing "os/file/StandardError.cod" { with_stderr, send }')
    # Keep the full note_source call. Force another allocation in
    # D before the observer borrows the original name for delivery.
    discovery = root / "compiler/Discovery.cod"
    source = discovery.read_text(encoding="utf-8")
    source = source.replace("same, text_bytes }", "same, text_bytes, copy_span }")
    prior = source.index("    ptr prior:", source.index("func note_source("))
    imports = 'using "os/file/StandardError.cod" { with_stderr, send }\nusing "std:exceptions" IOException\n'
    observer = '''    const ref copy = copy_span(filename, 0:ByteOffset, filename.size) where [D -> S]
    assert package == (EXPECTED:Package)
    if (present) { assert state == (Reading:Availability) }
    else { assert state == (Absent:Availability) }
    try { with_stderr() { send(copy); send(filename) } }
    catch (failure:const IOException) {}
'''
    entry = "界/__main__.cod"
    directory = root / "source"
    library = root / "library"
    # A combining Rune continues e but cannot start a name. A digit
    # cannot start one either. The last token uses the digit predicate.
    suffix = "@e\u0301@9.2E-4".encode()
    for base, data in ((directory, b"p#\xff" + suffix + b"\0" + b"x" * 241 + b"\n\n"),
                       (library, b"b#\xc0" + suffix + " 界\r\n\n".encode())):
        (base / entry).parent.mkdir(parents=True)
        (base / entry).write_bytes(data)
    role = "ProjectFile:SourceRole, dest, sources"
    assert reader.count(role) == 1
    for selected, base in (("ProjectFile", directory), ("BundledFile", library)):
        observed = source[:prior] + observer.replace("EXPECTED", selected.removesuffix("File")) + source[prior:]
        discovery.write_text(observed.replace('using "bytes"', imports + 'using "bytes"'), encoding="utf-8")
        count = 1
        if selected == "BundledFile":
            count = 2
            second = """
    assert !reported_here()
    const ref first = read()
    assert reported_here()
    assert !dependency_failed()
    note_dependency_failure()
    assert dependency_failed()"""
            progress.write_text(provider_body.replace(install, install + second), encoding="utf-8")
        # Only the second probe changes the entry role.
        index = reader.replace("START", str((base / entry).read_bytes().index(b"\n") + 1))
        project.write_text(index.replace(role, role.replace("ProjectFile", selected)), encoding="utf-8")
        for name, tail in (("cod", []), ("cfe", ["output"])):
            width = 32 if name == "cod" else 64
            path.write_text(client.replace("new_tree(64)", f"new_tree({width})"), encoding="utf-8")
            program = build(root, None, ("bundled/os/file/StandardErrorPosix.c",
                                         "bundled/os/file/InputPosix.c"), "-O2",
                            f"compiler/{name}/__main__.cod")
            for src, lib in ((directory, library), (directory, missing), (missing, library)):
                chosen = src if base == directory else lib
                result = subprocess.run([program, src, entry, lib, *tail], capture_output=True, env={})
                if chosen == missing:
                    expect(result, 1, 2 * entry.encode() + b"missing")
                else:
                    expect(result, 23, 2 * entry.encode() + count * (base / entry).read_bytes())
            if selected == "ProjectFile":
                # "." is occupied by a directory. The checked failure
                # belongs to analyze even across parse_source's catch.
                expect(subprocess.run([program, directory, entry, ".", *tail], capture_output=True, env={}),
                       1, 2 * entry.encode() + b"error: cannot read project\n")
        print(selected, "load and typed request used the declared root")
