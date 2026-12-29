"""Build the host in a fresh directory, then execute the requested project or checks."""
import argparse
import os
from pathlib import Path
import shlex
from shutil import copyfile, copytree, which
from subprocess import check_output, run
import sys
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
ENTRY = HERE.relative_to(ROOT) / "__main__.cod"


def build(home, config, seed, unit):
    def query(*args):
        return check_output([config, *args], text=True).strip()

    clang = Path(query("--bindir")) / "clang"
    includes = shlex.split(query("--cflags"))
    libs = shlex.split(query("--ldflags", "--libs", "core", "analysis", "bitwriter", "executionengine",
                             "mcjit", "native", "target", "--system-libs"))
    if not unit:
        unit = home / "unit.c"
        with unit.open("wb") as out:
            run([seed, ROOT, ENTRY], stdout=out, check=True)
    host = home / "labels"
    run([clang, *includes, "-std=c11", "-O0", "-Wall", "-Wextra", "-Werror",
         "-I", ROOT, "-include", unit, HERE / "Entry.c", *libs, "-o", host], check=True)
    return host


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("seed", type=Path)
    parser.add_argument("project", type=Path, nargs="?")
    output = parser.add_mutually_exclusive_group()
    output.add_argument("--bitcode", action="store_true", help="emit the LLVM target including the search")
    output.add_argument("--emit", action="store_true", help="emit C for the fixed trusted lookup trial")
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--unit", type=Path, help="already compared C for --check")
    parser.add_argument("--if-available", action="store_true")
    args = parser.parse_args()
    if (bool(args.project) == args.check or (args.check and (args.emit or args.bitcode))
            or (not args.check and (args.unit or args.if_available))):
        parser.error("supply a project [--emit | --bitcode] or use --check")
    config = os.environ.get("LLVM_CONFIG", which("llvm-config"))
    if config is None and args.if_available and args.unit:
        print("jit translated only, set LLVM_CONFIG to run the native lookup")
        return 0
    if not config:
        parser.error("set LLVM_CONFIG to the matching llvm-config executable")
    with TemporaryDirectory() as directory:
        home = Path(directory).resolve()
        host = build(home, config, args.seed, args.unit)
        if args.project:
            command = [host, "--emit"] if args.emit else [host]
            if args.bitcode:
                command.append("--bitcode")
            return run(command, cwd=args.project).returncode

        # Only the test harness has access to the independent oracle.
        sys.dont_write_bytecode = True
        sys.path.insert(0, str(HERE.parent / "labels"))
        from check import check, downstream

        for folder in ("compiler", "bundled"):
            copytree(ROOT / folder, home / folder)
        (home / "trial").mkdir()
        copyfile(HERE.parent / "lookup/Location.cod", home / "trial/Location.cod")
        check(home, host)
        fixtures, other = downstream(home, host, args.seed.resolve(), snapshot=True)
        from target import compare
        compare(home, host, fixtures, other, Path(check_output([config, "--bindir"], text=True).strip()))
        print("verified in-process native binding, refusals and repair")
    return 0


if __name__ == "__main__":
    sys.exit(main())
