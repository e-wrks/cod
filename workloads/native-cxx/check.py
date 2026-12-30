"""Exercise the packaged tools and a separately compiled C interface on Linux."""

import os
from pathlib import Path
import subprocess
import tempfile


HERE = Path(__file__).resolve().parent
DRIVER = HERE.parents[1] / "tools/llvm"
CONFIG = Path(os.environ["LLVM_CONFIG"])
PREFIX = CONFIG.parent.parent
DEVEL = Path(os.environ.get("LLVM_DEVEL", PREFIX))
ENV = {"PATH": str(PREFIX / "bin"), "LLVM_CONFIG": str(CONFIG), "LLVM_DEVEL": str(DEVEL)}


def run(*args, env=ENV):
    return subprocess.run(args, text=True, stdout=subprocess.PIPE, check=True, env=env).stdout


def require(found, message):
    if not found:
        raise SystemExit(message)


def build(work):
    # No inherited compiler flags, host development directories or library path.
    for mode, standard, source, output, header, root in (
        ("cc", "c11", "client.c", "client.o", "stdio.h", PREFIX),
        ("c++", "c++20", "provider.cc", "provider.o", "vector", DEVEL),
    ):
        deps = work / "deps"
        run(DRIVER, mode, "-std=" + standard, "-O0", "-Wall", "-Wextra", "-Werror",
            "-MD", "-MF", deps, "-c", HERE / source, "-o", work / output)
        headers = deps.read_text()
        require(any(str(root) + "/" in line and "/" + header in line
                    for line in headers.splitlines()), headers)
        require(" /usr/include/" not in headers and " /usr/local/include/" not in headers, headers)

    exe = work / "client"
    objects = run(DRIVER, "c++", "-Wl,-t", work / "client.o", work / "provider.o", "-o", exe)
    for name in ("Scrt1.o", "crti.o", "crtbeginS.o", "crtendS.o", "crtn.o",
                 "libc.so", "libstdc++.so", "libgcc_s.so.1"):
        require(any(line.startswith(str(PREFIX) + "/") and line.endswith("/" + name)
                    for line in objects.splitlines()), f"missing packaged {name}\n{objects}")
    loaded = run(exe, env={"LD_TRACE_LOADED_OBJECTS": "1"})
    for name in ("libstdc++.so.6", "libgcc_s.so.1"):
        require(f"{name} => {PREFIX}/lib/{name} " in loaded, loaded)
    require(run(exe, env={}) == "42\n", "incorrect C interface result")
    print("C11 and C++20 linked, selected 42 and translated a bounds failure")


with tempfile.TemporaryDirectory() as directory:
    build(Path(directory))
