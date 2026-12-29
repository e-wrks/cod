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
    nested = directory / "nested"
    build(unit, "workloads/delivery/Fault.c", nested)

    # Use a different relative name to check the retained source path.
    entry = "rates/账单.cod"
    source = directory / "project" / entry
    source.parent.mkdir(parents=True)
    source.write_bytes(SOURCE)
    # No inner borrow on a missing entry or a checked read failure.
    for name, code in [("missing.cod", 2), ("rates", 3)]:
        check(direct, code, b"", "project", name)
        check(direct, code, b"host\n", "project", name, "host")
    for args, path in [((), b"answer.cod"), (("project", entry), entry.encode())]:
        first = FIRST.replace(b"answer.cod", path)
        second = SECOND.replace(b"answer.cod", path)
        check(direct, 1, first + second, *args)
        check(direct, 1, first + second + b"host\n", *args, "host")
        read, write = os.pipe()
        os.close(read)
        with os.fdopen(write, "wb") as broken:
            check(direct, 74, None, *args, descriptor=broken)

        check(nested, 1, first + second + b"host\n", *args, "host")
        for fault, prefix in [
            ("acquire", b""), ("first", b""), ("second", first),
            ("partial", first[:7]), ("flush", b""),
        ]:
            check(nested, 74, prefix + b"host\n", *args, "host", fault=fault)


if __name__ == "__main__":
    with TemporaryDirectory() as work:
        run(Path(work))
    print("verified live and retained findings, checked reads, stderr delivery and restoration")
