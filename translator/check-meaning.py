"""Observe source-level choices across the C++ boundary."""

from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

from units import link


ROOT = Path(__file__).resolve().parent.parent
EXE = Path(sys.argv[1]).resolve(strict=True)
TICKET = b'''
#include "cod_native.h"
#include <cstdint>
#include <cstdlib>
static unsigned char tickets[] = {0,1,2};
static unsigned live;
extern "C" NativeStatus cod_new_Ticket(void **p) {
    *p = &tickets[++live];
    return {COD_NATIVE_OK, 0};
}
extern "C" void cod_dispose_Ticket(void *p) {
    if (p != &tickets[live--]) std::abort();
}
extern "C" NativeStatus cod_native_ticket_id(void *p, std::uint64_t *result) {
    *result = *static_cast<unsigned char *>(p);
    return {COD_NATIVE_OK, 0};
}
'''

def check(source, native=None, gap=None, files=()):
    with tempfile.TemporaryDirectory() as work:
        root = Path(work)
        shutil.copytree(ROOT / "bundled", root / "bundled")
        (root / "__main__.cod").write_text('using "os" exit\n' + source)
        for path, text in files:
            (root / path).write_text(text)
        tree = root / "out"
        result = subprocess.run([EXE, "cpp", root, "__main__.cod", tree], env={}, capture_output=True)
        # Once retained owners are supported the same test must run
        # and distinguish the captured installation from the current one.
        if (gap and result.returncode == 1 and gap in result.stderr
                and not result.stdout and not tree.exists()):
            return
        if result.returncode or result.stderr or result.stdout:
            raise SystemExit(result)
        units = []
        if native:
            provider = root / "provider.cpp"
            provider.write_bytes(native)
            units.append(provider)
        program = root / "run"
        for level in ("-O0", "-O2"):
            link(tree, program, [level, "-Wall", "-Wextra", "-Werror"], units)
            run = subprocess.run([program], env={}, capture_output=True)
            if run.returncode != 7 or run.stderr or run.stdout:
                raise SystemExit(f"{source}\n{level} expected 7, got {run}")


# Use the decoder in its bundled scope. Both a plain call and one with
# a placed result must save the first Rune before the second input
# changes its slot. A loan must still observe writes to its target.
decoder = "bundled/pcl/RuneDecode.cod"
check("""
using "pcl/RuneDecode.cod" observe_inputs
observe_inputs()
exit(7)
""", files=[(decoder, (ROOT / decoder).read_text() + """
data Receipt { kept:bool }
func before(old:Rune, width:UInt64) -> Rune {
    assert width == 1
    return old
}
func store(old:Rune, width:UInt64) -> ref Receipt in W ∀[owner W] {
    assert width == 1
    return make Receipt in W { kept <- old == ("A":Rune) }
}
func change(row:Receipt in W) -> bool ∀[const owner W] {
    row.kept <- false
    return true
}
func observe(row:const Receipt in W, prior:bool) -> void ∀[const owner W] {
    assert prior && !row.kept
}
func sample() -> ref const SourceBytes in W ∀[owner W] {
    const ref bytes = make SourceBytes(1:ByteOffset, 66:UInt8) in W
    return bytes
}
export proc observe_inputs() -> void {
    const ref source = sample() where [here -> W]
    val current <- "A":Rune
    val saved <- before(current, try_decode_utf8(current, 0:ByteOffset, 1:ByteOffset, source))
    assert saved == ("A":Rune) && current == ("B":Rune)
    current <- "A":Rune
    const ref row = store(current, try_decode_utf8(current, 0:ByteOffset, 1:ByteOffset, source)) where [here -> W]
    assert row.kept && current == ("B":Rune)
    observe(row, change(row))
}
""")])


