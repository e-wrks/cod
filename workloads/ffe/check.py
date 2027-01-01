"""Check reconstruction, replacement, syntax and delivery with the actual seed-built clients."""

from concurrent.futures import ThreadPoolExecutor
import fcntl
import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory

from build import ROOT, build


def invoke(command, path):
    return subprocess.run([command, path], capture_output=True, env={}, timeout=90)


def round_trip(command, path, source, expected=None, result=None):
    result = result or invoke(command, path)
    if result.returncode or result.stderr:
        raise AssertionError((source, result))
    if expected is not None:
        assert result.stdout == expected, (source, result.stdout, expected)
    assert all(len(line) <= 100 for line in result.stdout.decode().split("\n")), source
    with TemporaryDirectory() as directory:
        copy = Path(directory) / path.name
        copy.write_bytes(result.stdout)
        again = invoke(command, copy)
        assert (again.returncode, again.stdout, again.stderr) == (0, result.stdout, b""), source


def sums(command, path):
    def check(source, expected):
        path.write_text(source)
        round_trip(command, path, source, expected.encode())

    shipment = "export data Shipment"
    variants = ["Queued {}", "Dispatched { cartons:UInt64 }"]
    flat = shipment + " = " + " | ".join(variants)
    wrapped = shipment + "\n  = " + "\n  | ".join(variants) + "\n"
    check(flat.replace(" = ", " =\n"), wrapped)
    check(flat.replace(" | ", "\n| "), wrapped)
    check(flat.replace(" ", "   "), flat + "\n")
    check("data X = # first\n A{} # end\n | # second\n B{}",
          "data X\n  = # first\n    A {} # end\n  | # second\n    B {}\n")
    check('data X = A{}\n | """second""" B{}',
          'data X\n  = A {}\n  | """second"""\n    B {}\n')
    check("data X = A{\nx:UInt64,\n} | B{}\ndata Y=C{}|D{}",
          "data X\n  = A {\n        x:UInt64,\n    }\n  | B {}\ndata Y = C {} | D {}\n")
    head = "export data Maybe[(val | ref | ptr) T]"
    check(head + "= Nothing {}\n| Just { value:T };",
          head + "\n  = Nothing {}\n  | Just { value:T };\n")
    # Count the final close and semicolon. A late wrap must move the first marker.
    name = "界" * (100 - len("data X = A {} |  {};"))
    exact = "data X = A {} | " + name + " {};"
    check(exact, exact + "\n")
    check(exact.replace(name, name + "a"), "data X\n  = A {}\n  | " + name + "a {};\n")
    # Reduce all margins together. Preserve comment order and the whole identifier.
    for size, marker, start in [(96, "  ", "    "), (98, "", "  "), (100, "", "")]:
        name = "X" * size
        check("data X = # a\n A {} | " + name + " {}",
              "data X\n" + marker + "= # a\n" + start + "A {}\n" + marker + "|"
              + (" " if size < 100 else "\n") + name + "\n" + start + "{}\n")


