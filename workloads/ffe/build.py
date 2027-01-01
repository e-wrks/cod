"""Build the one-file formatter with the verified seed and packaged native tools."""

from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "translator"))
from units import link_posix


def build(seed, work, entry="ffe/__main__.cod"):
    work.mkdir(parents=True, exist_ok=True)
    tree = work / "ffe.tree"
    program = work / "ffe"
    subprocess.run([seed, "cpp", ROOT, entry, tree], env={}, check=True)
    link_posix(tree, program, "-O0", ("bundled/os/file/InputPosix.c",
                                      "bundled/os/file/StandardInputPosix.c",
                                      "bundled/os/file/StandardErrorPosix.c",
                                      "bundled/os/file/StandardOutputPosix.c"))
    return program


if __name__ == "__main__":
    print(build(Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve()))
