"""Check reconstruction, replacement, syntax and delivery with the actual seed-built clients."""

from concurrent.futures import ThreadPoolExecutor
from itertools import product
import fcntl
import os
from pathlib import Path
import socket
import subprocess
import sys
from tempfile import TemporaryDirectory

from build import ROOT, build


def invoke(command, path):
    return subprocess.run([command, path], capture_output=True, env={}, timeout=90)


def round_trip(command, path, source, expected=None, result=None):
    result = result or invoke(command, path)
    if result.returncode or result.stderr:
        raise AssertionError((source, result))
    if expected is not None:
        assert result.stdout == expected, (source, result.stdout, expected)
    assert all(len(line) <= 100 for line in result.stdout.decode().split("\n")), source
    with TemporaryDirectory() as directory:
        copy = Path(directory) / path.name
        copy.write_bytes(result.stdout)
        again = invoke(command, copy)
        assert (again.returncode, again.stdout, again.stderr) == (0, result.stdout, b""), source


def sums(command, path):
    def check(source, expected):
        path.write_text(source)
        round_trip(command, path, source, expected.encode())

    shipment = "export data Shipment"
    variants = ["Queued {}", "Dispatched { cartons:UInt64 }"]
    flat = shipment + " = " + " | ".join(variants)
    wrapped = shipment + "\n  = " + "\n  | ".join(variants) + "\n"
    check(flat.replace(" = ", " =\n"), wrapped)
    check(flat.replace(" | ", "\n| "), wrapped)
    check(flat.replace(" ", "   "), flat + "\n")
    check("data X = # first\n A{} # end\n | # second\n B{}",
          "data X\n  = # first\n    A {} # end\n  | # second\n    B {}\n")
    check('data X = A{}\n | """second""" B{}',
          'data X\n  = A {}\n  | """second"""\n    B {}\n')
    check("data X = A{\nx:UInt64,\n} | B{}\ndata Y=C{}|D{}",
          "data X\n  = A {\n        x:UInt64,\n    }\n  | B {}\ndata Y = C {} | D {}\n")
    head = "export data Maybe[(val | ref | ptr) T]"
    check(head + "= Nothing {}\n| Just { value:T };",
          head + "\n  = Nothing {}\n  | Just { value:T };\n")
    # Count the final close and semicolon. A late wrap must move the first marker.
    name = "界" * (100 - len("data X = A {} |  {};"))
    exact = "data X = A {} | " + name + " {};"
    check(exact, exact + "\n")
    check(exact.replace(name, name + "a"), "data X\n  = A {}\n  | " + name + "a {};\n")
    # Reduce all margins together. Preserve comment order and the whole identifier.
    for size, marker, start in [(96, "  ", "    "), (98, "", "  "), (100, "", "")]:
        name = "X" * size
        check("data X = # a\n A {} | " + name + " {}",
              "data X\n" + marker + "= # a\n" + start + "A {}\n" + marker + "|"
              + (" " if size < 100 else "\n") + name + "\n" + start + "{}\n")


def cases(command, path):
    def check(body, expected):
        source = "case x of { " + body + " }"
        path.write_text(source)
        round_trip(command, path, source, ("case x of {\n" + expected + "\n}\n").encode())

    check("0 -> 10; -1 -> 20; _ -> code", "    0 -> 10;\n    -1 -> 20\n    _ -> code")
    check("; 0 -> 10; ; -1 -> 20 _ -> code", "    ; 0 -> 10\n    ; -1 -> 20\n    ; _ -> code")
    check("1 -> 42; # 界\n -1 -> 3; _ -> throw;", "    1 -> 42; # 界\n    -1 -> 3\n    _ -> throw;")
    check("; _ -> throw; true -> 1", "    ; _ -> throw;\n    ; true -> 1")
    check("true -> { work() }; -1 -> a; (2) -> ok", "    true -> { work() }\n    -1 -> a\n    (2) -> ok")
    check("0 -> case y of { ; true -> 1 false -> 2 }; -1 -> 3",
          "    0 -> case y of {\n        ; true -> 1\n        ; false -> 2\n    };\n    -1 -> 3")
    check("; 1 -> case y of { 0 -> 3; -1 -> 4 }; _ -> 1",
          "    ; 1 -> case y of {\n        0 -> 3;\n        -1 -> 4\n    }\n    ; _ -> 1")
    check("1 -> lo .. audit(); true -> 1", "    1 -> lo .. audit()\n    true -> 1")
    name = "X" * 91
    check("0 -> " + name + "; -1 -> 2", "    0 ->\n    " + name + ";\n    -1 -> 2")
    for width in (94, 95, 100):
        name = "X" * width
        path.write_text("case x of { ; true -> 1 " + name + " -> 2 }")
        round_trip(command, path, name)

    finding = b"A direct case item must be an arm."

    def preview(body, expected, count=1):
        source = "case x of { " + body + " }"
        text = ("case x of {\n" + expected + "\n}\n").encode()
        for revision in (source.encode(), text):
            path.write_bytes(revision)
            result = invoke(command, path)
            assert result.returncode == 0 and result.stdout == text, (source, result)
            assert result.stderr.count(finding) == result.stderr.count(b": error") == count, result
            if body.startswith("audit"):
                position = b"1:13:" if revision != text else b"2:5:"
                assert result.stderr.startswith(position), result

    preview("audit(); true -> 1", "    audit();\n    true -> 1")
    preview("audit(); ; true -> 1", "    audit();\n    ; true -> 1")
    kept = "audit(  7  ) # 界\r\n  ;"
    preview(kept + " ; true -> 1 false -> 0", "    " + kept + "\n    ; true -> 1\n    ; false -> 0")
    preview("1 -> lo ..; audit(); true -> 1; log(  );",
            "    1 -> lo ..;\n    audit();\n    true -> 1;\n    log(  );", 2)
    for gap in (" # hi\n ", "; # hi\n ; "):
        preview("; 1 -> {} audit()" + gap + "true -> 1", "    ; 1 -> {}\n    audit(); # hi\n    ; true -> 1")
    preview("; 1 -> {} audit(); ; # hi\n true -> 1", "    ; 1 -> {}\n    audit();\n    ; # hi\n    true -> 1")

    # A nested case is a committed site even within a preserved statement.
    # Only the sibling outside that statement may change on the preview.
    local = "effect @g([arg P, A -> P] action k:[P -> B] in G) -> B {}"
    marked = local.replace("[arg", "∃[arg")
    for method in (local, marked):
        check("true -> { " + method + " }", "    true -> { " + marked + " }")
        check("; 1 -> {{ " + method + " }} _ -> throw;",
              "    ; 1 -> {{ " + marked + " }}\n    ; _ -> throw;")
    # A statement already supplies its subject in Statement.value. A
    # case expression carries it in child, separately from the arm body.
    for prefix, missing in [("", b"case arm body"), ("val a <- ", b"case result")]:
        for shape in ("{{ %s }}", "({{ %s }})"):
            head = prefix + "case " + shape + " of {"
            expected = head % marked + "\n    _ -> { " + marked + " }\n}\n"
            for subject, arm in product((local, marked), repeat=2):
                source = head % subject + " _ -> { " + arm + " } }"
                path.write_text(source)
                round_trip(command, path, source, expected.encode())
            path.write_text(head % local + " _ -> }")
            result = invoke(command, path)
            assert result.returncode == 1 and not result.stdout and missing in result.stderr, result

    # Keep the separator before a negative head and the fallback's own
    # terminator. The test inside the conditional belongs to the result.
    direct = "0 -> ({{ %s }}); -1 -> 7; _ -> throw;"
    formatted = "    0 -> ({{ " + marked + " }});\n    -1 -> 7\n    _ -> throw;"
    for method in (local, marked):
        check(direct % method, formatted)
        check("0 | ok -> if ({{ " + method + " }}) { 7 } else { 8 }; _ -> throw;",
              "    0 | ok -> if ({{ " + marked + " }}) { 7 } else { 8 }\n    _ -> throw;")
    preview("audit(  7  ); " + direct % local, "    audit(  7  );\n" + formatted)

    check("val n | -> n; _ -> throw;", "    val n | -> n\n    _ -> throw;")
    for method in (local, marked):
        check("val n | ({{ " + method + "; n }}) -> n; _ | -> throw;",
              "    val n | ({{ " + marked + "; n }}) -> n\n    _ | -> throw;")
    preview("audit(  7  ); 0 | {{ " + local + " }} -> 1; -1 -> 0; _ -> throw;",
            "    audit(  7  );\n    0 | {{ " + marked + " }} -> 1;\n    -1 -> 0\n    _ -> throw;")

    verbatim = "audit(  case y of { true -> { effect @g([arg P,A->P]action k:[P->B]in G)->B{} } }  );"
    preview(verbatim + " ; true -> { " + local + " }",
            "    " + verbatim + "\n    ; true -> { " + marked + " }")
    kept_call = "audit(  ) { effect @g([arg P,A->P]action k:[P->B]in G)->B{} };"
    preview(kept_call + " ; true -> { audit() { " + local + " } }",
            "    " + kept_call + "\n    ; true -> { audit() { " + marked + " } }")
    inline = "audit( () => {{ " + local + " }} );"
    preview(inline + " ; true -> { audit(() => {{ " + local + " }}) }",
            "    " + inline + "\n    ; true -> { audit(() => {{ " + marked + " }}) }")
    init = "init target(  ) {{ " + local + " }};"
    preview(init + " ; true -> { init target() {{ " + local + " }} }",
            "    " + init + "\n    ; true -> { init target() {{ " + marked + " }} }")
    committed = "case x of { true -> { " + local + " } }"
    for suffix, reason in [("\nval bad <- ;", b"2:12: error"), ("\nmore(", b"unexpected end of input")]:
        path.write_text(committed + suffix)
        result = invoke(command, path)
        assert result.returncode == 1 and not result.stdout and reason in result.stderr, result

    misplaced = "case x of { audit( 7 ); true -> 1 }"
    for suffix, error in [("\nval x <- ;", b"2:10: error"), ("\nmore(", b"unexpected end of input"),
                          ("\n#" + "界" * 100, b"2:1: cannot fit")]:
        path.write_text(misplaced + suffix)
        result = invoke(command, path)
        assert result.returncode == 1 and not result.stdout, result
        assert finding in result.stderr and error in result.stderr, result
    path.write_text("case x of { audit(" + " " * 96 + "); true -> 1 }")
    result = invoke(command, path)
    assert result.returncode == 1 and not result.stdout, result
    assert finding in result.stderr and b"1:13: cannot fit" in result.stderr, result
    path.write_text(misplaced)
    with open("/dev/full", "wb") as full:
        failed = subprocess.run([command, path], stdout=full, stderr=subprocess.PIPE, env={})
        assert failed.returncode == 74 and finding in failed.stderr, failed
        failed = subprocess.run([command, path], stdout=subprocess.PIPE, stderr=full, env={})
        assert failed.returncode == 74 and not failed.stdout, failed


