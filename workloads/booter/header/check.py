"""Render a supplied diagnostic with its source, starts and list links."""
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
    if not target or not report or not valid or not copy:
        raise ValueError("expected the private x86-64 Linux entry and UTF-8 leaves")
    def types(match):
        return [arg.split()[0] for arg in match[1].split(b",")]

    return target[1], types(report), types(valid), types(copy)


# The 22 bytes and three starts of workloads/render/Report.cod.
SOURCE = b"?\n" + "界🚀".encode() + b'AB\t\0\xff\xc2\x80\\"\xe2\x82\r\n'
PREFIX = "界:".encode()
HEADER = b": error\n  "
DETAIL = b"2:10" + HEADER + "界🚀AB".encode() + br'\t\x00\xFF\xC2\x80\\\"\xE2\x82\r' + b"\n"
QUOTED = DETAIL + br'  unexpected "\t\x00\xFF"' + b"\n"
NAME = b'1:1: error\n  ?\n  unexpected "?"\n  expected label "name"\n'
FULL = QUOTED + b'  expected "a" or "z" or label "value" or end of input\n'
PRIOR = 2 * NAME + FULL
FIRST = "span 2 5 1\nspan 5 9 1\n"
ATTEMPTS = FIRST + "span 9 10 1\nspan 10 11 1\nspan 18 21 0\n"


def visit(probes, start, end, lookup, events, suffix, *, code=0, limit=128, prefix=PREFIX,
          starts=(0, 2, 22), source=SOURCE, flags=(), messages=(), items=()):
    args = (len(source), len(starts), start, end, 24, limit, len(prefix), *starts)
    if messages:
        args += (len(messages), *map(len, messages))
        flags += ("--messages",)
    if items:
        args += (len(items),)
        for kind, text in items:
            args += (kind, len(text))
        flags += ("--expected",)
    data = ((" ".join(map(str, args)) + "\n").encode() + source + b"".join(messages) +
            b"".join(text for _, text in items) + prefix)
    for path, trace in zip(probes, ("", lookup)):
        result = run([path, *flags], input=data, capture_output=True)
        if (result.returncode, result.stdout, result.stderr) != (code, prefix + suffix, (trace + events).encode()):
            raise ValueError((path, args, result.returncode, result.stdout, result.stderr))


def ascii_spans(length):
    return "".join(f"span {i} {i + 1} 1\n" for i in range(length))


