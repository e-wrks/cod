"""Translate CoD, compile the emitted program, observe process results."""

from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

from units import link


ROOT = Path(__file__).resolve().parent.parent
EXE = Path(sys.argv[1]).resolve(strict=True)


def translate(root, source, error=None, entry="__main__.cod"):
    if source is not None:
        (root / entry).write_bytes(source)
    tree = root / "generated"
    if tree.exists():
        shutil.rmtree(tree)
    result = subprocess.run([EXE, "cpp", root, entry, tree], env={}, capture_output=True)
    if error:
        if not result.returncode or result.stdout or tree.exists() or error not in result.stderr:
            raise SystemExit(result)
        return
    if result.returncode or result.stderr or result.stdout or not tree.is_dir():
        raise SystemExit(result)
    return tree


def check(root, source, cases, entry="__main__.cod"):
    tree = translate(root, source, entry=entry)
    program = root / "program"
    for level in ("-O0", "-O2"):
        link(tree, program, ["-Wall", "-Wextra", "-Werror", level])
        for args, status in cases:
            run = subprocess.run([program, *args], env={}, capture_output=True)
            if run.returncode != status or run.stdout or run.stderr:
                raise SystemExit(f"{level} expected {status}, got {run}")


with tempfile.TemporaryDirectory() as work:
    root = Path(work)
    (root / "bundled").symlink_to(ROOT / "bundled")
    operand = (ROOT / "workloads/projects/types/RequireOperand.cod").read_bytes()
    check(root, operand, [([], 64), ([""], 0), (["a", "b"], 0)])

    # The dependency initializes first. Both routes to stop and arguments
    # preserve the original declarations, even beside a local proc exit.
    (root / "Operand.cod").write_bytes(
        b'export from "os" { argv as arguments, exit as stop };\n' + operand)
    use = (b'using "./Operand.cod" { arguments, stop }\n'
           b'using "os/__modu__.cod" { argv as arguments, exit as stop }\n'
           b'using "cod/operators" (==)\n')
    check(root, use + b'proc exit() -> void {}\nexit()\n'
          b'if (arguments.size == 5) { stop(42) }\nstop(19)\n',
          [([], 64), ([""], 19), (["a", "b", "", "d"], 42)])

    translate(root, b'proc exit() -> void {}\nexit(42)', b'unsupported invocation')
    translate(root, b'using "os" exit\nexit(2147483648)', b'literal out of range')
    translate(root, operand.replace(b'(>), ', b''), b'unknown or unsupported name')
    translate(root, operand + b'unknown()', b'unknown or unsupported name')

    # The imported proc keeps its own inner and both branches need code.
    provider = root / "Provider.cod"
    header = (b'using "os" exit\n'
              b'proc unused() -> void { val note <- """}])""" } # }\r\n'
              b'export proc outer() -> void { inner() }\n')
    provider.write_bytes(header + b'proc inner() -> void { exit(37) }\n')
    client = (b'using "./Provider.cod" outer as invoke\n'
              b'using "cod/operators" (==)\nusing "os" { argv, exit }\n'
              b'proc inner() -> void { exit(23) }\n'
              b'if (argv.size == 2) { invoke() }\ninner()\n')
    check(root, client, [([], 23), ([""], 37)])
    provider.write_bytes(header + b'proc inner() -> void { val message <- "pending" }\n')
    translate(root, client, b'Provider.cod: Site (ByteOffset 136) (ByteOffset 143)')

    # A separate mark publishes the completed family in either order.
    imported = b'using "./Provider.cod" worker as act\nact()'
    worker = b'proc worker() -> void { exit(31) }\n'
    mark = b'export worker\n'
    for body in (mark + worker, worker + mark):
        provider.write_bytes(b'using "os" exit\n' + body)
        check(root, imported, [([], 31)])
    provider.write_bytes(b'using "os" exit\nexport ' + worker
                         + b'proc worker(n:UInt64) -> void {}\n')
    check(root, imported, [([], 31)])
    provider.write_bytes(b'using "os" exit\nexport ' + worker
                         + b'proc worker(flag:UInt32) -> void {}\n')
    translate(root, imported, b"unsupported invocation")
print("launch and process exit passed")