def generics(command, path):
    def check(source, expected):
        path.write_text(source)
        round_trip(command, path, source, (expected + "\n").encode())

    call = "\nval answer <- identity(42) where [UInt64]"
    nested = "\nval f <- forward(s) where [UInt64 -> R]"
    for marker in ("forall ", "∀", "∀  ", "forall\n"):
        check("func identity(x:T) -> T " + marker + "[T] { return x }" + call,
              "func identity(x:T) -> T ∀[T] { return x }" + call)
        check("func forward(h:func(UInt64)->R) -> func(UInt64)->R " + marker
              + "[# result\n view R] { return h }" + nested,
              "func forward(h:func(UInt64) -> R) -> func(UInt64) -> R ∀[ # result\n"
              "    view R] { return h }" + nested)
        check("func f(x:T) -> Box[T]" + marker + "[T, U] { return x }",
              "func f(x:T) -> Box[T] ∀[T, U] { return x }")
        # When the bracket would land in column 101, break before the marker.
        prefix = "func " + "界" * (97 - len("func (x:T) -> T")) + "(x:T) -> T"
        check(prefix + " " + marker + "[T] { return x }", prefix + " ∀[\n    T] { return x }")
        prefix = prefix.replace("func ", "func a")
        check(prefix + " " + marker + "[T] { return x }", prefix + "\n    ∀[T] { return x }")

    # A result mode precedes the type. A view binder follows it.
    check("func pick(x:T)->view Box[T] forall[T,view A] {return a - b}",
          "func pick(x:T) -> view Box[T] ∀[T, view A] { return a - b }")
    check("func pick(x:E)->view E forall[E] of{(x)=>x}",
          "func pick(x:E) -> view E ∀[E] of { (x) => x }")
    take = (
        "proc take(input:const T in O, ref i:I, past:I) -> view E\n"
        "    ∀[E, I, T <: IndexedInput[E, I], const owner O] {\n"
        "    if (i == input.size) {\n"
        "        expected(input.byte_offset(input.size))\n"
        "        behave Parsing::@reject()\n"
        "    }\n"
        "    view element := input[i]\n"
        "    i <- past\n"
        "    return element\n"
        "}"
    )
    check(take.replace(" -> view E", "->view  E").replace("input[i]", "input[ i ]"), take)
    check("proc choice(here first()->view E,here second()->view E)->view E forall[E]{return first()}",
          "proc choice(here first() -> view E, here second() -> view E) -> view E ∀[E] { return first() }")
    check("proc f(here p()->view bool throws X)->bool{return p()}",
          "proc f(here p() -> view bool throws X) -> bool { return p() }")
    check("proc ask(action read:[->view E] with Parsing in G)->view E forall[E,owner G]{return read()}",
          "proc ask(action read:[-> view E] with Parsing in G) -> view E ∀[E, owner G] { return read() }")
    check("proc f(action r:[action[->view E] in G->view T] in S)->void forall[E,T,owner S,owner G]{}",
          "proc f(action r:[action[-> view E] in G -> view T] in S) -> void ∀[E, T, owner S, owner G] {}")
    check("proc f(action r:[->action[->view E] in G] in S)->void forall[E,owner S,owner G]{}",
          "proc f(action r:[-> action[-> view E] in G] in S) -> void ∀[E, owner S, owner G] {}")
    # The invocation binds N inside its brackets. The factory binds G outside.
    check("proc wrap()->action[->action[->view E] in N forall[owner N]] in G forall[owner G]{return op}",
          "proc wrap() -> action[-> action[-> view E] in N ∀[owner N]] in G ∀[owner G] { return op }")
    check("func wrap()->action[->view # ] in G\n E] with Parsing in G forall[owner G]{return op}",
          "func wrap() -> action[-> view # ] in G\n    E] with Parsing in G ∀[owner G] { return op }")
    check("proc wrap() -> action[->E] in G{return job}",
          "proc wrap() -> action[-> E] in G { return job }")
    # CoD v0.13.1 IdiomaticCoD, shipment. Keep the colon on the middle binding.
    shipment = """proc shipment(request:const QuoteRequest in O, limit:const BookingLimit in O,
              report:const ReportRequest in O)
    -> action[-> ReportId] with Shipping throwing QuoteUnavailable in O ∀[owner O] {
    Shipping::action ask = request
    action book:[Quote -> BookingOutcome] with Shipping in O = limit
    Shipping::action file = report
    return ask >>= book >>= file
}"""
    check(shipment, shipment.replace("              report:", "    report:"))
    check("action rule in g=readCopy<|>readRoute", "action rule in g = readCopy <|> readRoute")
    check("action rule=read", "action rule = read")
    check("action rule:[->view E] with Parsing in G=read", "action rule:[-> view E] with Parsing in G = read")
    # CoD v0.13.1 ActionReceiverConstraints, scoreAndScale.
    scoring = """using "monad" { Monad, (>>=) }

proc scoreAndScale(action read:[-> Hit[G]] with M in G,
                   action score:[view const Hit[G] -> UInt64] with M in G,
                   action scale:[UInt64 -> UInt64] with M in G)
    -> action[-> UInt64] with M in G
    ∀[cap M, Monad[M], owner G] {
    return (read >>= score) >>= scale
}"""
    check(scoring, scoring.replace("                   action", "    action"))
    check("proc run(∃[arg P,A->P] action k:[P->B] in G)->void{}",
          "proc run(∃[arg P, A -> P] action k:[P -> B] in G) -> void {}")
    check("cap C { export here @quit() -> ⊥ }", "cap C { export here @quit() -> ⊥ }")
    body = b'expected label "bodyless declaration or generic routine"'
    for source, finding in [
        ("func pick(x:E) -> view E { return x }", body),
        ("proc pick(x:E) -> view E { return x }", body),
        ("func pick(x:E) -> view E of { (x) => x }", body),
        ("const func Box.pick() -> view E", b'expected "{"'),
        ("proc f(here p() -> view ) -> bool { return p() }", b'expected label "callback result"'),
        ("data Store[E, owner G] { action read:[-> view ] with Parsing in G }", b'expected label "identifier"'),
        ("func wrap() -> action[-> view ] with Parsing in G ∀[owner G] {return op}",
         b'expected label "identifier"'),
        ("action book:[Quote -> BookingOutcome] with Shipping in = limit", b'expected label "identifier"'),
        ("action book:[-> view ] in G = read", b'expected label "identifier"'),
        ("M::action x:[A -> B] in G = y", b'unexpected "::"'),
        ("proc wrap() -> action[-> E] in G", b'expected "{"'),
        ("proc run(action score:[view const -> UInt64] with M in G) -> void {}", b'unexpected "->"'),
        ("proc run(action score:[view const , T -> UInt64] with M in G) -> void {}", b'unexpected ","'),
        ("cap C { export proc @run(view item:const Hit[G]) }", b'plain named cap procedure inputs'),
        ("cap C { export here @quit() -> view E }", 'expected "⊥"'.encode()),
        ("cap C { export proc @quit(here p() -> view E) }", b'plain named cap procedure inputs'),
        ("const func Box.pick() -> view ;", b'expected label "identifier"'),
    ]:
        path.write_text(source)
        result = invoke(command, path)
        assert result.returncode == 1 and not result.stdout and finding in result.stderr, result

    check("func f(x:T)->T # intro\nforall # gap\n[T] {return x}",
          "func f(x:T) -> T # intro\n    ∀ # gap\n[T] { return x }")
    check("export knowhow H[T] { func do_it(a:const T in N) -> bool forall[const owner N] }",
          "export knowhow H[T] { func do_it(a:const T in N) -> bool ∀[const owner N] }")
    check("proc @forall(x:T) -> void forall [T]", "proc @forall(x:T) -> void ∀[T]")
    for text in ['symbol from "forall" @forall', 'val forallExtra <- "forall [T]" # forall [U]',
                 'func f(x:T) -> Box[T] { return x }',
                 """proc f() -> void { ' unless (opt "forall") {' x <- "forall [T]" '} ' }"""]:
        check(text, text)
    for source, finding in [("func f(x:T) -> T where [T] { return x }", b'expected "forall"'),
                            ("func f(x:T) -> Box[T] [T] { return x }", b'unexpected "["'),
                            ("call() forall [T]", b'expected "where"'),
                            ("call() ∀[T]", b'expected "where"')]:
        path.write_text(source)
        result = invoke(command, path)
        assert result.returncode == 1 and not result.stdout and finding in result.stderr, result


