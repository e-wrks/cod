"""Observe a completed target independently of the generating process."""
from pathlib import Path
import re
from subprocess import check_output, run
from tempfile import TemporaryDirectory

from check import ROOT, STORAGE, POSITIONAL, SWAP
from workloads.booter.lookup.check import edit, run as execute

CALLER = Path(__file__).with_name("Caller.c")
STRICT = ["-std=c11", "-Wall", "-Wextra", "-Werror"]


def signature(ir):
    decl = re.search(r"\{ i64, i64 \} @locate\(([^)]*)\)", ir)
    target = re.search(r'^target triple = "(x86_64-.*linux-.*)"', ir, re.M)
    if not decl or not target or [p.split()[0] for p in decl[1].split(",")] != [
            "ptr", "i64", "i64", "i64"]:
        raise ValueError("unexpected private lookup boundary")
    return target[1]


def compare(project, host, tools):
    clang = tools / "clang"
    abi = signature(check_output([clang, *STRICT, "-S", "-emit-llvm", CALLER, "-o", "-"], text=True))
    command = [host, "--bitcode"]
    original = (ROOT / STORAGE).read_text()
    mixed = edit(original, POSITIONAL, SWAP)
    storage = project / STORAGE

    def trial(name, source, *, shift=0, inverted=False):
        storage.write_text(source)
        unit = execute(command, project)
        with TemporaryDirectory() as directory:
            module = Path(directory) / "target.bc"
            module.write_bytes(unit)
            ir = check_output([tools / "llvm-dis", module, "-o", "-"], text=True)
            if signature(ir) != abi:
                raise ValueError("target mismatch")
            for level in ("-O0", "-O2"):
                binary = module.with_suffix("."+level[1:])
                run([clang, *STRICT, level, CALLER, module, "-o", binary], check=True)
                # Independent predecessors and columns for b"abcdef\\nabc".
                for low, offset, line, column in [(0, 0, 1, 1), (1, 7, 2, 1), (1, 9, 2, 3), (1, 10, 2, 4)]:
                    data = f"{low} {offset}\n".encode()
                    if inverted and column != 1:
                        execute([binary], project, data=data, status=86)
                    else:
                        result = execute([binary], project, data=data)
                        if result != f"{line} {column + shift}\n".encode():
                            raise SystemExit((name, level, low, offset, result))
        print("LLVM target", name, len(unit), "bytes, -O0/-O2")
        return unit

    normal = trial("mixed", mixed)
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
        (edit(mixed, "+ 1 -> byte_column", "/ 2 -> byte_column"), 4),
        (edit(mixed, "result.line <- line", "result.line <- missing"), 4),
    ]:
        storage.write_text(change)
        execute(command, project, status=status)
    storage.write_text(mixed)
    dependency = project / "bundled/bytes/Storage.cod"
    saved = dependency.read_text()
    strict = edit(saved, "assert first <= past", "assert first < past")
    dependency.write_text(strict)
    execute(command, project, status=1)
    dependency.write_text(edit(strict, 'using "cod/operators" (<=)', 'using "cod/operators" { (<=), (<) }'))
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
