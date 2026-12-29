"""Compare two trusted translations. Only the CoD program generates lookup C."""
from pathlib import Path
from time import monotonic
import argparse
import hashlib
import os
import shutil
import subprocess
import tempfile


HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
CC = [os.environ.get("CC", "cc"), "-std=c11", "-Wall", "-Wextra", "-Werror"]
LOCATION = Path("trial/Location.cod")
STORAGE = Path("bundled/pcl/SourceStorage.cod")
DIRECT = Path("trial/Direct.cod")
SAMPLE = b"# \xe7\x95\x8c\r\nval x <- 3\n"
ENTRY = b'''using "./trial/Direct.cod" direct
symbol from "std:io" @print
behave @print(direct("."))
'''


def run(args, directory, *, data=b"", status=0):
    result = subprocess.run(args, cwd=directory, input=data, stdout=subprocess.PIPE,
                            stderr=subprocess.PIPE)
    if result.returncode != status:
        raise SystemExit(f"{args} returned {result.returncode}, wanted {status}\n"
                         f"{result.stderr.decode(errors='replace')}")
    if status and result.stdout:
        raise SystemExit(f"{args} left output after rejection")
    if not status and result.stderr:
        raise SystemExit(result.stderr.decode(errors="replace"))
    return result.stderr if status else result.stdout


def edit(source, old, new):
    if source.count(old) != 1:
        raise SystemExit(f"edit no longer applies once: {old!r}")
    return source.replace(old, new)


def extract(storage):
    # Move the whole search, retaining the nominal byte offset.
    a = storage.index("    val low <-")
    b = storage.index("    { val line <-", a)
    helper = """func line_index(lines:const SourceLines in S, offset:ByteOffset)
    -> UInt64 ∀[const owner S] {
""" + storage[a:b] + """    return low
}

"""
    changed = storage[:a] + "    val low <- line_index(lines, offset)\n" + storage[b:]
    start = changed.index("# Find the last")
    return changed[:start] + helper + changed[start:]


def overload(storage):
    # Keep the dependency edit in design/BooterAssessment.md reproducible.
    method = """func source_position(lines:const SourceLines in S, line_index:UInt64, offset:ByteOffset)
    -> { line:UInt64, byte_column:UInt64 } ∀[const owner S] {
    { val line <-, val byte_column <- } := source_position(line_index, lines[line_index], offset)
    return { line -> line, byte_column -> byte_column }
}

"""
    changed = edit(storage, "source_position(low, lines[low], offset)",
                   "source_position(lines, low, offset)")
    return edit(changed, "# Find the last", method + "# Find the last")


def variants():
    base = (HERE / LOCATION.name).read_text()
    loan = edit(base, "    endpoints(provider.revision,",
                "    const ref body = provider.revision\n    endpoints(body,")
    overloaded = base.replace("endpoints(", "locate(")
    both = loan.replace("endpoints(", "locate(")
    start = both.index("func locate(")
    second = both.index("export func locate(")
    reverse = both[:start] + both[second:] + "\n" + both[start:second]
    original = (ROOT / STORAGE).read_text()
    helper = extract(original)
    shifted = edit(helper, "offset):UInt64 + 1", "offset):UInt64 + 2")
    yield "original", base, original
    yield "loan", loan, original
    yield "overload", overloaded, original
    yield "both", both, original
    yield "reversed", reverse, original
    yield "helper", base, helper
    yield "combined", both, helper
    yield "shifted", both, shifted
    yield "bad-field", edit(loan, "body = provider.revision", "body = provider.path"), original
    yield "bad-argument", edit(base, "provider.revision, first,", "provider.revision, start,"), original
    yield "damaged", edit(both, "body = provider.revision", "body = ;"), original
    yield "extra", edit(base, "    endpoints(provider", "    defer { audit() }\n    endpoints(provider"), original


def expected(data, shift):
    line = column = 1
    result = []
    for byte in data:
        start = line, column + shift
        if byte == 10:
            line += 1
            column = 1
        else:
            column += 1
        result.append((*start, line, column + shift))
    result.append((line, column + shift, line, column + shift))
    return "".join("%d %d %d %d\n" % row for row in result).encode()


def build(seed, project, entry, executable, sink=False):
    unit = run([seed, ".", entry], project)
    if not unit:
        raise SystemExit(f"no C for {entry}")
    path = executable.with_suffix(".c")
    path.write_bytes(unit)
    command = CC + ["-O0", "-D_POSIX_C_SOURCE=200809L", "-include", path]
    provider = "bundled/os/file/InputPosix.c"
    command += ["-include", provider, HERE.parent / "Sink.c"] if sink else [provider]
    run(command + ["-o", executable], project)
    return len(unit)


def direct_control(seed, project, work, name):
    # The client independently walks the unmodified column convention.
    if name == "shifted":
        return
    exe = work / "direct"
    size = build(seed, project, "__main__.cod", exe)
    if run([exe], project) != b"3\n":
        raise SystemExit("direct position check failed")
    print("direct", name, size, "C bytes, 3 lines")


def sample(translator, project, data, *, snapshot=False):
    (project / "Sample.cod").write_bytes(data)
    encoded = run([translator, ".", "Sample.cod"], project)
    if not encoded:
        raise SystemExit("no input from the source reader")
    if not snapshot:
        return data, encoded
    # The ordinary observation is only a control. Use the header
    # and bytes from the same successful read for the linked target.
    stream = run([translator, ".", "Sample.cod", "--snapshot"], project)
    if stream != encoded + data:
        raise SystemExit("inconsistent sample revision or source bytes")
    return stream[len(encoded):], stream[:len(encoded)]


