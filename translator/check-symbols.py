"""Compare current bindings, saved bits and borrowed targets through the seed."""

from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

from units import ROOT, link_posix


SEED = Path(sys.argv[1]).resolve(strict=True)
EXAMPLES = ROOT / "workloads/symbols"


def native(root, source, work, providers=()):
    tree = work / "generated"
    subprocess.run([SEED, "cpp", root, source, tree], env={}, check=True)
    for level in ("-O0", "-O2"):
        program = work / "run"
        link_posix(tree, program, level, providers)
        outcome = subprocess.run([program], capture_output=True, env={})
        if (outcome.returncode, outcome.stdout, outcome.stderr) != (86, b"", b""):
            raise SystemExit(f"{source} {level} expected 86, got {outcome}")


for entry in ("rate/__main__.cod", "__main__.cod"):
    with tempfile.TemporaryDirectory() as directory:
        native(ROOT, (EXAMPLES / entry).relative_to(ROOT), Path(directory))


def check(source, provider=None, failure=None):
    with tempfile.TemporaryDirectory() as directory:
        root = Path(directory)
        shutil.copytree(ROOT / "bundled", root / "bundled")
        if provider:
            (root / "Tariff.cod").write_text(provider)
        (root / "__main__.cod").write_text(source)
        extra = []
        if failure:
            path = root / "failure.c"
            path.write_text(failure)
            extra.append(path)
        native(root, "__main__.cod", root, extra)


# Both spellings must reach the same slots, including the procedure.
client = (EXAMPLES / "__main__.cod").read_text()
check(client.replace("var @rate, proc @quote", """var @rate, var @rate as @fee,
    proc @quote, proc @quote as @charge""").replace("effect @rate <- 20", "effect @fee <- 20")
      .replace("effect proc @quote", "effect proc @charge"),
      (EXAMPLES / "Tariff.cod").read_text())

# The second method never runs. Its requirement is observable through
# the later supplied body. Supplying on only one arm leaves a demand.
family = """
using "os" exit
using "cod/operators" (==)
val @audit:UInt64
proc inspect(value:UInt64) -> UInt64 { return value }
proc audit() -> UInt64 { return @audit }
proc check_rate() -> void { val observed <- @audit }
proc verify(flag:bool) -> void { assert flag }
proc inspect(flag:bool) -> UInt64 {
    BODY
}
proc relay() -> UInt64 { return inspect(7:UInt64) }
proc @read(here visit() -> void) -> UInt64 {
    visit()
    return relay()
}
proc check() -> void {
    effect @audit <- 11:UInt64
    effect proc @read
    effect @audit <- 22:UInt64
    val result <- perform @read(() => {{ assert @audit == EXPECTED:UInt64 }})
    assert result == 7:UInt64
    assert @audit == 22:UInt64
}
check()
exit(86)
"""
early = "if (flag) { return 4:UInt64 }"
delayed = "defer { check_rate() }"
supply = "effect @audit <- 3:UInt64 return 5:UInt64"
for body, expected in (
    ("if (flag) { effect @audit <- 3:UInt64 } return audit()", 11),
    ("if (flag) { effect @audit <- 3:UInt64 } else { effect @audit <- 5:UInt64 } return audit()", 22),
    ("effect @audit <- @audit return audit()", 11),
    ("touch @audit return 5:UInt64", 11),
    (f"{delayed} {supply}", 22),
    (f"{early} {delayed} {supply}", 22),
    (f"{delayed} {early} {supply}", 11),
    (f"{delayed} assert flag {supply}", 11),
    (f"{delayed} verify(flag) {supply}", 11),
):
    check(family.replace("BODY", body).replace("EXPECTED", str(expected)))

# The inner replay sees 10, the enclosing one sees 20, and its
# argument and the caller both see 30. Each invocation starts afresh.
check("""
using "os" exit
using "cod/operators" { (+), (==) }
data Count { changed:bool, tag:UInt8, n:UInt64 }
val @count:Count
proc @inner() -> UInt64 {
    assert !@count.changed
    assert @count.tag == 7:UInt8
    @count.changed <- true
    @count.n <- @count.n + 1:UInt64
    return @count.n
}
proc @outer(arg:UInt64) -> UInt64 {
    assert arg == 30:UInt64
    assert (perform @inner()) == 11:UInt64
    assert @count.n == 20:UInt64
    assert (perform @inner()) == 11:UInt64
    return @count.n
}
proc check() -> void {
    effect @count <- make Count { changed <- false; tag <- 7:UInt8; n <- 10:UInt64 }
    effect proc @inner
    @count.n <- 20:UInt64
    effect proc @outer
    @count.n <- 30:UInt64
    assert (perform @outer(@count.n)) == 20:UInt64
    assert @count.n == 30:UInt64
    assert !@count.changed
    assert (behave @inner()) == 31:UInt64
    assert @count.changed
}
check()
exit(86)
""")

