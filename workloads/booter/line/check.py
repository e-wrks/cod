"""Translate only the construction inputs. Link and observe the emitted line lookup."""
from pathlib import Path
import re
from subprocess import check_output, run
import sys

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE.parent))
from isolated import main, ROOT, STRICT


def boundary(ir):
    call = re.search(rb"zeroext i1 @try_line\(([^)]*)\)", ir)
    target = re.search(rb'^target triple = "(x86_64-.*linux-.*)"', ir, re.M)
    if not call or not target or [p.split()[0] for p in call[1].split(b",")] != [
            b"ptr", b"i64", b"ptr", b"i64", b"i64", b"ptr", b"ptr"]:
        raise ValueError("expected the private x86-64 Linux Boolean signature")
    return target[1]


def observe(program, source, starts, cases):
    header = f"{len(source)} {len(starts)}\n" + "".join(f"{s}\n" for s in starts)
    data = header.encode() + source + "".join(f"{offset}\n" for offset, _ in cases).encode()
    result = check_output([program], input=data, cwd=program.parent)
    expected = "".join(f"{answer}\n" for _, answer in cases).encode()
    if result != expected:
        raise ValueError((cases, result))


def check(home, clang, ir):
    signature = check_output([clang, *STRICT, "-S", "-emit-llvm", HERE / "Caller.c", "-o", "-"])
    if boundary(ir) != boundary(signature):
        raise ValueError("private target mismatch")
    (home / "lookup.ll").write_bytes(ir)
    sample = "# 界\r\nval x <- 3\n".encode()
    # Runtime witness from a retained finding, separate from construction.
    library = (ROOT / "bundled/pcl/SourceStorage.cod").read_bytes()
    mixed = b"low, offset -> offset, lines[low] -> line_start"
    damage = library.replace(b"low, lines[low], offset", mixed).replace(mixed, mixed.removesuffix(b"line_start"))
    starts = [0, 67, 78, 79, 130, 181, 182, 266, 329, 418, 463, 562, 564, 565, 597,
              641, 642, 671, 688, 712, 714, 715, 793, 889, 984, 1017, 1041, 1068,
              1090, 1119, 1160, 1199, 1225, 1242, 1269, 1279, 1285, 1383, 1407, 1445, 1447]
    if len(damage) != 1447 or damage[1381:1383] != b")\n" or any(damage[i-1] != 10 for i in starts[1:]):
        raise ValueError("refresh the damaged finding with its production index")
    for opt in ("-O0", "-O2"):
        program = home / ("probe" + opt)
        run([clang, *STRICT, opt, HERE / "Caller.c", "lookup.ll", "-o", program], cwd=home, check=True)
        observe(program, sample, [0, 7, 18], [
            (0, "true 1 1 6"), (6, "true 1 7 6"), (7, "true 2 1 17"),
            (9, "true 2 3 17"), (17, "true 2 11 17"), (18, "true 3 1 18"),
            (19, "false 101 102 103")])
        observe(program, b"", [0], [(0, "true 1 1 0")])
        observe(program, sample, [], [(9, "false 101 102 103")])
        observe(program, sample, [1], [(9, "false 101 102 103")])
        observe(program, sample, [0, 7, 19], [(9, "false 2 3 103")])
        observe(program, damage, starts, [(1381, "true 37 97 1382")])
        print(opt, "verified the point, past, both misses and damaged visit")


if __name__ == "__main__":
    main(HERE, check, __doc__)