def expectations(probes):
    token, label, end = 0, 1, 2
    one = ascii_spans(1)
    byte = ("--bytes",)
    # Two distinct nodes exhaust the distinct spellings before the count.
    names = ((label, b"name"), (label, b"name"))
    name_events = 2 * one + ascii_spans(4)
    visit(probes, 0, 1, "lookup 1 1 1 1\n", name_events + "true\n18 calls 7 moves\n",
          NAME, prefix=b"", flags=byte, items=names)
    visit(probes, 0, 1, "lookup 1 1 1 1\n", name_events + "refused byte 10\n18 calls 7 moves\n",
          NAME[:-1], prefix=b"", flags=byte, items=names, limit=55, code=88)
    # The detail report has no duplicates. Refuse the separator, l in value, or final LF.
    choices = ((label, b"value"), (end, b""), (token, b"z"), (token, b"a"))
    point = "lookup 1 2 10 21\n"
    events = ATTEMPTS + 2 * one + ascii_spans(5)
    visit(probes, 11, 14, point, events + "true\n61 calls 8 moves\n",
          FULL, prefix=b"", flags=byte, items=choices, limit=137)
    for cap, attempts, refused, calls, moves in (
            (96, ATTEMPTS + one, 32, 46, 7), (116, ATTEMPTS + 2 * one + ascii_spans(3), 108, 55, 8),
            (136, events, 10, 61, 8)):
        trace = attempts + f"refused byte {refused}\n{calls} calls {moves} moves\n"
        visit(probes, 11, 14, point, trace, FULL[:cap], prefix=b"", flags=byte, items=choices,
              limit=cap, code=88)
    visit(probes, 0, 0, "lookup 1 1 1 0\n", 2 * one + "true\n14 calls 6 moves\n",
          b'1:1' + HEADER + b'\n  expected "a" or "z"\n', prefix=b"", source=b"", starts=(0,),
          items=((token, b"z"), (token, b"a")))
    visit(probes, 0, 0, "lookup 1 1 1 0\n", 2 * one + "true\n15 calls 6 moves\n",
          b'1:1' + HEADER + b'\n  expected "a" or label "a"\n', prefix=b"", source=b"", starts=(0,),
          items=((label, b"a"), (token, b"a")))

    # The Delimited expression workload. A whole span must fit before the closing quote.
    expression = ((token, b"+"), (token, "⊕".encode()), (token, b"<"), (label, b"semicolon"))
    rendered = '1:2: error\n  a?\n  unexpected "?"\n  expected "+" or "<" or "⊕" or label "semicolon"\n'.encode()
    until_operator = ascii_spans(2) + "span 1 2 1\n" + 2 * one + "span 0 3 1\n"
    options = dict(prefix=b"", flags=byte, items=expression, starts=(0,), source=b"a?")
    visit(probes, 1, 2, "lookup 1 1 2 2\n", until_operator + ascii_spans(9) + "true\n36 calls 7 moves\n",
          rendered, **options)
    for limit in (59, 60, 61):
        visit(probes, 1, 2, "lookup 1 1 2 2\n", until_operator + "refused byte 226\n21 calls 7 moves\n",
              rendered[:59], code=88, limit=limit, **options)
    visit(probes, 1, 2, "lookup 1 1 2 2\n", until_operator + "refused byte 34\n22 calls 7 moves\n",
          rendered[:62], code=88, limit=62, **options)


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
        visit(probes, 11, 14, point, ATTEMPTS + "true\n32 calls 6 moves\n", DETAIL, prefix=b"")
        visit(probes, 22, 22, "lookup 1 3 1 22\n", "true\n5 calls 3 moves\n",
              b"3:1" + HEADER + b"\n")
        visit(probes, 0, 0, "lookup 1 1 1 0\n", "true\n5 calls 3 moves\n",
              b"1:1" + HEADER + b"\n", starts=(0,), source=b"")
        visit(probes, 0, 0, "lookup 1 1 1 1\n", "true\n8 calls 3 moves\n",
              b"1:1" + HEADER + b"\\xC2\n", starts=(0, 2), source=b"\xc2\n")
        visit(probes, 0, 0, "lookup 1 1 1 1\n", "span 0 1 1\ntrue\n6 calls 3 moves\n",
              b"1:1" + HEADER + b"?\n", starts=(0,), source=b"?")
        visit(probes, 0, 0, "lookup 1 1 1 2\n", "span 0 2 1\ntrue\n6 calls 3 moves\n",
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
        found = "lookup 1 3 1 22\n"
        attempts = [f"span {i} {i + 1} 1\n" for i in (0, 1, 2, 4, 5, 6)]
        first = "".join(attempts[:3])
        whole = "".join(attempts)
        text = b"  bad\\nend\n"
        visit(probes, 22, 22, found, whole + "true\n14 calls 1 moves\n",
              eof + text, prefix=PRIOR, limit=274, flags=("--end",), messages=(b"bad\nend",))
        # Nine whole appends. Validation of a printable byte precedes its attempted write.
        for attempt, (limit, byte, spans) in enumerate((
                (263, 32, 0), (265, 98, 1), (266, 97, 2), (267, 100, 3), (268, 92, 3),
                (270, 101, 4), (271, 110, 5), (272, 100, 6), (273, 10, 6)), 6):
            events = "".join(attempts[:spans]) + f"refused byte {byte}\n{attempt} calls 1 moves\n"
            visit(probes, 22, 22, found, events, eof + text[:limit - 263], code=88,
                  prefix=PRIOR, limit=limit, flags=("--end",), messages=(b"bad\nend",))
        visit(probes, 22, 22, found, "true\n7 calls 1 moves\n",
              eof + b"  \n", prefix=PRIOR, limit=266, flags=("--end",), messages=(b"",))
        visit(probes, 22, 22, found, first + whole * 2 + "true\n28 calls 1 moves\n",
              eof + b"  bad\n  bad\\tend\n" + text, prefix=PRIOR, limit=300, flags=("--end",),
              messages=(b"bad\nend", b"bad\tend", b"bad", b"bad\nend"))
        visit(probes, 22, 22, "lookup 1 3 1 22\n", "true\n6 calls 4 moves\n",
              eof + b"  unexpected end of input\n", flags=("--end",))
        details = ("--bytes",)
        visit(probes, 11, 14, point, ATTEMPTS + whole + "true\n41 calls 7 moves\n",
              DETAIL + b"  bad\\tend\n", prefix=b"", flags=details, messages=(b"bad\tend",),
              items=((1, b"hidden"),))
        visit(probes, 11, 14, point, ATTEMPTS + "true\n41 calls 7 moves\n",
              QUOTED, prefix=b"", flags=details)
        for attempt, (limit, byte) in enumerate(((56, 32), (70, 92), (72, 92), (74, 48), (75, 48),
                                                 (76, 92), (78, 70), (79, 70), (80, 34)), 33):
            events = f"refused byte {byte}\n{attempt} calls {6 if limit == 56 else 7} moves\n"
            visit(probes, 11, 14, point, ATTEMPTS + events, QUOTED[:limit],
                  code=88, prefix=b"", limit=limit, flags=details)
        expectations(probes)
        print(opt, "verified both copies, custom and expected output, duplicate and final LF, refused UTF-8")


if __name__ == "__main__":
    main(HERE, check, __doc__)