# A captured product reference must observe later writes to the target
# and keep writing that target when a second binding hides it.
check("""
using "os" exit
using "cod/operators" { (+), (==) }
data Count { n:UInt64 }
ref @live:Count in O ∀[owner O]
proc @bump() -> UInt64 {
    @live.n <- @live.n + 1:UInt64
    return @live.n
}
proc check() -> void {
    const ref a = make Count { n <- 1:UInt64 }
    const ref b = make Count { n <- 10:UInt64 }
    effect @live = a
    effect proc @bump
    a.n <- 5:UInt64
    effect @live = b
    assert (perform @bump()) == 6:UInt64
    assert (perform @bump()) == 7:UInt64
    assert a.n == 7:UInt64
    assert b.n == 10:UInt64
    assert (behave @bump()) == 11:UInt64
    assert b.n == 11:UInt64
}
check()
exit(86)
""")

# A checked failure crosses two replays. The deferred call must see
# the inner rate while the outer catch sees the caller's binding.
check("""
using "os" exit
using "cod/operators" (==)
using "std:exceptions" IOException
handle type Ticket
func "C" Ticket() throws IOException;
proc "C" read_ticket(handle key:Ticket in S) -> UInt64 throws IOException ∀[const owner S];
symbol @ticket:own handle Ticket
data State { observed:UInt64 }
ref @state:State in O ∀[owner O]
val @rate:UInt64
proc remember() -> void { @state.observed <- @rate }
proc @read() -> UInt64 throws IOException {
    defer { remember() }
    return read_ticket(@ticket)
}
proc @forward() -> UInt64 throws IOException {
    assert @rate == 20:UInt64
    return perform @read()
}
proc check() -> void throws IOException {
    const ref state = make State { observed <- 0:UInt64 }
    effect @state = state
    effect @ticket <- make own handle Ticket()
    effect @rate <- 10:UInt64
    effect proc @read
    effect @rate <- 20:UInt64
    effect proc @forward
    effect @ticket <- make own handle Ticket()
    effect @rate <- 30:UInt64
    try {
        val result <- perform @forward()
        exit(9)
    } catch (failure:const IOException) {}
    assert @rate == 30:UInt64
    assert state.observed == 10:UInt64
    assert read_ticket(@ticket) == 2:UInt64
}
try { check() exit(86) } catch (failure:const IOException) { }
exit(9)
""", failure="""
static unsigned live;
static unsigned char tickets[] = {0,1,2};
NativeStatus cod_new_Ticket(void **p) {
    *p = &tickets[++live];
    return (NativeStatus){COD_NATIVE_OK, 0};
}
void cod_dispose_Ticket(void *p) {
    if (p != &tickets[live--]) abort();
}
NativeStatus cod_native_read_ticket(void *p, uint64_t *result) {
    if (p == &tickets[1]) return (NativeStatus){COD_NATIVE_IO, 5};
    *result = *(unsigned char *)p;
    return (NativeStatus){COD_NATIVE_OK, 0};
}
""")

# Nested initializers and an embedded copy use the same aligned field
# offsets. Read the inner value too, so omitting the write cannot pass.
check("""
using "cod/operators" (==)
using "os" exit
data Detail { n:UInt64 }
data Statistics { flag:bool, n:UInt64, more:Detail }
val @stats:Statistics
proc @read() -> UInt64 {
    val detail <- @stats.more
    assert detail.n == @stats.n
    return @stats.n
}
proc check() -> void {
    effect @stats <- make Statistics {
        flag <- false; n <- 10:UInt64; more <- make Detail { n <- 10:UInt64 }
    }
    effect proc @read
    val later <- make Detail { n <- 20:UInt64 }
    effect @stats <- make Statistics { flag <- true; n <- 20:UInt64; more <- later }
    val first <- behave @read()
    val saved <- perform @read()
    assert first == 20:UInt64
    assert saved == 10:UInt64
}
check()
exit(86)
""")

# Publishing a second view cannot replace a captured view. Writes to
# the original regional target are still visible through its slots.
check("""
using "os" exit
using "cod/operators" (==)
data Cell { n:UInt64 }
view Record[owner S] { const ref cell:const Cell in S }
cap Env { view @active:Record[P] ∀[const owner P] }
func snapshot(row:const Cell in T) -> Record[T] ∀[const owner T] {
    return { row -> cell }
}
proc @read() -> UInt64 { return Env::@active.cell.n }
proc check() -> void {
    const ref older = make Cell { n <- 7:UInt64 }
    view original := snapshot(older)
    effect Env::@active = original
    effect proc @read
    const ref newer = make Cell { n <- 8:UInt64 }
    view fresh := snapshot(newer)
    effect Env::@active = fresh
    older.n <- 9:UInt64
    assert (perform @read()) == 9:UInt64
    assert (behave @read()) == 8:UInt64
}
check()
exit(86)
""")

# The nested behave uses the installed procedure and the bindings
# current inside the outer replay, even through a renamed selector.
check("""
using "./Tariff.cod" { var @rate, proc @read as @price, proc @outer }
using "os" exit
using "cod/operators" (==)
proc check() -> void {
    effect @rate <- 10:UInt64
    effect proc @price
    effect @rate <- 20:UInt64
    effect proc @outer
    effect @rate <- 30:UInt64
    assert (perform @outer()) == 20:UInt64
    assert (perform @price()) == 10:UInt64
    assert (behave @outer()) == 30:UInt64
}
check()
exit(86)
""", """
default {}
export val @rate:UInt64
export proc @read() -> UInt64 { return @rate }
export proc @outer() -> UInt64 { return behave @read() }
""")
