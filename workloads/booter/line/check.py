"""Translate only the construction inputs. Link and observe the emitted line lookup."""
import argparse
import os
from pathlib import Path
import re
import shlex
from shutil import copyfile, which
from subprocess import check_output, run
import sys
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
ENTRY = HERE.relative_to(ROOT) / "__main__.cod"
STRICT = ["-std=c11", "-Wall", "-Wextra", "-Werror"]
INPUTS = [
    ENTRY, ENTRY.with_name("Publish.cod"), ENTRY.with_name("Wire.cod"),
    *[Path("compiler/core", name + ".cod") for name in
      ("__modu__", "Prepared", "Places", "Sequence", "Requests", "Values", "Emission")],
    *[Path("bundled", name + ".cod") for name in
      ("os/__modu__", "cod/operators/__modu__", "bytes/__modu__", "bytes/Storage")],
]


def translate(seed, home):
    for path in INPUTS:
        (home / path.parent).mkdir(parents=True, exist_ok=True)
        copyfile(ROOT / path, home / path)
    return check_output([seed, ".", ENTRY], cwd=home)


def emit(home, unit, config):
    def query(*args):
        return check_output([config, *args], text=True).strip()

    clang = Path(query("--bindir")) / "clang"
    includes = shlex.split(query("--cflags"))
    libs = shlex.split(query("--ldflags", "--libs", "core", "analysis", "target", "--system-libs"))
    (home / "host.c").write_bytes(unit)
    (home / "compiler/core").mkdir(parents=True, exist_ok=True)
    copyfile(ROOT / "compiler/core/LLVM.c", home / "compiler/core/LLVM.c")
    copyfile(HERE / "Entry.c", home / "Entry.c")
    run([clang, *includes, "-I.", "-include", "host.c", *STRICT, "-O0", "Entry.c",
         *libs, "-o", "emit"], cwd=home, check=True)
    return clang, check_output(["./emit"], cwd=home)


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


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("seed", type=Path)
    parser.add_argument("--if-available", action="store_true")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--translate", action="store_true", help="write construction C only")
    mode.add_argument("--ir", action="store_true", help="write emitted LLVM IR only")
    mode.add_argument("--unit", type=Path, help="check a previously isolated translation")
    args = parser.parse_args()
    with TemporaryDirectory() as directory:
        home = Path(directory)
        unit = args.unit.read_bytes() if args.unit else translate(args.seed.resolve(), home)
        if args.translate:
            sys.stdout.buffer.write(unit)
            return
        config = os.environ.get("LLVM_CONFIG", which("llvm-config"))
        if config is None and args.if_available and not args.ir:
            print("line translated only, set LLVM_CONFIG to run the LLVM provider")
            return
        if not config:
            raise SystemExit("set LLVM_CONFIG to the matching llvm-config executable")
        clang, ir = emit(home, unit, config)
        if args.ir:
            sys.stdout.buffer.write(ir)
            return
        print(len(INPUTS), "CoD inputs,", len(unit), "C bytes,", len(ir), "LLVM IR bytes")
        check(home, clang, ir)


if __name__ == "__main__":
    main()