def contracts(command, path):
    def check(source, expected):
        path.write_text(source)
        round_trip(command, path, source, (expected + "\n").encode())

    demand = "[arg P, A -> P] action k"
    tail = ":[P -> B] in G"
    canonical = "∃" + demand + tail
    marked = "effect @g(" + canonical + ") -> B {}"
    for marker in ("", "∃", "∃\n"):
        written = marker + demand + tail
        for outer in [
            "proc f({}) -> void {{}}",
            "proc f(here h({}) -> B) -> B {{}}",
            "func Box(x:T) of {{ ({}) => {{}} }}",
            "func F(n:T) of {{ (x:T) => {{ effect @g({}) -> B {{}}; n <- x }} }}",
            "func f(n:T) -> B of {{ (_) => {{ effect @g({}) -> B {{}}; n }} }}",
            "func f(n:T) -> B of {{ (_) => {{{{ effect @g({}) -> B {{}}; n }}}} }}",
            "export knowhow Y[T] {{ proc f({}) -> B ∀[owner G] }}",
            "effect @g({}) -> B {{}}",
            "proc f() -> void {{ if (ok) {{ effect @g({}) -> B {{}} }} }}",
        ]:
            check(outer.format(written), outer.format(canonical))

        # The empty block registers different work from a bodyless deferred
        # handler. Keep it exactly where written while visiting later catches.
        local = "effect @g(" + written + ") -> B {}"
        for start in ("try {}", "defer", "defer {}"):
            for handler in (" catch (e:const E) {{ LOCAL }}", " catch (e:E) {} catch (f) { LOCAL }",
                            " catch (e) {} finally { LOCAL }"):
                check(start + handler.replace("LOCAL", local), start + handler.replace("LOCAL", marked))
        for start in ("try {}", "defer {}"):
            check(start + " finally { " + local + " }", start + " finally { " + marked + " }")

        # A final block can supply a value. Following it with work() makes
        # it a statement. Keep both brace forms in each position.
        for call in ("try {} catch (e) { visit() { LOCAL } }",
                     "defer catch (e) { visit() (x) => {{ LOCAL }} }",
                     "visit() where [UInt64 -> A] (x) => { LOCAL }",
                     "outer() { inner() { LOCAL } }",
                     "visit(7, (x:UInt64) => {{ LOCAL }}, 8)",
                     "visit((x) => {{ LOCAL }} -> op, 7)",
                     "visit(() => {{ LOCAL }},)",
                     "init target((y) => {{ LOCAL }}, 7)",
                     "init target() (x) => {{ LOCAL }}",
                     "init target() where [T -> R] (x) => {{ LOCAL }}",
                     "val value <- init target() {{ LOCAL }}",
                     "init target()(() => {{ LOCAL }})",
                     "outer(7, init t() {{ LOCAL }}, 8)",
                     "outer(init t((y) => {{ LOCAL }}, 7))",
                     "outer(init t() (x) => {{ LOCAL }} -> op)",
                     "outer(init t() (x) => {{ LOCAL }})(y)",
                     "init top(init t() (x) => {{ LOCAL }})",
                     "wrap(7, (((x) => {{ LOCAL }})), 8)",
                     "wrap(((init t() (x) => {{ LOCAL }})) -> op)",
                     "wrap(((init t() (x) => {{ LOCAL }})))()",
                     "val op <- ((init t() (x) => {{ LOCAL }}))",
                     "val op <- (init t() (x) => {{ LOCAL }})[0]",
                     "outer((init t() (x) => {{ LOCAL }}) + 7)",
                     "val op <- 7 + (init t() (x) => {{ LOCAL }})",
                     "val a <- [{{ LOCAL }}][0]",
                     "val a <- table[{{ LOCAL }}]",
                     "val a <- table[init t() (x) => {{ LOCAL }}]",
                     "val b <- make B { x <- {{ LOCAL }}, 7 }",
                     "return ((init t() (x) => {{ LOCAL }}))",
                     "val op <- ((x) => {{ LOCAL }})",
                     "return (x) => {{ LOCAL }}",
                     "return (init t() (x) => { {{ LOCAL }}; f() })",
                     "return (init t() (x) => {{{ LOCAL }; f() }})",
                     "proc f(a:T { { LOCAL; 7 } }) -> void {}",
                     "proc f(a:T { {{ LOCAL; 7 }} }) -> void {}",
                     "val b <- { LOCAL }", "val b <- {{ LOCAL }}",
                     "return ({ LOCAL })", "return {{ LOCAL }}",
                     "return {{ LOCAL } -> x }", "return { {{ LOCAL }} -> x }",
                     "return { a -> x, {{ LOCAL }} -> y }",
                     "return { init t() (x) => {{ LOCAL }} -> op }",
                     "val a <- [7, {{ LOCAL }},]",
                     "val a <- [init t() (x) => {{ LOCAL }}]",
                     "return { [{{ LOCAL }}] -> items }",
                     "return make region({{ LOCAL; 64 }})",
                     "return make region({{ LOCAL; 64 }} -> bogus) {}",
                     "val a <- make Box({{ LOCAL }}, 7)",
                     "val a <- make Box[T](7, {{ LOCAL }} -> y)",
                     "val a <- make Box { {{ LOCAL }}, 7 }",
                     "val a <- make Box { field <- 7, {{ LOCAL }} }",
                     "val a <- make Box { field = 7, {{ LOCAL }}, }",
                     "val b <- if ({{ LOCAL }}) { 7 } else { 8 }",
                     "val b <- if (p) {{ LOCAL }} else { 7 }",
                     "val b <- if (p) { { LOCAL } } else { 7 }",
                     "val b <- if (p) { 7 } else {{{ LOCAL }}}",
                     "val b <- if (p) { 7 } else { {{ LOCAL }} }",
                     "return { if (p) { 7 } else {{ LOCAL }} -> x }",
                     "visit(7, { LOCAL }, 9)", "visit(7, {{ LOCAL }}, 9)",
                     "visit() { {{ LOCAL }} }", "visit() {{{ LOCAL }}}",
                     "visit() { {{ LOCAL }}; work() }", "visit() {{{ LOCAL }; work() }}"):
            check(call.replace("LOCAL", local), call.replace("LOCAL", marked))

        # The initialization owns the callback even inside a group on a
        # chain. Count the inserted marker and the closing bracket.
        for name, ending in (("tab", " 1]"), ("table", "\n    1]")):
            prefix = "val a <- " + name + "[(init t() (x) => {{ "
            check(prefix + local + " }}) + 1]", prefix + marked + " }}) +" + ending)

        # Adjacent openings select the caller. The separated form keeps
        # the second opening with the expression in the definition.
        for end in ("", ";"):
            prefix = "proc f(a:T {{ return {{ "
            suffix = "; 7 }}" + end + " }}) {}"
            check(prefix + local + suffix, prefix + marked + suffix)
        for gap in ("", " # 界"):
            prefix = "proc f(a:T {" + gap
            suffix = "; 7 }} }) -> void {}"
            check(prefix + "\r\n{{ " + local + suffix,
                  prefix + "\n        {{ " + marked + suffix)

        # Closing after a lone write, a semicolon and a following write
        # have distinct syntax. Preserve the written separator, if any.
        for op in ("<-", "="):
            for end in ("", ";", "; y <- 7", " y <- 7"):
                prefix = "val b <- make Box { x " + op + " {{ "
                check(prefix + local + " }}" + end + " }", prefix + marked + " }}" + end + " }")

        # The return list keeps its own opener before either kind of block.
        for result in ("{ LOCAL } -> x, 7 -> y }", "{{ LOCAL }} -> x, 7 -> y }"):
            check("return { # 界\r\n " + result.replace("LOCAL", local),
                  "return { # 界\n    " + result.replace("LOCAL", marked))

        before = "func rate(n:UInt64) -> UInt64 of { (0:UInt64) => read_fee(); (x:UInt64) => { effect @g("
        after = ") -> B {}; 1 } }"
        check(before + written + after, before + "\n            " + canonical + after)

        # The inserted marker, the keyword and the parameter name count together.
        for end in (100, 101):
            head = "proc " + "界" * (end - len("proc (∃" + demand)) + "("
            path.write_text(head + written + ") -> void {}")
            result = invoke(command, path)
            round_trip(command, path, head, result=result)
            wanted = head + ("\n    " if end == 101 else "") + "∃" + demand
            assert result.stdout.decode().startswith(wanted), result

        check("proc f(" + marker + "[arg P, # inside\n A -> P] # after\n action k" + tail + ") -> void {}",
              "proc f(∃[arg P, # inside\n        A -> P] # after\n    action k" + tail + ") -> void {}")

    # Each body has its own marker site.
    bare = marked.replace("∃", "")
    method_head = "func f(n:T) -> T of { (0:T) => "
    for template in ("visit(() => {{ %s }}, () => {{ %s }}) {{ %s }}",
                     "return {{ %s } -> x, {{ %s }} -> y }",
                     "visit([{{ %s }}, [{ %s }]])",
                     "val a <- make Box({{ %s }}, 7, {{ %s }} -> y)",
                     "val a <- make Box { {{ %s }}, 7, {{ %s }} }",
                     "val b <- make Box { x <- {{ %s }}; y = { %s }; }",
                     method_head + "({{ %s; 7 }}); (x:T) => { %s; 9 } }",
                     method_head + "read_fee(); # next\n(x:T) => ({{ %s; x }}) }",
                     method_head + "if ({{ %s; p }}) { 7 } else { 8 }; (x:T) => { %s; x } }",
                     "effect init @slot(7, {{ %s; 9 }} -> y);",
                     "effect init Grammar::@slot({{ %s }}, {{ %s }} -> y,);",
                     "effect init @slot({{ %s }}, -> y);",
                     "effect init @slot { %s }",
                     "effect @slot <- ({{ %s; 9 }});",
                     "({{ %s; dst }}) <- ({{ %s; src }});",
                     "({{ %s; dst }}) = ({{ %s; src }});",
                     "({{ %s; dst }}) <- # 界\r\n {{ %s; 7 }};",
                     "rethrow from ({{ %s; e }});",
                     "rethrow E({{ %s }}) from ({{ %s; e }});",
                     "throw E from ({{ %s; e }}) { x <- {{ %s }}; };",
                     "throw make exception E({{ %s }}) from ({{ %s; e }});",
                     "return make exception E from ({{ %s; e }}) { x <- {{ %s }} }",
                     "return make exception E(7, {{ %s }} -> y,) in region ({{ %s; 128 }} -> capacity)",
                     "throw E({{ %s; 7 }} -> capacity) in region ({{ %s; 128 }} -> capacity);",
                     "throw make exception E({{ %s }}, 7) from cause;",
                     "return make exception E in region ({{ %s; 128 }} -> capacity) { x <- {{ %s }} }",
                     "throw make exception E { x <- {{ %s }} y = { %s } };",
                     "throw E in region ({{ %s; 128 }} -> capacity) { x <- {{ %s }}; y = { %s }; };",
                     "throw E from ({{ cause }}) { x <- {{ %s }}; y = { %s }; };",
                     "return make exception E() in region ({{ %s; 128 }} -> capacity)",
                     "return make exception E in region ({{ %s; 128 }} -> capacity) { x <- 7 }",
                     "throw make exception E(7 -> capacity) in region ({{ %s; 128 }} -> capacity);",
                     "throw E(7 -> capacity) in region ({{ %s; 128 }} -> capacity);",
                     "throw E in region ({{ %s; 128 }} -> capacity) { x <- 7; };",
                     "return make region(32 -> ptr_bits, {{ %s; 64 }} -> capacity_hint) { x <- {{ %s; 7 }} }",
                     "return make region({{ %s; 64 }} -> capacity_hint, 32 -> ptr_bits) { {{ %s; 7 }}, 8 }",
                     "val a <- case {{ %s }} of { 0 -> ({{ %s }}); _ -> { %s } }",
                     "val a <- case {{ %s }} of { val x | ({{ %s; x }}) -> "
                     "if (x) { {{ %s }} } else { 8 }; _ | -> { %s } }",
                     "return { if ({{ %s }}) {{ %s }} else {{{ %s }}} -> x }",
                     "val a <- make B { x <- if (p) { {{ %s }} } else { { %s } } }",
                     "init target(() => {{ %s }}, 7) {{ %s }}",
                     "outer(init target() (x) => {{ %s }}) (y) => {{ %s }}",
                     "wrap((((x) => {{ %s }}))) (y) => {{ %s }}",
                     "wrap(((init t() (x) => {{ %s }}))) (y) => {{ %s }}"):
        count = template.count("%s")
        expected = None
        for methods in product((bare, marked), repeat=count):
            source = template % methods
            path.write_text(source)
            result = invoke(command, path)
            round_trip(command, path, source, expected, result)
            if expected is None:
                expected = result.stdout
                assert expected.decode().count(canonical) == count, result

    # Parentheses after a call or initialization can start another call.
    check("outer(init t() where [T -> A](x)=>{{7}})(y)=>{{8}}",
          "outer(init t() where [T -> A] (x) => {{ 7 }}) (y) => {{ 8 }}")
    check("outer(init t() (x)) (y)", "outer(init t()(x))(y)")
    # The initialization owns the first callback even when followed by a call.
    check("init t()(x)=>{{" + bare + "}}()", "init t() (x) => {{ " + marked + "}} ()")
    check("init target() (x)", "init target()(x)")
    check("init target()(x)=>{{7}}", "init target() (x) => {{ 7 }}")
    check("init target() # 界\r\n (x) => {{ 7 }}", "init target() # 界\n(x) => {{ 7 }}")
    check("unit(k,) ()", "unit(k,)()")
    check("unit(k,)()(x)=>{{7}}", "unit(k,)() (x) => {{ 7 }}")
    check("init target()(x)(y)=>{{7}}", "init target()(x) (y) => {{ 7 }}")

    check("proc f(∃ # before\n " + demand + tail + ") -> void {}",
          "proc f(∃ # before\n    " + demand + tail + ") -> void {}")
    check("proc f([arg P,A->P]\naction\nk" + tail + ") -> B forall [view A,view B] {}"
          "\nval y <- f(k) where [UInt64 -> A]",
          "proc f(" + canonical + ") -> B ∀[view A, view B] {}\nval y <- f(k) where [UInt64 -> A]")
    for source in ["wrap(((name))) (y) => {{ 7 }}", "wrap(((name)))()",
                   "wrap(((name + x))) (y) => {{ 7 }}", "wrap(((cb -> state)) -> arena)",
                   "val a <- table[]", "val a <- table[2..]", "val a <- table[7,]",
                   "val a <- make Box {}", "val a <- make Box { field <- 7, }",
                   "effect init @slot();", "effect init Grammar::@slot();",
                   "effect init @slot(7,);", "effect init @slot(7, -> y);",
                   "throw;", "rethrow;", "rethrow from(7);",
                   "return make exception E() from cause", "throw E from cause { x <- 7 };",
                   "throw E(7 -> capacity);", "throw E() in region(7 -> capacity,);",
                   "return make region()", "return make region() {}", "return make region {}",
                   "return make region(16 -> ptr_bits) {}", "val a <- make region(7 -> budget) { 8 }",
                   "return {{ 7 } -> x }", "return { {{ 7 }} -> x }",
                   "defer log(k,)", "val arg <- items[arg]", 'val s <- "[arg P, A -> P]" # ∃',
                   "proc f(action k:[P -> B] in G) -> B { return k(x) }",
                   "export cap X { export proc @f(x:T) -> B }"]:
        check(source, source)
    for source, reason in [("try { " + marked + " }", b"catch or finally after try"),
                           ("defer catch (e) { " + marked + " } finally {", b"unexpected end of input"),
                           ("visit(() => {{ " + bare + " }}, (x:) => {{ " + bare + " }})",
                            b'expected label "parameter type"'),
                           ("return { [{{ " + bare + " }} -> items }", b'expected "]"'),
                           ("val a <- [{{ " + bare + " }}, 7", b'expected "]"'),
                           ("val a <- make Box({{ " + bare + " }}, 7", b'expected ")"'),
                           ("val a <- make Box { {{ " + bare + " }}, 7", b'expected "}"'),
                           ("val a <- make Box({{ " + bare + " }} -> )", b'expected label "identifier"'),
                           ("val b <- make Box { x <- {{ " + bare + " }}; y = }",
                            b'expected label "initializer"'),
                           ("val a <- if (ok) { {{ " + bare + " }} }", b'expected "else"'),
                           ("val a <- if ({{ " + bare + " }}) { 7 } else { }",
                            b'expected label "expression"'),
                           ("val a <- case n of { _ -> ({{ " + bare + " }} }", b'expected ")"'),
                           ("val a <- case n of { 0 -> ({{ " + bare + " }}); _ -> }",
                            b'expected label "case result"'),
                           ("val a <- case n of { val x | ({{ " + bare + "; x }}) && -> x }",
                            b'expected label "operand"'),
                           ("val a <- case n of { val x | ({{ " + bare + "; x }}) -> }",
                            b'expected label "case result"'),
                           ("return make region({{ " + bare + " }} -> ) {}", b'expected label "identifier"'),
                           ("return make region(32 -> ptr_bits, {{ " + bare + "; 64 }}) {}", b'expected "->"'),
                           ("return make region({{ " + bare + "; 64 }} -> capacity_hint) { x <- }",
                            b'expected label "initializer"'),
                           ("return make exception E({{ " + bare + " }}, 7 -> )", b'expected label "identifier"'),
                           ("throw E { x <- {{ " + bare + " }}; y = };", b'expected label "initializer"'),
                           ("proc f(a:T {{ {{ " + bare + "; 7 }} }}) -> void {}",
                            b'expected label "explicit return statement"'),
                           ("proc f(a:T { {{ " + bare + "; 7 }} }, b:T {{ return ; }}) -> void {}",
                            b'expected label "return value"'),
                           ("proc f(a:T { }) -> void {}", b'expected label "default expression"'),
                           (method_head + "({{ " + bare + "; 7 }}); (x:T) => }",
                            b'expected label "expression"'),
                           (method_head + "read_fee() (x:T) => { " + bare + "; x } }",
                            b"semicolon before the next method"),
                           ("effect init @slot({{ " + bare + " }},,);", b'expected label "expression"'),
                           ("effect init @slot({{ " + bare + " }}, 7 + );", b'expected label "operand"'),
                           ("effect init @slot({{ " + bare + " }} -> );", b'expected label "identifier"'),
                           ("({{ " + bare + "; dst }}) <- ;", b'expected label "transfer source"'),
                           ("({{ " + bare + "; dst }}) = ;", b'expected label "assignment source"'),
                           ("throw from(7);", b'1:7: error'),
                           ("rethrow from ;", b'expected label "exception cause"'),
                           ("rethrow from ({{ " + bare + "; e }}", b'expected ")"'),
                           ("throw make exception E({{ " + bare + " }}) from ;", b'expected label "exception cause"'),
                           ("throw E({{ " + bare + " }}) from ;", b'expected label "exception cause"'),
                           ("return make exception E() in region ()", b'expected label "exception capacity"'),
                           ("throw E() in region(7 -> capacity_hint);", b'expected "capacity"'),
                           ("throw E in region({{ " + bare + "; 128 }} -> capacity, 8 -> capacity) {}",
                            b"An exception region takes one capacity."),
                           ("return make exception E() in region({{ " + bare + "; 128 }})",
                            b'expected label "-> capacity"'),
                           ("return { 7 }", b'expected "->"'),
                           ("return {{ " + bare + " } -> x, a -> }", b'expected label "identifier"'),
                           ("return {{ " + bare + " }", b"unexpected end of input"),
                           ("visit() { {{ " + bare + " }}", b"unexpected end of input"),
                           ("return (init t() (x:) => {{ 7 }})", b'expected label "parameter type"'),
                           ("val op <- ((x:) => {{ 7 }})", b'expected label "parameter type"'),
                           ("wrap((((x:) => {{ 7 }})))", b'expected label "parameter type"'),
                           ("wrap(((init t() (x:) => {{ 7 }})))", b'expected label "parameter type"'),
                           ("outer(init t() (x:) => {{ 7 }}) (y) => {{ 8 }}", b'expected label "parameter type"'),
                           ("outer(init t() (x) => {{ 7 }}) (y:) => {{ 8 }}", b'expected label "parameter type"'),
                           ("init target((x:) => {{ " + bare + " }})", b'expected label "parameter type"'),
                           ("init target() (x:) => {{ " + bare + " }}", b'expected label "parameter type"'),
                           ("visit() (x:) => { " + marked + " }", b'expected label "parameter type"'),
                           ("visit() {{ " + marked + " }", b"unexpected end of input"),
                           ("proc f(∃∃" + demand + tail + ") -> void {}", b'expected "["'),
                           ("proc f([arg P, A -> P] x:T) -> void {}", b'action input')]:
        path.write_text(source)
        result = invoke(command, path)
        assert result.returncode == 1 and not result.stdout and reason in result.stderr, result


