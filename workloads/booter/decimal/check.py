"""Build the isolated position renderer and run the linked observer."""
from pathlib import Path
import re
from subprocess import check_output, run
import sys

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE.parent))
from isolated import main, STRICT


def boundary(ir):
    call = re.search(rb"void @render\(([^)]*)\)", ir)
    target = re.search(rb'^target triple = "(x86_64-.*linux-.*)"', ir, re.M)
    if not call or not target or [p.split()[0] for p in call[1].split(b",")] != [b"ptr", b"i64", b"ptr"]:
        raise ValueError("expected the private x86-64 Linux render signature")
    return target[1]


def observe(probe, line, column, slot, prefix, ceiling, status, suffix, events):
    data = f"{line} {column} {slot} {ceiling} {prefix}\n".encode()
    result = run([probe], input=data, capture_output=True)
    if (result.returncode, result.stdout, result.stderr) != (status, (prefix + suffix).encode(), events.encode()):
        raise ValueError((data, result.returncode, result.stdout, result.stderr))


def check(home, clang, ir):
    caller = HERE / "Caller.c"
    signature = check_output([clang, *STRICT, "-S", "-emit-llvm", caller, "-o", "-"])
    if boundary(ir) != boundary(signature):
        raise ValueError("private target mismatch")
    (home / "position.ll").write_bytes(ir)
    maximum = 2**64 - 1
    for opt in ("-O0", "-O2"):
        probe = home / ("probe" + opt)
        run([clang, *STRICT, opt, caller, "position.ll", "-o", probe], cwd=home, check=True)
        for line, column in [(0, 0), (2, 10), (37, 97), (10, 100)]:
            suffix = f"{line}:{column}"
            observe(probe, line, column, 8, "file.cod:", 128, 0, suffix, f"{len(suffix)} calls 1 moves\n")
        observe(probe, maximum, maximum, 32, "界:", 128, 0, f"{maximum}:{maximum}", "41 calls 4 moves\n")
        observe(probe, maximum, maximum, 24, "file.cod:", 18, 88, "184467440",
                "refused byte 55\n10 calls 1 moves\n")
        observe(probe, 37, 97, 32, "file.cod:", 11, 88, "37", "refused byte 58\n3 calls 1 moves\n")
        print(opt, "verified both fields, recursive digits, relocation and two refused appends")


if __name__ == "__main__":
    main(HERE, check, __doc__)
