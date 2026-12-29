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
    failure = {"loan": b"16:31: expected a call returning a reference",
               "overload": b"7:6: seed does not resolve overlapping callable inputs"}
    failure.update(both=failure["overload"], combined=failure["overload"])
    if name in failure:
        error = run([seed, ".", "__main__.cod"], project, status=1)
        if b"trial/Location.cod:" + failure[name] not in error:
            raise SystemExit(error)
        print("direct", name, error.decode().strip())
    elif name in ("original", "helper"):
        exe = work / "direct"
        size = build(seed, project, "__main__.cod", exe)
        if run([exe], project) != b"3\n":
            raise SystemExit("direct position check failed")
        print("direct", name, size, "C bytes, 3 lines")


def samples(translator, project):
    fixtures = [b"", SAMPLE, b"\n\n# tail", b"# " + "账单".encode() * 90 + b"\r\n",
                (ROOT / "compiler/SourcePosition.cod").read_bytes()]
    for data in fixtures:
        (project / "Sample.cod").write_bytes(data)
        encoded = run([translator, ".", "Sample.cod"], project)
        if not encoded:
            raise SystemExit("no input from the source reader")
        yield data, encoded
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


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("seed", type=Path, nargs="?", default=ROOT / ".lake/build/bin/cod-lean")
    parser.add_argument("--unit", type=Path, help="save the translator C for paired comparison")
    parser.add_argument("--direct", action="store_true", help="also run separate direct Lean controls")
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
        fixtures = list(samples(translator, project))
        original = fixed_files(ROOT)
        for name, caller, supplier in variants():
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
            path = work / "lookup.c"
            path.write_bytes(generated)
            exe = work / "visit"
            run(CC + ["-O2", "-include", HERE / "Boundary.h", "-include", path,
                      HERE / "Visit.c", "-o", exe], work)
            total = 0
            for data, encoded in fixtures:
                actual = run([exe], work, data=encoded)
                if actual != expected(data, int(name == "shifted")):
                    raise SystemExit(f"{name}: wrong start/end for {data[:20]!r}")
                total += len(data) + 1
            print(name, len(generated), "C bytes", total, "spans in %.2fs" %
                  (monotonic() - begin), flush=True)
            if args.direct:
                direct_control(seed, project, work, name)
        print("verified source lookup in %.2fs" % (monotonic() - start))


if __name__ == "__main__":
    main()