def bracket_closes(command, path):
    for gap in ("", " # gap\r\n"):
        for count in range(3):
            source = "f(x[y[界" + ("]" if count else "") + gap + ("]" if count == 2 else "") + ")"
            path.write_bytes(source.encode())
            if count == 2:
                round_trip(command, path, source)
            else:
                result = invoke(command, path)
                location = b"2:1" if gap else (b"1:11" if count else b"1:10")
                line = b")" if gap else source.encode()
                finding = location + b': error\n  ' + line + b'\n  unexpected ")"\n  expected "]"\n'
                assert result.returncode == 1 and not result.stdout, result
                assert result.stderr == finding * (2 - count), result


def initializer_boundary(command, path):
    for source, expected in [
        ("own region count:T <- make region{};", b"own region count:T <- make region {};\n"),
        ("data Parent { region tree:const Module }", b"data Parent { region tree:const Module }\n"),
        ("region count:const Module in pkg = parent.tree;",
         b"region count:const Module in pkg = parent.tree;\n"),
        ("parent.tree = child;", b"parent.tree = child;\n"),
        ("parent.tree <- child;", b"parent.tree <- child;\n"),
        ("producer( );", b"producer();\n"),
        ("it = producer( );", b"it = producer();\n"),
        ("view it := producer( );", b"view it := producer();\n"),
        ("view it:RuneIter[O] := producer( );", b"view it:RuneIter[O] := producer();\n"),
    ]:
        path.write_bytes(source.encode())
        round_trip(command, path, source, expected)
    for ending, extra in [("\n", ""), ("\r\n", ""), ("\r\n", "x" * 120)]:
        before = "proc  first( ) -> UInt64 {return  1}"
        after = "proc  later(  ) -> UInt64 { return  7 }"
        for statement, column, role in [
            ("val count   <-   ;", 18, "initializer"),
            ("count = ;", 9, "assignment source"),
            ("count <- ;", 10, "transfer source"),
            *((f"count <-:{op} ;", 12, "transfer source") for op in "+-*/%"),
            ("count <-:++ ;", 13, "operand"),
            ("ref count = ;", 13, "initializer"),
            ("ref count:T = ;", 15, "initializer"),
            ("const ref count = ;", 19, "initializer"),
            ("const val count <- ;", 20, "initializer"),
            ("ref count:const T = ;", 21, "initializer"),
            ("const ref count:T = ;", 21, "initializer"),
            ("const ref count:const T = ;", 27, "initializer"),
            ("ptr count:T = ;", 15, "initializer"),
            ("const ptr count:T = ;", 21, "initializer"),
            ("raw ptr count:T = ;", 19, "initializer"),
            ("view it := ;", 12, "initializer"),
            ("view it:RuneIter[O] := ;", 24, "initializer"),
            ("it = ;", 6, "assignment source"),
            ("region count = ;", 16, "initializer"),
            ("region count:const Module in pkg = ;", 36, "initializer"),
            ("own region count:T <- ;", 23, "initializer"),
            ("own region count:const T <- ;", 29, "initializer"),
            ("parent.tree = ;", 15, "assignment source"),
            ("parent.tree <- ;", 16, "transfer source"),
        ]:
            middle = statement + " # still working" + extra
            source = ending.join((before, middle, after, ""))
            wanted = ending.join(("proc first() -> UInt64 { return 1 }", middle,
                                  "proc later() -> UInt64 { return 7 }\n"))
            findings = [(2, column, role)]
            if role == "operand":
                expect_findings(command, path, source, ";", findings)
            else:
                expect_findings(command, path, source, ";", findings, wanted)
                expect_findings(command, path, wanted, ";", findings, wanted)
        for head, marker, column, required in [
            ("const val count", "<-:+", 17, "<-"),
            ("region count:T", "<-", 16, "="),
            ("own region count:T", "=", 20, "<-"),
            ("own region count:T", "<-:+", 20, "<-"),
            ("view it:RuneIter[O]", "=", 21, ":="),
            ("view it:RuneIter[O]", ":=+", 21, ":="),
        ]:
            line = f"{head} {marker} ;"
            path.write_bytes(ending.join((before, line, after, "")).encode())
            result = invoke(command, path)
            assert result.returncode == 1 and not result.stdout, result
            assert result.stderr.startswith(f"2:{column}: error".encode()), result
            assert result.stderr.splitlines()[-1] == f'  expected "{required}"'.encode(), result
            assert f'unexpected "{marker}"'.encode() in result.stderr, result

        for head in ("ptr count:", "const ptr count:"):
            for middle, findings in [
                ([head + " # T", " = ;"], [(2, 'label "binding type"'), (4, 'label "initializer"')]),
                ([head + "T # =", " ;"], [(2, '"="')]),
            ]:
                path.write_bytes(ending.join((before, *middle, after, "")).encode())
                result = invoke(command, path)
                assert result.returncode == 1 and not result.stdout, result
                lines = result.stderr.splitlines()
                locations = [line for line in lines if line.endswith(b": error")]
                roles = [line for line in lines if line.startswith(b"  expected ")]
                assert locations == [f"3:{col}: error".encode() for col, _ in findings], result
                assert roles == [f"  expected {role}".encode() for _, role in findings], result