# The copied gap is prepared before a later input writes to the same
# target. A nullable loan in that call still observes the new bounds.
check("""
using "bytes" ByteOffset
using "pcl/IndexedSource.cod" ByteSpan
using "cod/operators" (==)
func change(row:ByteSpan in P) -> bool ∀[const owner P] {
    row.first <- 23:ByteOffset
    row.past <- 41:ByteOffset
    return true
}
func current(ptr row:const ByteSpan in P) -> ptr const ByteSpan in P ∀[const owner P] {
    case row of {
        null -> { return null in P }
        ref found:const ByteSpan in P -> { return found }
    }
}
proc observe(saved:ByteSpan, ptr row:const ByteSpan in P, changed:bool) -> void ∀[const owner P] {
    assert changed
    assert saved.first == 3:ByteOffset && saved.past == 11:ByteOffset
    case current(row) of {
        null -> { assert false }
        ref live:const ByteSpan in P -> {
            assert live.first == 23:ByteOffset && live.past == 41:ByteOffset
        }
    }
}
proc run() -> void {
    ptr absent:const ByteSpan in here = null
    case current(absent) of { null -> {}; _ -> { assert false } }
    const ref row = make ByteSpan { first <- 3:ByteOffset; past <- 11:ByteOffset }
    observe(row, row, change(row))
}
run()
exit(7)
""")


# The entry guard runs once. A nonzero status skips the second call.
# Testing and binding the nullable result must not repeat that call.
check("""
using "cod/operators" { (==), (+) }
data Row { count:UInt64 }
func status_of(row:Row in N, stop:bool) -> Int32 ∀[const owner N] {
    row.count <- row.count + 1:UInt64
    if (stop) return 37
    return 0
}
func check(row:Row in N, found:bool) -> ptr const Row in N ∀[owner N] {
    row.count <- row.count + 1:UInt64
    if (!found) return null in N
    const ref result = make Row in N { count <- row.count }
    return result
}
proc test(row:Row in N, stop:bool, found:bool) -> Int32 ∀[owner N] {
    val status <- status_of(row, stop)
    if (status != 0) return status
    case check(row, found) of {
        null -> { return 23 }
        ref saved:const Row in N -> {
            assert saved.count == 2
            return 41
        }
    }
}
proc go() -> void {
    const ref row = make Row { count <- 0:UInt64 }
    assert test(row, true, true) == 37
    assert row.count == 1
    row.count <- 0:UInt64
    assert test(row, false, false) == 23
    assert row.count == 2
    row.count <- 0:UInt64
    assert test(row, false, true) == 41
    assert row.count == 2
}
go()
exit(7)
""")


# The intervening invocation has its own return target. It must pass on
# the outer transfer, including through its own single-brace argument.
check("""
proc once(here deliver() -> void) -> void { deliver() exit(9) }
proc relay(here next() -> void) -> void { once() { next() return; } exit(6) }
proc worker() -> void { relay() { return; } exit(8) }
worker() exit(7)
""")

# A nested group returns from its supplier, the full callback. The
# surrounding procedure must continue after that callback returns.
check("""
proc invoke(here body() -> void) -> void { body() }
proc worker() -> void {
    invoke() {{ invoke() { return; } exit(8) } }
    exit(7)
}
worker() exit(9)
""")

check("""
using "std:exceptions" IOException
using "cod/operators" (==)
handle type Ticket
func "C" Ticket() throws IOException;
proc "C" ticket_id(handle key:Ticket in S) -> UInt64 throws IOException ∀[const owner S];
symbol @ticket:own handle Ticket;
proc inside(flag:bool) -> void throws IOException {
    if (flag) { effect @ticket <- make own handle Ticket() }
    if (ticket_id(@ticket) == 2) return;
    exit(9)
}
proc outer() -> void throws IOException {
    effect @ticket <- make own handle Ticket()
    inside(true)
    if (ticket_id(@ticket) == 1) exit(7)
}
try { outer() } catch (failure:const IOException) {}
""", TICKET)

