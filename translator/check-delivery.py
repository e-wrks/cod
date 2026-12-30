"""Link the selected C leaves and observe the installed writer on each path."""

import os
from pathlib import Path
import subprocess
import sys
import tempfile


ROOT = Path(__file__).resolve().parent.parent
DRIVER = ROOT / "tools/llvm"
RUNTIME = ROOT / "translator/runtime"
EXE = Path(sys.argv[1]).resolve(strict=True)

USAGE = '''using "compiler/Command.cod" usage
using "os" { argv, exit }
exit(usage(argv[1]))
'''

# The same symbol has two live installations. The outer call must use
# the first session after any checked departure from the second.
NESTED = r'''using "compiler/Spelling.cod" text_bytes
using "os/file/StandardError.cod" { with_stderr, send }
using "std:exceptions" IOException
using "os" exit
proc inner() -> void {
    const ref bytes = text_bytes("inner record") where [here -> W]
    try { with_stderr() { send(bytes) } }
    catch (failure:const IOException) {}
}
proc outer() -> Int32 {
    const ref bytes = text_bytes("host\n") where [here -> W]
    try { with_stderr() { inner(); send(bytes) } }
    catch (failure:const IOException) { return 74 }
    return 1
}
exit(outer())
'''


def build(root, source, provider, level):
    (root / "__main__.cod").write_text(source, encoding="utf-8")
    cpp = root / "program.cpp"
    with cpp.open("wb") as out:
        subprocess.run([EXE, "cpp", root, "__main__.cod"], env={}, stdout=out, check=True)
    flags = ["-pthread", level, "-Wall", "-Wextra", "-Werror"]
    obj = root / "provider.o"
    program = root / "program"
    subprocess.run([DRIVER, "cc", "-std=c11", *flags, "-D_POSIX_C_SOURCE=200809L",
                    "-include", RUNTIME / "cod_native.h", "-include", "string.h",
                    "-c", ROOT / provider, "-o", obj], check=True)
    subprocess.run([DRIVER, "c++", "-std=c++20", *flags, "-I", RUNTIME,
                    cpp, obj, "-o", program], check=True)
    return program


def expect(run, status, data):
    if run.returncode != status or run.stdout or run.stderr != data:
        raise SystemExit(f"expected {(status, data)}, got {run}")


with tempfile.TemporaryDirectory() as work:
    root = Path(work)
    for name in ("compiler", "bundled"):
        (root / name).symlink_to(ROOT / name)
    for level in ("-O0", "-O2"):
        command = build(root, USAGE, "bundled/os/file/StandardErrorPosix.c", level)
        for form in ("cfe ROOT ENTRY BUNDLED OUTPUT", "cod ROOT ENTRY BUNDLED", "", "a界🙌"):
            expect(subprocess.run([command, form], capture_output=True, env={}),
                   1, b"usage: " + form.encode() + b"\n")

        expect(subprocess.run([command, "closed"], stdout=subprocess.PIPE,
                              preexec_fn=lambda: os.close(2), env={}), 74, None)
        reader, writer = os.pipe()
        os.close(reader)
        with os.fdopen(writer, "wb") as pipe:
            expect(subprocess.run([command, "broken"], stdout=subprocess.PIPE,
                                  stderr=pipe, env={}), 74, None)

        nested = build(root, NESTED, "workloads/delivery/Fault.c", level)
        for mode, sent in (("none", b"inner record"), ("acquire", b""), ("first", b""),
                           ("partial", b"inner r"), ("flush", b"")):
            env = dict(FAULT=mode, REPORT_COUNT="1", REPORT_1="inner record")
            expect(subprocess.run([nested], capture_output=True, env=env), 1, sent + b"host\n")
        print(level, "usage bytes, checked I/O and nested restoration passed")
