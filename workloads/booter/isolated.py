"""Build a single requested hand-wired component with the reader and pcl absent."""
import argparse
import os
from pathlib import Path
import shlex
from shutil import copyfile, which
from subprocess import check_output, run
import sys
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[2]
STRICT = ["-std=c11", "-Wall", "-Wextra", "-Werror"]


def inputs(here):
    entry = here.relative_to(ROOT) / "__main__.cod"
    return [
        entry, entry.with_name("Publish.cod"), entry.with_name("Wire.cod"),
        *[Path("compiler/core", name + ".cod") for name in
          ("__modu__", "Prepared", "Places", "Sequence", "Requests", "Values", "Emission")],
        *[Path("bundled", name + ".cod") for name in
          ("os/__modu__", "cod/operators/__modu__", "bytes/__modu__", "bytes/Storage")],
    ]


def translate(seed, home, files):
    for path in files:
        (home / path.parent).mkdir(parents=True, exist_ok=True)
        copyfile(ROOT / path, home / path)
    return check_output([seed, ".", files[0]], cwd=home)


def emit(here, home, unit, config):
    def query(*args):
        return check_output([config, *args], text=True).strip()

    clang = Path(query("--bindir")) / "clang"
    includes = shlex.split(query("--cflags"))
    libs = shlex.split(query("--ldflags", "--libs", "core", "analysis", "target", "--system-libs"))
    (home / "host.c").write_bytes(unit)
    (home / "compiler/core").mkdir(parents=True, exist_ok=True)
    copyfile(ROOT / "compiler/core/LLVM.c", home / "compiler/core/LLVM.c")
    copyfile(here / "Entry.c", home / "Entry.c")
    copyfile(here.parent / "PublishIR.h", home / "PublishIR.h")
    run([clang, *includes, "-I.", "-include", "host.c", *STRICT, "-O0", "Entry.c",
         *libs, "-o", "emit"], cwd=home, check=True)
    return clang, check_output(["./emit"], cwd=home)


def main(here, check, description):
    files = inputs(here)
    parser = argparse.ArgumentParser(description=description)
    parser.add_argument("seed", type=Path)
    parser.add_argument("--if-available", action="store_true")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--translate", action="store_true", help="write construction C only")
    mode.add_argument("--ir", action="store_true", help="write emitted LLVM IR only")
    mode.add_argument("--unit", type=Path, help="check a previously isolated translation")
    args = parser.parse_args()
    with TemporaryDirectory() as directory:
        home = Path(directory)
        unit = args.unit.read_bytes() if args.unit else translate(args.seed.resolve(), home, files)
        if args.translate:
            sys.stdout.buffer.write(unit)
            return
        config = os.environ.get("LLVM_CONFIG", which("llvm-config"))
        if config is None and args.if_available and not args.ir:
            print(here.name, "translated only, set LLVM_CONFIG to run the LLVM provider")
            return
        if not config:
            raise SystemExit("set LLVM_CONFIG to the matching llvm-config executable")
        clang, ir = emit(here, home, unit, config)
        if args.ir:
            sys.stdout.buffer.write(ir)
            return
        print(len(files), "CoD inputs,", len(unit), "C bytes,", len(ir), "LLVM IR bytes")
        check(home, clang, ir)
