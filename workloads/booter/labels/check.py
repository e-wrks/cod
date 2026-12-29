"""Compare the returned links with written byte ranges in a second project."""
import argparse
import os
import sys
from pathlib import Path
from shutil import copyfile, copytree
from subprocess import run
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
ENTRY = HERE.relative_to(ROOT) / "__main__.cod"
STORAGE = Path("bundled/pcl/SourceStorage.cod")
POSITIONAL = "low, lines[low], offset"
SWAP = "low, offset -> offset, lines[low] -> line_start"


def expect(source, arguments, order):
    # Only the oracle knows the expected order. The executable sees the project.
    tokens = source.encode()
    start = tokens.index(b"func source_position(")
    formals = []
    for item in tokens[start:].split(b"(", 1)[1].split(b")", 1)[0].split(b", "):
        pos = tokens.index(item, start)
        formals.append((pos, pos + item.index(b":")))
    start = tokens.index(b"source_position(" + arguments.encode() + b")")
    rows = []
    for value, slot in zip(arguments.split(", "), order, strict=True):
        expr = value.split(" -> ")[0].encode()
        pos = tokens.index(expr, start)
        rows.extend([pos, pos + len(expr), slot, *formals[slot]])
        start = pos + len(value.encode())
    return b"".join(b"%d\n" % item for item in rows)


def check(project, binary):
    supplier = project / STORAGE
    base = supplier.read_text()
    if base.count(POSITIONAL) != 1:
        raise ValueError("expected a single positional source_position call")

    def visit(arguments, order=None, *, status=0, renamed=False, peers=False):
        source = base.replace(POSITIONAL, arguments)
        if renamed:
            source = source.replace("line_start:ByteOffset", "beginning:ByteOffset")
            source = source.replace("byte_distance(line_start,", "byte_distance(beginning,")
        if peers:
            start, end = source.index("func source_position("), source.index("export type SourceBytes")
            routine = source[start:end].replace("line_index", "field_a").replace(
                "line_start", "field_b").replace("offset", "field_c")
            source = source[:start] + routine + source[end:]
        supplier.write_text(source)
        result = run([binary], cwd=project, capture_output=True, timeout=30)
        output = b"" if status else expect(source, arguments, order)
        if (result.returncode, result.stdout, result.stderr) != (status, output, b""):
            raise RuntimeError((arguments, status, output, result))

    visit(POSITIONAL, [0, 1, 2])
    visit(SWAP, [0, 2, 1])
    visit("low -> line_index, lines[low], offset", [0, 1, 2])
    visit("lines[low] -> line_start, low -> line_index, offset", status=2)
    visit("lines[low] -> line_start, low -> line_index, offset -> offset", [1, 0, 2])
    visit("lines[low] -> line_start, offset -> offset, low -> line_index", [1, 2, 0])
    visit("offset -> offset, low -> line_index, lines[low] -> line_start", [2, 0, 1])
    visit("offset -> offset, lines[low] -> line_start, low", status=2)
    visit(SWAP + ", low", status=2)
    visit("offset -> offset, lines[low] -> line_start, low -> line_index", [2, 1, 0])
    visit("offset -> field_c, lines[low] -> field_b, low -> field_a", [2, 1, 0], peers=True)
    visit("low, offset -> field_d, lines[low] -> field_b", peers=True, status=2)
    visit(SWAP, renamed=True, status=2)
    visit(SWAP.replace("line_start", "beginning"), [0, 2, 1], renamed=True)
    visit(SWAP.replace("line_start", "offset"), status=2)
    visit(SWAP.replace(" -> line_start", ""), status=2)
    visit("low, offset -> offset", status=2)
    visit(SWAP.replace("offset -> offset", "-> offset"), status=2)
    visit(SWAP.replace("line_start", ""), status=1)
    visit(SWAP, [0, 2, 1])