# The adapter and the base call the same family in their own scopes.
# A common owner makes the added overload more specific in the adapter.
with tempfile.TemporaryDirectory() as work:
    root = Path(work)
    (root / "bundled").symlink_to(ROOT / "bundled")
    (root / "Base.cod").write_text('''export func price(x:const String in X, y:const String in Y)
    -> Int32 ∀[const owner X, const owner Y] { return 11 }
export func direct() -> Int32 { return price("a", "b") }
''')
    (root / "Adapter.cod").write_text('''import "./Base.cod" price as quote
export func quote(x:const String in S, y:const String in S)
    -> Int32 ∀[const owner S] { return 29 }
export func policy() -> Int32 { return quote("c", "d") }
''')
    relay = root / "Relay.cod"
    relay.write_text('export from "./Adapter.cod" { quote, policy }\n')
    imports = [b'using "./Base.cod" { price, direct }\n',
               b'using "./Relay.cod" { quote, policy }\n']
    for order in (imports, imports[::-1]):
        client = b"".join(order) + b'''using "os" { argv, exit }
using "cod/operators" (==)
if (argv.size == 1) { exit(direct()) }
if (argv.size == 2) { exit(policy()) }
if (argv.size == 3) { exit(price("x", "y")) }
exit(quote("x", "y"))
'''
        check(root, client, [([], 11), ([""], 29), (["", ""], 29), (["", "", ""], 29)])
    relay.write_text('export from "./Adapter.cod" policy\n')
    translate(root, client, b"unavailable selection")
print("independent defining calls, both alias orders and withdrawal passed")


# A call in an imported body can select a different method even though
# the helper's own signature and source have not changed.
with tempfile.TemporaryDirectory() as work:
    root = Path(work)
    (root / "bundled").symlink_to(ROOT / "bundled")
    (root / "Base.cod").write_text('''export func price(x:const String in X, y:const String in Y)
    -> Int32 ∀[const owner X, const owner Y] { return 11 }
export func direct(s:const String in T) -> Int32 ∀[const owner T] { return price(s,s) }
func hidden() -> Int32 { return 37 }
export func private_cost() -> Int32 { return hidden() }
''')
    adapter = root / "Adapter.cod"
    extra = '''export func quote(x:const String in S, y:const String in S)
    -> Int32 ∀[const owner S] { return 29 }
func hidden() -> Int32 { return 49 }
export func check_private() -> Int32 { return private_cost() }
export func policy() -> Int32 { return invoke("z") }
'''
    client = b'''using "./Base.cod" direct as original
using "./Adapter.cod" { policy, check_private }
using "os" { argv, exit }
using "cod/operators" (==)
if (argv.size == 1) exit(original("z"))
if (argv.size == 2) exit(policy())
exit(check_private())
'''
    def compare(requests, status, extension=""):
        adapter.write_text(requests + '\nimport "./Base.cod" private_cost\n' + extra + extension)
        check(root, client, [([], 11), ([""], status), (["", ""], 37)])

    compare('import "./Base.cod" { price as quote, direct as invoke }', 29)
    compare('import "./Base.cod" price as quote\nusing "./Base.cod" direct as invoke', 11)
    compare('import "./Base.cod" direct as invoke', 11,
            'func price(x:const String in S, y:const String in S) -> Int32 ∀[const owner S] { return 53 }\n')
    # Only middle is named in the adapter. Its earlier dependency was
    # fixed by using or kept adaptable by import in the intermediate file.
    for mode, status in (("using", 11), ("import", 29)):
        (root / "Middle.cod").write_text(mode + ''' "./Base.cod" direct
export func middle(s:const String in T) -> Int32 ∀[const owner T] { return direct(s) }
''')
        compare('import "./Middle.cod" middle as invoke\nimport "./Base.cod" price as quote', status)

    compare('export import "./Base.cod" { direct as invoke, price as quote }', 29,
            'export func invoke(n:UInt64) -> Int32 { return 43 }\n')
    (root / "Relay.cod").write_text('export from "./Adapter.cod" invoke as again\n')
    check(root, b'''using "./Relay.cod" again
using "os" { argv, exit }
using "cod/operators" (==)
if (argv.size == 1) exit(again("z"))
exit(again(0))
''', [([], 29), ([""], 43)])
    translate(root, client + b'hidden()', b'unknown or unsupported name')

    def unavailable(file, code, spelling):
        start = code.rindex(spelling + b'("z")')
        end = start + len(spelling)
        return (f"{file}: Site (ByteOffset {start}) (ByteOffset {end}): "
                "unsupported combination of method interpretations").encode()

    # Two interpretations of one free method in the same local scope
    # are outside this subset. An unused pair must not reject the build.
    original = 'using "./Base.cod" direct as old\n'
    adapted = 'import "./Base.cod" { direct as chosen, price as quote }\n'
    for order in (original + adapted, adapted + original):
        source = order + """export func quote(x:const String in S, y:const String in S)
    -> Int32 ∀[const owner S] { return 29 }
export func fixed() -> Int32 { return old("z") }
export func changed() -> Int32 { return chosen("z") }
export func independent() -> Int32 { return 13 }
export chosen
"""
        adapter.write_text(source)
        for method, use in ((b"fixed", b"old"), (b"changed", b"chosen")):
            program = b'using "./Adapter.cod" ' + method + b'\nusing "os" exit\nexit(' + method + b'())'
            translate(root, program, unavailable("Adapter.cod", source.encode(), use))
        relay = b'using "./Adapter.cod" chosen as forwarded\nusing "os" exit\nexit(forwarded("z"))'
        translate(root, relay, unavailable("__main__.cod", relay, b"forwarded"))
    check(root, b'using "./Adapter.cod" independent\nusing "os" exit\nexit(independent())',
          [([], 13)])
    for header, value, call, why in (
            ("(x:Int32) -> Int32", "7", b"f(1)", b"unsupported invocation"),
            ("() -> Float64", "7.0", b"f()", b"unsupported selected result"),
            ("() -> Rune", '"z":Rune', b"f()", b"expected an Int32 status")):
        adapter.write_text('export func f' + header + ' { return ' + value + ' }\n')
        translate(root, b'import "./Adapter.cod" f\nusing "os" exit\nexit(' + call + b')', why)