def expect_findings(command, path, source, unexpected, findings, replacement=None):
    path.write_bytes(source.encode())
    result = invoke(command, path)
    if replacement is None:
        assert result.returncode == 1 and not result.stdout, result
    else:
        assert result.returncode == 0 and result.stdout == replacement.encode(), result
    assert path.read_bytes() == source.encode()
    lines = source.split("\n")
    expected = []
    for row, column, role in findings:
        line = lines[row - 1].replace("\r", "\\r")
        expected.append(f'{row}:{column}: error\n  {line}\n  unexpected "{unexpected}"\n'
                        f'  expected label "{role}"\n')
    assert result.stderr == "".join(expected).encode(), result


def multiple_findings(command, path):
    for end in ("\n", "\r\n"):
        for middle in ("val    good  <-  7;", "proc q() { val z <- ; }"):
            source = end.join(("proc  a( ){}", "val x   <- ; # 界", "count = ;",
                               middle, "val y <- ; # tail", "proc  b( ){}"))
            expected = [(2, 12, "initializer"), (3, 9, "assignment source")]
            if middle.startswith("proc"):
                expected.append((4, 21, "initializer"))
            expected.append((5, 10, "initializer"))
            wanted = None
            if not middle.startswith("proc"):
                wanted = end.join(("proc a() {}", "val x   <- ; # 界", "count = ;",
                                   "val good <- 7;", "val y <- ; # tail", "proc b() {}\n"))
            expect_findings(command, path, source, ";", expected, wanted)

        source = end.join(("proc f() {", "  count = ; # }", "  items[名].value <-:+ ;",
                           "  val    good  <-  7;", "  val x <- ;", "}"))
        expected = [(2, 11, "assignment source"), (3, 25, "transfer source"), (5, 12, "initializer")]
        wanted = source.replace("val    good  <-  7;", "val good <- 7;") + "\n"
        expect_findings(command, path, source, ";", expected, wanted)
        later = source + end + "proc later() { count <-:++ ; }"
        expect_findings(command, path, later, ";", expected + [(7, 28, "operand")])