# The arm receives inputs in order, then writes the fields in reverse
# declaration order. Its fresh installation must hide the outer one
# through the whole call, including a failure in the native operation.
state = """
using "std:exceptions" IOException
data State { failed:bool, local:bool }
func State(a:bool, b:bool) of {
    (first:bool, second:bool) => { local <- second; failed <- first }
}
cap Reader { val @state:State }
handle type Ticket
func "C" Ticket() throws IOException;
proc inner(stop:bool) -> void throws IOException {
    if (stop) { effect init Reader::@state(!Reader::@state.failed, false) }
    else { effect init Reader::@state(true, false) }
    assert Reader::@state.failed
    assert !Reader::@state.local
    if (stop) { own handle key:Ticket <- make own handle Ticket() }
}
proc outer() -> void throws IOException {
    effect init Reader::@state(false, false)
    Reader::@state.local <- true
    inner(false)
    assert Reader::@state.local
    assert !Reader::@state.failed
    try { inner(true) exit(9) } catch (failure:const IOException) {}
    assert Reader::@state.local
    assert !Reader::@state.failed
}
try { outer() exit(7) } catch (failure:const IOException) {}
"""
check(state, b'''
#include "cod_native.h"
extern "C" NativeStatus cod_new_Ticket(void **) { return {COD_NATIVE_IO, 5}; }
extern "C" void cod_dispose_Ticket(void *) {}
''')
# A present target can occupy a single unaligned byte at the very end.
cell = """
enum Mark:UInt8 { A, B }
data Cell { mark:Mark }
"""
check(cell + """
data Pair { const ref seen:Cell }
proc test() -> void {
    const ref first = make Cell { mark <- A:Mark }
    const ref second = make Cell { mark <- B:Mark }
    const ref pair = make Pair { seen = second }
}
test() exit(7)
""")
check('using "cod/operators" (==)\n' + cell + """
data List { ptr selected:Cell }
data Target = Empty {} | One { const ref member:const Cell }
    | Pair { const ref left:const Cell, const ref right:const Cell }
data Header { const ref result:const Target }
region Schema { ref root:List }
func fresh(width:UInt64) -> own region:Schema {
    return make region(width -> ptr_bits) { root = make List { selected = null } }
}
proc fill(list:List in N) -> void ∀[owner N] {
    const ref first = make Cell in N { mark <- A:Mark }
    const ref second = make Cell in N { mark <- B:Mark }
    list.selected = second
    ptr cursor:Cell in N = list.selected
    case cursor of {
        null -> { exit(8) }
        ref item:Cell in N -> { if (item.mark == B:Mark) return; }
    }
    exit(9)
}
# Keep the last-byte check above intact. In a separate call the arm
# selects a link by label, even when the initializer reverses the fields.
proc inspect(list:List in N) -> void ∀[owner N] {
    const ref a = make Cell in N { mark <- A:Mark }
    const ref b = make Cell in N { mark <- B:Mark }
    const ref pair = make Pair in N { right = b; left = a }
    const ref header = make Header in N { result = pair }
    case header.result of {
        Empty -> { exit(10) }
        Pair { const ref hit = right, const ref prior = left } -> {
            assert prior.mark == A:Mark
            assert hit.mark == B:Mark
            b.mark <- A:Mark
            assert hit.mark == A:Mark
        }
        _ -> { exit(11) }
    }
}
proc test() -> void {
    own region narrow:Schema <- fresh(32)
    fill(narrow.root)
    inspect(narrow.root)
    own region wide:Schema <- fresh(64)
    fill(wide.root)
    inspect(wide.root)
}
test() exit(7)
""")

check("""
using "cod/operators" { (-) as (>), (+), (==) }
proc test() -> void {
    val value <- 9:UInt64 > 4:UInt64 + 1:UInt64
    if (value == 6:UInt64) exit(7)
    if (value == 4:UInt64) exit(4)
}
test() exit(9)
""")

check("""
using "cod/operators" { (-), (>) }
proc test() -> void {
    val n <- 1
    if (n - 2 > 0) exit(9)
}
test() exit(7)
""")
check("""
using "std:text-storage" utf8_byte
using "cod/operators" { (+), (==) }
proc test() -> void {
    val n <- utf8_byte("A", 0:UInt64):UInt64
    n <- n + 300:UInt64
    if (n == 365:UInt64) exit(7)
    if (n == 109:UInt64) exit(8)
}
test() exit(9)
""")

