"""Read the damaged file. Compare the POSIX borrow and a failing provider."""

import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory


SOURCE = b"""proc answer() -> UInt64 {
    val first <- ;
    val second <- ;
    return 42
}
"""
FIRST = b"""answer.cod:2:18: error
      val first <- ;
  unexpected ";"
  expected label "initializer"
"""
SECOND = b"""answer.cod:3:19: error
      val second <- ;
  unexpected ";"
  expected label "initializer"
"""


def check(binary, status, output, *args, fault=None, descriptor=subprocess.PIPE):
    result = subprocess.run(
        [binary, *args], cwd=binary.parent, env=dict(os.environ, FAULT=fault or "none"),
        stdout=subprocess.PIPE, stderr=descriptor,
    )
    if (result.returncode, result.stdout, result.stderr) != (status, b"", output):
        raise SystemExit(f"{fault or 'POSIX'}: {result}")


def build(unit, provider, binary):
    subprocess.run([
        os.environ.get("CC", "cc"), "-std=c11", "-Wall", "-Wextra", "-Werror", "-O1",
        "-D_POSIX_C_SOURCE=200809L", "-pthread", "-include", unit,
        "-include", "bundled/os/file/InputPosix.c", provider, "-o", binary,
    ], check=True)


def run(directory):
    seed = sys.argv[1] if len(sys.argv) > 1 else ".lake/build/bin/cod-lean"
    unit = Path(sys.argv[2]) if len(sys.argv) > 2 else directory / "answer.c"
    with unit.open("wb") as out:
        subprocess.run([seed, ".", "workloads/delivery/__main__.cod"], stdout=out, check=True)
    (directory / "answer.cod").write_bytes(SOURCE)
    direct = directory / "direct"
    build(unit, "bundled/os/file/StandardErrorPosix.c", direct)
    check(direct, 1, FIRST + SECOND)
    check(direct, 1, FIRST + SECOND + b"host\n", "host")
    read, write = os.pipe()
    os.close(read)
    with os.fdopen(write, "wb") as broken:
        check(direct, 74, None, descriptor=broken)

    nested = directory / "nested"
    build(unit, "workloads/delivery/Fault.c", nested)
    check(nested, 1, FIRST + SECOND + b"host\n", "host")
    for fault, prefix in [
        ("acquire", b""), ("first", b""), ("second", FIRST),
        ("partial", FIRST[:7]), ("flush", b""),
    ]:
        check(nested, 74, prefix + b"host\n", "host", fault=fault)


if __name__ == "__main__":
    with TemporaryDirectory() as work:
        run(Path(work))
    print("verified both findings, stderr delivery, checked failures and restoration")
