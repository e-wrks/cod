"""Observe a completed target independently of the generating process."""
from pathlib import Path
import re
from subprocess import check_output, run
from tempfile import TemporaryDirectory

from check import ROOT, STORAGE, POSITIONAL, SWAP
from workloads.booter.lookup.check import edit, expected, SAMPLE, LOCATION, variants, run as execute

CALLER = Path(__file__).with_name("Caller.c")
STRICT = ["-std=c11", "-Wall", "-Wextra", "-Werror"]


def signature(ir):
    decl = re.search(r"void @locate\(([^)]*)\)", ir)
    target = re.search(r'^target triple = "(x86_64-.*linux-.*)"', ir, re.M)
    if not decl or not target or [p.split()[0] for p in decl[1].split(",")] != [
            "ptr", "i64", "ptr", "i64", "i64", "i64", "ptr", "ptr"]:
        raise ValueError("unexpected private lookup boundary")
    return target[1]


def request(fixture, spans):
    data, encoded = fixture
    return encoded + data + b"".join(b"%d %d\n" % pair for pair in spans)


def check_spans(binary, project, fixtures, shift):
    for fixture in fixtures:
        data, _ = fixture
        spans = [(i, i + 1) for i in range(len(data))] + [(len(data), len(data))]
        result = execute([binary], project, data=request(fixture, spans))
        if result != expected(data, shift):
            raise SystemExit(f"wrong LLVM start or finish for {data[:20]!r}")


def check_effects(binary, project, sample, *, inverted, strict, bad_index, shift, redirected):
    untouched = b"101 102 201 202\n"

    def observe(span, want, status=0, alias=False):
        args = [binary, "--alias"] if alias else [binary]
        result = execute(args, project, data=request(sample, [span]), status=status)
        if result != want:
            raise SystemExit(f"{args} {span} observed {result!r}, expected {want!r}")

    # The two checks in locate_span must precede even the first write.
    observe((9, 7), untouched, 86)
    observe((7, 19), untouched, 86)
    if bad_index is not None:
        observe((bad_index, bad_index), b"index 3 count 3\n" + untouched, 87)
    elif inverted:
        observe((9, 9), untouched, 86)
        observe((7, 7), b"2 1 2 1\n")
        for alias in (False, True):
            observe((7, 9), b"2 1 201 202\n", 86, alias)
    elif strict:
        observe((7, 9), b"1 8 2 3\n")
        observe((18, 18), b"2 12 2 12\n")
    elif redirected:
        observe((7, 9), b"2 3 201 202\n")
    else:
        observe((7, 9), b"2 %d 2 %d\n" % (1 + shift, 3 + shift))
        observe((7, 9), b"2 %d 201 202\n" % (3 + shift), alias=True)
        observe((18, 18), b"3 %d 201 202\n" % (1 + shift), alias=True)


def compare(project, host, fixtures, other, tools):
    clang = tools / "clang"
    abi = signature(check_output([clang, *STRICT, "-S", "-emit-llvm", CALLER, "-o", "-"], text=True))
    command = [host, "--bitcode"]
    original = (ROOT / STORAGE).read_text()
    mixed = edit(original, POSITIONAL, SWAP)
    storage = project / STORAGE

    sample = next(item for item in fixtures if item[0] == SAMPLE)
    if sample[1] != b"18 3\n0\n7\n18\n":
        raise SystemExit("unexpected reader index")
    if other[1] != b"18 3\n0\n10\n18\n":
        raise SystemExit("wrong starts in the second revision")
    spans = sum(len(data) + 1 for data, _ in fixtures)

    def trial(name, source, *, shift=0, inverted=False, strict=False, bad_index=None, redirected=False):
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
                check_effects(binary, project, sample, inverted=inverted, strict=strict,
                              bad_index=bad_index, shift=shift, redirected=redirected)
                if not (inverted or strict or bad_index is not None or redirected):
                    check_spans(binary, project, fixtures, shift)
                    changed = execute([binary], project, data=request(other, [(7, 9)]))
                    if changed != b"1 %d 1 %d\n" % (8 + shift, 10 + shift):
                        raise SystemExit("wrong revision at the same size and line count")
        coverage = "focused" if bad_index or inverted or strict or redirected else f"{spans} spans"
        print("LLVM target", name, len(unit), "bytes, -O0/-O2", coverage)
        return unit

    trial("original", original)
    normal = trial("mixed", mixed)
    location = project / LOCATION
    saved = location.read_text()
    for name, caller, _ in variants():
        if name in ("loan", "overload", "both", "reversed"):
            location.write_text(caller)
            trial(name, mixed)
        if name == "overload":
            a = caller.index("func locate(")
            b = caller.index("export func locate(")
            location.write_text(caller[:a] + caller[b:] + "\n" + caller[a:b])
            trial("reversed overload", mixed)
    for name, caller, _ in variants():
        if name in ("bad-field", "bad-argument", "extra"):
            location.write_text(caller)
            execute(command, project, status=4)
    location.write_text(edit(saved, "provider.revision", "provider.path"))
    execute(command, project, status=4)
    location.write_text(edit(saved, "provider.revision, first, past, start, finish)",
                             "provider.revision, first, past, start, start)"))
    trial("outer destination", mixed, redirected=True)
    location.write_text(saved)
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

    wrapper = project / "compiler/SourcePosition.cod"
    saved = wrapper.read_text()
    wrapper.write_text(edit(saved, "lines, past, finish)", "lines, past, start)"))
    trial("second write to start", mixed, redirected=True)
    wrapper.write_text(edit(saved, "lines, first, start)", "lines, first, source)"))
    execute(command, project, status=4)
    wrapper.write_text(saved)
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