# The upper half of UInt64 fits only one of these methods.
overloads = """
proc choose(n:Int64) -> void { exit(9) }
proc choose(n:UInt64) -> void { exit(7) }
"""
check(overloads + "choose(1:UInt64)")
check(overloads + "choose(18446744073709551615)")

# Each invocation creates a fresh payload slot. A delayed assignment
# reads its final value after all three arms and the supplier have run.
check("""
using "cod/operators" { (+), (==) }
data Sample = Item { amount:UInt64 } | Empty {}
data Meter { count:UInt64 }
func sample(n:UInt64) -> val Sample { return make Item { amount <- n } }
proc thrice(here inspect() -> void) -> void { inspect() inspect() inspect() }
proc record(m:Meter in M) -> void ∀[owner M] {
    val n <- 0:UInt64
    thrice() {
        case sample(n) of {
            Item { val amount <-, } -> {
                if (amount == n) { defer { (m.count <- amount):void } }
                amount <- amount + 11:UInt64
            };
            _ -> {}
        }
        n <- n + 1:UInt64
    }
    assert n == 3
    assert m.count == 0
}
proc test() -> void {
    const ref m = make Meter { count <- 0 }
    record(m)
    if (m.count == 11) exit(7)
}
test()
exit(9)
""")

# A delayed call reads both Boolean slots at cleanup. The original
# value and the later flag must remain distinct across either exit.
check("""
using "cod/operators" (==)
data State { observed:UInt64 }
func observe(run:State in P, live:bool, saved:bool) -> void ∀[const owner P] {
    if (live) {
        assert !saved
        run.observed <- 17:UInt64
    } else {
        assert saved
        run.observed <- 23:UInt64
    }
}
proc enter(run:State in P, early:bool) -> void ∀[const owner P] {
    val live <- early
    val saved <- live
    defer { observe(run, live, saved) }
    live <- !saved
    if (early) return;
    assert run.observed == 23
}
proc outer() -> void {
    const ref run = make State { observed <- 0 }
    enter(run, true)
    assert run.observed == 23
    enter(run, false)
    assert run.observed == 17
}
outer()
exit(7)
""")

# A checked departure crosses an installation. Drain the branch's writes
# in reverse order using the latest slot values, then restore the caller.
check("""
using "std:exceptions" IOException
using "cod/operators" (==)
handle type Ticket
func "C" Ticket() throws IOException;
proc "C" ticket_id(handle key:Ticket in S) -> UInt64 throws IOException ∀[const owner S];
symbol @ticket:own handle Ticket;
data State { cuts:UInt64, observed:UInt64 }
proc enter(ref run:State in P) -> void throws IOException ∀[owner P] {
    val previous <- run.cuts
    defer { (run.cuts <- previous):void }
    if (run.cuts == 3) {
        val saved <- run.cuts
        defer { (run.cuts <- saved):void }
        defer { (run.observed <- saved):void }
        saved <- 19:UInt64
        effect @ticket <- make own handle Ticket()
    }
    previous <- 7:UInt64
    assert run.cuts == 3
    assert run.observed == 0
    val result <- ticket_id(@ticket)
    exit(9)
}
proc outer() -> void throws IOException {
    const ref run = make State { cuts <- 3; observed <- 0 }
    effect @ticket <- make own handle Ticket()
    try { enter(run) } catch (failure:const IOException) {}
    assert run.observed == 19
    assert run.cuts == 7
    if (ticket_id(@ticket) == 1) exit(7)
}
try { outer() } catch (failure:const IOException) {}
""", TICKET.replace(b"*result = *", b"if (live == 2) return {COD_NATIVE_IO, 5}; *result = *"))

