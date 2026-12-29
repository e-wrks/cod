"""Run the diagnostic prefix through entry to append_visible_bytes."""
from pathlib import Path
import re
from subprocess import check_output, run
import sys

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE.parent))
from isolated import main, STRICT


def instrument(ir):
    # A copy for observation only. In this component just the lookup
    # returns i1 and takes two counted inputs, an offset and two loans.
    call = re.compile(rb"  (%\d+) = call i1 @[^ (]+\(\{ ptr, i64 \} %\d+, \{ ptr, i64 \} %\d+, "
                      rb"i64 %\d+, ptr (%\d+), ptr (%\d+)\)")
    changed, count = call.subn(rb"\g<0>\n  call void @snapshot(i1 zeroext \1, ptr \2, ptr \3)", ir)
    if count != 1:
        raise ValueError("expected a unique line lookup to observe")
    return changed + b"\ndeclare void @snapshot(i1 zeroext, ptr, ptr)\n"


def signature(ir):
    target = re.search(rb'^target triple = "(x86_64-.*linux-.*)"', ir, re.M)
    report = re.search(rb"zeroext i1 @report\(([^)]*)\)", ir)
    excerpt = re.search(rb"void @excerpt\(([^)]*)\)", ir)
    if not target or not report or not excerpt:
        raise ValueError("expected the private x86-64 Linux entry and excerpt boundary")
    def types(match):
        return [arg.split()[0] for arg in match[1].split(b",")]

    return target[1], types(report), types(excerpt)


# The 22 bytes and three starts of workloads/render/Report.cod.
SOURCE = b"?\n" + "界🚀".encode() + b'AB\t\0\xff\xc2\x80\\"\xe2\x82\r\n'
PREFIX = "界:".encode()
HEADER = b": error\n  "


def visit(probes, start, end, lookup, events, suffix, *, code=0, limit=128, prefix=PREFIX,
          starts=(0, 2, 22), source=SOURCE):
    args = (len(source), len(starts), start, end, 24, limit, len(prefix), *starts)
    data = (" ".join(map(str, args)) + "\n").encode() + source + prefix
    for path, trace in zip(probes, ("", lookup)):
        result = run([path], input=data, capture_output=True)
        if (result.returncode, result.stdout, result.stderr) != (code, prefix + suffix, (trace + events).encode()):
            raise ValueError((path, args, result.returncode, result.stdout, result.stderr))


def check(home, clang, ir):
    caller = HERE / "Caller.c"
    host = check_output([clang, *STRICT, "-S", "-emit-llvm", caller, "-o", "-"])
    if signature(ir) != signature(host) or not re.search(rb"void @snapshot\(i1 [^,]*zeroext", host):
        raise ValueError("private target mismatch")
    (home / "entry.ll").write_bytes(ir)
    (home / "observed.ll").write_bytes(instrument(ir))
    for opt in ("-O0", "-O2"):
        probes = []
        for name in ("entry", "observed"):
            path = home / (name + opt)
            run([clang, *STRICT, opt, caller, name + ".ll", "-o", path], cwd=home, check=True)
            probes.append(path)
        silent = "false\n0 calls 0 moves\n"
        visit(probes, 11, 10, "", silent, b"")
        visit(probes, 11, 23, "", silent, b"")
        visit(probes, 11, 14, "lookup 0 0 0 0\n", silent, b"", starts=())
        visit(probes, 11, 14, "lookup 0 2 10 0\n", silent, b"", starts=(0, 2, 23))
        visit(probes, 11, 14, "lookup 1 2 10 21\n", "excerpt 2 21\n5 calls 4 moves\n",
              b"2:10" + HEADER, prefix=b"")
        visit(probes, 22, 22, "lookup 1 3 1 22\n", "excerpt 22 22\n4 calls 2 moves\n",
              b"3:1" + HEADER)
        visit(probes, 0, 0, "lookup 1 1 1 0\n", "excerpt 0 0\n4 calls 2 moves\n",
              b"1:1" + HEADER, starts=(0,), source=b"")
        visit(probes, 11, 14, "lookup 1 2 10 21\n", "refused byte 48\n4 calls 1 moves\n",
              b"2:1", code=88, limit=7)
        visit(probes, 22, 22, "lookup 1 3 1 22\n", "refused byte 58\n4 calls 1 moves\n",
              b"3:1", code=88, limit=16)
        print(opt, "verified both copies, early and late misses, two refusals and four excerpt inputs")


if __name__ == "__main__":
    main(HERE, check, __doc__)