def focused(command, probe, work):
    path = work / "input.cod"
    original = "pair(  7   ,   # 界\r\r\n\t 7 ) \t# end\r".encode()
    path.write_bytes(original)
    # No truncation. The CoD observer writes "next" after parsing and
    # checks both trees, their reconstructions and replacement revisions.
    with path.open("r+b") as output:
        subprocess.run([probe, path], stdout=output, check=True, env={})
    assert path.read_bytes() == b"next" + original[4:]
    path.write_bytes(original)
    round_trip(command, path, original, "pair(7, # 界\n    7) # end\n".encode())
    assert path.read_bytes() == original

    for source, expected in [
        ("", ""),
        ("call() # end\r", "call() # end\n"),
        ("#end\r\r\n", "#end\n"),
        ("# one\r# two\r\r\ncall()", "# one\r# two\ncall()\n"),
        ("  # first\r\n\t# last", "# first\n# last\n"),
        ('val s   <-  "#7"  # 界', 'val s <- "#7" # 界\n'),
        ('val s <- """a\r\n# 界"""', 'val s <- """a\r\n# 界"""\n'),
        ("unit( k , ) ( )", "unit(k,)()\n"),
        ("visit() { {{ work() }} }", "visit() { {{ work() }} }\n"),
        ("visit() {{{ work() }}}", "visit() {{{ work() }}}\n"),
        ("visit() (v) => { work(v) }", "visit() (v) => { work(v) }\n"),
        ("val x <- (v:UInt64)", "val x <- (v:UInt64)\n"),
        ("apply((x:UInt64) => { x })", "apply((x:UInt64) => { x })\n"),
        ("read_fee()(x:UInt64) => { x }", "read_fee() (x:UInt64) => { x }\n"),
        ("val a <- -7; val b <- - 7", "val a <- -7; val b <- - 7\n"),
        ("export ([]<-);", "export ([]<-);\n"),
        ("x" * 95 + "() {{ work() }}", "x" * 95 + "() {{\n        work() }}\n"),
        ("x" * 96 + "() {{ work() }}", "x" * 96 + "()\n{{ work() }}\n"),
        ("#" + "界" * 99, "#" + "界" * 99 + "\n"),
    ]:
        path.write_text(source)
        round_trip(command, path, source, expected.encode())
    sums(command, path)
    header = "func rate(n:UInt64) -> UInt64 of { "
    for body in [
        "(0:UInt64) => read_fee(); (x:UInt64) => { x + 1:UInt64 }",
        "(_) => { read_fee() (x:UInt64) => { x + 1:UInt64 } }",
        "(0:UInt64) => { read_fee() } (x:UInt64) => { x }",
        "(_) => finish(apply(n) (v) => { v + 1:UInt64 })",
    ]:
        source = header + body + " }"
        path.write_text(source)
        round_trip(command, path, source, (source + "\n").encode())

    missing = header + "(0:UInt64) => read_fee() (x:UInt64) => { x + 1:UInt64 }"
    boundary = b"semicolon before the next method or braces around the callback-bearing body"
    for source, message in [
        (missing + " }", boundary),
        (missing + "; }", boundary),
        (header + "(_) => apply(n) (v) => { v }; }", boundary),
        ("read_fee() (x:) => { x }", b"1:15: error"),
        (header + "(x:) => { x } }", b'expected label "parameter type"'),
        ("call()\nmore(", b"unexpected end of input"),
        ("val a <- ;\nval b <- ;", b"2:10: error"),
        ("#" + "界" * 100, b"1:1: cannot fit"),
        ('val x <- "' + "a" * 99 + '"', b"1:10: cannot fit"),
    ]:
        path.write_text(source)
        result = invoke(command, path)
        assert result.returncode == 1 and not result.stdout and message in result.stderr, result

    path.write_bytes(b"call() # broken \xff")
    result = invoke(command, path)
    assert result.returncode == 1 and not result.stdout and b"malformed UTF-8" in result.stderr

    # A nonblocking empty pipe can take a positive prefix, but not all the bytes.
    # The prefix must neither be retried nor reported as a successful document.
    reader, writer = os.pipe()
    with os.fdopen(reader, "rb") as incoming:
        with os.fdopen(writer, "wb") as outgoing:
            capacity = fcntl.fcntl(writer, fcntl.F_SETPIPE_SZ, 4096)
            os.set_blocking(writer, False)
            data = b"# begin\n" + b"# one line\n" * (capacity // 10 + 10)
            path.write_bytes(data)
            result = subprocess.run([command, path], stdout=outgoing, stderr=subprocess.PIPE, env={})
        assert result.returncode == 74 and result.stderr == b"ffe: I/O failure\n", result
        assert incoming.read() == data[:capacity]
    print("revision, reconstruction, syntax, width and short write passed")


def corpus(command):
    def check(path):
        result = invoke(command, path)
        if result.returncode == 1 and b": cannot fit spelling in 100 columns" in result.stderr:
            assert not result.stdout
            return path.relative_to(ROOT), result.stderr.decode().strip()
        round_trip(command, path, path.relative_to(ROOT), result=result)
        return None

    paths = sorted(p for name in ("compiler", "bundled", "ffe") for p in (ROOT / name).rglob("*.cod"))
    with ThreadPoolExecutor(max_workers=4) as pool:
        refused = [result for result in pool.map(check, paths) if result]
    for path, reason in refused:
        print(f"{path}:{reason}")
    print(f"{len(paths) - len(refused)} of {len(paths)} files reparsed and formatted identically")


if __name__ == "__main__":
    seed = Path(sys.argv[1]).resolve()
    with TemporaryDirectory() as directory:
        work = Path(directory)
        command = build(seed, work / "command")
        probe = build(seed, work / "probe", "workloads/ffe/__main__.cod")
        focused(command, probe, work)
        if "--corpus" in sys.argv[2:]:
            corpus(command)