# Inside the callback the same declaration now designates different
# slots in another owner. Two current reads still share a role.
views = """
using "cod/operators" (==)
data Cell { marked:UInt64 }
view Record[owner S] { const ref cell:const Cell in S }
cap Env { view @active:Record[P] ∀[const owner P] }
func snapshot(row:const Cell in T) -> Record[T] ∀[const owner T] {
    return { row -> cell }
}
func route(a:const Cell in A, b:const Cell in B) -> UInt64 ∀[const owner A, const owner B] { return 11 }
func route(a:const Cell in A, b:const Cell in A) -> UInt64 ∀[const owner A] { return 29 }
proc nested(here check() -> void) -> void {
    const ref other = make Cell { marked <- 7:UInt64 }
    view fresh := snapshot(other)
    effect Env::@active = fresh
    check()
}
proc outer() -> void {
    const ref original = make Cell { marked <- 5:UInt64 }
    view old := snapshot(original)
    effect Env::@active = old
    view captured := snapshot(old.cell)
    nested() {{
        assert captured.cell.marked == 5
        assert Env::@active.cell.marked == 7
        assert route(Env::@active.cell, Env::@active.cell) == 29
        assert route(captured.cell, Env::@active.cell) == 11
    }}
    assert Env::@active.cell.marked == 5
}
outer()
exit(7)
"""
check(views)
check(views.replace("snapshot(old.cell)", "snapshot(Env::@active.cell)"),
      gap=b"unsupported retained symbol owner")

# The nested supplier returns through the same installation site, then
# its caller invokes the restored outer binding across a unit boundary.
signals = (("Signals.cod", """
export cap Control { export here @reject() -> ⊥ }
export proc delivered(here work() -> void) -> bool {
    effect Control::@reject = () => { return false }
    work()
    return true
}
"""), ("Relay.cod", """
using "./Signals.cod" Control as Gate
using "std:exceptions" IOException
export data Marker { number:UInt64 }
export proc stop(m:Marker in M) -> void ∀[const owner M] {
    val saved <- 37:UInt64
    defer { (m.number <- saved):void }
    try { behave Gate::@reject() } catch (failure:const IOException) {}
    assert false
}
"""))
check("""
using "cod/operators" (==)
using "Signals.cod" delivered
using "Relay.cod" { Marker, stop }
proc normal(here work() -> void) -> void { assert delivered(work) }
proc rejected(here work() -> void) -> void { assert !delivered(work) }
proc exercise() -> void {
    const ref m = make Marker { number <- 0:UInt64 }
    normal() {{ m.number <- 17:UInt64 }}
    assert m.number == 17
    rejected() {{
        rejected() {{ stop(m) assert false }}
        assert m.number == 37
        m.number <- 53:UInt64
        stop(m)
        exit(6)
    }}
    assert m.number == 37
}
exercise()
exit(7)
""", files=signals)

