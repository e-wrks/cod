"""Read the damaged file. Compare the POSIX borrow and a failing provider."""

import os
from pathlib import Path
import shutil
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


PRIVATE = (
    b"""Private.cod:1:38: error
  using \\"./Grammar.cod\\" Grammar as P { @active }
  expected a public symbol of Grammar from bundled/pcl/Parsing.cod Parsing
  Parsing::@active defined at bundled/pcl/Parsing.cod:33:10.
""",
    b"""Private.cod:3:43: error
  export proc bad() -> UInt64 { return P :: @active.run.cuts }
  no visible member P::@active from bundled/pcl/Parsing.cod Parsing
  Parsing::@active defined at bundled/pcl/Parsing.cod:33:10.
""",
    """bundled/pcl/Parsing.cod:33:10: error
      view @active:Context[S, P] ∀[const owner S, owner P],
  Not exported, conflicting with public access requested from Private.cod:1:38.
  Also requested from Private.cod:3:43.
""".encode(),
)


def check(binary, status, output, *args, fault=None, records=(), descriptor=subprocess.PIPE):
    env = dict(os.environ, FAULT=fault or "none")
    for index, record in enumerate(records, 1):
        env[f"REPORT_{index}"] = record.decode()
    env["REPORT_COUNT"] = str(len(records))
    result = subprocess.run(
        [binary, *args], cwd=binary.parent, env=env,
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
    retry = Path(sys.argv[3]) if len(sys.argv) > 3 else directory / "retry.c"
    with retry.open("wb") as out:
        subprocess.run([seed, ".", "workloads/delivery/retry/__main__.cod"], stdout=out, check=True)
    receiver = directory / "receiver"
    build(retry, "workloads/delivery/retry/First.c", receiver)
    result = subprocess.run([receiver], capture_output=True, check=True)
    assert result.stdout == b"2\n1\n74\n74\n" and result.stderr == b"ok", result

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
    shutil.copytree("bundled", directory / "bundled")
    writers = directory / "writers"
    writers.mkdir()
    for name in ("Private.cod", "Grammar.cod"):
        shutil.copyfile(Path("workloads/projects/writers") / name, writers / name)
    rates = tuple(record.replace(b"answer.cod", entry.encode()) for record in (FIRST, SECOND))
    for args, records in [((), (FIRST, SECOND)), (("project", entry), rates),
                          (("writers", "Private.cod"), PRIVATE)]:
        full = b"".join(records)
        check(direct, 1, full, *args)
        check(direct, 1, full + b"host\n", *args, "host")
        read, write = os.pipe()
        os.close(read)
        with os.fdopen(write, "wb") as broken:
            check(direct, 74, None, *args, descriptor=broken)

        check(nested, 1, full + b"host\n", *args, "host", records=records)
        first = records[0]
        failures = [("acquire", b""), ("first", b""), ("second", first),
                    ("partial", first[:7]), ("flush", b"")]
        if len(records) == 3:
            clients = first + records[1]
            failures.extend([("third", clients), ("partial-third", clients + records[2][:7])])
        for fault, prefix in failures:
            check(nested, 74, prefix + b"host\n", *args, "host", fault=fault, records=records)


if __name__ == "__main__":
    with TemporaryDirectory() as work:
        run(Path(work))
    print("verified live and retained findings, checked reads, stderr delivery and restoration")
