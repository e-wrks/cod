# Compiler workloads

[Production builds](../design/Building.md#run-the-seed-built-readers) · [Board](../README.md#current-work) · [Reader coverage](../compiler/Inventory.md)

## Check the production path

From the repository root on x86-64 Linux, prepare [the packaged native tools](../tools/README.md)
and [Stack and GHC](../translator/README.md#prepare-ghc). Use the same environment
for the following commands. The [trusted input policy](../translator/README.md#acceptance-for-trusted-inputs)
describes what each comparison establishes.

```bash
translator/toolchain build
exe="$(translator/toolchain path --local-install-root)/bin/cod-seed-translator"
python3 -EB translator/check-sources.py "$exe"
python3 -EB translator/check-meaning.py "$exe"
python3 -EB translator/check-launch.py "$exe"
python3 -EB translator/check-delivery.py "$exe"
python3 -EB workloads/native-cxx/check.py
python3 -EB workloads/launch/commands.py "$exe"
```

[Source discovery](../translator/check-sources.py) follows the actual command roots.
[Meaning](../translator/check-meaning.py) and [launch](../translator/check-launch.py)
exercise selected calls and providers, including [RequireOperand](projects/types/RequireOperand.cod).
[Delivery](../translator/check-delivery.py) links [Fault.c](delivery/Fault.c) to test
partial writes and failures. The [native client](native-cxx/check.py) links
C11 and C++20 through the same toolchain. The [command comparison](launch/commands.py)
builds both readers in temporary directories. It checks the full reads and
then executes bounded inputs through immediate and saved delivery.
Use [the command build](../design/Building.md#run-the-seed-built-readers)
to keep the executables. Both commands still stop at preparation when
asked to compile all their own sources.

At [the retirement revision](https://github.com/e-wrks/cod/tree/7b2513a97043edca08b67efe29cfe518b585492b)
two clean builds reproduced the [verified translator](../translator/README.md)
(`567c1add`). At `-O2` the resulting `cfe` and `cod` matched the binaries
from [the preceding build](https://github.com/e-wrks/cod/pull/1220).
Each read 137 sources including 24 pcl files through EOF, respectively
2,307,956 and 2,307,938 bytes. The comparisons above passed.

For grammar work, [prepare project inputs](projects/README.md) or
[check Unicode data](../bundled/pcl/README.md#unicode-data) separately.
Run the relevant real callers and compare their expected behavior.
Keep the [bootstrap stages](../design/HaskellSeed.md#evidence-for-each-stage) separate.

## Format a file

With the [same verified seed and native tools](#check-the-production-path),
build into a new disposable directory. `ffe FILE` leaves the input alone.
Formatting covers the [whole document](../design/Parsing.md#format-one-revision).
There is no CLI line range, selection or IDE range formatting. An editor
may apply a minimal set of edits that gives exactly the full result on
the same document revision.

**Current command behavior.** At [79642453](https://github.com/e-wrks/cod/tree/796424532d4953e21d93c36f03142d5036e2ee97)
`ffe FILE` reads a regular file and `ffe -` reads stdin through EOF.
Use `ffe ./-` for a file named `-`. Both accept one complete revision.
Apply stdout only on success. Diagnostics on stderr refer to the input.

| Outcome | Exit | Delivery |
| --- | --- | --- |
| Formatted, including unchanged or empty | 0 | Complete replacement on stdout |
| Safe protected layout or placement-only preview | 0 | Input findings on stderr, complete replacement on stdout |
| No safe layout, unsupported damage or width refusal | 1 | Findings on stderr, empty stdout |
| Wrong argument count | 1 | Usage on stderr, empty stdout |
| Missing input, other I/O or delivery failure | 74 | A write can leave a prefix. Discard the output. |

```bash
work="$(mktemp -d)"
python3 -EB workloads/ffe/build.py "$exe" "$work"
"$work/ffe" compiler/cfe/__main__.cod
printf 'call(  7 )\n' | "$work/ffe" -
python3 -EB workloads/ffe/check.py "$exe" --corpus
rm -r "$work"
```

**File delivery.** In the [two-routine example](../design/Parsing.md#format-safe-parts-of-a-damaged-revision),
check both formatted routines and the protected middle bytes. Read the
replacement again and require identical stdout. A procedure name of
95 ASCII letters forces a break before `()`. The assignment diagnostic
is at `2:11` on the first read and `3:11` only when the output becomes
input. The placement-only case beginning with `audit()` similarly
moves from `1:13` to `2:5`. A later independent syntax error withholds
the preview. An overlong editable spelling between two findings reports
its original position and leaves stdout empty.

Check a missing path and a directory. Force a positive short write
on each output using a protected statement with a long comment. Each
failure returns 74. Check that a prefix appears once and discard it.
A diagnostic write failure must leave stdout empty. Repeat the
placement-only comparison with each output directed to a full device.

**Standard input.** The [focused checks](ffe/check.py) compare status,
stdout and stderr for the same bytes through a file and a pipe. Check
empty and unchanged documents, protected CRLF, placement, mixed damage,
a width refusal and malformed UTF-8. End input just before, at and after
16 KiB, split a scalar or CRLF across chunks and supply two full chunks.
With a file named `-` present, compare `-` with `./-`.

Keep a nonblocking stream open after a short prefix or one full chunk.
Even when the prefix parses, the next read fails. Require 74, the I/O
diagnostic and empty stdout. Also delay the second write until the
first has drained on a blocking pipe and compare with the complete
file. Repeat both failing deliveries with the [stdin command](../design/Parsing.md#deliver-a-formatted-document).

**One written leaf.** Follow the [comma and retry example](../design/Parsing.md#use-piece-as-the-written-leaf)
with the exact UTF-8 bytes `using "M" { x, # 界\r\n y, # }\n }`, where
the escapes denote actual line endings. Check the two selector starts
at 12 and 23 and the one written close at 31. Compare the session and
scratch before and after each refresh. Change the first separator to
`, ,` and append a routine. The failed request must supply no binding,
the routine must survive and replay must retain all skipped bytes.
Use the [factory probe](ffe/Payloads.cod) to check that the live
cursor and committed children survive a private read. Repeat the
[malformed comment and quote](ffe/Lexical.cod) contrasts after parse
scratch retires.

The [lexical observer](ffe/Lexical.cod) overwrites the supplied input
and compares every layout item's piece **by identity** with the lexical
sequence, skipping only whitespace. Descend into protected statements
and misplaced items even when the writer would emit one copy. Check
the repeated `7`, the shared case separator and the following piece
after a protected binding. A damaged read without a layout still
replays its pieces. Direct identity through all typed grammatical roles
remains to be checked as those clients migrate.

**One occurrence with two roles.** Compare the [two ways to read
the tree](../design/Parsing.md#read-one-tree-in-source-order-and-by-grammatical-role)
on `case n of { 0 -> {} ; 1 -> {} }` and the version with `; ;`.
Repeat with a comment containing `; 界` and CRLF after the first
semicolon. A private CoD observer on [#1375](https://github.com/e-wrks/cod/pull/1375)
with the engineering comments checked that `first.terminator` and
`second.prefix` refer to the same span only with a single separator.
The recursive occurrence count was one or two as written, ignoring
the comment. Replay matched all four inputs. This checks agreement
between the current representations. The span and occurrence still
need to converge on one node.

**Same damaged child in three blocks.** Start with the
[callback example](../design/Parsing.md#keep-damage-on-its-grammatical-owner).
Keep its three statements and use `try {} catch(e:T) {` or
`case n of { _ -> {` as the enclosing form. Close the extra case
brace. At [20aacabd](https://github.com/e-wrks/cod/tree/20aacabd4f5ff372ebb380d713c23a70718e6cff)
all 48 file and pipe comparisons withheld the replacement. The
initializer report was at `3:22` with four leading spaces and `3:18`
without them. Vary LF and CRLF and use a comment containing `; } 界`.
With initializer registration suppressed each still returned 1 with
empty stdout and stderr. With `7` supplied all clean examples formatted
both calls.

In the [guide example](https://github.com/e-wrks/cod-lang/blob/8bf4c78d8e967d9f6f887bb117bd30e1ddf4bc10/docs/IdiomaticsGuideline.md#an-unfinished-binding-in-a-callback)
the surrounding procedure shifts the location to `4:26`. Repeat with
a callback, catch, case arm and `if (ready)` group. In 16 file and pipe
comparisons at [#1375](https://github.com/e-wrks/cod/pull/1375) with LF and CRLF, only the `if` group delivered a replacement.
Its two calls formatted normally, the intervening bytes stayed intact
and the second output matched. Suppressing the report left all statuses
and output bytes unchanged.

At [c087f78b](https://github.com/e-wrks/cod/tree/c087f78b4b05b28bf019063d88c085e0f89b20cc)
all four forms deliver one complete replacement. In a private CoD
observer follow the selected callback literal, handler, arm or branch
to its block. In eight reads compare the protected block, statement
and missing initializer with those same objects by identity. The
[committed observer](ffe/Payloads.cod) also checks a callback transfer.

Compare the [file and pipe results](ffe/check.py) with a private
build omitting only the `MissingInitializer` registration in
`missing_expression`. Use both line endings, a short comment and a
long one containing false delimiters, with and without an enclosing
callback and an empty sibling. All 64 pairs kept the exact bytes
between `before(7)` and `after(7)`, including both gaps. Check `4:26`
on the original input and the new location on reparse. The second
output matched with and without the message. Another 40 runs withheld
all output for a later standalone comment, missing semicolon, full
scope, missing LF or unfinished field. The focused suite and 184 of
194 corpus files passed with the same ten located width refusals.

Check the [abandoned draft and factory](ffe/Payloads.cod), both
[missing closes](ffe/Brackets.cod) and the [omitted slice stop](ffe/Operands.cod)
independently. A formatter result cannot publish a failed request or
make the parse succeed.

**Earlier damage checks.** At [edec242a](https://github.com/e-wrks/cod/tree/edec242a202fc0d1be42251b6a1fedd7178cb5db)
the two example routines each formatted in isolation. Together with
the unfinished middle statement the command reported a missing
initializer at `2:18`, returned 1 and wrote no replacement. The same
held when the comment contained 120 letters. In `f(x[y[界)` it reported
two missing closers at `1:10`. Diagnostic columns count bytes here.

The [lexical observer](ffe/Lexical.cod) now checks [byte replay](../design/Parsing.md#retain-the-written-bytes-first)
after overwriting the caller's buffer on clean, placement-only and
damaged reads. It compares roles and byte bounds independently. In
`# one` followed by two CR bytes, LF, two spaces and `# pre`, byte
`0xFF`, `#tail`, CRLF and a later call, the damaged comment occupies
`[10,22)`. Its bad byte occupies `[15,16)`. The first comment ends at
5 and the later call begins at 23. A damaged quote keeps both internal
hashes. A standalone bad byte has its own site. An unmatched closer
and an unfinished quote leave later tokens available.

In `f(x[y[界)` the lexical observer checks one written `)` at `[9,10)`.
The [bracket observer](ffe/Brackets.cod) checks the [two missing closes](../design/Parsing.md#retain-each-postfix-bracket-close)
at offset 9 by their separate openers. Write zero, one or both closes,
then repeat with a comment and CRLF before the outer boundary. Check
the call parentheses, byte replay and CLI diagnostics independently.
A factory probe leaves one selected suffix inside an array. With a rejected
routine only the preceding statement contributes a suffix. A placement
preview retains the bracket inside its misplaced statement.

The [initializer observer](ffe/Initializer.cod) at
[4da4d22b](https://github.com/e-wrks/cod/tree/4da4d22b2f057738a755e5381bd7d68e74429adc)
checks the [two neighboring routines](../design/Parsing.md#format-safe-parts-of-a-damaged-revision),
the binding through its semicolon, its empty initializer and the separate
comment and gaps. It also distinguishes a written integer and a missing
assignment source. With LF, CRLF and a comment extended by 120 letters,
the CLI still locates the missing initializer at `2:18` and the missing
assignment source at `2:9`. The [current comparison](ffe/check.py)
also checks `count <- ;` at `2:10` and the five augmented transfers at
`2:12` for a transfer source. At `2:13`, `count <-:++ ;` expects an
operand and `ref count = ;` expects an initializer. For `ref count:T = ;`
the initializer diagnostic moves to `2:15`. For `const ref count = ;` it
appears at `2:19`. In `const val count <- ;` the missing initializer is
at `2:20`. In `const val count <-:+ ;` the reader expects `<-` at `2:17`
and reports the entire `<-:+` token. The wrong declaration marker and
the missing operand withhold output. The matched initializers and
sources give complete replacements with status 0.

After the parse session ends, compare the [protected fragment](../compiler/ConcreteProtection.cod)
with the original bytes from the first routine's end to the next
routine's start. Check the detached expectation and unexpected token
against the empty initializer and the written semicolon. With an extra
clean statement on either side, copy only the broken line and its
two surrounding gaps. Check separate comments, a doclet, a type
declaration, another gap and a truncated later routine. All keep
exact replay even when the protected view is absent.

The [in-memory observer](ffe/Initializer.cod) uses `protected_layout`
and [format_protected](../ffe/Format.cod) on revision 61. Check both
routine names, their returned integers and the whole protected span.
Reparse the output as revision 63. The missing initializer moves from
54 to 53 with LF and from 55 to 54 with CRLF. The original finding
keeps its offset. Require byte-identical second formatting even with
the long comment.

The [multiple-statement observer](ffe/Multiple.cod) compares two missing
initializers around `val    good  <-  7;` with a second run that inserts
an unfinished `count = ;` directly after the first broken declaration.
Keep CRLF, the UTF-8 comment and its 120 extra bytes. Compare each
retained role, semicolon, span and finding with the bytes of its own
revision. The assignment starts at the first fragment's exclusive end.
Only the clean middle becomes `val good <- 7;`.

| Case | Input offsets on revision 80 | Reparsed offsets on revision 81 |
| --- | --- | --- |
| Two initializers | 25, 64 | 24, 58 |
| Initializer, assignment source, initializer | 25, 162, 202 | 24, 161, 196 |

Check the original findings again after reparsing and require identical
second output. Repeat the CLI comparison with an additional error inside
a routine. All findings must still appear in order on stderr. An unrelated
finding or a standalone comment at the join withholds the in-memory layout.

The [routine observer](ffe/Blocks.cod) checks [block membership](../design/Parsing.md#observe-a-missing-initializer-inside-a-routine)
on revision 90. Compare a first, interior and last `val x <- ;` with
ordinary gaps and with braces in comments. In the comment cases the
whitespace pieces include CRLF and any indentation. The `# }` and
`# {` comments exclude both line-ending bytes.

| Position | Plain semicolon offset | With comments and CRLF |
| --- | --- | --- |
| First | 19 | 27 |
| Between two clean bindings | 33 | 38 |
| Last | 33 | 38 |

Check replay, the zero-width child, the actual delimiter sites and the
absence of a protected layout. Compare adjacent and separated openings,
a closing brace in place of a semicolon, and repeated missing roles in
the outer and inner blocks. The CoD observer checks the rendered role
after the read. The [CLI comparisons](ffe/check.py) check each location,
unexpected token, full message and order. These revision 90
examples have no retained fragment.

For several findings in one procedure, read this revision with LF and
CRLF, ending at the closing brace.

```cod
proc f() {
  count = ; # }
  items[名].value <-:+ ;
  val    good  <-  7;
  val x <- ;
}
```

| Expected label | Empty child | LF offset and copy | CRLF offset and copy |
| --- | --- | --- | --- |
| assignment source | `MissingSource` | 21, `[10,29)` | 22, `[10,31)` |
| transfer source | `MissingSource` | 51, `[29,55)` | 53, `[31,58)` |
| initializer | `MissingInitializer` | 86, `[74,88)` | 90, `[77,93)` |

After the session retires, follow `protected_sections(read)` in the
[observer](ffe/Blocks.cod). Check each detached expectation, unexpected
semicolon span and exact copy. The first copy includes the whitespace
from the end of `# }` to `items`. The clean binding keeps its own integer
and terminator outside the copies. On revisions 96 and 97 check
that `val    good  <-  7;` becomes `val good <- 7;`. Its five-byte
reduction shifts the last initializer to byte 81 with LF and 85 with
CRLF. Neither of the two earlier sites moves. The resulting document
ends in LF. Reparse and require byte-identical second output.

Repeat with `visit(  ) { work(  7 ); }` in the middle and
`total <- ;` after the last binding. Each adjacent pair has one
resume link. The callback becomes `visit() { work(7); }` and keeps
its own close. On revision 98 a 101-letter spelling in the callback
instead yields `ProtectedWidth` at its original span `[35,136)` with
no replacement.

The CLI also reads a variant with `proc later() { count <-:++ ; }`
on line seven. Expect an additional `operand` at byte column 28,
status 1 and empty stdout. The [boundary checks](ffe/Initializer.cod)
require the entire section list to be absent for an unrelated operand,
a full scope, a missing terminator or a separate comment at the join.

On revision 99 the [routine observer](ffe/Blocks.cod) follows three
procedures with LF and no final newline.

```cod
proc  a( ){
val x <- ; # }
val    good  <-  7;
}
proc  b( ){val    good  <-  7;}
proc  c( ){
val    good  <-  7;
count = ; # {
}
```

At [8f76910b](https://github.com/e-wrks/cod/tree/8f76910b15900b5c69be06534f9f23c5411cd5e4)
the blocks occupy `[10,48)`, `[59,80)` and `[91,128)`. Check the three
integer bindings at bytes 27, 60 and 93. The first block has a
`MissingInitializer` at byte 21 and the last a `MissingSource` at 121.
Check the distinct semicolons, comment boundaries, braces and exact
replay. At that pin both sections and layout were absent.

At [211f3126](https://github.com/e-wrks/cod/tree/211f3126deae5734eaf08752f55638f6289fb8e7)
the [same observer](ffe/Blocks.cod) checks two sections, `[11,27)` and
`[112,127)`. Check their block bounds, copied bytes, leading and following
tokens and detached expectations. All three clean bindings and both
pairs of enclosing braces stay outside the copies. Neither section
has an editable link. The read stays damaged without a layout.

Revision 100 places `val x <- ;` and `count = ;` on consecutive lines
inside `proc f() {`, then `val y <- ;` alone inside `proc g() {`.
With CRLF and each closing brace on its own line, require copies
`[10,24)`, `[24,35)` and `[48,62)`. Only the first two touch.
An unrelated operand failure after two matches, in either the second
or a third procedure, leaves no sections.

For the three-procedure example with LF and CRLF, require `initializer`
at `2:10` and `assignment source` at `8:9` in that order. Append a fourth
procedure with `count <-:++ ;` on line 11. The additional `operand`
finding at `11:13` must survive.
At [#1355](https://github.com/e-wrks/cod/pull/1355) both inputs returned
1 with empty stdout. The independent operand still withholds output.

**Recursive comparison.** At [0d14924b](https://github.com/e-wrks/cod/tree/0d14924ba2d146983b237fa7c61ab884e865cbaf)
the three procedures alone give status 0 and one complete result.

```cod
proc a() {
val x <- ; # }
val good <- 7;
}
proc b() { val good <- 7; }
proc c() {
    val good <- 7;
count = ; # {
}
```

The gap after `# }` owns the newline up to the next `val`. Inserting
indentation there would change the protected bytes. On revision 101
check both copies again at `[10,26)` and `[100,115)`, the empty
children at 20 and 109 and identical second output. Format the
original revision again after that read. Compare revisions 100 and
102 for the adjacent CRLF case. The [CLI checks](ffe/check.py) cover
module statements between affected procedures, nested groups and
alternatives, a sum, a callback and a final adjacent procedure. An
overlong spelling inside a later callback still gives status 1,
both input diagnostics, the width location and empty stdout.

**Separate diagnosis from layout.** On revisions 99 and 101 the
[observer](ffe/Blocks.cod) calls `read_revision` and checks both
replacements before rendering the first read's messages. Follow
`findings(read)` for the original semicolons at 21 and 121 and the
new ones at 20 and 109. Check the sections independently.

Compare the [two-routine input](../design/Parsing.md#format-safe-parts-of-a-damaged-revision)
by file and stdin with LF and CRLF. In disposable builds keep
`Parser.missing_expression`'s child construction unchanged. Change
the initializer label to `binding value` in one build and omit the
`MissingInitializer` registration in another. At 0d14924b the latter
changed `val count   <-   ;` to `val count <-;` despite the same
`ValueBinding` at `[37,55)` and empty child at 54 with LF.

At [08bd9077](https://github.com/e-wrks/cod/tree/08bd9077da04cb1c45882b97fb8cb87e151a3c9b)
all four comparisons gave 0 and the normal complete stdout in both
builds. The first showed the new label at `2:18`. The second had empty
stderr. The LF result is 107 bytes. The [three-procedure example](ffe/Blocks.cod)
keeps its 117-byte output with only the assignment diagnostic when
initializer registration is suppressed.

Repeat with five missing values across a procedure, a module statement
and nested branches. Vary the order of the adjacent pair, the seven
assignment and transfer markers, LF or CRLF, zero or 100 spaces at
the join and file or pipe. Compare with four separate builds. Relabel
the initializer, suppress its registration, suppress both missing
value roles, or register each missing expression twice. All 448 pairs
kept the ordinary build's output on both passes. Another 160 runs
across all five builds refused additional damage or uncertain joins
with no stdout. At that pin an unfinished statement in a callback
still needed a report to withhold layout.

**Committed payloads.** At [f9103b71](https://github.com/e-wrks/cod/tree/f9103b71ad4204634d2e537acd38e1f2ef44241d)
the [payload observer](ffe/Payloads.cod) follows the selected statements
after the session retires. On revision 110 a UTF-8 comment contains
a false semicolon. The assignment site at byte 40 precedes the
initializer at 21 in the committed list. The sections visit 21 then
40. Compare both statements and both children by reference identity.
Both statements end after their own semicolons.

On revision 111 check a trailing callback, an earlier complete
procedure followed by an unclosed one, and an exception factory
after an omitted selector. Each has exactly one committed link.
The rejected procedure and the factory probe add none. On revision
112 a missing field value inside `make Box { x <- ; }` has no
statement site.

Build two private copies with initializer registration suppressed,
then with both initializer and missing source registration suppressed.
Keep the actual missing expressions. Compare each with the production
build by file and pipe with LF and CRLF. All three builds withheld
output for 144 inputs with a missing statement value in a callback,
catch, case arm, value block or factory, with and without an earlier
bounded gap. All three produced identical stable output for 84
adjacent pairs across seven markers at module level, in a procedure
and in a branch. At that pin the missing field still needed a report
to withhold layout.

**Named fields and positional inputs.** At [e277ba86](https://github.com/e-wrks/cod/tree/e277ba863a6cb5b07ca5af3e6f2c83624744514b)
the [observer](ffe/Payloads.cod) checks the [selected field value](../design/Parsing.md#retain-the-selected-field-value).
On revision 112 compare both markers, a gap before the close, a pair
of fields and an exception field. Each retained expression must be
the actual argument value. On revision 113 a comma makes the first
input positional. The ungrouped operand carries no field site.

On revision 114 read the following factory after an omitted selector.

```cod
using "foo"
throw make exception E(make Box { x <- 7; y = ; });
```

The real constructor and the probe see the same second field. Only
the selected draft supplies a link. Check its empty child at byte 58,
the label `y`, the marker `=` and the absence of a statement. A later
unclosed procedure with a field gap leaves the earlier published
statement link alone.

Repeat the two suppression builds above. All three commands withheld
output on 192 field inputs and agreed on 16 positional controls.
Vary file and pipe, LF and CRLF, both markers, separator or closing
brace and a comment with false delimiters. The ordinary command kept
the previous diagnostics byte for byte. In a separate private build,
suppress only the `MissingOperand` registration. At that pin the
comma example and `val x <- 7 + ;` both allowed unsafe rewrites.

**Selected chain operands.** At [cb1bf24e](https://github.com/e-wrks/cod/tree/cb1bf24e3871e9ea90c8778569980a3a58110dac)
the [observer](ffe/Operands.cod) checks the [actual missing operands](../design/Parsing.md#visit-missing-operands-before-grouping).
In `visit(7 +   )[0]` require one empty node at byte 12, identical
to the pending child of the argument. Retain the call parentheses
at `[5,13)` and the bracket close at `[15,16)`. A rejected callback
head contributes no site, including after an earlier committed gap.
The positional comma case observes the chain after `prepend_write`.
A separate direct construction called `set_operand` on an empty chain
and observed the same node once before and once after that move.

In a disposable copy suppress registration for `MissingOperand` in
`missing_expression` and the deferred registration in `report_operand`.
Keep the parser actions, draft selection and other registrations.
Repeat the observer. For `visit(7 + , 9 - )` check distinct children
at bytes 10 and 16 in either order. Compare file and pipe, LF and CRLF,
plain gaps and comments, with and without a prior protected declaration.
Both commands refused all 256 damaged inputs with empty stdout. The
suppressed build still delivered the prior initializer report when
present. All 32 valid controls formatted twice identically, including
slices with omitted bounds, a default request and a trailing callback. Four rejected
heads retained their callback binding diagnostics.

In a separate copy suppress only the `MissingArgument` registration in
`report_gaps`. At this pin `visit(   , 7 )` then became `visit(, 7)`.
Keep a trailing comma in `visit(7, )` and an explicit default request
in `visit(-> result)` distinct from that missing argument.

**Call arguments.** At [4ee6f36f](https://github.com/e-wrks/cod/tree/4ee6f36fbc38bdc3b706e497e32a977dac98d7a2)
the [call observer](ffe/CallArguments.cod) reads the
[committed lists](../design/Parsing.md#inspect-the-arguments-of-a-selected-call)
after the parse session retires. Use CRLF after the comment and two
spaces before the closing parentheses.

```cod
outer(visit(7 ->  ,   , -> # -> , 界
  ))
```

The outer parentheses span `[5,43)` and the inner span `[11,42)`.
The arrows occupy `[14,16)` and `[24,26)`. Their empty labels are
at offsets 18 and 41. Between them the missing argument at 22 has
neither marker nor label. Check all three sites, exact byte replay
and no replacement. Keep the valid default request with a trailing
comma and the rejected callback head as controls.

In a disposable build suppress only the two registrations reached
from `report_gaps` for a missing argument and an empty label. Keep
`report_operand` and the grammar unchanged. Repeat the observer.
Both builds refused all 256 damaged inputs with empty stdout across
file and pipe, LF and CRLF, direct and nested calls, comments with
false delimiters and an optional earlier protected binding. The
suppressed build still delivered the binding diagnostic when present.
All 40 valid controls formatted identically twice. Eight rejected
callback and `where` controls kept their independent diagnostics.
Compare `init target(-> )` with `init target()(-> )` separately.
Only the latter exposes the empty label on a call suffix.

**Direct constructor inputs.** At [032a7359](https://github.com/e-wrks/cod/tree/032a7359be29e8af519cefebe68aa6cbfc96ccc2)
the [observer](ffe/CallArguments.cod) repeats the same list on
[all four direct paths](../design/Parsing.md#inspect-direct-constructor-inputs).
Use the opening parenthesis as the origin. The empty labels are 7 and
30 bytes after it, the missing argument 11 bytes after it. Require
both written arrows and exact replay. No postfix call supplies these
sites. Repeat with the same two argument registrations suppressed.

Across 768 file and pipe inputs the ordinary command preserved the
previous diagnostics byte for byte. Both builds withheld output,
including inside a procedure's `if` group after an earlier damaged
binding. All 144 valid controls matched the previous command and
formatted identically twice. Repeat `init target()(-> )` with a
missing label in the second list. The call walk still catches it.

At that pin ten file and pipe controls exposed a limit under
suppression. Try `outer(init target(-> ))`, `val x <- (init target(-> ))`,
`init target(-> )()`, `visit() { effect init @slot(-> ); }` and
`outer(make exception E(-> ))`. Each lost the space before the inner
close. The ordinary command still refused each input.

**Seed coverage.** With the reference arm before `null` in
`case stmt.installation of`, seed `bde5ba90` stopped at
`unsupported nullable match`. The [seed matcher](../translator/src/CoD/Calls.hs)
accepts the absent arm first. These two disjoint, unguarded arms
can use that order in the observer. Revisit when a caller needs the
other order. See CoD v0.13.1 [matching and control](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#matching-and-control).

**Recursive argument walk.** At [2f69881c](https://github.com/e-wrks/cod/tree/2f69881c3476e6112ef88d55a157505c6405a560)
the [observer](ffe/CallArguments.cod) also checks the
[shared traversal](../design/Parsing.md#follow-arguments-through-their-values).
On revision 122 visit `val good <- (init target(-> , init inner(, 7)));`.
The callback receives the request with its empty label at 28 and
the inner missing argument at 41. Check both without relying on
diagnostic count or traversal order.

On revision 123 start with a protected initializer and follow it with
`outer((init target(-> )))` or an installation inside a callback.
Require the earlier payload site and byte replay. Neither a section nor
a replacement may escape. Repeat with the two argument registrations
suppressed, then suppress the earlier initializer registration too.

Across 16 enclosing forms all 512 damaged file and pipe inputs withheld
output in all three builds. All 256 valid or protected results matched
the prior command and repeated byte for byte. Compare a written label
against a missing label before both a comma and a close. Keep comments
containing false delimiters, Unicode, LF and CRLF in the comparisons.

In a separate copy suppress registration for `MissingArgument` in
`missing_expression` and for missing names in `missing_name`. All
28 damaged array, constructor, named return and region examples
withheld output. The 48 valid controls included empty lists, slices,
forwarded names and braced field writes. The four postfix bracket
controls still changed `table[ , 7]` to `table[, 7]`. Under the earlier
call suppression `init target(-> )()` still became `init target(->)()`.

**Operand roots before grouping.** At [e7e5fadc](https://github.com/e-wrks/cod/tree/e7e5fadc0e079be11da36340b115382a7405b037)
compare `init target(-> )()` with `init target()(-> )`. The first gap
belongs to an [operand](../design/Parsing.md#visit-selected-operand-roots)
and the second belongs to the suffix. In the [observer](ffe/CallArguments.cod)
put a broken declaration before each missing argument. Require the
committed payload and exact replay with no published layout. Check
the [one missing operand](ffe/Operands.cod) of `visit(7 +   )[0]`
against the argument's pending child by identity.

Repeat the registration controls above on 12 forms including a
prefix, an infix, a comma after a leading write and an array with
a following index. All 384 damaged file and pipe inputs withheld
output. All 192 valid or protected controls repeated byte for byte.
In a separate build with both kinds of report muted, assert on a
second incomplete argument visit. Each of the 288 single-gap
examples still reached refusal without triggering the assertion.

Check the [trailing head](ffe/check.py) in
`outer((init t() (x) => {{ ... }}) + 7)`. Put a local method with
an argument contract inside the callback. Across 192 comparisons
both spellings converged, with the space or comment before the
head, exactly one `∃` and identical bytes on the second pass.

With only argument and label reports in `report_gaps` muted,
`table[(init t(-> )) + 1]` withheld output. The direct value in
`table[init t(-> )]` still lost the gap.
In `table[ , 7]`, [bracket_argument](../compiler/Parser.cod) uses
`missing_expression`, so that separate report remains active.

**Postfix arguments.** At [20aacabd](https://github.com/e-wrks/cod/tree/20aacabd4f5ff372ebb380d713c23a70718e6cff)
the [observer](ffe/Brackets.cod) checks each [list](../design/Parsing.md#keep-the-arguments-with-their-brackets)
in `table[][ , 7,]` and the inner name and outer chain in `f(x[y[界)`.
The two missing closes share an offset. Vary the number of written
closes and a comment before the enclosing delimiter. Require exact replay.

In private copies mute the missing argument and label reports in
`report_gaps` and the `MissingArgument` registration in
`missing_expression`. The latter covers the leading comma. Then mute
`MissingInitializer` too. Put an unfinished declaration before
`table[init t(-> )]` or `table[(init t(-> )) + 1]` and check that
[its copy stays unpublished](ffe/CallArguments.cod).

With both file and pipe input all 256 nested omissions and 192 missing
bracket arguments withheld output in all three builds. All 128 valid
or protected nested controls and 84 bracket controls repeated byte for
byte. Include an empty list, a final comma, a slice and a nested index.
Check the inserted contract marker, callback head spacing and 100-column
boundary in the [focused cases](ffe/check.py).

The [shared visitor](https://github.com/e-wrks/cod/tree/8c1a491093b379f3aedb38093be191abe37c5256)
changed only `Grouping.cod` among compiler command inputs. The two
137-source inventories totaled 2,448,046 and 2,448,028 bytes.
Integrating [#1374](https://github.com/e-wrks/cod/pull/1374) changed
`Values.cod` and `checking/Installations.cod` there. Totals became
2,451,109 for `cfe` and 2,451,091 for `cod`. On both pins each set of
139 generated files matched its base. Both commands reached pending
preparation and passed the 28 recovery, 66 bracket and 12 indexed
`argv` checks. The 99 formatter and 109 observer inputs matched
[7e8aa87c](https://github.com/e-wrks/cod/tree/7e8aa87c6101d759579149ae98c0bd8de0e2017e).
The focused checks passed and 184 of 194 corpus files stabilized
with the same ten located width refusals.

**Writable array in a field.** A draft `ArgumentWalk` had
`const ref marks:ContractParts` and `ptr incomplete:const Argument`.
Seed `bde5ba90` stopped at `marks = contracts` with
`unsupported field assignment`. The [field writer](../translator/src/CoD/Calls.hs)
accepts an array loan there only for a readonly target. Keep the
writable array explicit. A unary `here` callback passes the original
argument to the caller's local pointer. Revisit field storage when
a caller needs to retain that writable array.

On revision 91 the [block observer](ffe/Blocks.cod) follows `protected_statement(read)`
after the session ends. Check the detached `initializer` expectation,
the semicolon, both neighbors in the retained block and the exact copy.

```cod
proc f() {val a <- 1;
  val x   <-   ; # }; 界
    val z <- 2;}
```

With LF the missing child is at byte 37 and the copy spans `[21,52)`.
With CRLF they move to 38 and `[21,54)`. Appending 120 ASCII letters
to the comment extends the latter copy to `[21,174)`. Check
replay and compare the whole in-memory result, including the unchanged
comment. The [boundary controls](ffe/Initializer.cod) withhold layout
on an unclosed block, unsupported damage or standalone comments.

On revisions 92 and 93 check the CRLF copy both immediately after
the opener and between two clean statements. For a first binding
check the first member of `Block.body` and the following sibling.
Compare the original finding again after reparsing, the exact copy
on each revision and the entire second output including the next routine.

| Input prefix | Copy starts on 92 → 93 | Missing initializer on 92 → 93 |
| --- | --- | --- |
| `proc f(){` | 9 → 10 | 22 → 23 |
| `proc   f( )  {` | 14 → 10 | 27 → 23 |
| Spaced head and an earlier clean binding | 32 → 26 | 45 → 39 |

Both heads become `proc f() {`. A comment on the opener or on its own
line or a full scope with adjacent openers still withholds layout.
A separate inner group with verified joins can now format.

| Spaces at the end of the copy | Next spelling | Expected layout |
| --- | --- | --- |
| 97 | `val` | Ends at column 100. The name starts on the next line after four spaces. |
| 98 | `val` | Append LF and four spaces outside the copy. The second read keeps those five bytes once. |
| 5 | 100-letter name | Append LF alone. The name fills a fresh line. |

After a resumed statement the next ordinary statement starts after
four spaces. The closing brace and following procedure return to the
root margin.

Repeat with the unfinished binding last after a clean statement.
Check `Block.last`, the semicolon at 45 then 39, the closing occurrence
at the exact end of each copy and the following procedure at the root
margin. At 99 preserved spaces the brace fills column 100. At 100 spaces
keep all of them and append one LF before the brace. The second read
includes that LF once.

Repeat both widths with the unfinished binding alone. Both procedure
heads in the table converge. The copy spans the bytes between the
braces, including both CRLF gaps and the comment. Check `Block.body`,
`Block.last`, the absent successor and the shifted finding on each
revision. A missing semicolon or closer, a missing line break or a
separate comment at either end withholds layout. The CLI continues
to withhold output on these syntax errors.

On revisions 94 and 95 the [same observer](ffe/Blocks.cod) checks
three adjacent statements with CRLF and two comments containing false
delimiters. The original procedure head is `proc   f( )  {`. Formatting
moves the end of its opening brace from byte 14 to byte 10.

| Statement | Original missing site | After formatting |
| --- | --- | --- |
| `count = ;` | 26 | 22 |
| `items[名].value <-:+ ;` | 63 | 59 |
| `val x <- ;` | 78 | 74 |

Compare all three exact copies, their expectations and the original
revision again after reparsing. Only the last section has an editable
successor. Repeat with 97 or 98 preserved spaces before `val` and 99
or 100 before the close. Check the extra LF and any margin on overflow,
the next ordinary break, the following routine and byte-identical second
output.

**Seed coverage.** With seed `bde5ba90`, placing
`make FileBytes(16384:ByteOffset, 0) in here` directly in a procedure
returning `ref const FileBytes in B` stops at `wrong allocation owner`.
A local `ptr tail:const Part in chunks = parts.tail` from a region
root alias stopped at `wrong product pointer`. The [stdin reader](../bundled/os/file/StandardInput.cod)
passes the root to `collect` and `copy_parts` with its actual owner.
This also ends the input handle lifetime before copying the result.
Revisit the two spellings when a caller needs them.

The formatter uses a local builder for each editable run. With `data Writer { ref text:StringBuilder }`
and a local `const ref out = make StringBuilder()` in a procedure,
`const ref writer = make Writer in here { text = out }` stops at
`unsupported field assignment` with seed `bde5ba90`. The [seed](../translator/src/CoD/Calls.hs)
can [borrow a builder for a call](../translator/README.md#build-the-usage-text).
Its field assignment path does not yet accept that builder reference.
Revisit when a caller needs to store the reference. See CoD v0.13.1
[Building and rendering](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/String.md#building-and-rendering).

On revisions 94 and 95 the [declaration observer](ffe/Initializer.cod)
checks the same marker and type sites as at module level for fixed
values, references, pointers, views and borrowed or owning regions.
The first token moves from byte 18 to 14. Compare its complete
spelling, including `const`, `raw` or `own`, the zero-width child,
the finding at the semicolon and the entire result on each read.
The copy keeps both CRLF gaps and the UTF-8 comment.

Within a procedure the parser returns `Complete` for `ref count:T;`
even with an equals sign in a comment before the terminator. This
checks syntax only. A commented-out pointer type, a missing marker or
`const val count <-:+ ;` cannot supply the required sites. These controls
yield no protected layout.

On the same pair of procedure revisions check the destination and
complete marker on `Statement.transfer`, including `parent.tree` and
`items[名].value`. Check each transfer spelling with a UTF-8 comment
containing other markers. For field and indexed writes, the leading
word and full destination have different extents. Both must survive
reparse.

The [CLI controls](ffe/check.py) put each line at the start of line 2
in a procedure. Compare the entire stderr message. The first four forms
give status 0 with the protected bytes and the final LF. The missing
operand gives status 1 and empty stdout.

| Line | Semicolon byte column | Expected label |
| --- | --- | --- |
| `ref count = ;` | 13 | `initializer` |
| `count = ;` | 9 | `assignment source` |
| `count <- ;` | 10 | `transfer source` |
| `count <-:+ ;` | 12 | `transfer source` |
| `count <-:++ ;` | 13 | `operand` |

At module level for `count = ;`, check the destination, the written `=` and the empty
`MissingSource` with its `assignment source` label on both reads. With
LF the semicolon moves from byte 45 to 44. With CRLF it moves from
46 to 45. Also put `# 界 <-` and a line break between the marker and
semicolon.

For all six [transfer markers](../design/Parsing.md#format-safe-parts-of-a-damaged-revision),
check the complete operator on both reads. Put `# 界 = <-:%` between
the operator and the semicolon, then extend the trailing comment by
120 letters. Check the `transfer source` expectation, both routines and
byte-identical second output. A longer operator or a written integer
does not qualify. A second bounded missing source gets its own section.

Compare `ref count = ;` with `ref count:T = ;` and with a CRLF comment
containing `==` and `<-` after the marker. Check the name, optional type,
separate `=` token and missing initializer before and after formatting.
Keep the original finding and exact bytes. On `ref count:T;` and on
`ref count:T` followed by `# =`, a line break and `;`, check that the
read succeeds with an absent value. The ordinary formatter handles the
typed slot without adding an initializer.

Check `const val` with the exact `<-` marker and `const ref` with `=`.
Compare all four combinations of a fixed or rebindable slot and a
writable or read-only target. Inspect the statement kind, the independent
target qualifier and the complete marker on both reads. A wrong or
absent marker gives no protected output.

For `ptr` and `const ptr`, check the written type, separate target
qualifier, `=` and empty initializer. Also check the two sites in
`raw ptr` and a nonempty `null` literal. The [observer](ffe/Initializer.cod)
starts one control with `proc a() {}` and LF, then `ptr count: # T`
and CRLF, then ` = ;`. The two empty sites are at bytes 29 and 31.
With `const ptr` they move to 35 and 37. Both diagnostics survive.
With `=` only in a comment the marker remains missing. Check byte
replay and the absence of a layout view in both cases.

Compare `view it := ;` with `view it:RuneIter[O] := ;`. On each read
check the binding name, absence or presence of the type, the separate
`RuneIter` and `[O]` sites when present, the single `:=` token and the
initializer finding. Keep the typed `=` and `:=+` controls at column 21
with an expected `:=`. Also round-trip a producer call on its own, in an
assignment and in both forms of view reception.

For `region count = ;` and `region count:const Module in pkg = ;`,
compare both retained borrow sites with their lexical tokens on both
reads. Check the qualifier, type name and written owner when present.
With `=` only in a comment or a wrong marker, expect no protected
layout. Round-trip a region field and a completed borrow. Check that
`parent.tree = ;` still expects an assignment source
and `parent.tree <- ;` a transfer source.

For `own region count:T <- ;` and its `:const T` variant, check the
type, absence of borrow sites, complete `<-` and empty initializer on
both reads. Withhold the layout if the type or marker appears only in a
comment. Both `=` and `<-:+` after `count:T` leave `<-` expected at
column 20. Keep the `own handle` and `own exception` controls outside
protection even when the reader reports the same missing initializer.

Compare each side independently with ordinary formatting. Include sums
on both sides, a prefixed case, a trailing callback and extra clean
statements. With 96 protected spaces, `proc` ends at column 100. With
97, 98, 100 or 145, check that one LF follows the protected bytes
and the next pass adds none. A 101-column name on either side still
gives its own width site.
A width refusal withholds the replacement even with protected statements.

The [CoD observer](ffe/__main__.cod) parses revision 41. Its stdout is
the same temporary input opened without truncation, so writing `next`
changes `pair` at the same path before formatting. It compares the original
bytes with [reconstruction](../design/Parsing.md#format-one-revision),
checks two distinct integer arguments, the replacement revision and exact
comment placement, then parses revision 42 and formats it again.
The input has two CR bytes before the first LF and a final CR after
the last comment. Reconstruction retains them all. The replacement
ends each comment with one LF.
The [command checks](ffe/check.py) also exercise the 100-column brace
boundary, a literal containing `#`, a required comma, two diagnostics and
a positive short write. The [case observer](ffe/Cases.cod) checks both
single-brace grouping and double-brace invocation on two revisions.
It compares reconstruction, arm order and the preserved statement on
the preview path. A factory probe and a failed routine each leave only
the committed list visible. Check [both arm styles](../design/Parsing.md#keep-case-boundaries),
nested cases, a negative head, `throw;`, the open range before `audit()`,
a comment between two semicolons, later syntax damage and both failed
output streams.

The [method observer](ffe/Methods.cod) checks the
[method boundaries](../design/Parsing.md#preserve-the-method-boundary)
before and after replacement. One input ends a bare call with a semicolon
and starts a second method. Another encloses the call and its typed
callback in one method. Both also run with the boundary at column 100.
In the two-method example, put a local method in the second arm.
Wrapping its action parameter must leave the bare call, its semicolon
and the typed head in their original roles after reparse. Compare both
marker spellings in group and full-scope bodies and in a constructor.
Check a nested supplier, both callback brace forms and the constructor
slot. A damaged method and callback retain both missing types after the
read. A missing or late separator, an incomplete call and a malformed
comment all prevent CLI replacement.

For [sums](../design/Parsing.md#align-wrapped-sum-alternatives), compare
the exact output and a second formatting at 100 and 101 columns. Include
a three-mode binder, comments, a doclet, a multiline payload and a
following independent declaration. The longest variant names exercise
the common margin at 96, 98 and 100 columns.

**View results.** [Read and format a view result](#read-and-format-a-view-result)
checks the distinction between the result mode and the parameter
in the following clause.

The [generic clause observer](ffe/Generics.cod) compares `forall [view R]`
and `∀[view R]` inside a declaration with callable input and result types.
Each read reconstructs its own source. Both nested types still return R,
the outer routine still declares it and the call supplies `UInt64 -> R`.
The CLI checks [the marker and bracket](../design/Parsing.md#format-a-written-generic-declaration)
at columns 100 and 101, comments, knowhow heads, an applied result type,
symbol names, quoted text and rejected introducers.

The [argument contract observer](ffe/Contracts.cod) follows two distinct
P binders in one signature. The nested `here` input initially omits the
marker and the outer action already has it. Check the insertion site,
both demand arrows and action signatures, exact reconstruction and the
second revision. Repeat with local methods in nested case arms. The parameter
in the outer group binds P for `C -> P`. The one in the inner full scope
binds P for `A -> P`. Check both block forms after formatting. In a
placement preview, preserve an entire `audit(...);` containing a case while
inserting the marker in a sibling arm. A later syntax error must withhold the output.

Compare local methods in the first and [second catch](projects/README.md#follow-a-second-handler-and-finally)
and in a finalizer with and without catches. Keep `defer {} catch` distinct
from [a bodyless deferred handler](projects/README.md#visit-deferred-failures-without-a-delayed-block).
Compare the exact bytes twice, including both brace forms and a deferred
call with a trailing comma. Missing handlers on `try` or a truncated
finalizer must withhold the replacement.

Check local methods in trailing callbacks inside both kinds of handler.
In the [method observer](ffe/Methods.cod), the typed head still belongs
to the call in one method and the callback still has its own full scope.
Compare exact layout for nested calls, a call with `where` and both orders
of group and full scope. A misplaced call with its own callback must keep
its original bytes while the sibling arm gains a marker. A missing type or
closer withholds the replacement. These checks exercise syntax only.

On both revisions the [method observer](ffe/Methods.cod) finds the inline
heads `(y)` and `(z)` inside the call parentheses, with integer `7` between
them and `(x:UInt64)` on the trailing callback. Compare all eight ways
to write or omit the markers in three local signatures. Also check an
argument label, the trailing comma, a misplaced call with an inline
argument and a missing type in the second callback.

For a direct `init target(...)`, check that the expression retains its own
inline argument, integer and typed trailing body on both revisions.
The example has no call suffix. Compare all four marker combinations.
Check spacing before a trailing head after `)`, a `where` clause or a
comment. Keep `init target()(x)` and `unit(k,)()` adjacent even when the
second call itself supplies a callback.

Pass that initialization to `outer`. On both reads, its inline head,
integer and typed trailing head stay within the outer argument span.
The outer callback starts after the closing parenthesis. Compare both
markers independently, a label, surrounding ordinary arguments,
a nested initialization, and a following call. A missing type in either
callback must withhold the replacement.

Repeat with two extra pairs of parentheses around the initialization.
Check the nested group spans and their child before and after replacement.
Compare a grouped inline callback, an ordinary name, an operator chain,
an owner projection with a separately labeled argument and a following
call. Preserve every written pair of parentheses.

Bind and return the same doubly parenthesized initialization. On both
reads check the statement kind, both group spans, the inline argument,
the integer and the typed trailing head. There is no call suffix here.
Compare both spellings of the local contract in statement values,
including an inline callback and the two brace scopes. A missing
parameter type must give a diagnostic and no output.

Compare `visit() { {{ ... }} }` with `visit() {{{ ... }}}`. Check both
headless literals, the outer and inner brace forms, the final expression
kind and the local demand on each read. Repeat in the CLI with a following
`work()`, and compare block values in bindings, arguments and returns.
Keep the named result's outer braces and withhold output on truncation.

In `return {{ ... } -> x, {{ ... }} -> y }` check the two arrows and
labels in order on each read. The group delivered to `x` and the full
scope delivered to `y` have independent marker sites. Compare all four
spellings, an ordinary first operand, a comment after the list opener
and an initialization with a trailing callback. A missing later label
must withhold the replacement.

For `visit([{{ ... }}, [{ ... }]])` check the single call argument,
both array literal nodes without a head and each element in order.
Compare the two independent marker sites, a named return containing
an array, a final comma and an initialization element. Keep `table[...]`
and a following `[0]` separate. A missing closing bracket must withhold
the replacement even before a result label.

Compare `make Box[T](7, {{ ... }} -> y)` with
`make Box { field <- 7, {{ ... }} }`. On both reads check the integer
and label in the first list, the single ungrouped `field <- 7` span
without a field label or marker in the second, and each full scope.
Compare independent marker spellings, `=` before a comma, a final comma,
a lone field write, a semicolon and region settings. A missing closing
delimiter or constructor label must withhold the replacement.

Compare a lone `x <- {{ ... }}` in a braced initializer with
`x <- {{ ... }}; y = { ... };`. Check both field names, both written
markers, their order, the full scope and the group on both reads.
Compare empty braces, a final semicolon, a following write with or
without a semicolon and a trailing comma. A missing later initializer
must withhold the replacement.

For a conditional delivered to a named result, check the full scope
in the test and both branch spans on each read. Each span must strictly
enclose its operand. Check a plain group in the first branch and a full
scope in the second. Compare all eight combinations of local markers.
Also try a field value, gaps after the fixed opening braces, a missing
`else` and a missing last operand.

Compare a `case` statement with a `case` expression bound to a local.
Check both bare and parenthesized subjects. Verify the subject's full
scope within the parentheses and the arm's plain group independently
on each read. Compare all four marker combinations. Omitting the body
after the arrow gives `case arm body` for a statement and `case result`
for an expression. Both withhold output.

Add a direct parenthesized result before the plain group arm. Check
that the first arm retains its value and the next retains its block.
Compare all eight combinations of markers in the subject and two arms.
Keep the separator before `-1` and the semicolon on `throw;` even in
a preview. Check a conditional result after a guard, a missing close
and a missing later result.

With a guard on the first arm, check the binding, the bar and the
parenthesized test. The second arm has a written bar and no test.
Compare all sixteen marker combinations in the subject, guard,
conditional result and next arm. Preserve the name used in the
guard and result. Contrast a bare bar before the arrow with an
incomplete test ending in `&&` or a missing result.

Check both orders of `ptr_bits` and `capacity_hint` with independently
written markers in the hint and a root. With `ptr_bits` first, verify the
option span, values, arrows and labels on both reads. Check the separate
root write.
Compare omitted options, explicit empty options before roots and a
positional constructor named `region`. An unknown label or a width of
16 can still format. A missing label, arrow or root initializer
withholds output.

Give a thrown exception two occurrences of `-> capacity`. On both
reads check that `7` remains the payload argument and the full scope
with the installation remains the fresh region’s capacity. Compare
a direct throw with a thrown factory. Also format a returned factory
and a placement before braced fields. Check that an empty list, a
missing arrow and label, a wrong label or a second capacity withhold
the replacement.

On both reads check a returned factory’s positional `7` followed by
a full scope labeled `y`. In a direct throw after `from ({{ cause }})`,
check `x <-` with a full scope and `y =` with a plain group. Vary the
markers independently in the payload and explicit capacity. A missing
argument label, later field initializer or explicit cause withholds
the replacement.

Check the written `from` and the parenthesized full scope on a thrown
factory and on a rethrow with no operand. Vary the markers in a cause
and payload independently. Compare `rethrow from(7)` with the located
refusal at column 7 in `throw from(7)`. Missing causes and an unclosed
group withhold the replacement.

For `effect init @slot()`, verify that both reads retain the constructor
parentheses and an empty list. With arguments, check `7` followed by a
full scope labeled `y`. Also format a qualified symbol, a block initializer
and an ordinary installation. Keep a trailing comma and a written default
request. A doubled comma, a missing operand before the close or a missing
label withholds the replacement.

Compare the parenthesized full scope of a bare method result with
the next arm’s braced body. Verify the separator and both installations
on each read. Vary the markers independently, including in the test of
a bare conditional. Check a final bare result after `read_fee();` and a
comment. A missing separator or missing later result withholds output.

Give three parameters the same full scope as their default expression.
On both reads check that a comment separates the outer opening from
that scope in the first parameter and that its `caller` is absent.
The next two have adjacent openings. Check their `caller` records for
`return` without and with a semicolon. Also check CRLF gaps, a plain
group, a missing definition-context expression and missing caller
returns or values.

On both reads check the parenthesized destination and source around
`<-` and `=`. Verify the statement kind, marker spelling and order of
the two scopes. Vary their markers independently. Omitting the source
gives `transfer source` or `assignment source` and withholds output.

The [layout checks](../design/Parsing.md#format-an-argument-contract)
place the parameter name at columns 100 and 101 and include comments
before, inside and after the list. Read each observer with the production
parser too. The trusted seed accepted a local named `action` in the case
observer that the production parser correctly rejected.

At [79642453](https://github.com/e-wrks/cod/tree/796424532d4953e21d93c36f03142d5036e2ee97)
the focused checks passed with the [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
(`bde5ba90`). Of 118 compiler, 70 bundled and six formatter sources,
184 reparsed and formatted identically on the second pass. Ten contained
an indivisible spelling over 100 columns. The run reports their sites.
Only the focused examples independently check the resulting syntax.
The [recursive traversal](../design/Parsing.md#format-by-visiting-the-cst)
at [0d14924b](https://github.com/e-wrks/cod/tree/0d14924ba2d146983b237fa7c61ab884e865cbaf)
repeated the focused checks and 184 of 194 with the same ten refusals.
The statement walk at [08bd9077](https://github.com/e-wrks/cod/tree/08bd9077da04cb1c45882b97fb8cb87e151a3c9b)
matched those results using the same verified seed. The CLI selected
99 sources and the observer selected 106. At f9103b71 the CLI selected
99 sources and the new payload observer brought the second list to
107. Focused checks and 184 of 194 repeated with ten width refusals.
The overlong spelling in `Parser.cod` moved to line 4924.

At [26ee03ba](https://github.com/e-wrks/cod/tree/26ee03baf4e629271b604b781216bdaa4a22860f)
both rebuilt commands reached the pending preparation diagnostic on
their own inputs. The 137 sources per command included 24 pcl files
and totaled 2,441,473 bytes for `cfe` and 2,441,455 for `cod`.
In 28 damaged reads both commands located two committed gaps, an
initializer in a later rejected routine and its missing close. All 66
postfix bracket checks and 12 indexed `argv` checks also passed.

At e277ba86 the CLI and observer repeated the focused checks and
184 of 194 with the same ten width refusals. The site in `Parser.cod`
moved to line 4931. The [shared reader input](https://github.com/e-wrks/cod/tree/65d60cf8f98758f9642ae16e85cc37a3d6808dbf)
grew by 250 bytes per command. Both reached the same pending result
and repeated the 28, 66 and 12 comparisons. In eight additional
command reads, two missing fields followed by a missing positional
operand kept their order, roles and byte positions.

At [2cde9841](https://github.com/e-wrks/cod/tree/2cde9841a1d436e498c80cbd1552b1dcbedb08ce)
the operand visitor shortened `Grouping.cod` by 13 bytes. The two
commands reached pending preparation on 2,446,948 and 2,446,930
source bytes. Integrating [#1372](https://github.com/e-wrks/cod/pull/1372)
changed only `GroupCalls.cod` in the command lists. At
[e7e5fadc](https://github.com/e-wrks/cod/tree/e7e5fadc0e079be11da36340b115382a7405b037)
the 99 CLI and 109 observer inputs were unchanged from the
[observer pin](https://github.com/e-wrks/cod/tree/8da0e73851141059181551842d170ad457b53a64).
The focused checks and 184 of 194 repeated with the same ten refusals.
All 139 generated files per compiler command matched the integrated
base without the visitor change. Both commands again reached pending
preparation. The 137 sources each included 24 pcl files and totaled
2,447,619 bytes for `cfe` and 2,447,601 for `cod`. On both pins the
28 recovery, 66 postfix bracket and 12 indexed `argv` checks passed.

At [9cd33cae](https://github.com/e-wrks/cod/tree/9cd33cae07557b0d10eca90c841d924dc9f21c21)
both seed-built commands reached the pending preparation
diagnostic on their own entries. With postfix lists nested
to depths 1, 2, 3 and 5, both commands located each missing close at
the surrounding `)`, including after a comment and CRLF. The
[pricing checks](launch/commands.py) with indexed `argv` inputs kept
the expected owner and method diagnostics in both declaration orders.

At [2e2506e4](https://github.com/e-wrks/cod/tree/2e2506e4bd5669697c7e9a6f8ed0de7cacdd334a)
both seed-built compiler commands read their own entries through to the
pending preparation diagnostic. Neither produced a successor.

With the [compiler changes](https://github.com/e-wrks/cod/commit/7acb4fdd5aa77552880879316b1c74203c778a18)
both seed-built commands reached the existing preparation diagnostic
on their respective entries. In the focused [billing checks](launch/commands.py),
adding a result-bearing group before or after the ordinary sibling
made the aliased use report the unsupported header at the group.
The inline typed callback stopped at its colon and the trailing one at
the call. Selection of grouped methods and checking annotations remain open.

### Read and format a view result

Run the [focused checks](ffe/check.py). On both reads the
[CoD observer](ffe/Generics.cod) checks the arrow, mode, element
type, first binder and callable kind of the indexed declaration,
`peek` and `take`. Compare the absent body, `return input[i]` and
`return element`. Preserve exact replay, including a comment before
the type. Require byte-identical second formatting. The procedure
example in the CLI check includes the rejection path before the
read. This exercises syntax only.

At [f6932823](https://github.com/e-wrks/cod/tree/f6932823e9f947fbe36d6d1c21245d4701d0ba6e)
the 99 CLI and 109 observer inputs matched the
[observer revision](https://github.com/e-wrks/cod/tree/4a5a935141fdb2b2df9aa27a751effcf02940cbc).
Focused checks passed. Of 194 files, 184 formatted identically on
the second pass. The same ten width refusals remained, including
`Parser.cod` at 4949:47. Compared with [#1392](https://github.com/e-wrks/cod/pull/1392),
only the Parser translation changed among 139 generated files per
command. The 137 inputs per command totaled 2,469,757 bytes for
`cfe` and 2,469,739 for `cod`. Both reached pending preparation
without a successor.

In the [billing example](launch/commands.py), call `rate()` as
`amount()`. Put `export func rate(n:E) -> view E ∀[E] { return n }`
before or after the ordinary zero-input method. Repeat with `proc`.
Both commands reported `unsupported free method header` on the added
name at column 13 in either order. The ordinary method alone reached
pending preparation. This checks refusal before selection. It gives
no evidence of generic dispatch, owner inference or cleanup.

## Retained CoD examples

The examples below describe expected results from the
[earlier workload suite](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/README.md#expected-results).
Use the [archived build records](../design/LeanSeed.md) for those measurements.
At [7b2513a9](https://github.com/e-wrks/cod/tree/7b2513a97043edca08b67efe29cfe518b585492b)
the verified Haskell translator stopped at the same sites as before removal
on all 44 retained workload entry files. For example, the Unicode entry
uses `behave @print` and the positions entry receives several named results.
These standalone clients remain examples for compiler work. The runnable
comparisons above use selected sources and their own observers.

Each program prints one number per line. The [original caller](positions/README.md)
prints `1 5 2 8` from supplied line starts. The [indexed caller](indexed/README.md)
prints `1 5 2 8` and `2 1 2 8` from two byte arrays.
The [revisions caller](revisions/README.md) prints `1 5 2 8`, `2 4 2 13`
and `2 1 2 9` across two live revisions. The [Rune probe](runes/README.md)
prints `2 128640 5` for a four-byte scalar starting at offset 1. The
[predicate scan](predicates/README.md) prints `12` after matching `界🚀🚀`.
The [Unicode client](unicode/README.md) prints `7 9 15` for `总价2·税率`.
The [excerpt](lines/README.md) prints `1 5 0 4 10` for a mark at LF.
The [checkpoint](state/README.md) prints `3 2 4 4 11 1 4 8` on rejection.
The [expectations client](expectations/README.md) prints `7` for two token spellings.
The [snapshot client](snapshots/README.md) prints `1 5 3 9 4 12` for two findings.
The [registration client](registration/README.md) prints `3 20 1 2 3 11 11 8`
after saving and restoring a history. The [bundle client](bundles/README.md)
prints `0 6 144447 276658 45` for a successful parse, a failure and a restored branch.
The [run client](runs/README.md) prints `2 7 2 7` across live 32- and 64-bit regions.
The [failure client](failures/README.md) prints `4 5 7 9` at each width.
The [fixity lookup](fixities/README.md) prints `1 0 1 2 3 17 41` for
one fill, four token lookups and two precedence ranks.
The [speculative parser](checkpoint/README.md) prints `8 4 0` on
success and `4 7 7` on rejection.
The [recovery client](choice/README.md) prints `14 22 16 17` for
four saved failures with a shared retry position.
The [byte reader](bytes/README.md) prints `14 17 3 31` for the
last complete payload and two diagnostics.
The [message writer](builder/README.md) prints `18 19` for each
region width after reusing a builder.
The [renderer](render/README.md) checks 314 bytes of diagnostic
output after each run and prints 314 twice.
The [scoped output client](output/README.md) prints `13 6 1` for
the full line, a nested field and a forwarded write.
The [byte count formatter](display/README.md) prints `16 21 82`
after checking the display and diagnostic bytes of three messages.
The [length reader](stream/README.md) prints `5` and
`18446744073709551615` for a payload end and a delivered magnitude.
The [installed grammar](context/README.md) prints `9` at the
committed failure in the inner session.
The [manifest replay](manifest/README.md) prints `332 83 123 98`
after checking the four rendered messages and surviving routes.
The [operator scanner](operators/README.md) prints `13` for
the first byte of an undeclared two-byte operator.
The [leaf parser](slots/README.md) prints `3 2` for the byte
lengths of a name and a decimal literal after the parse run closes.
The [group constructor](groups/README.md) prints `7` for the
end of a parenthesized name before trailing trivia.
The [expression client](expressions/README.md) prints
`29 25 60 80` for recursive parsing and `25 60 96 26 15 66 85 122` for
[iterative parsing](expressions/README.md#build-with-reusable-drafts),
including conflict sites and a recovered argument.
The [setting reader](results/README.md) prints `5 8 2` after
returning a switch and a limit through parser choices and checking a
committed failure. The [frame reader](actions/README.md) prints
`12 12` after applying the same actions in nested parse sessions.
The [quota reader](rules/README.md) prints `5 4 4 2 0` for
two successful binds, a retry, a committed failure and a miss. The
[production syntax client](syntax/README.md) prints `76 77 78` for
the surviving return operand before and after two repairs, `62` for a grouped name
and `58 64` for the roots of two [infix trees](syntax/README.md#group-after-reading-the-declarations).
The [supplied project](worlds/README.md) prints `14 10` for the same
expression under two selected fixities. The [declaration client](declarations/README.md)
prints `478 467 478` for the source sizes before, during and after a missing field type.
The [file reader](files/README.md) links a POSIX provider and
checks presence, exact bytes and checked failures in a temporary directory.
The [file-backed compiler client](sources/README.md) reads revisions
of the checkpoint definitions and the actual compiler syntax declarations.
The [project reader](projects/README.md) follows operator selections
from disk and prints `10` after a dependency edit.
The [delivery workload](delivery/README.md) reads two damaged initializers
and checks both findings after the second diagnostic write fails.

## Check symbolic replay

Use [the packaged tools](#check-the-production-path) from the
repository root. The [rate reader](symbols/rate/__main__.cod) checks
20, 10 and 20. The [two-module client](symbols/__main__.cod) checks
that replay keeps debug enabled and preserves both updates to the
counter. Each entry calls a named procedure and exits 86 after its
assertions. Seed `bde5ba90` stopped at the rate declaration.
With the [revised seed](../translator/README.md#replay-symbolic-bindings),
run both entries and the [related comparisons](../translator/check-symbols.py)
at `-O0` and `-O2` from the repository root.

```sh
exe="$(translator/toolchain path --local-install-root)/bin/cod-seed-translator"
python3 -EB translator/check-symbols.py "$exe"
```

Each executable must exit 86 with empty output and error streams.
The [uncalled overload](../design/HaskellSeed.md#follow-an-uncalled-method-to-its-cleanup)
distinguishes a local installation guaranteed at cleanup from one
that an earlier departure can bypass.
