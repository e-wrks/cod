"""Translate CoD, compile the emitted program, observe process results."""

from pathlib import Path
import subprocess
import sys
import tempfile


ROOT = Path(__file__).resolve().parent.parent
EXE = Path(sys.argv[1]).resolve(strict=True)


def translate(root, source, error=None):
    (root / "__main__.cod").write_bytes(source)
    result = subprocess.run([EXE, "cpp", root, "__main__.cod"], env={}, capture_output=True)
    if error:
        if not result.returncode or result.stdout or error not in result.stderr:
            raise SystemExit(result)
        return
    if result.returncode or result.stderr or not result.stdout:
        raise SystemExit(result)
    return result.stdout


def check(root, source, cases):
    cpp = root / "program.cpp"
    cpp.write_bytes(translate(root, source))
    program = root / "program"
    for level in ("-O0", "-O2"):
        subprocess.run([ROOT / "tools/llvm", "c++", "-std=c++20", "-Wall", "-Wextra",
                        "-Werror", level, cpp, "-o", program], check=True)
        for args, status in cases:
            run = subprocess.run([program, *args], env={}, capture_output=True)
            if run.returncode != status or run.stdout or run.stderr:
                raise SystemExit(f"{level} expected {status}, got {run}")


with tempfile.TemporaryDirectory() as work:
    root = Path(work)
    (root / "bundled").symlink_to(ROOT / "bundled")
    operand = (ROOT / "workloads/projects/types/RequireOperand.cod").read_bytes()
    check(root, operand, [([], 64), ([""], 0), (["a", "b"], 0)])

    # The dependency initializes first. Both routes to stop and arguments
    # preserve the original declarations, even beside a local proc exit.
    (root / "Operand.cod").write_bytes(
        b'export from "os" { argv as arguments, exit as stop };\n' + operand)
    use = (b'using "./Operand.cod" { arguments, stop }\n'
           b'using "os/__modu__.cod" { argv as arguments, exit as stop }\n'
           b'using "cod/operators" (==)\n')
    check(root, use + b'proc exit() -> void {}\nexit()\n'
          b'if (arguments.size == 5) { stop(42) }\nstop(19)\n',
          [([], 64), ([""], 19), (["a", "b", "", "d"], 42)])

    translate(root, b'proc exit() -> void {}\nexit(42)', b'unsupported invocation')
    translate(root, b'using "os" exit\nexit(2147483648)', b'literal out of range')
    translate(root, operand.replace(b'(>), ', b''), b'unknown or unsupported name')
    translate(root, operand + b'unknown()', b'unknown or unsupported name')
print("launch and process exit passed")