print("imported helper, fixed dependencies and partial signatures passed")


def replace_body(command, name, statements):
    # These production declarations close at the left margin.
    start = command.index("{", command.index(f"proc {name}(")) + 1
    end = command.index("\n}", start)
    return command[:start] + "\n" + statements + command[end:]


# Keep the real command trees, selections and signatures. Only the three
# bodies change. This distinguishes the entry call from a compiler build.
with tempfile.TemporaryDirectory() as work:
    root = Path(work)
    (root / "bundled").symlink_to(ROOT / "bundled")
    shutil.copytree(ROOT / "compiler", root / "compiler")
    path = root / "compiler/Command.cod"
    command = path.read_text(encoding="utf-8")
    lengths = """
    if (utf8_size(root) == 1) {
        if (utf8_size(entry) == 3) {
            if (utf8_size(bundled) == 4) { return 17 }
        }
    }
    return 18"""
    command = replace_body(command, "run", lengths)
    command = replace_body(command, "save", "    if (utf8_size(output) == 0) return 22\n" + lengths)
    original_usage = command
    command = replace_body(command, "usage", """
    if (utf8_size(form) == 29) return 41
    if (utf8_size(form) == 22) return 42
    return 43""")
    path.write_text(command, encoding="utf-8")
    args = ["a", "界", "🙌"]
    check(root, None, [([], 41), (args, 41), (args + [""], 22),
                       (args + ["file"], 17), (args[::-1] + ["file"], 18)],
          "compiler/cfe/__main__.cod")
    check(root, None, [([], 42), (args, 17), (args[::-1], 18),
                       (args + [""], 42)], "compiler/cod/__main__.cod")
    print("entry calls with edited provider bodies passed")

    # Exercise the actual usage and both append declarations. A temporary
    # report can observe the size before delivery is implemented.
    command = replace_body(original_usage, "report", """
    if (utf8_size(text) == 37) return 51
    if (utf8_size(text) == 30) return 52
    if (utf8_size(text) == 11) return 53
    return 54""")
    path.write_text(command, encoding="utf-8")
    check(root, None, [([], 51)], "compiler/cfe/__main__.cod")
    check(root, None, [([], 52)], "compiler/cod/__main__.cod")
    mutation = 'message.append(message)\n    message.append("after copy")\n    return report(text)'
    changed = command.replace("return report(text)", mutation, 1)
    if changed == command:
        raise SystemExit("missing usage snapshot consumer")
    path.write_text(changed, encoding="utf-8")
    check(root, 'using "compiler/Command.cod" usage\nusing "os" exit\nexit(usage("界"))'.encode(),
          [([], 53)])
    print("usage and immutable snapshot with temporary report passed")

    # Use the real producer in its own scope. Both inputs below require
    # exactly four bytes despite their different scalar counts.
    producer = '''using "compiler/Spelling.cod" text_bytes
using "bytes" { ByteOffset, ByteLength }
using "os/file/Storage.cod" FileBytes
using "cod/operators" (==)
using "os" { argv, exit }
proc inspect(data:const FileBytes in D) -> Int32 ∀[const owner D] {
    if (data.size == 0) return 10
    if (data.size == 4) {
        if (data[0:ByteOffset] == 97) {
            if (data[1:ByteOffset] == 231) {
                if (data[2:ByteOffset] == 149) {
                    if (data[3:ByteOffset] == 140) return 11
                }
            }
        }
        if (data[0:ByteOffset] == 240) {
            if (data[1:ByteOffset] == 159) {
                if (data[2:ByteOffset] == 153) {
                    if (data[3:ByteOffset] == 140) return 12
                }
            }
        }
    }
    return 13
}
proc copy(text:const String in T) -> Int32 ∀[const owner T] {
    const ref bytes = text_bytes(text) where [here -> W]
    return inspect(bytes)
}
exit(copy(argv[1]))
'''.encode()
    check(root, producer, [([""], 10), (["a界"], 11), (["🙌"], 12), (["abcd"], 13)])
    translate(root, producer.replace(b"0:ByteOffset", b"0:ByteLength"), b"wrong index type")
    translate(root, producer.replace(b"here -> W", b"here -> T"), b"unsupported owner label")
    # The two arrays share a backing. Filling the index can move the
    # bytes counted by source_lines before index_lines reads them again.
    line_index = """using "compiler/SourcePosition.cod" { source_lines, SourceLines }
using "compiler/Spelling.cod" text_bytes
using "bytes" ByteOffset
using "cod/operators" (==)
using "os" { argv, exit }
proc inspect(lines:const SourceLines in D) -> Int32 ∀[const owner D] {
    assert lines[0] == 0
    if (lines.size == 1) return 11
    if (lines.size == 3) {
        assert lines[1] == 5
        assert lines[2] == 6
        return 12
    }
    assert lines[1] == 257
    return 13
}
proc copy(text:const String in T) -> Int32 ∀[const owner T] {
    const ref source = text_bytes(text) where [here -> W]
    const ref index = source_lines(source) where [here -> B]
    return inspect(index)
}
exit(copy(argv[1]))
""".encode()
    check(root, line_index, [([""], 11), (["no newline"], 11),
                             (["界\r\n\n"], 12), (["x" * 256 + "\n"], 13)])
    translate(root, line_index.replace(b"lines[1]", b"lines[1:ByteOffset]"), b"wrong index type")
    translate(root, line_index.replace(b"here -> B", b"here -> S"), b"unsupported owner label")
    position = root / "compiler/SourcePosition.cod"
    before = position.read_bytes()
    wrong = before.replace(b"lines[0] <- 0:ByteOffset", b"lines[0] <- 0:ByteLength")
    assert wrong != before
    position.write_bytes(wrong)
    translate(root, line_index, b"wrong stored element type")