def routine_findings(command, path):
    def check(source, unexpected, locations, role="initializer"):
        expect_findings(command, path, source, unexpected,
                        [(row, column, role) for row, column in locations])

    for line, column, role in [
        ("ref count = ;", 13, "initializer"),
        ("count = ;", 9, "assignment source"),
        ("count <- ;", 10, "transfer source"),
        ("count <-:+ ;", 12, "transfer source"),
        ("count <-:++ ;", 13, "operand"),
        ("items[名].value <-:+ ;", 23, "transfer source"),
    ]:
        source = "proc f() {\n" + line + "\n}"
        wanted = None if role == "operand" else source + "\n"
        expect_findings(command, path, source, ";", [(2, column, role)], wanted)

    for before, after in [("", "val z <- 2;"), ("val a <- 1;", "val z <- 2;"), ("val a <- 1;", "")]:
        left = "proc f() {" + before
        right = after + "}"
        check(left + ("   " if before else "") + "val x <- ;" + ("   " if after else "") + right,
              ";", [(1, 34 if before else 20)])
        for end in ("\n", "\r\n"):
            check(left + " # }" + end + "  val x <- ; # {" + end + ("  " if after else "") + right,
                  ";", [(2, 12)])
    check("proc f() {{val x <- ;} }", ";", [(1, 21)])
    check("proc f() { {val x <- ;} }", ";", [(1, 22)])
    check("proc f() {val x <- ; {val x <- ;} }", ";", [(1, 20), (1, 32)])
    for tail in ("", "; 8"):
        check("func f() -> UInt64 {val x <- ; {{val x <- ; 7}}" + tail + " }",
              ";", [(1, 30), (1, 43)])
    check("proc f() {val x <- }", "}", [(1, 20)])

    for end in ("\n", "\r\n"):
        source = end.join(("proc  a( ){", "val x <- ; # }", "val    good  <-  7;", "}",
                           "proc  b( ){val    good  <-  7;}", "proc  c( ){",
                           "val    good  <-  7;", "count = ; # {", "}"))
        findings = [(2, 10, "initializer"), (8, 9, "assignment source")]
        wanted = ("proc a() {" + end + "val x <- ; # }" + end + "val good <- 7;\n}\n"
                  "proc b() { val good <- 7; }\nproc c() {\n    val good <- 7;" + end
                  + "count = ; # {" + end + "}\n")
        expect_findings(command, path, source, ";", findings, wanted)
        expect_findings(command, path, wanted, ";", findings, wanted)
        later = end.join(("", "proc d() {", "count <-:++ ;", "}"))
        expect_findings(command, path, source + later, ";", findings + [(11, 13, "operand")])