def samples(translator, project, *, snapshot=False):
    fixtures = [b"", SAMPLE, b"\n\n# tail", b"# " + "账单".encode() * 90 + b"\r\n",
                (ROOT / "compiler/SourcePosition.cod").read_bytes()]
    for data in fixtures:
        yield sample(translator, project, data, snapshot=snapshot)
    (project / "Sample.cod").write_bytes(SAMPLE)


def fixed_files(root):
    # Source identity and the imports are trusted at this checkout. An
    # additional override in the experiment invalidates that assumption.
    return {p.relative_to(root): p.read_bytes() for d in ("compiler", "bundled")
            for p in (root / d).rglob("*.cod") if p.relative_to(root) != STORAGE}


def admitted(project, original, caller, supplier):
    sources = {p.relative_to(project) for p in project.rglob("*.cod")}
    return (sources == set(original) | {LOCATION, STORAGE, DIRECT, Path("__main__.cod"),
                                        Path("Sample.cod")}
            and fixed_files(project) == original
            and (project / LOCATION).read_bytes() == caller.encode()
            and (project / STORAGE).read_bytes() == supplier.encode())


def visit(work, generated, fixtures, shift=0):
    path = work / "lookup.c"
    path.write_bytes(generated)
    exe = work / "visit"
    run(CC + ["-O2", "-include", HERE / "Boundary.h", "-include", path,
              HERE / "Visit.c", "-o", exe], work)
    total = 0
    for data, encoded in fixtures:
        actual = run([exe], work, data=encoded)
        if actual != expected(data, shift):
            raise SystemExit(f"wrong start/end for {data[:20]!r}")
        total += len(data) + 1
    return total


def verify_cases(seed, work, translator, project, cases, direct):
    fixtures = list(samples(translator, project))
    original = fixed_files(ROOT)
    for name, caller, supplier in cases:
        begin = monotonic()
        (project / LOCATION).write_text(caller)
        (project / STORAGE).write_text(supplier)
        if not admitted(project, original, caller, supplier):
            raise SystemExit(f"{name}: unexpected supplier or source edit")
        status = {"damaged": 1, "bad-field": 4, "bad-argument": 4, "extra": 4}.get(name, 0)
        generated = run([translator, "."], project, status=status)
        if status:
            print(name, "rejected", status, "no C")
            continue
        if not generated:
            raise SystemExit(f"{name}: empty translation")
        total = visit(work, generated, fixtures, int(name == "shifted"))
        print(translator.name, name, len(generated), "C bytes", total, "spans in %.2fs" %
              (monotonic() - begin), flush=True)
        if direct:
            direct_control(seed, project, work, name)


def compare_upgrade(seed, work, saved, project):
    supplier = overload((ROOT / STORAGE).read_text())
    cases = [("library-" + name, caller, supplier)
             for name, caller, _ in variants() if name in ("original", "both")]
    # The target dependency changes first. Keep the original reader executable.
    verify_cases(seed, work, saved, project, cases, direct=True)

    # Build the reader itself against the same edited library. Its sample
    # inputs must be indexed afresh by this binary, too.
    rebuilt = work / "rebuilt"
    source = work / "reader"
    for directory in ("compiler", "bundled", "workloads/booter"):
        shutil.copytree(ROOT / directory, source / directory)
    (source / STORAGE).write_text(supplier)
    begin = monotonic()
    size = build(seed, source, "workloads/booter/lookup/__main__.cod", rebuilt, True)
    print("rebuilt", size, "C bytes in %.2fs" % (monotonic() - begin), flush=True)
    verify_cases(seed, work, rebuilt, project, cases, direct=False)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("seed", type=Path, nargs="?", default=ROOT / ".lake/build/bin/cod-lean")
    parser.add_argument("--unit", type=Path, help="save the translator C for paired comparison")
    parser.add_argument("--direct", action="store_true", help="also run separate direct Lean controls")
    parser.add_argument("--rebuild", action="store_true", help="compare both sides of the pcl upgrade")
    args = parser.parse_args()
    seed = args.seed.resolve()
    start = monotonic()
    with tempfile.TemporaryDirectory() as folder:
        work = Path(folder)
        translator = work / "translator"
        size = build(seed, ROOT, "workloads/booter/lookup/__main__.cod", translator, True)
        if args.unit:
            shutil.copyfile(translator.with_suffix(".c"), args.unit)
        print("translator", size, "C bytes", hashlib.sha256(translator.read_bytes()).hexdigest(),
              "built in %.2fs" % (monotonic() - start), flush=True)
        project = work / "src"
        for directory in ("compiler", "bundled"):
            shutil.copytree(ROOT / directory, project / directory)
        (project / "trial").mkdir()
        shutil.copyfile(HERE / DIRECT.name, project / DIRECT)
        (project / "__main__.cod").write_bytes(ENTRY)
        verify_cases(seed, work, translator, project, variants(), args.direct)
        if args.rebuild:
            compare_upgrade(seed, work, translator, project)
        print("verified source lookup in %.2fs" % (monotonic() - start))


if __name__ == "__main__":
    main()