def downstream(project, host, seed, *, snapshot=False):
    # The earlier observer supplies the index and optionally the source
    # from the same revision. It makes no binding or search decisions.
    sys.dont_write_bytecode = True
    sys.path.insert(0, str(ROOT))
    from workloads.booter.lookup import check as lookup

    original = (ROOT / STORAGE).read_text()
    caller = (lookup.HERE / "Location.cod").read_bytes()
    if ((project / lookup.LOCATION).read_bytes() != caller
            or lookup.fixed_files(project) != lookup.fixed_files(ROOT)):
        raise SystemExit("unexpected source lookup inputs")

    with TemporaryDirectory() as directory:
        work = Path(directory)
        prior = work / "prior"
        lookup.build(seed, ROOT, "workloads/booter/lookup/__main__.cod", prior, True)
        (project / STORAGE).write_text(original)
        fixtures = list(lookup.samples(prior, project, snapshot=snapshot))
        receipt = "val line <-, val byte_column <-"
        mixed = lookup.edit(original, POSITIONAL, SWAP)
        cycle = "lines[low] -> line_start, offset -> offset, low -> line_index"
        command = [host, "--emit"]
        for source, order in [
            (original, (0, 1, 2)),
            (mixed, (0, 2, 1)),
            (lookup.edit(original, POSITIONAL, cycle), (2, 0, 1)),
            (lookup.edit(mixed, receipt, "val byte_column <-, val line <-"), (0, 2, 1)),
        ]:
            (project / STORAGE).write_text(source)
            unit = lookup.run(command, project)
            slots = b", ".join(b"prepared%d" % i for i in order)
            if unit.count(b"Coordinates pair = ") != 1 or b"(" + slots + b");" not in unit:
                raise SystemExit("expected one receipt using the three prepared values")
            count = lookup.visit(work, unit, fixtures)
            print("bound lookup", order, count, "spans")

        call = f"source_position({SWAP})"
        for suffix in (" {{ return }}", " (z) => { observe(z) }", " where [X -> T]"):
            (project / STORAGE).write_text(lookup.edit(mixed, call, call + suffix))
            lookup.run([host], project, status=2)
            lookup.run(command, project, status=2)
        (project / STORAGE).write_text(mixed)
        if lookup.run([host], project) != expect(mixed, SWAP, [0, 2, 1]):
            raise SystemExit("wrong links after removing the suffix")
        lookup.visit(work, lookup.run(command, project), fixtures)
        for source, status in [
            (lookup.edit(mixed, "offset -> offset", "offset -> absent"), 2),
            (lookup.edit(mixed, "offset -> offset", "low -> offset"), 4),
            (lookup.edit(mixed, receipt, "val line <- missing, val byte_column <-"), 4),
            (lookup.overload(original), 2),
            (lookup.edit(mixed, "offset -> offset", "offset -> "), 1),
        ]:
            (project / STORAGE).write_text(source)
            lookup.run(command, project, status=status)
        (project / STORAGE).write_text(mixed)
        lookup.run([prior, "."], project, status=4)
        if Path("/dev/full").exists():
            with open("/dev/full", "wb") as sink:
                if run(command, cwd=project, stdout=sink).returncode != 74:
                    raise SystemExit("failed output must disqualify the unit")
        if snapshot:
            # Equal size and start count, different second line.
            other = lookup.sample(prior, project, b"# 012345\r\n#abcdef\n", snapshot=True)
            (project / "Sample.cod").write_bytes(lookup.SAMPLE)
            return fixtures, other
    return fixtures


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("seed", type=Path)
    parser.add_argument("--unit", type=Path, help="already translated C unit")
    args = parser.parse_args()
    with TemporaryDirectory() as directory:
        home = Path(directory)
        unit = args.unit or home / "unit.c"
        if not args.unit:
            with unit.open("wb") as out:
                run([args.seed, ROOT, ENTRY], stdout=out, check=True)
        binary = home / "labels"
        run([os.environ.get("CC", "cc"), "-std=c11", "-Wall", "-Wextra", "-Werror",
             "-O0", "-D_POSIX_C_SOURCE=200809L", "-include", unit,
             "-include", ROOT / "bundled/os/file/InputPosix.c", HERE.parent / "Sink.c",
             "-o", binary], check=True)
        for folder in ("compiler", "bundled"):
            copytree(ROOT / folder, home / folder)
        (home / "trial").mkdir()
        copyfile(HERE.parent / "lookup/Location.cod", home / "trial/Location.cod")
        check(home, binary)
        downstream(home, binary, args.seed.resolve())
    print("verified three retained links, cycles, displacement, refusals and repair")


if __name__ == "__main__":
    main()
