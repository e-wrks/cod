"""Run the diagnostic renderer to its custom and expected list entries."""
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
    valid = re.search(rb"i64 @valid_span\(([^)]*)\)", ir)
    copy = re.search(rb"i64 @append_span\(([^)]*)\)", ir)
    observe = re.search(rb"void @observe_entry\(([^)]*)\)", ir)
    if not target or not report or not valid or not copy or not observe:
        raise ValueError("expected the private x86-64 Linux entry, UTF-8 leaves and observer")
    def types(match):
        return [arg.split()[0] for arg in match[1].split(b",")]

    return target[1], types(report), types(valid), types(copy), types(observe)


# The 22 bytes and three starts of workloads/render/Report.cod.
SOURCE = b"?\n" + "界🚀".encode() + b'AB\t\0\xff\xc2\x80\\"\xe2\x82\r\n'
PREFIX = "界:".encode()
HEADER = b": error\n  "
DETAIL = b"2:10" + HEADER + "界🚀AB".encode() + br'\t\x00\xFF\xC2\x80\\\"\xE2\x82\r' + b"\n"
QUOTED = DETAIL + br'  unexpected "\t\x00\xFF"' + b"\n"
FIRST = "span 2 5 1\nspan 5 9 1\n"
ATTEMPTS = FIRST + "span 9 10 1\nspan 10 11 1\nspan 18 21 0\n"


def visit(probes, start, end, lookup, events, suffix, *, code=0, limit=128, prefix=PREFIX,
          starts=(0, 2, 22), source=SOURCE, flags=()):
    args = (len(source), len(starts), start, end, 24, limit, len(prefix), *starts)
    data = (" ".join(map(str, args)) + "\n").encode() + source + prefix
    for path, trace in zip(probes, ("", lookup)):
        result = run([path, *flags], input=data, capture_output=True)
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
        point = "lookup 1 2 10 21\n"
        visit(probes, 11, 14, point, ATTEMPTS + "expected\n32 calls 6 moves\n", DETAIL, prefix=b"")
        visit(probes, 22, 22, "lookup 1 3 1 22\n", "expected\n5 calls 3 moves\n",
              b"3:1" + HEADER + b"\n")
        visit(probes, 0, 0, "lookup 1 1 1 0\n", "expected\n5 calls 3 moves\n",
              b"1:1" + HEADER + b"\n", starts=(0,), source=b"")
        visit(probes, 0, 0, "lookup 1 1 1 1\n", "expected\n8 calls 3 moves\n",
              b"1:1" + HEADER + b"\\xC2\n", starts=(0, 2), source=b"\xc2\n")
        visit(probes, 0, 0, "lookup 1 1 1 1\n", "span 0 1 1\nexpected\n6 calls 3 moves\n",
              b"1:1" + HEADER + b"?\n", starts=(0,), source=b"?")
        visit(probes, 0, 0, "lookup 1 1 1 2\n", "span 0 2 1\nexpected\n6 calls 3 moves\n",
              b"1:1" + HEADER + b"\xc2\xa0\n", starts=(0,), source=b"\xc2\xa0")
        visit(probes, 11, 14, "lookup 1 2 10 21\n", "refused byte 48\n4 calls 1 moves\n",
              b"2:1", code=88, limit=7)
        visit(probes, 22, 22, "lookup 1 3 1 22\n", "refused byte 58\n4 calls 1 moves\n",
              b"3:1", code=88, limit=16)
        visit(probes, 11, 14, point, FIRST + "refused byte 240\n7 calls 5 moves\n",
              DETAIL[:17], code=88, prefix=b"", limit=17)
        visit(probes, 11, 14, point, ATTEMPTS + "refused byte 50\n27 calls 6 moves\n",
              DETAIL[:48], code=88, prefix=b"", limit=48)
        visit(probes, 11, 14, point, ATTEMPTS + "refused byte 10\n32 calls 6 moves\n",
              DETAIL[:55], code=88, prefix=b"", limit=55)
        # The same EOF span with a custom head and with that link cleared.
        eof = b"3:1" + HEADER + b"\n"
        visit(probes, 22, 22, "lookup 1 3 1 22\n", "custom\n5 calls 3 moves\n",
              eof, flags=("--custom", "--end"))
        visit(probes, 22, 22, "lookup 1 3 1 22\n", "expected\n6 calls 4 moves\n",
              eof + b"  unexpected end of input\n", flags=("--end",))
        details = ("--bytes", "--expected")
        visit(probes, 11, 14, point, ATTEMPTS + "custom\n32 calls 6 moves\n",
              DETAIL, prefix=b"", flags=(*details, "--custom"))
        visit(probes, 11, 14, point, ATTEMPTS + "expected\n41 calls 7 moves\n",
              QUOTED, prefix=b"", flags=details)
        for attempt, (limit, byte) in enumerate(((56, 32), (70, 92), (72, 92), (74, 48), (75, 48),
                                                 (76, 92), (78, 70), (79, 70), (80, 34)), 33):
            events = f"refused byte {byte}\n{attempt} calls {6 if limit == 56 else 7} moves\n"
            visit(probes, 11, 14, point, ATTEMPTS + events, QUOTED[:limit],
                  code=88, prefix=b"", limit=limit, flags=details)
        print(opt, "verified both copies, the excerpt, both list entries and nine post-LF refusals")


if __name__ == "__main__":
    main(HERE, check, __doc__)
