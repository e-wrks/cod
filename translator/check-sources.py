"""Check the two real command roots and request-sensitive discovery."""

from pathlib import Path
import subprocess
import sys
import tempfile


ROOT = Path(__file__).resolve().parent.parent
EXE = Path(sys.argv[1]).resolve(strict=True)


def read(root, entry, failure=None):
    run = subprocess.run([EXE, "sources", root, entry], env={}, capture_output=True, text=True)
    if failure is not None:
        if run.returncode == 0 or run.stdout or failure not in run.stderr:
            raise SystemExit(run)
        return
    if run.returncode or run.stderr:
        raise SystemExit(run)
    files = run.stdout.splitlines()
    if len(files) != len(set(files)) or entry not in files:
        raise SystemExit(files)
    return set(files)


def check_command(cmd):
    entry = f"compiler/{cmd}/__main__.cod"
    files = read(ROOT, entry)
    shared = files - {entry}
    required = {"compiler/Command.cod", "compiler/Parser.cod", "bundled/pcl/__modu__.cod",
                "bundled/os/__modu__.cod", "bundled/os/file/StandardError.cod"}
    if not required <= shared or any(p.endswith("/__main__.cod") for p in shared):
        raise SystemExit(files)
    print(cmd, len(files), "sources including", sum(p.startswith("bundled/pcl/") for p in files), "pcl")
    return shared


if check_command("cfe") != check_command("cod"):
    raise SystemExit("command dependencies differ")

with tempfile.TemporaryDirectory() as work:
    root = Path(work)
    entry = root / "__main__.cod"
    (root / "bundled").mkdir()
    (root / "lib").mkdir()
    entry.write_text('using "lib" f\n', encoding="utf-8")
    interface = root / "lib/__modu__.cod"
    interface.write_text('"""界"""\r\ndefault {}\r\nexport from "./../A.cod" f\n', encoding="utf-8")
    (root / "A.cod").write_text('export func f() -> Int32 { 42 }\n', encoding="utf-8")
    (root / "bundled/A.cod").write_text('default {}\n', encoding="utf-8")
    expected = {entry.name, "lib/__modu__.cod", "A.cod"}
    if read(root, entry.name) != expected:
        raise SystemExit("relative selection left the caller's root")
    # Seeing the file through a relative edge must not suppress a
    # conflicting second resolution through an ordinary request.
    interface.write_text(interface.read_text(encoding="utf-8") + 'using "./B.cod" g\n', encoding="utf-8")
    (root / "lib/B.cod").write_text('using "A.cod" f\n', encoding="utf-8")
    read(root, entry.name, "conflicting providers")
    (root / "A.cod").unlink()
    (root / "A.cod").symlink_to("absent")
    read(root, entry.name, "A.cod")