def recursive_layout(command, path):
    def check(source, expected):
        for data in (source, expected):
            path.write_text(data)
            disk = invoke(command, path)
            pipe = subprocess.run([command, "-"], input=data.encode(), capture_output=True,
                                  env={}, timeout=90)
            assert disk.returncode == pipe.returncode == 0, (disk, pipe)
            assert disk.stderr and disk.stderr == pipe.stderr
            assert disk.stdout == pipe.stdout == expected.encode(), disk

    # The case head adds a line. The protected gaps retain their own
    # indentation, independently of the margin used for the first call.
    for start, opened, close, end, margin in (
        ("visit() {", "visit() {", "}", "}", 8),
        ("if (ready) {", "if (ready) {", "}", "}", 8),
        ("try {} catch(e:T) {", "try {} catch (e:T) {", "}", "}", 8),
        ("case n of { _ -> {", "case n of {\n        _ -> {", "} }", "    }\n    }", 12),
    ):
        gap = "\r\n        val count   <-   ; # ; } 界\r\n        "
        check("proc  f( ) {\n    " + start + "\n        before(  7 )" + gap +
              "after(  7 )\n    " + close + "\n}",
              "proc f() {\n    " + opened + "\n" + " " * margin + "before(7)" + gap +
              "after(7)\n    " + end + "\n}\n")

    # One uncertain later join cancels the entire candidate.
    path.write_text("proc f(){visit() {\nval x <- ;\n}\ntry {} catch(e:T){\nval y <- ;\n# alone\n}}")
    refused = invoke(command, path)
    assert refused.returncode == 1 and not refused.stdout and refused.stderr.count(b": error") == 2

    check("proc  a( ){if (true) {\nval x <- ; # }\nwork(  )\n} else {\ncount = ;\n}}\n"
          "val z <- ;\nproc  c( ){\nval y <- ;\n}",
          "proc a() { if (true) {\nval x <- ; # }\nwork()\n    } else {\ncount = ;\n}}\n"
          "val z <- ;\nproc c() {\nval y <- ;\n}\n")
    check("proc f() {\nval x <- ;\n}\ndata X=A{}\n|B{}\n"
          "proc g() {visit( ){ work( 7 ) }\ncount = ;\n}proc h(){\nval y <- ;\n}",
          "proc f() {\nval x <- ;\n}\ndata X\n  = A {}\n  | B {}\n"
          "proc g() { visit() { work(7) }\ncount = ;\n} proc h() {\nval y <- ;\n}\n")
    check("proc f() {\nval x <- ;\ncount = ;\n}\nval y <- ;\nproc g() {}",
          "proc f() {\nval x <- ;\ncount = ;\n}\nval y <- ;\nproc g() {}\n")
    check("proc f() {\nval x <- ;\ncount = ;\n{\nval y <- ;\n}\n}",
          "proc f() {\nval x <- ;\ncount = ;\n{\nval y <- ;\n}\n}\n")
    check("proc f() {\nval x <- ;\n}\nproc g() { {\ncount = ;\n} }",
          "proc f() {\nval x <- ;\n}\nproc g() { {\ncount = ;\n} }\n")
    for before, after in [("", ""), ("", "val z <- 2;"), ("val a <- 1;", "val z <- 2;")]:
        span = "\nval x <- ;\n"
        check("proc f() { {" + before + span + after + "} }",
              "proc f() { {" + (" " + before if before else "") + span
              + (after + " " if after else "") + "} }\n")

    broken = ("proc f() {\nval x <- ;\n}\nproc g() {\ncount = ;\nvisit() { "
              + "x" * 101 + "() }\n}")
    path.write_text(broken)
    result = invoke(command, path)
    assert result.returncode == 1 and not result.stdout, result
    assert result.stderr.count(b": error") == 2 and b"6:11: cannot fit" in result.stderr, result


def delivery(command, path):
    # Wrapping moves the diagnostic only when the output itself becomes input.
    name = "a" * 95
    source = "proc " + name + "() {\n  count = ;\n}"
    wanted = "proc " + name + "\n() {\n  count = ;\n}\n"
    expect_findings(command, path, source, ";", [(2, 11, "assignment source")], wanted)
    expect_findings(command, path, wanted, ";", [(3, 11, "assignment source")], wanted)

    path.write_text("proc f() {\nval x <- ;\n" + "x" * 101 + "()\ncount = ;\n}")
    refused = invoke(command, path)
    assert refused.returncode == 1 and not refused.stdout, refused
    assert refused.stderr.count(b": error") == 2 and b"3:1: cannot fit" in refused.stderr, refused

    with TemporaryDirectory() as empty:
        for item in (Path(empty), Path(empty) / "missing.cod"):
            failed = invoke(command, item)
            assert failed.returncode == 74 and failed.stderr and not failed.stdout, failed

    # Both records exceed the pipe capacity. A failed diagnostic leaves
    # stdout empty, and a short source write never repeats its prefix.
    data = ("proc f() {\n  count = ; # " + "x" * 8192 + "\n}\n").encode()
    path.write_bytes(data)
    full = invoke(command, path)
    assert full.returncode == 0 and full.stdout == data and full.stderr, full
    for diagnostic in (True, False):
        reader, writer = os.pipe()
        with os.fdopen(reader, "rb") as incoming:
            with os.fdopen(writer, "wb") as outgoing:
                capacity = fcntl.fcntl(writer, fcntl.F_SETPIPE_SZ, 4096)
                os.set_blocking(writer, False)
                result = subprocess.run([command, path], env={},
                                        stdout=subprocess.PIPE if diagnostic else outgoing,
                                        stderr=outgoing if diagnostic else subprocess.PIPE)
            assert result.returncode == 74, result
            assert incoming.read() == (full.stderr if diagnostic else full.stdout)[:capacity]
            if diagnostic:
                assert result.stdout == b"", result
            else:
                assert result.stderr == full.stderr + b"ffe: I/O failure\n", result


