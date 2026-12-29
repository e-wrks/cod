"""Compile just the payload graph and observe the linked copy."""
from pathlib import Path
import re
from subprocess import check_output, run
import sys

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE.parent))
from isolated import main, STRICT


def boundary(ir):
    target = re.search(rb'^target triple = "(x86_64-.*linux-.*)"', ir, re.M)
    call = re.search(rb"(?:define|declare) \{ ptr, i64 \} @copy_payload\(([^)]*)\)", ir)
    if not target or not call or [arg.split()[0] for arg in call[1].split(b",")] != [b"ptr", b"i64", b"ptr"]:
        raise ValueError("expected a counted view, owner and returned loan on x86-64 Linux")
    return target[1]


def marked(ir):
    # After the source load, relocate the destination backing before the store.
    lines = []
    for line in ir.splitlines():
        lines.append(line)
        if b" = load i8," in line:
            lines.append(b"  call void @observed(i32 82)")
    if lines.count(b"  call void @observed(i32 82)") != 1:
        raise ValueError("expected one source byte load")
    lines.append(b"declare void @observed(i32)")
    return b"\n".join(lines) + b"\n"


def observe(program, moving, payloads, refuse=False):
    offset = 1
    expected = b""
    events = b""
    for data in payloads:
        expected += f"{offset} {len(data)} {data.hex()}\n".encode()
        offset += 8 + len(data)
        if moving:
            events += b"R" * len(data)
    if refuse:
        payloads = [*payloads, b"next"]
        events += b"reservation\n"
    stream = f"{offset} {len(payloads)}\n".encode()
    stream += b"".join(f"{len(data)}\n".encode() + data for data in payloads)
    outcome = run([program], input=stream, capture_output=True)
    if (outcome.returncode, outcome.stdout, outcome.stderr) != (88 if refuse else 0, expected, events):
        raise ValueError((program, stream, outcome))


def check(home, clang, ir):
    signature = check_output([clang, *STRICT, "-S", "-emit-llvm", HERE / "Caller.c", "-o", "-"])
    if boundary(ir) != boundary(signature):
        raise ValueError("private target mismatch")
    token = "界".encode()
    for opt in ("-O0", "-O2"):
        for name, code in (("plain", ir), ("moving", marked(ir))):
            unit = home / (name + ".ll")
            unit.write_bytes(code)
            program = home / (name + opt)
            run([clang, *STRICT, opt, HERE / "Caller.c", unit, "-o", program], check=True)
            observe(program, name == "moving", [token, b"", b"note", token])
            observe(program, name == "moving", [b"", b"", bytes(range(256))])
            observe(program, name == "moving", [token, b""], refuse=True)
            observe(program, name == "moving", [], refuse=True)
        print(opt, "verified retained bytes, fresh empty targets, relocation and refused reservations")


if __name__ == "__main__":
    main(HERE, check, __doc__)
