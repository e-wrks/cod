"""Check the private LLVM provider against an independent native caller."""
import argparse
import os
from pathlib import Path
import shlex
from shutil import copytree, which
from subprocess import check_output, run, PIPE
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
ENTRY = HERE.relative_to(ROOT) / "__main__.cod"
STRICT = ["-std=c11", "-O1", "-Wall", "-Wextra", "-Werror"]


def check(seed, home, config, unit):
    def query(*args):
        return check_output([config, *args], text=True).strip()

    clang = Path(query("--bindir")) / "clang"
    print("LLVM", query("--version"), clang)
    includes = shlex.split(query("--cflags"))
    libraries = shlex.split(query("--ldflags", "--libs", "core", "analysis", "bitwriter",
                                  "target", "--system-libs"))
    for folder in ("bundled", "compiler"):
        copytree(ROOT / folder, home / folder)
    inputs = home / ENTRY.parent
    copytree(HERE, inputs)
    original = (inputs / "Emit.cod").read_text()

    def build(before="", after="", *, observe=True):
        if before and original.count(before) != 1:
            raise ValueError(before)
        (inputs / "Emit.cod").write_text(original.replace(before, after, 1))
        if unit and not before:
            (home / "unit.c").write_bytes(unit.read_bytes())
        else:
            with (home / "unit.c").open("wb") as stream:
                run([seed, ".", ENTRY], stdout=stream, cwd=home, check=True)
        provider = "Observe.c" if observe else "LLVM.c"
        binary = home / "emit"
        run([os.environ.get("CC", "cc"), *STRICT, *includes, "-include", "unit.c",
             HERE / provider, *libraries, "-o", binary], check=True, cwd=home)
        return binary

    def emit(binary, status, report, *, full=False):
        path = Path("/dev/full") if full else home / "unit.bc"
        with path.open("wb") as out:
            result = run([binary], stdout=out, stderr=PIPE)
        if result.returncode != status or result.stderr != report:
            raise RuntimeError((result.returncode, result.stderr))
        if not full:
            data = path.read_bytes()
            if bool(data) != (status == 0):
                raise RuntimeError("unexpected publication")
            return data

    def caller(past):
        run([clang, *STRICT, f"-DPAST={past}", "unit.bc", HERE / "Caller.c", "-o", "caller"],
            cwd=home, check=True)
        run([home / "caller"], check=True)

    past = emit(build(observe=False), 0, b"")
    caller(1)
    call = "project(1:FieldIndex)"
    released = b"released 6\n"
    first = emit(build(call, "project(0:FieldIndex)"), 0, released)
    caller(0)
    twice = build(call, "project(0:FieldIndex); " + call)
    if emit(twice, 0, released * 2) != first + past:
        raise RuntimeError("two emissions did not match isolated runs")
    if Path("/dev/full").exists():
        emit(twice, 74, released, full=True)
    else:
        print("/dev/full absent, no write failure exercised")

    extract = "result:UInt64, span:UInt64, field:UInt64"
    for before, after in [
        (call, "project(2:FieldIndex)"),
        (call, "project(4294967296:FieldIndex)"),
        (extract, "result:UInt64, left:UInt64, field:UInt64"),
        (extract, "result:UInt64, result:UInt64, field:UInt64"),
        (extract, "start:UInt64, span:UInt64, field:UInt64"),
    ]:
        emit(build(before, after), 1, b"COD_NATIVE_BOUNDARY_ERROR\nreleased 5\n")
    emit(build("llvm_return(session, result:UInt64)", ""), 1,
         b"COD_NATIVE_BOUNDARY_ERROR\n" + released)
    print("verified both projections, separate sessions, five invalid projections and invalid IR")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("seed", type=Path)
    parser.add_argument("--unit", type=Path, help="already compared unedited translation")
    parser.add_argument("--if-available", action="store_true")
    args = parser.parse_args()
    config = os.environ.get("LLVM_CONFIG", which("llvm-config"))
    if config is None and args.if_available:
        print("projection translated only, set LLVM_CONFIG to run the LLVM provider")
    elif not config:
        raise SystemExit("set LLVM_CONFIG to the matching llvm-config executable")
    else:
        with TemporaryDirectory() as work:
            check(args.seed.resolve(), Path(work), config, args.unit)
