"""Run the prepared graph and a one-edge mutation against the same native caller."""
import argparse
import os
from pathlib import Path
import re
import shlex
from shutil import copytree, which
from subprocess import check_output, run, PIPE
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
ENTRY = HERE.relative_to(ROOT) / "__main__.cod"
STRICT = ["-std=c11", "-Wall", "-Wextra", "-Werror"]


def boundary(ir):
    # Compare the actual declaration and definition before using the adapter.
    signature = re.search(r"zeroext i1 @word\(([^)]*)\)", ir)
    target = re.search(r'^target triple = "(x86_64-.*linux-.*)"', ir, re.M)
    if not signature or not target:
        raise ValueError("expected the x86-64 Linux Boolean return convention")
    types = [param.split()[0] for param in signature[1].split(",")]
    if types != ["ptr", "i64", "i64", "i64", "ptr", "i64"]:
        raise ValueError(types)
    return target[1]


def check(seed, home, config, unit):
    def query(*args):
        return check_output([config, *args], text=True).strip()

    tools = Path(query("--bindir"))
    clang = tools / "clang"
    print("LLVM", query("--version"), clang)
    includes = shlex.split(query("--cflags"))
    libraries = shlex.split(query("--ldflags", "--libs", "core", "analysis", "bitwriter",
                                  "target", "--system-libs"))
    caller = HERE / "Caller.c"
    host = boundary(check_output([clang, *STRICT, "-S", "-emit-llvm", caller, "-o", "-"],
                                 text=True))
    for folder in ("bundled", "compiler"):
        copytree(ROOT / folder, home / folder)
    copytree(HERE, home / ENTRY.parent)
    source = home / ENTRY.with_name("Wire.cod")
    original = source.read_text()
    bitcode = home / "program.bc"
    binary = home / "emit"

    def trial(label, expected):
        with (home / "unit.c").open("wb") as out:
            if unit and label == "original":
                out.write(unit.read_bytes())
            else:
                run([seed, ".", ENTRY], stdout=out, cwd=home, check=True)
        run([os.environ.get("CC", "cc"), *STRICT, "-O1", *includes, "-I.", "-include",
             "unit.c", HERE / "Entry.c", *libraries, "-o", binary], cwd=home, check=True)
        with bitcode.open("wb") as out:
            run([binary], stdout=out, check=True)
        ir = check_output([tools / "llvm-dis", bitcode, "-o", "-"], text=True)
        if boundary(ir) != host:
            raise RuntimeError("caller and adapter targets differ")
        for level in ("-O0", "-O1"):
            run([clang, *STRICT, level, caller, bitcode, "-o", home / "probe"], check=True)
            result = check_output([home / "probe"], timeout=5)
            if result != b"".join(b"%d\n" % answer for answer in expected):
                raise RuntimeError((label, level, result))
        print(label, bitcode.stat().st_size, "bytes,", host, "-O0/-O1", *expected)

    trial("original", [1, 0, 0, 0, 0, 1, 0, 1, 0, 1, 0])
    if Path("/dev/full").exists():
        with open("/dev/full", "wb") as out:
            failed = run([binary], stdout=out, stderr=PIPE)
        if failed.returncode != 74 or failed.stderr:
            raise RuntimeError((failed.returncode, failed.stderr))
        print("failed publication returned 74")

    # Edit the written call edge only. Keep the past projection and its field.
    edge = "source = right; formal = named_past"
    if original.count(edge) != 1:
        raise ValueError(edge)
    source.write_text(original.replace(edge, "source = left; formal = named_past"))
    trial("past receives first", [0, 0, 0, 0, 0, 1, 0, 1, 0, 0, 0])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("seed", type=Path)
    parser.add_argument("--unit", type=Path, help="already compared unedited translation")
    parser.add_argument("--if-available", action="store_true")
    args = parser.parse_args()
    llvm = os.environ.get("LLVM_CONFIG", which("llvm-config"))
    if llvm is None and args.if_available:
        print("word translated only, set LLVM_CONFIG to run the LLVM provider")
    elif not llvm:
        raise SystemExit("set LLVM_CONFIG to the matching llvm-config executable")
    else:
        with TemporaryDirectory() as directory:
            check(args.seed.resolve(), Path(directory), llvm, args.unit)