def standard_input(command, path):
    def compare(data, status):
        path.write_bytes(data)
        disk = invoke(command, path)
        pipe = subprocess.run([command, "-"], input=data, capture_output=True, env={}, timeout=90)
        assert pipe.returncode == disk.returncode == status, (pipe, disk)
        assert (pipe.stdout, pipe.stderr) == (disk.stdout, disk.stderr), (pipe, disk)
        return pipe

    assert compare(b"", 0).stdout == b""
    assert compare(b"call()\n", 0).stdout == b"call()\n"
    protected = (b"proc  first( ) -> UInt64 {return  1}\r\nval count   <-   ; # still working\r\n"
                 b"proc  later(  ) -> UInt64 { return  7 }\n")
    result = compare(protected, 0)
    assert result.stderr.startswith(b"2:18: error\n"), result
    assert result.stdout == (b"proc first() -> UInt64 { return 1 }\r\nval count   <-   ; # still working\r\n"
                             b"proc later() -> UInt64 { return 7 }\n"), result
    assert compare(result.stdout, 0).stdout == result.stdout
    misplaced = b"case x of { audit( 7 ); true -> 1 }"
    assert b"audit( 7 );" in compare(misplaced, 0).stdout
    for data in (misplaced + b"\nmore(", b"f(x[y[", b"x" * 101):
        assert not compare(data, 1).stdout

    chunk = 16384
    call = b"call(  7 )"
    for size in (chunk - 1, chunk, chunk + 1, 2 * chunk):
        assert compare(b" " * (size - len(call)) + call, 0).stdout == b"call(7)\n"
    prefix = b" " * (chunk - 2) + b"#"
    for text in ("界\n".encode(), b"\r\n"):
        assert compare(prefix + text + call, 0).stdout.endswith(b"call(7)\n")
    assert not compare(prefix + b"\xe7\xff\n" + call, 1).stdout

    with TemporaryDirectory() as directory:
        (Path(directory) / "-").write_bytes(b"disk()")
        for arg, expected in [("-", b"pipe()\n"), ("./-", b"disk()\n")]:
            result = subprocess.run([command, arg], input=b"pipe()", cwd=directory,
                                    capture_output=True, env={}, timeout=90)
            assert (result.returncode, result.stdout, result.stderr) == (0, expected, b""), result

    # Keep the writer open. The next read after a short prefix or a
    # complete chunk fails with EAGAIN, even though the prefix parses.
    for size in (len(call), chunk):
        reader, writer = socket.socketpair()
        with reader, writer:
            reader.setblocking(False)
            writer.sendall(call.ljust(size))
            result = subprocess.run([command, "-"], stdin=reader, capture_output=True,
                                    env={}, timeout=90)
            assert (result.returncode, result.stdout, result.stderr) == (
                74, b"", b"ffe: I/O failure\n"), result


def focused(command, probe, work):
    path = work / "input.cod"
    original = "pair(  7   ,   # 界\r\r\n\t 7 ) \t# end\r".encode()
    path.write_bytes(original)
    # No truncation. The CoD observer writes "next" after parsing and
    # checks both trees, their reconstructions and replacement revisions.
    with path.open("r+b") as output:
        subprocess.run([probe, path], stdout=output, check=True, env={})
    assert path.read_bytes() == b"next" + original[4:]
    path.write_bytes(original)
    round_trip(command, path, original, "pair(7, # 界\n    7) # end\n".encode())
    assert path.read_bytes() == original

    for source, expected in [
        ("", ""),
        ("call() # end\r", "call() # end\n"),
        ("#end\r\r\n", "#end\n"),
        ("# one\r# two\r\r\ncall()", "# one\r# two\ncall()\n"),
        ("  # first\r\n\t# last", "# first\n# last\n"),
        ('val s   <-  "#7"  # 界', 'val s <- "#7" # 界\n'),
        ('val s <- """a\r\n# 界"""', 'val s <- """a\r\n# 界"""\n'),
        ("unit( k , ) ( )", "unit(k,)()\n"),
        ("visit() { {{ work() }} }", "visit() { {{ work() }} }\n"),
        ("visit() {{{ work() }}}", "visit() {{{ work() }}}\n"),
        ("visit() (v) => { work(v) }", "visit() (v) => { work(v) }\n"),
        ("val x <- (v:UInt64)", "val x <- (v:UInt64)\n"),
        ("apply((x:UInt64) => { x })", "apply((x:UInt64) => { x })\n"),
        ("read_fee()(x:UInt64) => { x }", "read_fee() (x:UInt64) => { x }\n"),
        ("val a <- -7; val b <- - 7", "val a <- -7; val b <- - 7\n"),
        ("export ([]<-);", "export ([]<-);\n"),
        ("x" * 95 + "() {{ work() }}", "x" * 95 + "() {{\n        work() }}\n"),
        ("x" * 96 + "() {{ work() }}", "x" * 96 + "()\n{{ work() }}\n"),
        ("#" + "界" * 99, "#" + "界" * 99 + "\n"),
    ]:
        path.write_text(source)
        round_trip(command, path, source, expected.encode())
    sums(command, path)
    cases(command, path)
    bracket_closes(command, path)
    initializer_boundary(command, path)
    multiple_findings(command, path)
    routine_findings(command, path)
    recursive_layout(command, path)
    delivery(command, path)
    standard_input(command, path)
    generics(command, path)
    contracts(command, path)
    # The trusted seed can accept a reserved local name in an observer.
    # Read these clients with the same production grammar they exercise.
    for client in sorted((ROOT / "workloads/ffe").glob("*.cod")):
        round_trip(command, client, client.name)
    header = "func rate(n:UInt64) -> UInt64 of { "
    for body in [
        "(0:UInt64) => read_fee(); (x:UInt64) => { x + 1:UInt64 }",
        "(_) => { read_fee() (x:UInt64) => { x + 1:UInt64 } }",
        "(0:UInt64) => { read_fee() } (x:UInt64) => { x }",
        "(_) => finish(apply(n) (v) => { v + 1:UInt64 })",
    ]:
        source = header + body + " }"
        path.write_text(source)
        round_trip(command, path, source, (source + "\n").encode())

    missing = header + "(0:UInt64) => read_fee() (x:UInt64) => { x + 1:UInt64 }"
    boundary = b"semicolon before the next method or braces around the callback-bearing body"
    for source, message in [
        (missing + " }", boundary),
        (missing + "; }", boundary),
        (header + "(_) => apply(n) (v) => { v }; }", boundary),
        ("read_fee() (x:) => { x }", b"1:15: error"),
        (header + "(x:) => { x } }", b'expected label "parameter type"'),
        ("call()\nmore(", b"unexpected end of input"),
        ("val a <- ;\nval b <- ;", b"2:10: error"),
        ("#" + "界" * 100, b"1:1: cannot fit"),
        ('val x <- "' + "a" * 99 + '"', b"1:10: cannot fit"),
    ]:
        path.write_text(source)
        result = invoke(command, path)
        assert result.returncode == 1 and not result.stdout and message in result.stderr, result

    path.write_bytes(b"call() # broken \xff")
    result = invoke(command, path)
    assert result.returncode == 1 and not result.stdout and b"malformed UTF-8" in result.stderr

    # A nonblocking empty pipe can take a positive prefix, but not all the bytes.
    # The prefix must neither be retried nor reported as a successful document.
    reader, writer = os.pipe()
    with os.fdopen(reader, "rb") as incoming:
        with os.fdopen(writer, "wb") as outgoing:
            capacity = fcntl.fcntl(writer, fcntl.F_SETPIPE_SZ, 4096)
            os.set_blocking(writer, False)
            data = b"# begin\n" + b"# one line\n" * (capacity // 10 + 10)
            path.write_bytes(data)
            result = subprocess.run([command, path], stdout=outgoing, stderr=subprocess.PIPE, env={})
        assert result.returncode == 74 and result.stderr == b"ffe: I/O failure\n", result
        assert incoming.read() == data[:capacity]
    print("revision, reconstruction, syntax, width, stdin and short write passed")


def corpus(command):
    def check(path):
        result = invoke(command, path)
        if result.returncode == 1 and b": cannot fit spelling in 100 columns" in result.stderr:
            assert not result.stdout
            return path.relative_to(ROOT), result.stderr.decode().strip()
        round_trip(command, path, path.relative_to(ROOT), result=result)
        return None

    paths = sorted(p for name in ("compiler", "bundled", "ffe") for p in (ROOT / name).rglob("*.cod"))
    with ThreadPoolExecutor(max_workers=4) as pool:
        refused = [result for result in pool.map(check, paths) if result]
    for path, reason in refused:
        print(f"{path}:{reason}")
    print(f"{len(paths) - len(refused)} of {len(paths)} files reparsed and formatted identically")


if __name__ == "__main__":
    seed = Path(sys.argv[1]).resolve()
    with TemporaryDirectory() as directory:
        work = Path(directory)
        command = build(seed, work / "command")
        probe = build(seed, work / "probe", "workloads/ffe/__main__.cod")
        focused(command, probe, work)
        if "--corpus" in sys.argv[2:]:
            corpus(command)