print("placed bytes, readonly FileBytes and source line starts passed")

# Exercise the real lookup comparison on two copies in the same backing.
with tempfile.TemporaryDirectory() as work:
    root = Path(work)
    shutil.copytree(ROOT / "bundled", root / "bundled")
    (root / "compiler").symlink_to(ROOT / "compiler")
    compare = '''using "compiler/Spelling.cod" { text_bytes, same, matches }
using "bytes" ByteOffset
using "os" { argv, exit }
proc compare() -> Int32 {
    const ref a = text_bytes(argv[1]) where [here -> W]
    const ref b = text_bytes(argv[2]) where [here -> W]
    if (same(a, b)) return 31
    if (matches(a, b, 2:ByteOffset, 6:ByteOffset)) return 32
    return 33
}
exit(compare())
'''.encode()
    check(root, compare, [(["", ""], 31), (["a界", "a界"], 31),
                          (["a界", "00a界!"], 32), (["a界", "00a畍!"], 33),
                          (["x", "xx"], 33), (["path1", "path2"], 33)])
    # A synthesized size would incorrectly keep returning 31.
    storage = root / "bundled/bytes/Storage.cod"
    original = storage.read_bytes()
    altered = original.replace(b"return byte_distance(0:ByteOffset, self.size)", b"return 0:ByteLength")
    if original == altered:
        raise SystemExit("missing length accessor")
    storage.write_bytes(altered)
    check(root, compare, [(["path", "path"], 33)])
