"""Observe a completed target independently of the generating process."""
from pathlib import Path
import re
from subprocess import check_output, run
from tempfile import TemporaryDirectory

from check import ROOT, STORAGE, POSITIONAL, SWAP
from workloads.booter.lookup.check import edit, expected, SAMPLE, run as execute

CALLER = Path(__file__).with_name("Caller.c")
STRICT = ["-std=c11", "-Wall", "-Wextra", "-Werror"]


def signature(ir):
    decl = re.search(r"\{ i64, i64 \} @locate\(([^)]*)\)", ir)
    target = re.search(r'^target triple = "(x86_64-.*linux-.*)"', ir, re.M)
    if not decl or not target or [p.split()[0] for p in decl[1].split(",")] != [
            "ptr", "i64", "ptr", "i64", "i64"]:
        raise ValueError("unexpected private lookup boundary")
    return target[1]


def request(fixture, offsets):
    data, encoded = fixture
    return encoded + data + b"".join(b"%d\n" % i for i in offsets)


def check_positions(binary, project, fixtures, shift):
    for fixture in fixtures:
        data, _ = fixture
        result = execute([binary], project, data=request(fixture, range(len(data) + 1)))
        oracle = b"".join(b" ".join(line.split()[:2]) + b"\n"
                          for line in expected(data, shift).splitlines())
        if result != oracle:
            raise SystemExit(f"wrong LLVM line or column for {data[:20]!r}")


def compare(project, host, fixtures, tools):
    clang = tools / "clang"
    abi = signature(check_output([clang, *STRICT, "-S", "-emit-llvm", CALLER, "-o", "-"], text=True))
    command = [host, "--bitcode"]
    original = (ROOT / STORAGE).read_text()
    mixed = edit(original, POSITIONAL, SWAP)
    storage = project / STORAGE

    sample = next(item for item in fixtures if item[0] == SAMPLE)
    if sample[1] != b"18 3\n0\n7\n18\n":
        raise SystemExit("unexpected reader index")
    positions = sum(len(data) + 1 for data, _ in fixtures)

    def trial(name, source, *, shift=0, inverted=False, strict=False, bad_index=None):
        storage.write_text(source)
        unit = execute(command, project)
        with TemporaryDirectory() as directory:
            module = Path(directory) / "target.bc"
            module.write_bytes(unit)
            ir = check_output([tools / "llvm-dis", module, "-o", "-"], text=True)
            if signature(ir) != abi:
                raise ValueError("target mismatch")
            for level in ("-O0", "-O2"):
                binary = module.with_suffix("." + level[1:])
                run([clang, *STRICT, level, CALLER, module, "-o", binary], check=True)
                # The source assertion runs even on a path with a bad index.
                execute([binary], project, data=request(sample, [19]), status=86)
                if bad_index is not None:
                    error = execute([binary], project, data=request(sample, [bad_index]), status=87)
                    if error != b"index 3 count 3\n":
                        raise SystemExit("wrong index or logical bound")
                elif inverted:
                    execute([binary], project, data=request(sample, [9]), status=86)
                    if execute([binary], project, data=request(sample, [7])) != b"2 1\n":
                        raise SystemExit("equal offsets should pass")
                elif strict:
                    if execute([binary], project, data=request(sample, [7, 9, 18])) != b"1 8\n2 3\n2 12\n":
                        raise SystemExit("strict comparison lost the edited line boundary")
                else:
                    check_positions(binary, project, fixtures, shift)
        coverage = "focused" if bad_index or inverted or strict else f"{positions} positions"
        print("LLVM target", name, len(unit), "bytes, -O0/-O2", coverage)
        return unit

    trial("original", original)
    normal = trial("mixed", mixed)
    trial("strict", edit(mixed, "lines[middle] <= offset", "lines[middle] < offset"), strict=True)
    trial("high", edit(mixed, "lines[middle]", "lines[high]"), bad_index=9)
    trial("last load", edit(mixed, "lines[low]", "lines[high]"), bad_index=18)
    for order in ("lines[low] -> line_start, offset -> offset, low -> line_index",
                  "offset -> offset, low -> line_index, lines[low] -> line_start"):
        trial("cycle", edit(mixed, SWAP, order))
    trial("reversed receipt", edit(mixed, "val line <-, val byte_column <-", "val byte_column <-, val line <-"))
    altered = edit(mixed, "+ 1 -> byte_column", "+ 2 -> byte_column")
    if trial("column plus two", altered, shift=1) == normal:
        raise SystemExit("body change did not reach bitcode")
    wrong = edit(mixed, SWAP, "low, offset -> line_start, lines[low] -> offset")
    trial("failed assertion or equal inputs", wrong, inverted=True)

    for change, status in [
        (edit(mixed, "offset -> offset", "offset -> missing"), 2),
        (edit(mixed, "offset -> offset", "low -> offset"), 4),
        (edit(mixed, "+ 1 -> byte_column", "/ 3 -> byte_column"), 4),
        (edit(mixed, "result.line <- line", "result.line <- missing"), 4),
    ]:
        storage.write_text(change)
        execute(command, project, status=status)
    storage.write_text(mixed)
    dependency = project / "bundled/bytes/Storage.cod"
    saved = dependency.read_text()
    strict = edit(saved, "assert first <= past", "assert first > past")
    dependency.write_text(strict)
    execute(command, project, status=1)
    dependency.write_text(edit(strict, 'using "cod/operators" (<=)', 'using "cod/operators" { (<=), (>) }'))
    execute(command, project, status=4)
    dependency.write_text(edit(saved, "assert first <= past", "assert past <= first"))
    trial("changed predicate", mixed, inverted=True)
    dependency.write_text(saved)
    if execute(command, project) != normal:
        raise SystemExit("repair changed bitcode")
    if Path("/dev/full").exists():
        with open("/dev/full", "wb") as sink:
            if run(command, cwd=project, stdout=sink).returncode != 74:
                raise SystemExit("failed bitcode publication")