# A matching continuation contributes its label once. Repeated material
# in the same session and a stale hint must each be handled explicitly.
check("""
using "pcl/WorkingDiagnostics.cod" { Diagnostic, Expectation, ExpectedItem, UnexpectedKind }
using "pcl/Run.cod" { fresh_run, ParseRun }
using "pcl/Session.cod" { ParseSession, ParseOutcome }
using "pcl/Choice.cod" { end_of_input, RuleReturn, ordered_result }
using "pcl/SourceStorage.cod" SourceBytes
using "bytes" ByteOffset
using "cod/operators" (==)
proc inspect(bytes:const SourceBytes in B) -> void ∀[const owner B] {
    assert bytes.size == 4:ByteOffset
    assert bytes[0:ByteOffset] == 97
    assert bytes[1:ByteOffset] == 231
    assert bytes[2:ByteOffset] == 149
    assert bytes[3:ByteOffset] == 140
}
proc eof(bytes:const SourceBytes in B) -> void ∀[const owner B] {
    assert bytes.size == 0
}
proc last(item:const ExpectedItem in P) -> void ∀[const owner P] {
    assert item.kind == (EndOfInput:Expectation)
    eof(item.bytes)
    case item.next of { null -> {}; _ -> { assert false } }
}
proc example(session:ParseSession in P, issue:Diagnostic in P, valid:bool) -> void ∀[owner P] {
    issue.expect(EndOfInput:Expectation, "must disappear")
    case issue.expected of {
        null -> { assert false }
        ref prior:const ExpectedItem in P -> { last(prior) }
    }
    issue.expected = null
    issue.expect(Label:Expectation, "a界")
    issue.expect(Label:Expectation, "a界")
    session.continuation = issue.expected
    const ref more = make SourceBytes(262144:ByteOffset, 21:UInt8) in P
    assert more.size == 262144:ByteOffset
    session.state.offset <- 1:ByteOffset
    if (valid) session.hints.offset <- 1:ByteOffset
    ref input = make SourceBytes(2:ByteOffset, 33:UInt8) in P
    end_of_input(session, issue, input)
    assert session.outcome == (EmptyFailure:ParseOutcome)
    assert session.error.offset == 1:ByteOffset
    assert issue.offset == 1:ByteOffset
    assert issue.unexpected == (UnexpectedBytes:UnexpectedKind)
    assert issue.unexpected_past == 2:ByteOffset
    case session.continuation of { null -> {}; _ -> { assert false } }
    case issue.expected of {
        null -> { assert false }
        ref first:const ExpectedItem in P -> {
            if (valid) {
                assert first.kind == (Label:Expectation)
                inspect(first.bytes)
                case first.next of {
                    null -> { assert false }
                    ref final_item:const ExpectedItem in P -> { last(final_item) }
                }
            } else { last(first) }
        }
    }
}
# A return from the group skips the normal update after the second arm.
# The registered block must see delivery and the final outcome at drain.
proc retry(here finish() -> void, session:ParseSession in P, issue:Diagnostic in P, moved:bool)
    -> void ∀[owner P] {
    const ref pending = make RuleReturn { delivered <- false; outward <- true }
    ordered_result(() => {{
        issue.expect(Label:Expectation, "a界")
        session.outcome <- EmptyFailure:ParseOutcome
    }}, () => {{
        issue.expected = null
        const ref more = make SourceBytes(131072:ByteOffset, 65:UInt8) in P
        assert more.size == 131072:ByteOffset
        if (moved) {
            session.state.offset <- 1:ByteOffset
            session.outcome <- ConsumedSuccess:ParseOutcome
        }
        pending.delivered <- true
        finish()
        assert false
    }}, session, issue, pending)
    assert false
}
proc supply(session:ParseSession in P, issue:Diagnostic in P, moved:bool) -> void ∀[owner P] {
    retry(session, issue, moved) { return; }
    assert false
}
proc observe(session:ParseSession in P, issue:Diagnostic in P, moved:bool) -> void ∀[owner P] {
    supply(session, issue, moved)
    case session.continuation of {
        null -> { assert moved }
        ref kept:const ExpectedItem in P -> { assert !moved; inspect(kept.bytes) }
    }
}
proc check() -> Int32 {
    own region a:ParseRun <- fresh_run(32)
    own region b:ParseRun <- fresh_run(64)
    example(a.session, a.issue, true)
    example(b.session, b.issue, false)
    own region c:ParseRun <- fresh_run(32)
    own region d:ParseRun <- fresh_run(64)
    observe(c.session, c.issue, false)
    observe(d.session, d.issue, true)
    return 7
}
exit(check())
""")


# The second operand changes the field selected by the first. Equal
# contents on two distinct targets must not hide a second read.
check("""
using "cod/operators" { (==), (+) }
data Key { value:UInt64 }
data Holder { ptr at:Key, calls:UInt64 }
func pick(row:Holder in N, first:Key in N) -> ptr const Key in N ∀[const owner N] {
    assert row.calls == 0
    row.calls <- row.calls + 1:UInt64
    row.at = first
    return first
}
func change(row:Holder in N, second:Key in N) -> ptr const Key in N ∀[owner N] {
    const ref big = make Key in N { value <- 99:UInt64 }
    assert row.calls == 1
    row.calls <- row.calls + 1:UInt64
    row.at = second
    return second
}
proc probe() -> void {
    const ref first = make Key { value <- 31:UInt64 }
    const ref second = make Key { value <- 31:UInt64 }
    const ref row = make Holder { at = null; calls <- 0:UInt64 }
    ptr absent:const Key in here = null
    assert absent is row.at
    assert pick(row, first) is not change(row, second)
    assert row.calls == 2
    assert second is row.at && first is not row.at
    assert row.at is not absent
    row.at = first
    row.calls <- 1:UInt64
    assert row.at is not change(row, second)
    assert row.at is second
}
probe()
exit(7)
""")