print("path comparison, nonzero byte span and changed accessor passed")

# Visit the same logical path in two packages, then put a different
# same-length path at the head. A read must update the existing node.
with tempfile.TemporaryDirectory() as work:
    root = Path(work)
    (root / "bundled").symlink_to(ROOT / "bundled")
    shutil.copytree(ROOT / "compiler", root / "compiler")
    discovery = root / "compiler/Discovery.cod"
    observer = '''
func has_state(sources:Sources in D, name:const String in T, package:Package, expected:Availability)
    -> bool ∀[const owner D, const owner T] {
    const ref path = text_bytes(name) where [here -> W]
    ptr selected:Publication in D = find(sources, path, package)
    case selected of {
        null -> { return false }
        ref item:Publication in D -> { return item.state == expected }
    }
}

export proc observe(sources:Sources in D, a:const String in A, b:const String in B)
    -> Int32 ∀[owner D, const owner A, const owner B] {
    note_source(sources, a, ProbeProject:Demand, true)
    note_source(sources, a, ProbeBundled:Demand, true)
    note_source(sources, b, ProbeProject:Demand, true)
    note_source(sources, a, ReadProject:Demand, true)
    note_source(sources, a, ReadBundled:Demand, false)
    if (!has_state(sources, a, Project:Package, Reading:Availability)) return 1
    if (!has_state(sources, a, Bundled:Package, Absent:Availability)) return 2
    if (!has_state(sources, b, Project:Package, Present:Availability)) return 3
    return 34
}
'''.encode()
    source = discovery.read_bytes() + observer
    discovery.write_bytes(source)
    program = '''using "compiler/Discovery.cod" { Sources, observe }
using "compiler/Revision.cod" { new_tree, SyntaxTree, Document }
using "os" { argv, exit }
proc placed(dest:Document in N) -> Int32 ∀[owner N] {
    const ref sources = make Sources in N { first = null }
    return observe(sources, argv[1], argv[2])
}
proc test() -> Int32 {
    own region tree:SyntaxTree <- new_tree(WIDTH)
    return placed(tree.root)
}
exit(test())
'''.encode()
    for width in (b"32", b"64"):
        entry = program.replace(b"WIDTH", width)
        check(root, entry, [(["patha", "pathb"], 34), (["a界", "a畍"], 34)])
    # A writable target reached through the cursor carries no allocation
    # authority for D in find.
    prefix = b"ptr cursor:Publication in D = sources.first"
    if source.count(prefix) != 1:
        raise SystemExit("missing publication cursor")
    discovery.write_bytes(source.replace(prefix, b"const ref added = make Sources in D { first = null }\n    " + prefix))
    translate(root, entry, b"expected an allocation owner")
print("publication lookup, update and borrowed owner passed")

# This client selects neither embedded type names nor the session type.
with tempfile.TemporaryDirectory() as work:
    root = Path(work)
    (root / "bundled").symlink_to(ROOT / "bundled")
    (root / "Reader.cod").write_text(
        'export from "pcl" { ParseRun as Run, fresh_run, ParseOutcome, UnexpectedKind }\n',
        encoding="utf-8")
    fresh = b'''using "Reader.cod" { Run, fresh_run, ParseOutcome, UnexpectedKind }
using "cod/operators" (==)
using "os" exit
data Hints { count:UInt64 }
proc test() -> Int32 {
    own region run:Run <- fresh_run(WIDTH)
    assert run.session.state.visible == 0
    assert run.session.hints.offset == 0
    assert run.session.error.expected == 0
    assert run.issue.unexpected == (NoUnexpected:UnexpectedKind)
    if (run.session.outcome == (EmptySuccess:ParseOutcome)) return 41
    return 42
}
exit(test())
'''
    for width in (b"32", b"64"):
        check(root, fresh.replace(b"WIDTH", width), [([], 41)])
print("bundled parser roots and inline fields through a narrow selection passed")
