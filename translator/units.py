"""Build a fresh generated tree with the shared LLVM distribution."""

from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import subprocess


ROOT = Path(__file__).resolve().parent.parent
DRIVER = ROOT / "tools/llvm"
RUNTIME = ROOT / "translator/runtime"


def link(tree, program, flags, native=()):
    command = [DRIVER, "c++", "-std=c++20", *flags, "-I", RUNTIME, "-I", tree]

    def compile_unit(unit):
        output = unit.with_suffix(".o")
        subprocess.run([*command, "-c", unit, "-o", output], check=True)
        return output

    # Even a publication-only source has its own directory. Let Clang
    # compile the empty units during linking to avoid extra driver probes.
    active, empty = [tree / "launch.cpp"], []
    for unit in sorted(tree.rglob("unit.cpp")):
        (active if unit.read_bytes().startswith(b"#include") else empty).append(unit)
    with ThreadPoolExecutor(max_workers=6) as workers:
        objects = list(workers.map(compile_unit, active))
    subprocess.run([*command, *objects, *empty, *native, "-o", program], check=True)


def link_posix(tree, program, level, providers):
    flags = ["-pthread", level, "-Wall", "-Wextra", "-Werror"]
    objects = []
    for unit in providers:
        obj = tree / (Path(unit).stem + ".o")
        subprocess.run([DRIVER, "cc", "-std=c11", *flags, "-D_POSIX_C_SOURCE=200809L",
                        "-include", RUNTIME / "cod_native.h", "-include", "string.h",
                        "-c", ROOT / unit, "-o", obj], check=True)
        objects.append(obj)
    link(tree, program, flags, objects)


def build_command(translator, name, work, level="-O0"):
    entry = f"compiler/{name}/__main__.cod"
    tree = work / f"{name}.tree"
    program = work / name
    subprocess.run([translator, "cpp", ROOT, entry, tree], env={}, check=True)
    link_posix(tree, program, level, ("bundled/os/file/InputPosix.c",
                                      "bundled/os/file/StandardErrorPosix.c"))
    return program, entry
