# Parsing and reporting damage

[Decision index](README.md) · [Production parser](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#the-production-parser) · [CoD v0.12.1 pcl](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Parser.md)

See the [source reader inventory](../compiler/Inventory.md) for grammar coverage,
ownership on failed reads, the measured dependency edit and command integration limits.

## Format one revision

[Format For Ever](../ffe/__main__.cod) needs both occurrences in
`pair( 7, # 界` followed by a newline and `7 )`. A table keyed by the text
of a literal would conflate the arguments. Reading the path again could
attach the comment to a different call. The editor supplies a fresh
`RevisionId` for each document revision. Keep that identity distinct from
a byte offset, and apply a whole-document replacement only to that same
document and revision. The [CLI](#deliver-a-formatted-document) reads once using the bundled file library.

**Whole documents only.** Apply one canonical style across the file.
For example, [wrapping a sum](#align-wrapped-sum-alternatives) can move
every alternative marker. User selections and CLI line ranges cannot
limit formatting. An IDE should offer only document formatting.
It may compute minimal text edits from
the complete result, provided they [reproduce that result exactly](CompilerState.md#update-an-editor-session).
No diff algorithm is required in ffe. On damage the CST determines which
bytes need protection. Every independently safe part of the file remains
in scope, regardless of cursor position.

The [production parser adapter](../compiler/Concrete.cod) copies the input
into the tree owner, indexes that snapshot and runs the same pcl
grammar as `collect` through `collect_sites`. The [chain visitor](../compiler/Grouping.cod)
projects the parentheses, arguments, clause, trailing callback and end
of each call suffix on the returned chains. The opening byte of a supplied
parameter list identifies its occurrence regardless of chain order.
An [initialization expression](#format-an-argument-contract) retains its
own attachments. A loop retains its own body. The same visitor
retains [postfix bracket closes](#retain-each-postfix-bracket-close)
and [missing operands](#visit-missing-operands-before-grouping).
It also collects [operand roots](#visit-selected-operand-roots) for
the argument walk before any operator grouping.

Before grammar selection the [lexical pass](../compiler/ConcreteLexical.cod)
builds a sequence in source order. [Grammar lookahead still scans the bytes](#use-piece-as-the-written-leaf).
The [written sites](#retain-the-written-bytes-first)
survive parser retries and damage. On complete and placement-only reads,
layout takes tokens and comments from this sequence. Delimiter groups
include their closing tokens.
Each occurrence keeps its half-open site and the preceding gap, including
the gap at byte zero. The root retains the remainder through EOF.
An intact comment leaves all trailing CR bytes before LF or EOF in the following
gap. Keeping one on the comment at EOF would make it part of CRLF after
formatting, then lose it on the second pass. An interior CR stays in the
comment. Exact reconstruction keeps both kinds.
`reconstruct` emits those spans in tree order. The [layout operation](../ffe/Format.cod)
receives just the tree. It obtains spellings and locations through tree
operations. The parse run can retire before either operation. The
[command and in-memory formatter](#format-safe-parts-of-a-damaged-revision)
can format around multiple missing initializers, assignment sources
and transfer sources. Bounded module statements and statements in
[separate or nested groups](#observe-a-missing-initializer-inside-a-routine)
share [one recursive traversal](#format-by-visiting-the-cst). The
[transitional reader](#derive-protection-from-committed-syntax)
uses the committed statement lists for these copies. An unaccounted
recovery can still veto the whole layout. The next step is to
[reach each damaged child through its owner](#keep-damage-on-its-grammatical-owner)
during the ordinary traversal.

Follow CoD v0.13.1 [byte positions](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#byte-positions-in-a-revision),
[adjacent opening braces](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#adjacent-opening-braces)
and [comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#comma-separated-lists).
The [style guide](https://github.com/e-wrks/cod-lang/blob/ccb1f464e9e271283ae940a006bd995ffd66850d/docs/IdiomaticsGuideline.md#canonical-code-style)
sets the 100-column limit. For now each Unicode scalar counts as one column,
including a tab inside preserved text. Count CR inside a multiline literal
and reset at LF. A spelling that cannot fit gives a located failure before
stdout. Preserve required separators, comment order, sign adjacency and
the distinction between `{ {{` and `{{{`.

The target is [one lossless concrete syntax tree (CST) per file revision](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#from-concrete-syntax-to-cod-ir)
in its own region. Preserve written occurrences, gaps, damaged text, missing
sites, diagnostics and quoted blocks. Share this grammar result with the
formatter, editor and [CoD IR construction](CoDIR.md#resolve-each-relationship-in-its-world).
Keep source bytes behind the tree interface. [Editor display](CompilerState.md#display-the-source-modules-answer)
may enrich nodes without changing what was written.

Today the adapter uses the caller's owner and retains the located unit and
ungrouped chains. Move consumers to typed views as real callers need them.
Retire the separate production abstract syntax tree (AST) as its last uses
move. Avoid parallel grammar reads to maintain both trees. Neither compiler
entry depends on the formatter. The migration leaves the Haskell seed
translator's representation alone and can proceed alongside
[independent self-hosting](Bootstrap.md#what-each-build-establishes).
The [first workload](../workloads/README.md#format-a-file) does not establish
complete recovery trees, canonical layout or IDE integration.

### Deliver a formatted document

**Adopted contract.** An editor needs to format an unsaved buffer and
decide whether it can replace that exact revision. `ffe FILE` reads one
file. `ffe -` borrows standard input and reads through EOF, including
from a pipe of unknown size. A short positive read can be followed by
more input. Preserve bytes across chunk boundaries, including split
UTF-8, CRLF and malformed spellings.
Keep the [input owner](Native.md#file-pipe-or-table-export) alive through
acquisition. Give either complete input to the same concrete reader.
A read error after a prefix leaves no document to format.

Write only the complete, applicable whole-document result to stdout.
Send lexical and syntax diagnostics for the input revision to stderr.
Return 0 when both deliveries succeed. Unchanged
output counts as success, including an empty document. A lexical or
syntax finding alone cannot veto a safe replacement. The read can
remain `Damaged` and compilation can still fail. A preview qualifies
only if the whole result is safe to apply. If no safe result exists,
report failure with a nonzero exit and no source output.

For the [unfinished initializer](#format-safe-parts-of-a-damaged-revision)
between two routines, format both routines and copy the statement,
comment and surrounding gaps exactly. The missing expression remains
at the semicolon. Report its **input** position on stderr even if the
prefix changes length. A fresh read of stdout locates the same role
in the new revision. The applying editor must still check its revision
before replacing the buffer.

Prepare the full layout before writing source. Send input diagnostics
first so a failed diagnostic write can prevent output. An I/O failure
on input, stdout or stderr takes status 74. This includes a missing
input file and a positive short write. A failed write can leave a prefix.
Never replay it. Callers must discard output on failure. Keep these
delivery rules in the CLI
and [bundled I/O](../bundled/os/file/StandardWrite.h). CoD v0.13.1
[standard exceptions](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/BuiltinModules.md#standard-exceptions-and-output)
define the checked `IOException` used at that boundary.

**Delivery today.** The [command](../ffe/__main__.cod) passes bytes from a regular file
or the complete result of [`read_stdin`](../bundled/os/file/StandardInput.cod)
to the same `document` operation. A lone `-` selects stdin. Use `./-` to
open a file of that name. The [stream reader](Native.md#file-pipe-or-table-export)
needs neither a size nor a seek.

The command uses
`protected_layout(read)` on damage. Only a complete `ProtectedOutput`
can reach stdout on this path. A width refusal reports the original
occurrence alongside the input findings. No layout means no replacement.
The [placement-only preview](#keep-case-boundaries) preserves the
misplaced statement, its role and the surrounding syntax, so the
command can deliver it as a replacement too. A mixed failure withholds it.

Finish the diagnostic write before sending either result. A missing
requested file, an input exception or a failed write takes status 74.
See the [command checks](../workloads/README.md#format-a-file).
Defer `--check` and any corresponding status convention until a CI caller
needs it. Neither compiler entry depends on this work.

### Format a written generic declaration

In `func f(x:T) -> Box[T] forall [T]`, the first brackets apply a type.
Only the second list declares a binder. A call such as
`forward(s) where [UInt64 -> R]` supplies an argument by label.
Keep all three roles distinct under CoD v0.13.1
[generic clause introducers](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#generic-clause-introducers)
and the [formatting guide](https://github.com/e-wrks/cod-lang/blob/ee18d3ea607fcd45dab97030d303745f59c813bc/docs/IdiomaticsGuideline.md#formatting-generic-clauses).

After a successful syntax read, the [concrete reader](../compiler/Concrete.cod)
uses the [grammar's quantifier predicate](../compiler/grammar/heads/Heads.cod)
on token occurrences. The word `forall` is reserved and `∀` is a dedicated
marker. A misplaced introducer on a call already has a syntax diagnostic.
A comment before a marker shares the scanner's lookahead token, so exclude
comments from this test. The lexer keeps `@forall` and quoted strings whole.

Reconstruction retains the original spelling. [Layout](../ffe/Format.cod)
counts and writes one `∀` with a space before it on the same line.
Reserve two columns for `∀[` together. An intervening comment stays between
the two tokens. Never infer a declaration from a bracket group.

### Format an argument contract

In `∃[arg P, A -> P] action k:[P -> B] in G`, P belongs to this
parameter alone. A nested `here` input can bind its own P. Preserve
the demand from A to P, the action's result B and a call such as
`f(k) where [UInt64 -> A]` under CoD v0.13.1
[view and argument contract binders](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#view-and-argument-contract-binders)
and the [formatter guidance](https://github.com/e-wrks/cod-lang/blob/ee18d3ea607fcd45dab97030d303745f59c813bc/docs/IdiomaticsGuideline.md#formatting-an-argument-contract).

The [parameter rule](../compiler/grammar/signatures/Parameters.cod) records
an omitted marker as an empty `ArgumentDemand.quantifier` at the opening
bracket. The [concrete reader](../compiler/ConcreteContracts.cod) joins
these sites by revision offset after syntax succeeds. Only that empty
site calls for insertion. Preserve a written marker and any intervening
comment. Exact reconstruction retains even the absence of the marker.
An indexed read, a plain action signature and a result bound supply no
such site.

[Layout](../ffe/Contracts.cod) measures the canonical prefix through the
parameter name before choosing a break. Count one marker for either
spelling. When the group fits on a fresh line, wrap before it. Comments
retain their line boundaries. If the group exceeds a whole line, keep
`∃[` together and allow breaks within the list.

The projection visits routine inputs, grouped constructor inputs and
knowhow operations. It descends through `here` inputs and follows local
methods on module and ordinary body statement lists, including explicit
group and alternative blocks. For each [committed case list](#keep-case-boundaries),
send every present arm body to the same statement walk. Each nested
list supplies its own site, even when two arms bind the same spelling.

For a [transfer](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Transfer.md#selecting-the-operation)
or [reference assignment](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#reference-assignment-and-swap),
follow `Statement.transfer.destination` and `Statement.value` separately.
In `({{ ...; dst }}) <- ({{ ...; src }})` the two full scopes can contain
identical local installations. Keep both occurrences and the written
marker between them, including `=` for assignment. Checking determines
whether the destination is admissible. An indexed destination such as
`table[{{ ...; 1 }}]` remains an ungrouped chain. Its [postfix
list](#keep-the-arguments-with-their-brackets) supplies the block
for contract marking.

For a [parameter default](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#argument-binding-and-defaults),
follow `Parameter.default_value` to `FormalDefault.value`. In
`a:T { {{ ...; 7 }} }`, the outer braces enclose a definition-context
expression. The value itself opens a full scope. A comment or newline
between the first and second opening braces also keeps them separate.

In `a:T {{ return {{ ...; 7 }}; }}`, the [adjacent openings](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#adjacent-opening-braces)
select the caller context. Keep the explicit `return` and its optional
semicolon. The reader records them on `FormalDefault.caller`. The same
inner expression can occur in either context. Visit its written
installations without resolving names or choosing a default at a call.

For [direct initialization of a bits symbol](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#direct-initialization-of-a-bits-symbol),
follow `InstallationSite.inputs.first` in written order. In
`effect init @slot(7, {{ ...; 9 }} -> y)` the second argument supplies
a full scope. Its label follows the closing braces. Empty parentheses
retain an input site with no entries. A written `-> y` alone
[requests a default](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#argument-binding-and-defaults).
The executable initializer in `effect init @slot { ... }` uses
`Statement.group`. A local method keeps its parameters on
`InstallationSite.signature`.

For [result-bearing methods](#preserve-the-method-boundary), follow
`Routine.arms` in source order. Visit each `BracedMethod` block as a
statement list and each `BareMethod.value` as an expression. In
`(0:T) => ({{ ...; 7 }}); (x:T) => { ...; x }` the first arm has a
parenthesized full scope. The second has a braced method body. Each
can have its own installation with the same parameter spelling. The
expression walk also reaches the test of a bare conditional.

Keep the semicolon after `read_fee()` before a following typed arm.
A final bare result may end at the list’s closing brace. Leave a
postfix or arithmetic chain to grouping. Constructor inputs and
bodies retain their own `Routine.methods` path.

Follow `Statement.handlers` independently of the protected block. Visit each
`CatchClause.body` in order and the optional finalizer even when there is
no catch. Preserve the [deferred registration](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#deferred-registration-and-execution)
as written. In `defer catch (e) { ... }` there is no protected group.
Adding `{}` would register a delayed block with its own handlers and change which
failures the catch sees. A deferred call supplies no handler list.

Visit [projected calls](#format-one-revision) after the syntax check.
Damaged reads retain call sites too, so collecting a call alone cannot
authorize layout. Each nested call supplies its own site. A call inside
a misplaced statement still lies within the bytes copied verbatim for
the preview.

In `visit((y) => {{ ... }}, 7, (z) => {{ ... }}) (x) => {{ ... }}`,
the [argument list](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#argument-binding-and-defaults)
retains the two inline literals with the integer between them. Walk
`CallSite.arguments` in order. A `Callback` value supplies an inline body
here. Visit its own literal's statement list, then keep
walking past ordinary arguments. The separate `CallSite.trailing` supplies
the third body. A nonempty `Expression.literal` alone would also pick up
initializations and block values.

Preserve the difference between `visit() { {{ ... }}; work() }` and
`visit() {{{ ... }; work() }}`. Only the second callback itself opens a
full scope. CoD v0.13.1 [effect installations in here callbacks](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#effect-installations-in-here-callbacks)
rejects a direct installation in a single-brace `here` body. Formatting
a syntactically intact signature there leaves that check to the compiler.
Never insert a scope to make the installation legal.

In `init target(() => {{ ... }}, 7) (x) => {{ ... }}` the
[reader](../compiler/Parser.cod) stores both callbacks on the
[initialization expression](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#recognizing-an-in-place-construction)
itself. For an `Initialization`, pass its arguments and trailing literal to the
[same walk](../compiler/ConcreteContracts.cod) as a call suffix.
This keeps the initialization out of the call list.
Only the trailing head marks its opening parenthesis as `SuppliedHead`
in the shared index. It needs a space after `)` or a `where` clause on
the same line. A following call in `init target()(x)` stays adjacent.

In `outer(init target() (x) => {{ ... }}) (y) => {{ ... }}`, the head
`(x)` belongs to the initialization inside the argument list. The head
`(y)` belongs to the outer call. Finish the inner argument list and its
trailing body before continuing with the next outer argument. A direct
`Callback` argument has its own body but supplies no trailing head.

From either `Statement.value` or `Argument.value`, follow `Group.child`
through each written pair of
[parentheses](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#user-defined-infix-fixity).
Keep the groups in the tree. In `wrap(((init t() (x) => {{ ... }})))`,
the initialization still owns `(x)` and both inner groups stay inside the
outer argument list. Only a Group supplies this path. For
example, in `wrap(((cb -> state)) -> arena)` the owner projection and
the outer label have distinct roles. Stop at names, owner projections
and ungrouped chains.

In `val op <- ((init t() (x) => {{ ... }}))` and
`return ((init t() (x) => {{ ... }}))` both groups enclose the
initialization. Keep the space before `(x)` and format argument contracts
inside its body. A callback literal in place of the initialization also
retains its own body.

Appending `()` or `+ b` to the grouped value puts an `Ungrouped` chain
at the root. Visit the group through its [operand slot](#visit-selected-operand-roots)
to retain the space before `(x)` and the local contract. The call
suffix has its own site. Grouping belongs to the defining vocabulary.

The final block in `visit() { {{ ... }} }` supplies an `Immediate`
expression inside a group. In `visit() {{{ ... }}}` it supplies a
`BlockValue` inside a full scope. The [reader](../compiler/Parser.cod)
stores each expression's own statements on a headless literal. Visit
them at either value site and preserve the
[adjacent opening braces](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#adjacent-opening-braces).
Adding `; work()` after the inner block makes it a scoped statement
instead. Its statements are then reached through `Statement.group`.

In `return {{ ... }}` the full scope supplies the return value.
Use `return ({ ... })` for a plain group. In
`return {{ ... } -> x }` the first brace opens a
[named result list](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#lexical-record-results).
Follow `NamedReturn.arguments` in written order. Each operand keeps
its own arrow and label. In `return { a -> x, {{ ... }} -> y }` the
second operand supplies a full scope. Keep a comment between the
list opener and the first operand. The list has no trailing callback.
A missing later label damages the read and withholds the whole replacement.

For an [array literal](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#choosing-the-subject)
such as `[7, {{ ... }}]`, the [reader](../compiler/Grouping.cod) supplies
`ArrayLiteral.arguments` with no preceding head. Follow the same operand
list walk, including nested arrays. In `visit([{{ ... }}, [{ ... }]])`
the call has one argument, the outer array has two elements, and the
inner array has one. The first block opens a full scope. The plain
group in the inner array [shares its surrounding scope](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#forwarded-lexical-placement).

In `table[...]` the brackets have a head. Keep the [closing site](#retain-each-postfix-bracket-close)
on its postfix step, including a trailing `[0]` on an array literal.
In `[{{ ... }}][0]` the array is the leading operand. Its nested
installation gets a marker. In `table[{{ ... }}]` the postfix
list supplies the block to the same argument traversal.

For [construction](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#nominal-declarations-and-construction),
visit `Positional.arguments` in `make Box({{ ... }}, 7)` and
`PositionalInit.arguments` in `make Box { {{ ... }}, 7 }`. Keep the
constructor's argument labels and the initializer's braces. Type
arguments and [region settings](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#region-construction-options)
have their own lists.

Check the [comma](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#comma-separated-lists)
in `make Box { field <- 7, {{ ... }} }`. In the [reader](../compiler/Parser.cod),
`initializer_source` puts the name and marker back into the first
operand's chain through [`prepend_write`](../compiler/Grouping.cod).
The same applies to `=`. The first argument has no separate field
label or marker. Leave its `Ungrouped` expression intact and visit
the second operand. A lone named write before the close instead gives
`Construction`. A semicolon or successive writes give `FieldWrites`.

For `Construction` and `FieldWrites`, follow each argument's value and
keep the field name in `label` and the written `<-` or `=` in `marker`.
An empty initializer has no such arguments. A lone write in
`make Box { x <- {{ ... }} }` retains both sites even though selection
can still affect its interpretation. In `make Box { x <- {{ ... }}; y = { ... }; }`
both block literals are headless. Keep the full scope for `x` and the
plain group for `y`. Each nested installation keeps its own argument
contract. Preserve each semicolon and leave adjacent writes without
a separator when written that way.

In `make Box { x <- {{ ... }}, 7 }` the block is inside the first
ungrouped argument described above. The restored operator step
holds the block as its operand. Visit the block there once.

In `make region(32 -> ptr_bits, {{ ...; 64 }} -> capacity_hint) { x <- 7 }`,
visit `Expression.options.entries` in written order before the roots in
`Expression.arguments`. Keep each arrow and label with its value. The
reader starts a nonempty option list when the first written value has
a label. A later label on its own leaves a positional constructor for
a type named `region`. Preserve the explicit empty options in
`make region() {}`, the omitted list in `make region {}` and the
positional constructor in `make region()`.

Formatting establishes syntax only. Under the [region construction rules](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#region-construction-options),
unknown or repeated labels are invalid. A width other than 32 or 64
fails before later options, acquisition or root initialization.

For [exception construction](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#exception-construction-and-propagation),
compare `throw E(7 -> capacity) in region (bytes -> capacity)` with
`throw make exception E(7 -> capacity) in region (bytes -> capacity)`.
The direct throw keeps its `FreshRegion` on `Statement.fresh`. The factory
keeps it on `Expression.made.fresh` whether thrown or returned. Follow
`FreshRegion.options.entries` to format a local installation in `bytes`.
The first `capacity` labels a payload argument in both examples.

For both factories and direct throws, follow the payload in
`Expression.arguments`. With `PositionalException` the arguments precede
the placement. Keep the order and label in `E(7, {{ ... }} -> y)`.
With `ExceptionConstruction` the fields follow the placement. In
`throw E from ({{ cause }}) { x <- {{ ... }}; y = { ... }; }`, the
parenthesized block supplies the cause. The payload retains both
field names, the two write markers and the semicolons. Keep the full
scope for `x` and the plain group for `y`.

For a factory, omitted placement uses the image default capacity.
An explicit `from cause` selects the cause’s owner. Follow the written
`CauseClause.value` on `Expression.made.cause` for a factory and on
`Statement.cause` for a direct throw or rethrow. Visit the statement’s
clause independently of its operand. In `rethrow from ({{ ...; e }})`
the statement has no operand and the cause retains a parenthesized
full scope. A bare `rethrow` has no written cause to visit.

At the start of a direct throw operand the [reader](../compiler/Parser.cod)
expects a name. In `throw from(7)`, `from` is a
[reserved word](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#reserved-words)
and the read fails there. In `rethrow from(7)` the keyword introduces
the grouped cause. Formatting these forms makes no decision about
the type of a cause or the availability of an enclosing catch.

In a conditional expression, follow the test in `Conditional.child`
and both operands in `Alternatives`. Format all three written expressions
without evaluating the test. Each branch has a
[fixed outer delimiter](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#adjacent-opening-braces).
In `if (p) {{ ... }} else {{{ ... }}}` the first branch contains a plain
group and the second contains a full scope. The first opening brace of
each branch belongs to the conditional. The remaining openings determine
the operand's form. A test or branch can itself be an ungrouped chain.
Leave its operands to the chain visitor and continue with the other expressions.

Follow a [case subject](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#choosing-the-subject)
in `Statement.value` for a statement and `CaseValue.child` for an
expression. In `val a <- case ({{ ... }}) of { _ -> { ... } }` the
parentheses enclose the subject's full scope. The plain group after
the arrow belongs to the arm. Keep the [committed case walk](../compiler/ConcreteCases.cod)
responsible for the arm body. A missing result anywhere in the list
withholds the replacement.

On each committed [arm](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#matching-and-control),
`_ -> ({{ ... }})` supplies a parenthesized expression in `CaseArm.value`.
Visit that expression through the same value walk as the subject.
In `_ -> {{ ... }}`, follow the statements of `CaseArm.body`.
A nested case supplies its own committed list. Leave separator decisions
with the existing checks for a following negative head and a
`ThrowingFallback` with its own semicolon.

In `val x | ready(x) -> if (x) { 7 } else { 8 }`, the matching arm
introduces `x` for both the guard and the result. The conditional test
is part of the result. Visit the guard through `CaseGuard.test` on the
same committed arm. The formatter preserves these occurrences and leaves
binding checks to the compiler.

Distinguish an absent guard from a [bare bar](../workloads/projects/README.md#distinguish-bare-bars-from-incomplete-guards-and-results).
The reader keeps the bar in `_ | -> throw;` with no test to visit.
Keep both the bar and the fallback's semicolon. In
`val x | ready(x) && -> x` the guard has started and lacks an operand.
That damaged read withholds the replacement.

A list can close before a later syntax error. The [concrete reader](../compiler/Concrete.cod)
checks for success at exact EOF with at most placement findings before
indexing the arms and again before constructing occurrences. A case inside
a misplaced `audit(...);` can have its own site. The preview copies the
whole statement unchanged while formatting a sibling arm's local method.

Two current reader limits precede formatting. [Cap input checks](../compiler/formation/contracts/Inputs.cod)
require plain named inputs, rejecting action parameters and nested
`here` parameters. The [operation owner set](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#owner-set-parameters)
precedes the callable. Both `[owner set S] proc parse() -> void {}` and
its `∃` spelling still fail the production read.

### Keep case boundaries

Follow CoD v0.13.1 [matching and control](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#matching-and-control)
and the [case separator guide](https://github.com/e-wrks/cod-lang/blob/ee18d3ea607fcd45dab97030d303745f59c813bc/docs/IdiomaticsGuideline.md#formatting-case-arm-separators).
In `audit(); true ->` the first semicolon ends the misplaced statement,
even across a comment or line break. In `audit(); ; true ->` the second
one selects prefixed arms. A search for the nearest semicolon would give
the wrong answer for the first input.

The [parser](../compiler/Parser.cod) adds each closed list to its private
draft with both brace sites. Commit that head alongside the chains and
placement findings of a statement, routine or knowhow declaration. A
factory probe owns an independent draft. A routine that fails before
publication leaves the previous head intact. Both readers run
`read_declarations` once, with the first look inside pcl's `item`.
Keep the token and pending record in the calling activation for the
[compiler supplier](../compiler/Values.cod). Only the concrete reader
walks the finished sites.

The [occurrence index](../compiler/ConcreteCases.cod) joins sites by
revision offset. It interleaves the two ordered lists of arms and misplaced
statements without changing their links. The first direct arm chooses
the style for this list. Its [layout](../ffe/Cases.cod) gives each arm
its own line. In plain style a bare result before a short negative head
keeps a trailing semicolon. A braced result needs none. In prefixed style
the next arm's leading semicolon supplies that boundary. A fallback
`throw;` keeps its own terminator.

A [misplaced statement](https://github.com/e-wrks/cod-lang/blob/ee18d3ea607fcd45dab97030d303745f59c813bc/design/DomainLanguageDesign.md#before-the-first-case-arm)
still has ordinary occurrences for reconstruction. For layout the CST
offers its whole spelling through the first written terminator and the
next occurrence outside that span. Keep a written separator before this
statement. Removing it in `lo ..; audit()` supplies a range stop and loses
a finding. The preview conservatively keeps both semicolons in
`A -> {}; audit(); B -> 2` and `A -> 1; log(  );` even where the first
one could be omitted. When an unterminated `audit()` precedes a new prefix, append
a terminator outside the preserved span before any trailing line comment.
Otherwise the next read takes the prefix as part of the statement.

Placement alone yields `MisplacedItems` and a revision-bound `Preview`.
The strict `parse_concrete` still returns null. A separate placement diagnostic
preserves the grammar's terminal failure, and any syntax damage withholds
the preview too. See the [command outcomes](../workloads/README.md#format-a-file).

### Align wrapped sum alternatives

In `data Maybe[(val | ref | ptr) T] = Nothing {} | Just { value:T }`,
only the last bar introduces another alternative. The [concrete reader](../compiler/Concrete.cod)
walks committed type declarations and their variants alongside the root
occurrences. Binder and payload contents belong to child lists. A comment
stays at its own site even between a marker and the name.

The [sum layout](../ffe/Sums.cod) measures canonical gaps and payloads
through the final close and any following semicolon. A decision made at
the first bar alone would strand `=` on the head when a late payload wraps.
Keep a single line if it fits and there are no internal line breaks.
Otherwise start the alternatives with aligned `=` and `|` as in the
[Shipment example](https://github.com/e-wrks/cod-lang/blob/ee18d3ea607fcd45dab97030d303745f59c813bc/docs/IdiomaticCoD.md#model-the-states-your-program-can-observe).
The usual margin is two spaces. A name over 96 columns takes the whole
group to the left margin. Above 98 columns put all names on their own
lines so even a 100-column name fits. Preserve each spelling and the
[original revision](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#byte-positions-in-a-revision)
independently of these layout decisions.

### Preserve the method boundary

Apply the CoD v0.13.1 [method arm boundaries](https://github.com/e-wrks/cod-lang/blob/v0.13.1/design/SymbolicDynamicScope.md#method-arm-boundaries)
and [trailing body rule](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#argument-binding-and-defaults).
In the [guide's two examples](https://github.com/e-wrks/cod-lang/blob/ccb1f464e9e271283ae940a006bd995ffd66850d/docs/IdiomaticsGuideline.md#canonical-code-style),
the same typed head starts either a second method or a callback. Counting
braces alone loses which call owns the callback.

The [declaration rule](../compiler/Parser.cod) keeps an ordinary explicit
result followed by `of` in [Routine.arms](../compiler/Syntax.cod).
Keep `Routine.methods` for the existing constructor without a result arrow.
Save the keyword and both group delimiters. Each arm retains its input list,
patterns, arrow, body and optional semicolon. The round list uses the shared
reader and each written colon uses the existing type rule. This slice reads
names, wildcards and [integer patterns](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#numeric-inference-and-text-literals).
Publish the list with its routine only after the close.

Read a braced method through its matching close. For a bare result, require
a semicolon before another arm. At that expression's own depth reject a
parameterized trailing callback, even with a later semicolon. A nested
argument has its own boundary, so the callback inside
`finish(apply(n) (v) => { v })` belongs to `apply`. For a typed callback
head the closing parenthesis must lead to an arrow. Otherwise `(x:UInt64)`
can still be an ordinary expression. Keep the callback's block form for
[its control destinations](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).

[read_concrete](../compiler/Concrete.cod) delivers a complete tree or a
partial result from the same read. Both keep the revision, owned snapshot,
committed unit and projected calls. A missing type in `(x:)` has a colon
and an empty site before `)`. With no colon there is no annotation.
The caller's diagnostic builder outlives the parse session. Today the
reader builds delimiter lists only for intact syntax, including the
two sides of a [protected statement](#format-safe-parts-of-a-damaged-revision).
[Byte replay](#retain-the-written-bytes-first) also works on truncated
or malformed input. A damaged read needs [syntax highlighting](#highlight-a-damaged-revision)
even when there is no safe layout.

[Formation](../compiler/formation/Methods.cod) retains the unsupported
member in its family. Dropping it could select an ordinary sibling at a
use. Until checking supports annotated callbacks, [entry resolution](../compiler/Entry.cod)
stops before installing an annotated local and [group checking](../compiler/checking/Sequence.cod)
withholds its slot. See the [focused comparisons](../workloads/README.md#format-a-file).

## Keep one lossless tree through damage

**Target.** Build [one production CST](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#keep-damage-in-the-shared-tree)
for every acquired revision, including
an unfinished edit, a rejected declaration or malformed bytes. Lexical
coverage belongs to the revision. Grammar nodes describe what the
reader recognized, where it expected more and what it rejected.
Finishing the tree, succeeding at a parse, publishing a definition and
producing useful formatting are separate outcomes.

**Current boundary.** [read_concrete](../compiler/Concrete.cod) retains
the same lexical view on `Complete`, `MisplacedItems` and `Damaged`.
`PartialTree` still carries the damaged unit, projected calls and snapshot.
Only a [confirmed boundary](#format-safe-parts-of-a-damaged-revision)
lets layout run `sequence` on the intact parts of a damaged revision.
Running it across arbitrary damage would assume matching closers and
decodable spellings. The CLI [withholds output without a safe layout](../workloads/README.md#format-a-file).

### Read one tree in source order and by grammatical role

The [production roadmap](https://github.com/e-wrks/cod-lang/blob/8bf4c78d8e967d9f6f887bb117bd30e1ddf4bc10/design/ProductionCompilerRoadmap.md#one-tree-with-two-ways-to-read-it)
sets four invariants for the shared tree.

1. Each acquired source revision has one authoritative lossless CST in
   its own region, including empty, incomplete and damaged revisions.
2. Source-order containment reaches every child recursively. Visit each
   written occurrence exactly once, including separators, comments and
   rejected text. Retain every gap and the trailing bytes for exact replay.
   Include missing children in their grammatical positions without giving
   them bytes.
3. Typed access reaches the same nodes. Several roles can refer to one
   occurrence. Follow containment for traversal. Following every role
   as another child would duplicate text.
4. Formatting, editor services and analysis preserve the committed
   structure. Keep the original parentheses and operator chains.
   [Group for CoD IR](#group-with-the-selected-vocabulary) using the
   defining vocabulary before overload selection. Only the
   [source module](CompilerState.md#display-the-source-modules-answer)
   supplies display facts. Those facts cannot select operations.

In `case n of { 0 -> {} ; 1 -> {} }`, [read_arm](../compiler/Parser.cod)
gives the single semicolon two roles. The first arm's `terminator`
and the next arm's `prefix` refer to the same site. With `; ;` they
refer to separate sites. Exact replay visits one semicolon in the
first input and two in the second. [Canonical layout](#keep-case-boundaries)
can omit an optional separator without changing the input tree.
Conversely the [two missing closes](#retain-each-postfix-bracket-close)
in `f(x[y[界)` have distinct owners at the same byte offset. A shared
position proves neither shared identity nor a shared grammatical role.

**Current representation.** [Unit](../compiler/Syntax.cod) carries
grammatical lists and typed links. The [concrete adapter](../compiler/Concrete.cod)
keeps lexical pieces and builds a temporary `Occurrence` delimiter view
for eligible layouts. Each layout item borrows its written piece. The
two arm roles already share a `ByteSpan` in the one-semicolon example,
but that grammatical span still lives separately from the piece. [Replay](../workloads/README.md#format-a-file)
and agreement on byte offsets alone cannot establish a unified tree.

**Migration.** Let the grammar construct the contained children and
retain direct typed access as each caller moves. Converge the unit
and delimiter views on those same children. Remove redundant projection
walks, duplicated structure and the separate damaged representation
as their last callers move. Physical layout and useful derived indexes
remain open. Neither a parallel grammar nor a new bootstrap prerequisite
is needed. The seed translator keeps its own representation.

### Use Piece as the written leaf

**Target.** Follow the [production roadmap](https://github.com/e-wrks/cod-lang/blob/ad84eea9716f39de8cb73d84e59c09854d3f78fe/design/ProductionCompilerRoadmap.md#use-each-piece-as-a-written-leaf).
For each acquired revision the lexer builds one complete sequence of
[pieces](../compiler/ConcreteLexical.cod) through EOF.
Each token, comment, whitespace run and damaged spelling is itself a
written leaf of the [shared tree](#read-one-tree-in-source-order-and-by-grammatical-role).
The parser attaches those same leaves to grammatical parents. Lookahead,
retry, recovery, ffe and editor services reuse them. Reading a spelling
for comparison, decoding, diagnostics or replay remains legitimate.
None of these clients should have to rediscover lexical boundaries.

Lexical order and grammatical sibling order answer different questions.
After a comma, the next piece might be whitespace. The grammar can
look through trivia to a closer while the tree still contains every
intervening piece. The same semicolon can have two grammatical roles.
A [missing close](#retain-each-postfix-bracket-close) belongs to its
parent as a distinct zero-width child and has no written piece. Keep
rejected pieces in place even when a speculative parent disappears.
Choose links, indexes and storage as callers need them.

**Where the work repeats today.** On the [concrete read](../compiler/Concrete.cod),
`lexical_pieces` calls `Lexer.scan`, splits the skipped prefix into
comments and whitespace, and repeats `skip` on malformed input.
[TokenReader.look](../compiler/TokenReader.cod) scans the bytes again
during parsing. [Parser](../compiler/Parser.cod) also calls `scan`
directly for lookahead. The compiler commands call `collect` without
the concrete adapter's lexical sequence.

**What layout shares.** For eligible reads, `next_item` skips only
whitespace. Each temporary `Occurrence` borrows that exact token or
comment through `piece`. Its site and kind supply spelling, spacing
and width diagnostics. Scratch for spelling predicates expires after
the read. A layout item's `next` skips descendants. The lexical
`Piece.next` includes every intervening leaf, including whitespace
through EOF. [Replay](#retain-the-written-bytes-first) still works
when there is no layout.

In `case x of { audit( 7 ); ; true -> { work() } }`, the first
piece of the misplaced statement spells just `audit`. Its preserved
extent runs through the first semicolon. The remaining pieces still
belong to the revision, including the second separator. For an
unfinished binding, match the protected statement's leading and
following pieces by identity. Check the gap, terminator and
enclosing delimiters before publishing the resume link. Neither copy
changes the span of its first piece.

**Cursor obligations.** Retain CoD v0.13.1 [byte positions](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#byte-positions-in-a-revision)
and [backtracking at choice](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#backtracking-at-choice).
Building the sequence does not move a parse session. Keep the first
[look inside the item](GrammarRules.md#enter-the-grammar-once) so a comment alone still consumes
input. Today a cached piece cannot replace the session's byte cursor.
In the [indexed reader](#index-the-input-in-its-own-domain) the cursor
is an input index. Preserve marks, failure sites and recovery positions
through that change.

* In `using "M" { x, # 界` followed by CRLF and ` y, # }` followed
  by LF and ` }`, the wildcard alternative fails at byte 12.
  [Selection](../compiler/grammar/Selections.cod) retries the explicit
  list there. After each comma [pcl](../bundled/pcl/Parsing.cod)
  advances to byte 14 or 25. [Reader.commas](../compiler/grammar/reader/Reader.cod)
  must refresh from that position **before** the closer test. The next
  significant sites are `y` at 23 and the actual `}` at 31. Byte 28 is
  inside a comment. Testing the stale comma would ask for a third
  selector despite a legal [trailing comma](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#comma-separated-lists).
* On retry or synchronization, derive the current piece from the
  restored or recovery position. Preserve the [selected branch's
  publication](CompilerState.md#retain-damage-without-publishing-it).
  A damaged request can leave the next declaration readable without
  contributing any binding. In `factory_continues`, the private
  `probe_factory` can inspect a whole exception construction. Share the
  pieces while keeping its cursor, draft and failure state independent
  of the live request. Retiring the probe cannot retire those leaves.
  The Boolean answers a lookahead question. It does not establish
  that the complete source parses.
* A malformed comment or quote can put the reported byte inside a
  single piece. Keep its full extent and the [bad byte](#retain-the-written-bytes-first)
  separately. Resuming from that position must respect the opaque
  suffix. A hash or brace inside it cannot open a comment or end a
  group.

**Migration.** Have the lexer emit the trivia and full spelling bounds
as it recognizes them. Replace rescans with [pcl token input](#read-tokens-with-one-session-cursor),
including direct lookahead. Keep
typed links to the same leaves as containment and retire the remaining
delimiter projection as grammatical parents take over. Compare [reader
positions and leaf identity](../workloads/README.md#format-a-file)
before retiring each adapter. This work introduces no prerequisite
for independent self-hosting and leaves the seed translator's own
syntax representation alone.

### Read tokens with one session cursor

**Target.** Give pcl [native token stream support](https://github.com/e-wrks/cod-lang/blob/main/design/ParserCombinatorLibSupport.md#one-input-cursor-per-session).
Keep the stream facility general. The [production grammar](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#parse-the-piece-sequence-through-pcl)
supplies the revision's immutable [Piece sequence](#use-piece-as-the-written-leaf).
Each session owns one authoritative logical input position. Consuming
input, looking ahead, restoring a choice and starting recovery must all
observe the stream there. The grammar should never have to repair a
second mutable cursor. Two sessions can borrow the same leaves while
advancing independently. Any cursor cache belongs inside the stream
implementation. An empty stream and a stream of trailing trivia must
still reach the revision's exact EOF.

**Current path.** [Reader](../compiler/grammar/reader/Reader.cod) keeps a
scratch lexeme alongside pcl's byte cursor. After a comma, `separated`
moves past that Rune and invokes an action. `Reader.commas` uses it to
refresh scratch and advance through trivia before testing the closer.
[Selection](../compiler/grammar/Selections.cod) also checks scratch
against the session offset on entry and during recovery. Keep these
steps until the stream supplies the right leaf after every move.
Removing the refresh alone leaves the comma visible at the next test.

**First caller.** Keep the [list rule](GrammarRules.md#reading-a-separated-list)
and the grammar's decision about which token closes it. Move token
observation and consumption to pcl together. The grammar can still
choose where to consume trivia. In the [selector example](#use-piece-as-the-written-leaf),
consuming the first comma reaches 14. Consuming intervening trivia
reaches 23, where the next selector starts. The final comma reaches 25
and the real close starts at 31. A closer test leaves that leaf available
to its caller. The explicit selector alternative must see `x` at 12
after the wildcard miss. A retry must also work if a failed branch has
already looked farther ahead.

Keep the [CoD v0.13.1 byte contracts](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#byte-positions-in-a-revision)
for existing clients. In particular, `token("..")` in the current
[byte reader](../bundled/pcl/Parsing.cod) can consume two bytes of
`..=`, leaving `=` at offset 2. A wildcard in `using "M" { ..= }`
must fail without consuming any part of the [single dot token](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#dot-tokens).
The current `require_wildcard` gets this right by comparing the full
lexeme. Preserve both results. Restore a checkpoint in its own input domain.
Keep spans and diagnostic locations in original byte coordinates.

**Failure and recovery.** Preserve [choice](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#backtracking-at-choice),
cuts, visible grammar state, publication, hints and diagnostic history.
The one active cursor does not collapse the saved positions in
[committed recovery](../workloads/context/README.md#recover-a-committed-item).
On `abcdef`, the failed producer leaves the retry position at 2.
The synchronizer receives the original finding at 3 while reading at 4.
It reports at 5 and advances to 6.

| Decision | Cursor and result | Retained findings in order |
| --- | --- | --- |
| Accept recovery | Continue at 6, deliver no draft | 1, 3, 5 |
| Refuse recovery | Restore 2, retain recovery position 4 and the prior result | 1, 3 |

The tentative report at 2 disappears on both paths. The enclosing
cut survives. A diagnostic can also point *inside* a quoted or
comment piece. Keep the full spelling and the exact byte position
without turning its suffix into a new token. The private factory probe
must leave the caller's cursor, current leaf and history untouched.

**Rollout.** Compare the existing byte path with the first stream
caller at the separator, retry and recovery boundaries. Check the
actual leaf after each transition, including failed and nested reads,
and retain byte replay independently of parse success. Remove manual
synchronization and direct scans as their callers switch. Use the
[indexed input contract](#index-the-input-in-its-own-domain).
Keep existing byte clients usable throughout. Coordinate
changes to pcl and the production readers with the independent
self-hosting work. No token stream migration is required to build
the successor.

### Index the input in its own domain

**Decision.** Give [pcl](../bundled/pcl/README.md#read-a-token-stream)
a readonly [nominal capability](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#named-library-capabilities)
`IndexedInput[E,I]`. A generic reader needs the conformance in the
selected type view. Same-spelled free helpers cannot supply it. See
the [library design](https://github.com/e-wrks/cod-lang/blob/main/design/ParserCombinatorLibSupport.md#indexed-inputs)
and the [compiler plan](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#index-the-written-pieces).
The [working specification](https://github.com/e-wrks/cod-lang/blob/main/spec/libraries/Parser.md#indexed-inputs)
and [three operations](https://github.com/e-wrks/cod-lang/blob/main/design/ParserCombinatorLibSupport.md#the-indexed-input-contract)
are unreleased. CoD v0.13.1 keeps its existing byte API.

| Input | Element `E` | Index `I` | `input.byte_offset(i)` before EOF |
| --- | --- | --- | --- |
| [SourceBytes](../bundled/pcl/SourceStorage.cod), an alias of `Bytes` | `UInt8` | `ByteOffset` | `i` |
| One revision's immutable written leaves | `Piece` | `PieceIndex` | `input[i].site.first` |

Reuse indexed read and `input.size` of type `I`. Add only the readonly
member `input.byte_offset(i)` returning `ByteOffset`. Each provider
promises a dense zero-based integer axis. Read an element only in
`[0,size)`. The session cursor ranges over `[0,size]`. At `size`, map
to the original `source.size`, zero on empty input. Never read
`input[size]`. Keep the compiler's `Piece` and `PieceIndex` out of pcl.

Keep both `E` and `I` ordinary type parameters. Add no constraint,
nominal bound or knowhow requirement to either. The input itself
must supply the nominal capability. Mapping a supplied position
requires no arithmetic on its index. Where a loop forms zero, compares indices
or advances one step, check those operations at specialization under
ordinary operator selection and [numeric brand rules](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#numeric-brands).
The next position must have type `I`. The nominal input conformance
alone cannot make an arbitrary type support addition.

Resolve the indexed read and its result contract before considering
reception. In `view element := input[i]` evaluate the read once.
`SourceBytes` gives independent `UInt8` bits. The compiler sequence
lends its original immutable `Piece` by readonly reference, retaining
target identity, owner, access and lifetime. Check operations on `E`
only where demanded. Requiring every element to be copyable would
lose leaf identity. Requiring every element to be addressable would
exclude a byte value. See the [two concrete results and current
seed limits](HaskellSeed.md#receive-the-selected-element-once).

Read and map without advancing. Consume one element by advancing one
in the index's own domain while below the bound. For bytes use the
[released arithmetic](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Bytes.md#moving-between-endpoints),
for example `i + 1:ByteLength`. A single piece can span several bytes.
The grammar chooses whether to consume trivia. Consumed trivia counts
as progress. A lookahead that restores the index makes even the
leading trivia available again. A missing child takes no input step.

**A concrete retry.** In the [lexical comparison](../workloads/ffe/Lexical.cod),
`pair( 7, # 界` is followed by CRLF, ` 7 ) # end` and one CR. A private
CoD observer at [#1384](https://github.com/e-wrks/cod/pull/1384) walked
the current linked pieces after overwriting the supplied buffer.
The following numbers are ordinals of those leaves and the final
boundary. They give the expected results for the future indexed reader.

| Position | Written element | Original byte span |
| --- | --- | --- |
| 3 | First `7` | [6,7) |
| 4 | Comma | [7,8) |
| 5 | Space | [8,9) |
| 6 | `# 界` | [9,14) |
| 7 | CRLF and space | [14,17) |
| 8 | Second `7` | [17,18) |
| 12 | `# end` | [21,26) |
| 13 | CR | [26,27) |
| 14 | EOF, no element | [27,27) |

After the comma, retrying at position 5 must expose the space again.
A reader that silently skips trivia on access loses this distinction.
Treating 8 as a byte offset points at the space instead of the second
digit. After the final CR, mapping position 14 gives 27 without a
sentinel. The empty input has only position 0. A trivia-only revision
reaches EOF by consuming its actual leaves.

**Ownership and rollout.** Publish the immutable sequence in the
revision owner. Element access, grammatical roles and layout must
reach the same leaf by identity. Keep that owner live across retries,
independent probes and later readers. Growing a builder cannot invalidate
published links or substitute equal copies. Array or vector storage
remains open. A malformed spelling stays one leaf even when the finding
points inside it. Keep the exact byte separately from the [retry and
recovery indices](#read-tokens-with-one-session-cursor).

The current reader still refreshes token scratch. First compare the
[same EOF query](HaskellSeed.md#map-the-end-of-an-indexed-input) through
both nominal views, then an indexed read and a retry across a comment.
Check whole-leaf selection and committed recovery before removing
synchronization. Coordinate shared
changes separately. The byte clients and independent self-hosting
continue without waiting for this migration.

### Require a view result on a bodyless read

The [working result contract](https://github.com/e-wrks/cod-lang/blob/main/spec/ResultsAndCleanup.md#bodyless-view-result-requirements)
uses `-> view E` for bodyless declarations. A [generic func or proc
with a body](#forward-the-selected-read) can also use this form. The first
[required read](https://github.com/e-wrks/cod-lang/blob/main/spec/libraries/Parser.md#receiving-a-read)
uses the [CoD v0.13.1 readonly receiver](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#short-and-explicit-instance-receivers).
The result extension is unreleased.

```cod
export const func IndexedInput[E,I].([])(i:I) -> view E ∀[E,I];
```

Retain the written result marker and the type it qualifies. Distinguish
the requirement from a nominal view type and from `∀[view A]`.
The latter introduces a result binder. Here `E` is already a type.
Each implementation must establish a definite result, including
by ordinary inference where available.

For the input `77`, the byte producer delivers independent bits and
the piece producer lends the original leaf. Even for the same `E`,
different implementations may choose different permitted contracts.
Check each selected implementation independently of the receiving
syntax. Preserve the contract through specialization or dispatch.
A use requiring a target must have that guarantee on every path.
Satisfying this requirement and receiving a fresh view preserve
the selected result. Neither step creates a target for a value,
copies a loan into bits, admits absence in place of the target
or extends its lifetime. Ordinary [scalar result reception](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#scalar-result-reception)
still allows an explicit `val` to read a loan or a fresh `ref` to
materialize an independent scalar.

**Earlier readers.** In the private library on
[#1387](https://github.com/e-wrks/cod/pull/1387), the production
[result reader](../compiler/Parser.cod) stopped at `view` on the
line above (byte column 50), expecting an identifier. The existing
consumer syntax `view element := input[i]` parses independently.
The [seed comparisons](HaskellSeed.md#receive-the-selected-element-once)
distinguish reading the requirement, selecting the concrete member
and receiving its result. Keep the existing byte readers available
during this migration.

### Forward the selected read

The unreleased [forwarding rule](https://github.com/e-wrks/cod-lang/blob/main/spec/ResultsAndCleanup.md#forwarding-a-view-result)
lets a generic `func` or `proc` forward an indexed read. The [pcl example](https://github.com/e-wrks/cod-lang/blob/main/spec/libraries/Parser.md#forwarding-an-indexed-read)
uses the same result marker as the bodyless requirement above.

```cod
func peek(input:const T in O, i:I) -> view E
    ∀[E, I, T <: IndexedInput[E,I], const owner O] {
    return input[i]
}
```

**Syntax.** Keep the written `view` and type separately. The clause
establishing generic parameters can follow the result. Requiring a
semicolon on seeing `view` would reject this helper. Preserve the
chain and the actual index expression for later grouping. A nongeneric
body remains outside this extension. Preserve the callable kind.
A non-void procedure still needs an [explicit return](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context)
on normal success.
The ordinary result rules for other declarations are unchanged.

**Delivery.** For each specialization infer one definite mode and
any owner relationship from the body's independent result evidence.
Check explicit returns and eligible value tails against that contract.
A recursive call with an unknown result cannot establish it. A mixed
join cannot silently read a loan into a value or create a target for
a value. Apply the [ordinary result rules](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#establishing-a-callable-result)
and preserve the selected result through cleanup. Reject a loan
whose owner would retire too soon.

Evaluate `input[i]` once. For a loan, forward the selected target and
actual owner together. Resolving the target again after cleanup could
observe a different slot. The caller's `view element := peek(input, i)`
receives that result once and cannot choose its mode. See the
[same scalar type with different results](HaskellSeed.md#forward-a-byte-or-a-loan).

**Earlier reader.** At [#1389](https://github.com/e-wrks/cod/pull/1389)
the production parser stopped at `view` at 1:39 on this exact helper.
The separate consumer statement parsed. Neither outcome establishes
generic dispatch. Keep syntax, result inference and delivery as
separate observations while the self-hosting readers continue.

### Read a view result after the arrow

The [production routine reader](../compiler/Parser.cod) keeps the arrow
in `Routine.result_marker`, the word `view` in `result_mode` and the
type in `result_type`. The full result extends from the word through
the type, including any intervening comment. The word does not
introduce a parameter. In `-> view Box[T] ∀[T, view A]`, only the
second `view` belongs to a binder.

Read the remaining head before deciding whether a body can follow.
At `{` or `of` this first implementation requires a written binder
list with a first entry. It recognizes both generic callable kinds.
Leave a missing type or incomplete head to the existing grammar.
The test cannot establish semantic genericity or infer a delivery
mode. The procedure body keeps its ordinary statement rules.

At [4f3b9219](https://github.com/e-wrks/cod/commit/4f3b9219cdf610283f6d2c615d65fdac1969e4b9)
the [syntax comparison](../workloads/README.md#read-and-format-a-view-result)
covers the indexed requirement and direct and named returns.
[Method formation](../compiler/formation/Methods.cod) still cannot
represent the mode. A use must retain that unsupported member even
beside a supported sibling. A synchronous formal has its own
[signature reader](../compiler/grammar/signatures/Parameters.cod).
At this pin `proc choice(here first() -> view E, here second() -> view E) -> view E ∀[E]`
stops at the first inner `view` at byte column 29.

### Advance after receiving an element

In the [working rule for named forwarding](https://github.com/e-wrks/cod-lang/blob/main/spec/ResultsAndCleanup.md#returning-a-freshly-received-element),
`return element` forwards the result established by a fresh view
binding. The [take example](../bundled/pcl/README.md#take-one-element)
changes the session index between the read and the return. Retain the
binding, update and explicit return in order. Do not reconstruct a
second indexed read from the binding's initializer.

On `7 7` the first leaf has bytes `[0,1)`. A single advance reaches
the space. Skipping trivia later reaches another `7` at `[2,3)`.
The result must still be the original leaf. A byte read instead
returns independent bits. The same scalar type can also be borrowed.
Preserve the selected target and its owner through the update and
cleanup. The local binding may end while its target survives.
Reject a loan invalidated by the update or expiring before delivery.
The ordinary [lexical record rule](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#lexical-record-results)
still forbids an implicit copy of a named lexical record.

The [installed rejection](../bundled/pcl/Parsing.cod) is a bottom
exit. It supplies no evidence for the normal result. Preserve the
caller's incoming effects, retry and cut semantics, propagation and
cleanup. Neither rejection nor an exceptional exit delivers an element.
These are unreleased requirements. The production reader and seed
translator need separate checks before claiming delivery.

### Keep the producer’s result through choice

The unreleased [synchronous producer rule](https://github.com/e-wrks/cod-lang/blob/main/spec/Calls.md#view-results-of-here-producers)
lets pcl express the following head. `E` is an ordinary type parameter.
It cannot tell a byte value from a readonly loan of a byte.

```cod
proc choice(here first() -> view E, here second() -> view E) -> view E ∀[E]
```

Each supplier independently establishes its delivery mode, access,
owner relationship and lifetime. A caller may receive different modes
separately. Every specialization returning their results through one
`-> view E` must have one definite mode. A direct value and loan join
requires explicit reconciliation. Do not read a loan into bits, create
a target for a value or switch modes at runtime to make a join work.

For compatible required readonly loans use the existing
[producer bounds](https://github.com/e-wrks/cod-lang/blob/main/spec/Calls.md#collecting-producer-bounds)
and [join](https://github.com/e-wrks/cod-lang/blob/main/spec/ResultsAndCleanup.md#joining-results-of-here-producers)
their full published sets. X with X keeps X. X with Y gives the
equivalent of `[const owner N within (X,Y)] ref const E in N`.
A producer admitting both X and Y contributes both even on a run
that selects X. Deliver one actual owner and its original target
on success. The union grants no storage or longer lifetime.

**Invocation and publication.** Keep the [existing brace rule](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#adjacent-opening-braces).
In `() => { return e }` the return targets the supplier. In
`() => {{ return e }}` it completes the callback. Forward the actual
result through fresh reception and cleanup at the correct destination.
A returned target alone does not establish success. In
[choose_digit](../workloads/context/Grammar.cod) the rejected first
arm still returns `[8,8)`. With a cut the caller keeps its sentinel
`[7,8)`. Without a cut retry at 8 delivers `[8,9)`. Cancellation,
rejection and exceptional departure cannot publish a pending element.

**Stored producers.** In
[`action read:[-> view E] with Parsing in G`](https://github.com/e-wrks/cod-lang/blob/main/spec/Calls.md#view-results-of-action-invocations)
G owns the receiver. A loan may belong to another owner introduced
at invocation. Preserve the complete established contract through
preparation, storage, each permitted rebind and composition. Different
successes can select different actual owners within the bound.
Preserve target access, lifetime, cap and checked departures.

Keep the [published operators](../bundled/monad/Operations.cod).
`∀[view A]` still binds a complete result contract. In
[Bound](../bundled/pcl/Rules.cod), check the established A against P
in the written direction `A -> P` before passing the received value
or loan. In `Branch`, preserve the common result of `<|>`, including
owner collection for compatible loans. Preserve the return to the
enclosing invocation around each full scope. Its delivery flag alone
cannot substitute for the parser outcome and completed cleanup.
Neither operator needs an overload for the new spelling.

**Routine-only reader.** At [4f3b9219](https://github.com/e-wrks/cod/commit/4f3b9219cdf610283f6d2c615d65fdac1969e4b9)
the head above stops at byte column 29. In
`proc ask(action read:[-> view E] with Parsing in G) -> view E ∀[E, owner G] { return read() }`
the [action reader](../compiler/grammar/signatures/actions/Action.cod)
stops at 26. Both expect an identifier at the inner marker.
Check [these two syntax paths](GrammarRules.md#read-a-producer-result)
independently of storage and execution. The current
[reference choice](../bundled/pcl/README.md#choose-a-reference)
still serves writable results in one owner. Its
[isolated comparison](HaskellSeed.md#keep-a-failed-result-private)
does not execute either new mode.

### Retain the mode of a synchronous producer

At [27d6543b](https://github.com/e-wrks/cod/commit/27d6543b93c4cf544a7caf142777dca30918d634)
`HereInput.view_mode` and `HereReference` held separate marker sites.
The [shared result](#keep-the-producer-and-recovery-results-separate)
now holds the marker for either form. A missing name at a comma or
close keeps a zero-width site there and leaves the delimiter for
the list. Read the optional checked clause on that producer.

[Method formation](../compiler/formation/Methods.cod) withholds the
header before resolving the bare callback result. Otherwise a loan
under `view bool` could silently become a Boolean value. In the
[billing comparison](../workloads/launch/commands.py), add
`export proc rate(here test() -> view bool) -> bool { return test() }`
beside the ordinary zero-input function. Both commands report the
unsupported header on the new name in either order. With plain
`bool` in the formal, the original call reaches pending preparation.
The same holds for a `func` sibling.

The [observer](../workloads/ffe/Generics.cod) checks two producer
markers and the enclosing result on both a complete head and a
recovered first input. At `27d6543b` the action reader still
expected an identifier at the inner `view` in the action example.

### Keep the producer and recovery results separate

In [`recover_committed`](../bundled/pcl/Parsing.cod#L196-L199), the
ordinary procedure returns `ptr T in O`. Its `here produce() -> ref T in O`
must deliver a target on normal return. The second callback has a named
`original:ByteOffset` input and a plain Boolean result. For the
[request reader](../compiler/grammar/Selections.cod#L358-L381), T is
`Request` and O is the unit's region N. Preserve these roles when
[forming the header](CoDIR.md#follow-a-producer-through-request-recovery).

At [cddd5b5f](https://github.com/e-wrks/cod/commit/cddd5b5f900d58999fe292c3ddfe694065f9f9e2),
[`here_signature`](../compiler/grammar/signatures/Parameters.cod)
uses the same `plain_type_use` and `typed_result` constructors as the
[function type reader](#retain-the-functions-positional-input).
`HereInput` keeps the parentheses, ordered inputs, arrow, exact `in`
site and its own `throws` clause. The required `ResultContract` holds
the written `view` or `ref` marker when present. Its target keeps the
type name, any `const` and the actual owner name. In `ref in O` the
type is empty at `in`. In `ref const T in # comment` followed by a
comma, the written extent ends immediately after `in`. The owner is
empty at the comma. A name spelled `throws` in the owner position
still belongs to the target. The [cap reader](../compiler/grammar/Caps.cod)
requires `⊥` for an exit and leaves a missing result at the member
delimiter. The exit never acquires a view marker or a reference owner.

The [observer](../workloads/ffe/Generics.cod) checks both sides of the
comment and the following Boolean result. A separate client checked
the missing target before `in`, retained owner O and callback-local
`throws Error` alongside a cap exit with a written or missing `⊥`.
The two commands repeated the sixteen billing contrasts above.
These are syntax and header checks. The [working view requirement](https://github.com/e-wrks/cod-lang/blob/main/spec/Calls.md#view-results-of-here-producers)
still needs production selection and delivery.

### Retain each action invocation result

At [e53df84c](https://github.com/e-wrks/cod/commit/e53df84c8a7d195f0912c90a59d327e3b4c6ef7e)
the [action reader](../compiler/grammar/signatures/actions/Action.cod)
reads the optional marker after its own arrow. In the following
[unreleased syntax](https://github.com/e-wrks/cod-lang/blob/main/spec/Calls.md#view-results-of-action-invocations)
the outer invocation returns an action. Only the inner invocation
has a view result.

```cod
action source:[-> action[-> view E] with M in G] with M in S
```

Keep `action` as the outer output and S as its receiver owner.
The nested [ActionContract](../compiler/Syntax.cod) has its own
`view_mode`, output E and receiver owner G. Neither owner supplies
a loan's lifetime merely by appearing here. The same reader handles
an action input. In `[action[-> view E] in G -> view T] in S` each
invocation has a marker.

The [syntax observer](../workloads/ffe/Generics.cod) checks a stored
action followed by a knowhow operation returning the nested action.
Removing E from the field's `[-> view E]` leaves the marker, an empty
identifier at `]` and the owner after the bracket. The later operation
retains both signatures. At that pin the ordinary routine reader
stops at `action` in `proc wrap() -> action[-> E] in G` with or without
the inner marker.

**Checking limits.** An action parameter has a contract and no plain
target or callback. [Method formation](../compiler/formation/Methods.cod)
withholds its header. Add `rate(action read:[-> view bool] in G)` to
the [billing example](../workloads/launch/commands.py) beside a plain
Boolean overload and the zero-input function. Both commands report
the unsupported action header in either order, including when the
invocation returns a nested action. Method formation also withholds
the header for a plain `[-> bool]` action.
[Cap inputs](../compiler/formation/contracts/Inputs.cod)
still require the plain form.

A stored action has no ordinary `field_type`. In
[formation](../compiler/Formation.cod) this prevents `resolved_field`
from publishing an ordinary field. Collecting a nominal head or a
knowhow operation name does not establish an invocation contract.
Even a plain Boolean field gave the same unsupported header on a
sibling taking `Store[G]`. Check storage, rebind and
[composition](https://github.com/e-wrks/cod-lang/blob/main/spec/libraries/Monad.md#composing-actions-with-view-results)
separately when the selected producer can deliver its result.

### Read result contracts recursively

The released [shipment procedure](https://github.com/e-wrks/cod-lang/blob/v0.13.1/docs/IdiomaticCoD.md#L1540-L1547)
prepares a job. Its caller can invoke that job later.

```cod
-> action[-> ReportId] with Shipping throwing QuoteUnavailable in O ∀[owner O]
```

The first result introduces the action. The second names the ID.
The invocation owns the Shipping cap, the checked departure and its
receiver owner O. Attaching the departure to the factory would change
which call can fail. The final clause binds O on the factory.

**Construction.** Follow the [recursive result decision](https://github.com/e-wrks/cod-lang/issues/110#issuecomment-8300827148)
and [roadmap](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#parse-result-contracts-recursively).
Use one [result rule](GrammarRules.md#read-a-producer-result) and one
[ResultContract](../compiler/Syntax.cod) per written result in ordinary
functions and procedures, synchronous formals, action signatures,
knowhow operations and function types. The enclosing grammar owns its
arrow, any permitted omission, delimiters, clauses and recovery
boundary. A callable in a result opens its own signature. Descend
through that signature to read its result by the same rule. Publish
the resulting links only with the chosen declaration.

Keep the written order, including comments and gaps, in the
[revision's pieces](#use-piece-as-the-written-leaf). Direct roles refer
to that same syntax. Today's spans locate the spellings. Migrate those
references with the rest of the CST. Keep legality, callable permissions,
effects and delivery in their own checks.

**First callers.** At [b76e3624](https://github.com/e-wrks/cod/commit/b76e3624a153aaaf2ffb8d4f492085e5f617e7d4)
the [ordinary routine and knowhow readers](../compiler/Parser.cod)
use [result_contract](../compiler/grammar/signatures/actions/Action.cod)
for returned actions. A knowhow operation and each action now require
a result link. This replaces the separate name, nested signature
and mode slots on those callers. An ordinary routine keeps the arrow
and its whole `result` span, and uses `result_contract` as the only
structure for its returned action. Its empty `result_type` cannot
establish omission. Inspect `marker_kind` for that distinction.

```cod
proc wrap() -> action[-> action[-> view E] with Parsing in G ∀[owner G]]
    with Shipping throwing X from F in S ∀[owner S] { return job }
```

The inner result retains the [unreleased view mode](https://github.com/e-wrks/cod-lang/blob/main/spec/Calls.md#view-results-of-action-invocations).
G places that action's receiver. A delivered loan retains the owner
established by its producer. The enclosing invocation binds G inside
its brackets. The factory binds S outside. See CoD v0.13.1
[Owners bound at action invocation](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#owners-bound-at-action-invocation).
The [observer](../workloads/ffe/Generics.cod) removes E and checks
the empty name at the inner close, the marker, cap, owner, outer
clauses and later routine. Removing the two receiver names instead
leaves both quantifiers for their respective binder lists.

**Limits.** [Method formation](../compiler/formation/Methods.cod)
withholds the unsupported header. In the billing caller a plain
Boolean overload keeps the zero-input call usable. Changing the
overload's result to an action with a Boolean or view result reports
the unsupported header in either order. Syntax alone cannot select
an overload or deliver a job.

On the standalone eight-line shipment procedure the #1443 reader
stopped at the return action at 3:8. [#1446](https://github.com/e-wrks/cod/pull/1446)
read the header and reached the typed local at 5:5. The [next read](#bind-a-local-action)
covers the whole procedure. Checking and execution remain separate.
Other ordinary typed and field results, [here_signature](../compiler/grammar/signatures/Parameters.cod)
and [function_type](../compiler/grammar/types/Summaries.cod) still use
their earlier structures. Move their distinct forms to the shared
rule and retire old fields as each consumer moves.

### Bind a local action

```cod
Shipping::action ask = request
action book:[Quote -> BookingOutcome] with Shipping in O = limit
Shipping::action file = report
return ask >>= book >>= file
```

At [815943a4](https://github.com/e-wrks/cod/commit/815943a435fb20cbaf68e46c9b1f16454d93645b)
the [binding reader](../compiler/Parser.cod) hands the bracket to the
[same invocation rule](GrammarRules.md#an-action-signature) used by
the returned action. `TypedPlacement` keeps the colon and one link to
that contract. The receiver owner O belongs to the contract. The
distinct `ExplicitPlacement` keeps the two sites in `action rule in g = readCopy <|> readRoute`.
Both alternatives lend saved spans in the syntax owner. This lets the
[seed layout](../translator/src/CoD/Layout.hs) represent the sum with
reference fields. Inline span products in its arms stopped translation
of the nullable placement at [Calls.hs](../translator/src/CoD/Calls.hs).

Plain `action x = e` and [cap-qualified local actions](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#cap-qualified-local-actions)
have no placement link. Only the plain head can follow `M::`. Each
qualified neighbor above keeps its own cap assertion. See CoD v0.13.1
[Asserting and forwarding a cap](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#asserting-and-forwarding-a-cap).

Delete O from the local signature. The [observer](../workloads/ffe/Generics.cod)
finds the empty owner at `=`, the initializer `limit` and both
neighbors on the damaged revision. The [formatter comparison](../workloads/ffe/check.py)
retains the two binds in the complete procedure. This establishes
syntax and stable formatting only.

### Share callable signatures

The [callable signature decision](https://github.com/e-wrks/cod-lang/issues/110#issuecomment-8301171593)
extends the result rule. Use [one recursive signature grammar](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#share-callable-signatures)
for inputs and results of ordinary functions and procedures, synchronous
`here` formals, action invocations, knowhow operations and function types.
An input or result that describes another callable enters the same
grammar. Each enclosing form determines its delimiters, allowed
omissions, binder scope, clause attachment and local recovery stops.
Keep one committed child per written contract. Typed access and
[source-order traversal](#use-piece-as-the-written-leaf) must reach
that child and its original spellings, including comments, gaps and
rejected or missing syntax. Discard unselected alternatives.

In `∃[arg P, A -> P] action k:[P -> B]` the first arrow checks
passability. The second separates the positional input from the
invocation result. Preserve the distinction between an input that
needs no name and a named formal missing its identifier. Keep the
mode, qualifications, type, owner, ellipsis and any permitted default
on their own input. An invocation's owner binders scope its contract.
The receiver placement outside the brackets has a separate role.
Sharing syntax leaves the checking of function and procedure effects,
`here` control destinations, action storage and cap requirements with
the corresponding callable. Resolve these roles into [semantic signatures](CoDIR.md#share-semantic-callable-signatures)
in the receiving world.

The two positions in the CoD v0.13.1 [scoreAndScale example](https://github.com/e-wrks/cod-lang/blob/v0.13.1/design/ActionReceiverConstraints.md#L397-L405)
exercise both directions. The method names its input `view item:const Hit[G]`.
The same delivery requirement occurs positionally in `score`.

```cod
action read:[-> Hit[G]] with M in G
action score:[view const Hit[G] -> UInt64] with M in G
```

At `815943a4` the nine lines starting with `using` stop at 3:39, the
opening bracket in the first result. Replacing just that result by
`Hit` exposes the next stop at 4:34, the positional `view`. Removing
`view const` in that control lets the reader reach EOF with the applied
input `Hit[G]`. Neither simplification is a substitute for the example.

**Read the complete scoring example.** [3bde4cf0](https://github.com/e-wrks/cod/commit/3bde4cf04b2b82a70968e3f8435343e0905ae0f8)
reads the application through the ordinary [type rule](../compiler/grammar/targets/Targets.cod).
The result has an optional marker and one payload. A written `action` introduces
an invocation. A plain result or a result marked `view` keeps its
`TypeUse`, including any argument list. The empty type in `-> view ]`
still belongs to that result. Its caller consumes the close.
This step alone reaches `view` at 4:34.

[243129d4](https://github.com/e-wrks/cod/commit/243129d42c4b8d61ccc65a5aeec9f1d5e5507339)
replaces the separate `ActionInput` nodes with [Parameter](../compiler/Syntax.cod)
and passes both the [named formal](../compiler/grammar/signatures/Parameters.cod)
and the positional input to [input_tail](../compiler/grammar/signatures/actions/Action.cod).
The named caller supplies its label and colon. The positional caller
keeps an empty label site at the mode, qualifier or type. A nested
action has a mode and invocation even with no type target. Keep G in
`Hit[G]` separate from G placing the receiver. Each occurrence retains
its own site. The [cap check](../compiler/formation/contracts/Inputs.cod)
still requires a plain target and excludes modes and nested actions.

At [22c3691a](https://github.com/e-wrks/cod/commit/22c3691a35e46890bc866ed6d1ebc806079c8caf)
the [formatter](../workloads/ffe/check.py) reads all nine lines
and formats its result identically on the next pass. The
[syntax observer](../workloads/ffe/Generics.cod) checks three distinctions.

* A positional `(⊕)[A]` uses the inner spelling from [family_name](../compiler/Families.cod)
  even with a comment before ⊕. An earlier mode or qualifier stays
  first. A missing formal name in `:(+)[A]` stays at the colon.
* A comma at the start of an input retains an empty type. In
  `[view const -> UInt64]` the missing target is at the arrow.
  Neither counts as a complete positional input. Before
  [edf850ca](https://github.com/e-wrks/cod/commit/edf850ca5de088ff35503fb04e3a4793ebafa83c)
  the second case lost the routine. The local boundary now leaves
  the arrow or comma to the enclosing list.
* Removing the result type from `-> view Hit[G] ∀[owner G]] with M in S`
  keeps its empty site at ∀, the invocation binder and the receiver
  owner S. The [signature rule](GrammarRules.md#an-action-signature)
  owns each delimiter.

Reading both binds does not establish [passability](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#passability-at-an-action-parameter)
or execute the job. Earlier routine and callback result forms still
need migration. Replace each projection with its consumer. This work
adds no language form or prerequisite for [independent self-hosting](Bootstrap.md#what-each-build-establishes).

### Retain the function's positional input

In [`rune_end`](../bundled/pcl/RuneInput.cod#L10-L23) each outer formal
has a name. In each `func(Rune) -> bool`, the nested `Parameter` has an
empty name site at its own written type. The [function type reader](../compiler/grammar/types/Summaries.cod)
still reads zero or one plain input. It keeps `()` empty, accepts a
trailing comma in `(Rune,)` and retains an empty type at the comma
in `(,)`. Only the second example has a complete positional input.

The same [constructors](../compiler/grammar/types/Applications.cod)
serve action and function signatures. The positional `here` path also
uses the parameter constructor. The [targets entry](../compiler/grammar/targets/__modu__.cod)
continues to expose `plain_type_use`. Defining it in the types module
lets the function type rule build a target without importing the
named type reader that calls it.

A required `ResultContract` replaces the optional `FunctionOutput`.
Keep the full output extent for copying. For a [function variable](../workloads/projects/README.md#keep-the-result-on-a-function-variable)
the marker spans `exception :`, the target carries its qualifier and
type arguments, and the receiver owns the following `in O`. A missing
result before `in` or `throwing` leaves that token for the enclosing
rule. The [syntax observer](../workloads/ffe/Generics.cod) checks the
two predicate sites and an empty list, including recovery before
`throwing`. Follow the [resolved signature](CoDIR.md#follow-a-function-type-through-preparation)
separately through formation, checking and preparation.

### Retain the written bytes first

`lexical(read)` returns the revision and the first read-only
[Piece](../compiler/ConcreteLexical.cod) in its owner. Each piece has a
nonempty half-open byte span. Together they cover the private snapshot
from byte zero to EOF. An empty file has no first piece. The scanner
continues through input skipped by the grammar, even after an unmatched
closer. Tokens retain their lexer kind, including `Unclosed` and
`Unexpected`. Whitespace and comments have their own sites.
`Unclassified` is a fallback for any remainder if scanning stops short
or cannot advance. Ordinary grammar recovery does not create that tail.

A diagnostic can start inside a spelling. [Lexer.quoted](../compiler/Lexer.cod)
moves `token.first` to the first malformed byte. Keep its one-byte site in
`bad_byte`. The current adapter recovers the raw opening by repeating
`skip` only for `Malformed` at the original scan cursor and limit.

- An empty result locates the token start. Keep through `token.past`,
  including both quotes and both hashes in `"a#b`, byte `0xFF`, `c#d"`.
  Neither hash begins a comment. A standalone bad byte can itself be
  the whole token.
- A nonempty result begins at damage inside a comment and ends before LF
  or at EOF. Split that trivia prefix at the written comments. Keep the
  damaged comment from its own `#` through the skipped suffix, including
  any final CR. Earlier intact comments keep their usual trailing CR gap.

`replay_bytes(read)` walks the sites into fresh storage in the caller's
chosen owner. It checks continuity and the final offset and copies bytes
without decoding or normalizing them. The [observer](../workloads/ffe/Lexical.cod)
overwrites the input after the parse session ends and checks replay
independently of canonical layout.

### Retain each postfix bracket close

An editor inspecting `f(x[y[界)` needs two missing `]` roles. The one
written `)` at `[9,10)` closes the call. Both diagnostics point there.
Keep the [CoD v0.13.1 byte positions](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#byte-positions-in-a-revision)
of these findings separate from the empty spans of the missing children.

| Written input | Inner close for `[` at 5 | Outer close for `[` at 3 |
| --- | --- | --- |
| `f(x[y[界)` | `[9,9)` | `[9,9)` |
| `f(x[y[界])` | `[9,10)` | `[10,10)` |
| `f(x[y[界]])` | `[9,10)` | `[10,11)` |

In the middle row both suffixes end at 10. Looking back one byte
would give both the same written close. In the first row an index by
closing offset alone would lose a role.

[through_close](../compiler/grammar/reader/Reader.cod) already leaves
the surrounding delimiter untouched and supplies a zero-width site
when `outside()` succeeds at a missing close. [bracket_suffix](../compiler/Parser.cod)
passes the close returned by `value_brackets` to [append_brackets](../compiler/Grouping.cod).
Only these postfix steps retain the link. Preserve the step extent
and `Arguments.label`, which grouping can copy to an expression.

[brackets(read)](../compiler/Concrete.cod) exposes the opening offset,
the [original arguments](#keep-the-arguments-with-their-brackets)
and a required reference to its own close on each committed suffix.
Match the opener by occurrence in this revision. The list has no source
order guarantee. It includes a recovered close on a committed chain in
a damaged read. It excludes array literal delimiters and type argument
lists read by other rules. Checking still decides how to use the suffix.

`begin_chain` prepends to `Draft.latest`. Only completion publishes the
new head to `Pending.latest`. The concrete reader visits the chains that
`collect_sites` returns. A rejected routine can leave written brackets
in the lexical sequence without a committed suffix. The separate
`factory_continues` probe owns its own draft and returns only a Boolean.
Its sites cannot double the [selected factory's](../workloads/ffe/Brackets.cod)
brackets. Follow [pcl commitment](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#committing-to-a-production)
when extending this projection.

**Remaining work.** Extend the selected tree to other missing roles
and rejected syntax. Keep rejected occurrences and diagnostic context.
Use the existing lexer and pcl grammar. A separate pass over the same
snapshot can keep lexical coverage independent of choice and rollback.
Commit only the selected grammar links. A failed alternative contributes
no duplicate occurrences, requests or definitions. Keep the [publication
boundary](CompilerState.md#retain-damage-without-publishing-it) even when
a recovered item has enough structure to display. Preserve ungrouped
operator chains until the defining vocabulary groups them for CoD IR.

Move clients to views of this one tree as their callers require them.
Retire `PartialTree` when the same CST can serve failed and clean reads.
A strict consumer can still require success. Keep the current recovery
strategy and bootstrap order. The [highlighting service](#highlight-a-damaged-revision)
can use recognizable syntax before any semantic analysis succeeds.

### Format safe parts of a damaged revision

The in-memory formatter returns a whole-document replacement for this
revision. It formats both routines and copies the middle statement verbatim.

```cod
proc  first( ) -> UInt64 {return  1}
val count   <-   ; # still working
proc  later(  ) -> UInt64 { return  7 }
```

```cod
proc first() -> UInt64 { return 1 }
val count   <-   ; # still working
proc later() -> UInt64 { return 7 }
```

**Observed boundaries.** With LF endings, the [syntax client](../workloads/ffe/Initializer.cod)
finds the following [byte positions](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#byte-positions-in-a-revision)
through `PartialTree.syntax` and the revision's lexical sequence.

| Site in the input | Half-open byte span |
| --- | --- |
| First routine | `[0,36)` |
| Line ending before the binding | `[36,37)` |
| Value binding through its semicolon | `[37,55)` |
| Missing initializer | `[54,54)` |
| Written semicolon | `[54,55)` |
| Space and trailing comment | `[55,56)` and `[56,71)` |
| Line ending after the comment | `[71,72)` |
| Later routine | `[72,111)` |

[The parser](../compiler/Parser.cod) places a `MissingInitializer` in
`Statement.value` at the semicolon. The statement includes the terminator
but ends before the space and comment. Each CR in a CRLF pair belongs
to the line ending. A longer comment moves the later routine without
changing the statement extent. In `val count <- 7;` the integer has
a nonempty site. In `count = ;` the assignment has a `MissingSource`.
All three semicolons retain their own written sites.

**Current protection.** A [ProtectedStatement](../compiler/ConcreteProtection.cod)
keeps one committed statement, its missing child, protected span, exact
bytes and the leading and following lexical pieces. Read the input
diagnostics separately with `findings(read)`.
[protected_sections(read)](../compiler/Concrete.cod) returns the ordered
matches. `protected_statement(read)` projects the first fragment.
A null `block` identifies a module statement. Each other fragment keeps
its own enclosing [group](#observe-a-missing-initializer-inside-a-routine).
Use `protected_layout(read)` to obtain the whole occurrence tree when
available. The read stays `Damaged` even after a successful replacement.

The [statement walk](#derive-protection-from-committed-syntax) matches
the empty child to its own written semicolon. The kind, marker and child
determine the role. The labels here describe current diagnostics.

| Written statement | Committed kind | Missing child | Expected label | Protected |
| --- | --- | --- | --- | --- |
| `val count <- ;` | `ValueBinding` | `MissingInitializer` | `initializer` | Yes |
| `count = ;` | `ReferenceAssignment` | `MissingSource` | `assignment source` | Yes |
| `count <- ;` or `count <-:+ ;` | `ValueTransfer` | `MissingSource` | `transfer source` | Yes |
| `ref count = ;` or `ref count:T = ;` | `ReferenceBinding` | `MissingInitializer` | `initializer` | Yes |
| `ref count:T;` | `ReferenceBinding` | None | None | No |
| `const val count <- ;` | `FixedValue` | `MissingInitializer` | `initializer` | Yes |
| `const ref count = ;` | `FixedReference` | `MissingInitializer` | `initializer` | Yes |
| `ptr count:T = ;` | `PointerBinding` | `MissingInitializer` | `initializer` | Yes |
| `const ptr count:T = ;` | `FixedPointer` | `MissingInitializer` | `initializer` | Yes |
| `view it := ;` or `view it:RuneIter[O] := ;` | `ViewBinding` | `MissingInitializer` | `initializer` | Yes |
| `region count = ;` or `region count:const Module in pkg = ;` | `RegionBinding` | `MissingInitializer` | `initializer` | Yes |
| `own region count:T <- ;` | `OwnedRegion` | `MissingInitializer` | `initializer` | Yes |

For [reference assignment](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#reference-assignment-and-swap),
the [parser](../compiler/Parser.cod) retains the destination and the
written `=` on `Statement.transfer`. Match that marker at its exact site.
Leave the destination's admissibility to checking.

A value or reference declaration has a binding name and optional type.
It has no `Statement.transfer`. During the same lexical walk that finds
the semicolon, keep the last piece before the gap, skipping only whitespace
and comments. Check the complete symbolic marker following the name or
the entire type, including any written owner. The [reader's value_binding](../compiler/grammar/heads/bindings/Bindings.cod)
identifies both `val` and `const val`. Both require exactly `<-`.
An augmented transfer such as `<-:+` cannot introduce an initializer.

Both `ref` and `const ref` require exactly `=` to introduce an initializer.
Keep [slot and target access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement)
separate. In `const ref count:T = ;`, `FixedReference` records the fixed
slot. In `ref count:const T = ;`, `ReferenceBinding` keeps the ordinary
slot and `TypeUse.readonly` records the target qualifier. In
`const ref count:const T = ;` both qualifiers are present.

In [a typed slot declaration](../workloads/projects/types/CreateNode.cod)
such as `ref count:T;`, the statement has no value. No initializer was
requested. An equals sign in a comment cannot change that. Writing
`ref count:T = ;` requests an initializer and leaves an empty child at
the semicolon. Only the second form needs protection. This is a syntax
distinction. A successful read alone cannot authorize using the slot.
For `const ref count:T;` the reader expects the marker itself. Leave the
protected view absent.

For pointer declarations the [reader](../compiler/Parser.cod) requires
a written type and `=`. Require a nonempty type name before accepting
the initializer gap. The marker follows the entire type, including any
owner. Keep slot and target qualifiers independent here too. When the
reader selects `PointerBinding` for `raw ptr`, the two written sites
remain in `Statement.raw`. A written `null` is an expression and takes
the ordinary formatting path.

A comment cannot supply the type or marker. In `ptr count: # T`
followed by a line break and ` = ;`, the reader records an empty
binding type at `=` and an empty initializer at `;`. In `ptr count:T # =`
followed by a line break and ` ;`, the reader still expects `=`.
Neither read supplies a protected layout.

For [named view reception](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#lexical-records),
require the complete symbolic token `:=` after the name or the entire
annotation. In `view it:RuneIter[O] := ;` the type ends after `[O]`.
The missing initializer belongs at the semicolon. With `=` or `:=+`
in place of `:=`, the reader expects the marker itself. Withhold the
layout in that case. An ordinary `it = ;` still lacks an assignment
source. Checking a producer's nominal result and owner bindings remains
the compiler's responsibility.

For a [borrowed region](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#borrowed-region-fields),
the [statement](../compiler/Syntax.cod) retains both `RegionBorrow.keyword`
and `RegionBorrow.marker`. The same walk that bounds the fragment keeps
the token immediately after the leading gap. Match its span and spelling
to the recorded `region`. Match the last token before the missing child to
the recorded `=`. In `region count:const Module in pkg = ;` the type
extends through `pkg`. Checking the child's actual containment belongs to
the compiler. A field declaration and a later write to that field have
their own syntax.

An [owning region declaration](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Regions.md#migrating-a-dbmr-between-stable-branches)
can have the same initializer finding. Require the committed `OwnedRegion`
kind, a written type and no borrow sites. In `own region count:const T <- ;`
the marker is the complete `<-` token after the type. Neither `=` nor
`<-:+` can supply it. The formatter preserves the qualifier and leaves
ownership checks to the compiler. An `own handle` or `own exception`
declaration remains outside this protection.

For [value transfer](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#symbolic-tokens-and-operations),
use [value_transfer](../compiler/Spelling.cod) on the entire retained
marker, as the [production reader](../compiler/grammar/heads/Names.cod)
does. It accepts `<-`, `<-:+`, `<-:-`, `<-:*`, `<-:/` and `<-:%`. In
`count <-:++ ;` the longer operator leaves a missing operand. In
`count <-:+` followed by `# 界 = <-:%`, a line break and `;`, the
transfer still lacks its source. Neither spelling inside the comment
changes its operation.

Keep the finding with [retain_diagnostic](../bundled/pcl/DiagnosticStorage.cod)
before the parse session and its expectation list retire.

An isolated fragment owns both gaps. In the LF example, stop the left
routine at 36, copy `[36,72)` once and resume at the right routine at
72. With CRLF, copy `[36,74)`. Neither neighbor supplies another line
ending at that boundary. The fragment also includes a same-line comment
of any width. [copy_span](../compiler/Spelling.cod) copies the selected
bytes into the revision owner without decoding or normalizing them.

Require whitespace with LF immediately before the statement and after
the semicolon or its same-line comment. Match the outer edges to
committed routines or statements. A clean statement can bound either
side without entering the copy. A standalone comment, doclet,
intervening type declaration or same-line neighbor can leave a boundary
uncertain. A statement at byte zero has no preceding join yet. Retain
the [lexical sequence](#retain-the-written-bytes-first) and diagnostics
even when there is no replacement.

For adjacent unfinished statements the earlier fragment owns the entire
shared gap. With `val x <- ; # keep` followed by CRLF and `count = ;`,
the first copy includes the comment, both line-ending bytes and any
indentation before `count`. Require the earlier statement's `next` link
to identify the later statement by both bounds. Its first token must be
the piece already found after the line break. Begin the second copy at
`count`. Both semicolons and both zero-width children keep separate
sites. No editable space remains between the copies.

**Shared layout.** The [concrete reader](../compiler/Concrete.cod)
builds one occurrence tree over the revision, including every protected
statement. Mark sums on the whole root list. Follow `CaseSite.prior`
and mark the same case and argument sites as on an ordinary read.
Validate each copy and resume against its direct siblings. Publish
the links only after the full traversal succeeds. `ProtectedLayout.root`
keeps the complete tree and `first` supplies the sections in source order.

[format](../ffe/Format.cod) and `format_protected` both call `document`.
Each editable run contributes text to the result. A protected child
contributes its actual bytes. A separate pass joins those chunks in
one exact allocation. This avoids decoding protected bytes or rebuilding
the prefix at each join. Only the document supplies the final LF.

The last protected line break resets the column. Count any indentation
after it toward the next spelling. At 96 spaces, `proc` fits exactly.
At 97 spaces, insert one LF outside the copied span before `proc`.
The next read includes that LF in the gap and starts at column zero.
A long protected gap or comment can therefore stay intact. An editable
spelling that cannot fit even on a fresh line still gives a located
`ProtectedWidth` and no output.

`ProtectedOutput` keeps the input revision. Follow `first` and each
section's `next` to retrieve the statements and missing children.
The read retains the messages separately in bundle order.
With LF the original finding still points at 54. A [fresh read](../workloads/ffe/Initializer.cod)
of the output finds the same missing role and semicolon at 53.
Both reads stay `Damaged`. In the [three-statement example](../workloads/ffe/Multiple.cod)
the first routine shrinks by one byte and a clean statement between
the second and third findings shrinks by five more. Only the third
finding moves by all six bytes.

**Further coverage.** The missing initializer occupies no bytes.
Protecting just that gap would let layout alter the unfinished statement. Use the smallest
enclosing span whose boundaries are safe, including the semicolon,
comment and any gaps or line ending needed to preserve them. Widen
locally if a delimiter, separator, sign, adjoining brace or comment
could change the next read. Keep uncertain tails opaque. When no boundary
is reliable the protected span can reach the whole revision. Never
synthesize the missing expression or delimiter.

Let the CST expose each protected span and the next safe occurrence.
[Misplaced case items](#keep-case-boundaries) already use `Preserved`,
`append_item` and `following` to skip a copied span during layout while
retaining its internal occurrences. Generalizing this requires byte
delivery even for malformed input, without a matching close or a valid
scalar width. Protect the surrounding gaps before spacing or omission
runs. A protected line over 100 columns stays intact and cannot veto
formatting elsewhere. Keep the normal width policy for editable text.

[ffe](../ffe/Format.cod) receives only the tree. It cannot reopen a file,
rescan gaps or parse another copy. Return the full result tied to the
originating document revision. The parse and compilation still fail.
Keep the diagnostics attached to their original revision. In a fresh
read of the output check the corresponding roles and occurrences, even
if earlier formatting shifted offsets. Verify every protected byte,
the surviving good syntax and a byte-identical second format. Run these
[comparisons](../workloads/README.md#format-a-file) outside production.
The [command contract](#deliver-a-formatted-document) governs successful delivery separately.

### Format by visiting the CST

**Caller.** An editor sends three procedures in one revision. The
[observer](../workloads/README.md#format-a-file) finds an unfinished
binding in `a` and an unfinished assignment in `c`. Each procedure
also has a healthy binding. Copying the interval between the findings
would freeze `b` and both healthy neighbors. Rejecting the whole document
would lose every useful edit. The caller needs a single replacement
with all three healthy bindings formatted.

**Target.** Use one recursive traversal for clean and damaged revisions.
Visit children of a reliable parent in written order even when some have
errors. Apply the usual spacing, indentation, width and separator rules
to editable occurrences. At a protected child, copy its exact bytes in
place of visiting the covered occurrences. Include the comments, gaps
and meaningful punctuation assigned to that span. Advance once past
the copy. Give each byte at a shared boundary to one copy. No extra break,
indent or separator may enter a protected gap.

Resume with the enclosing context, the actual ending column and the
correct preceding occurrence where ordinary spacing still applies.
Account for bytes already copied on the same line. Return from a group
through its own closer and continue at the parent’s next child. A
protected line can exceed the style limit. An indivisible editable
spelling that cannot fit still fails before source delivery. Apply
the final newline rule once at the root, respecting any protected EOF.

**Where to stop.** The production CST owns the written boundaries.
Use the smallest enclosing fragment that can be copied without
changing a role or joining unrelated tokens on reparse. Widen locally
when a delimiter, comment, required separator or uncertain attachment
prevents a safe join. An empty missing initializer alone protects
nothing. Two missing brackets at the same byte can require a single
copy while retaining [both roles](#retain-each-postfix-bracket-close).
Preserve undecodable bytes directly. Never invent a missing expression
or closer. Keep independently bounded siblings editable, including
siblings inside a nested group.

**Delivery.** At [#1355](https://github.com/e-wrks/cod/pull/1355) the
reader retained the two sections but still split module lists or
resumed inside one procedure. The [shared traversal](../ffe/Format.cod)
now handles the three procedures, nested statement groups and mixed
module and procedure statements. The [checks](../workloads/README.md#format-a-file)
repeat a damaged child among clean siblings, including a sum, a
callback and a final procedure. The [whole-document contract](#deliver-a-formatted-document)
still requires input positions, independent compilation failure and
the revision check at application. Neither compiler command depends
on this migration.

### Keep damage on its grammatical owner

**Target.** While constructing the [shared tree](#read-one-tree-in-source-order-and-by-grammatical-role),
[attach each error](https://github.com/e-wrks/cod-lang/blob/8bf4c78d8e967d9f6f887bb117bd30e1ddf4bc10/design/ProductionCompilerRoadmap.md#attach-each-error-to-its-grammatical-parent)
in the role that consumed or expected it. A missing child has an empty
site in that role. A rejected child keeps the written occurrences,
including skipped or malformed bytes. Keep the extent of an uncertain
part explicit, including an unclassified tail. A parent with trustworthy
boundaries can have children in any of these states.

An empty span alone cannot distinguish absence, omission and damage.
`table[]` has no arguments. The slice `items[2..]` has an intentional
`OmittedBound`. In `f(x[y[界)` each list lacks its own close, even
though both empty children have the same offset. Neither the number of
messages nor an index with one entry per offset can make that distinction.
Preserve these [roles](#retain-each-postfix-bracket-close) and the
[written bytes](#retain-the-written-bytes-first) through recovery.

Only the selected alternative contributes children. The enclosing
production can retain explicitly rejected text without publishing any
tentative expression, selection, definition or import from it. An
abandoned factory probe contributes nothing. Keep the [pcl commitment
rule](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#committing-to-a-production)
and [publication boundary](CompilerState.md#retain-damage-without-publishing-it)
in force.

**First caller.** Consider the same statement inside a trailing
callback, a catch and a braced case arm.

```cod
visit() {
    before(  7 )
    val count   <-   ; # still working
    after(  7 )
}
```

The [reader](../compiler/Parser.cod) already retains the callback's
`Block`, its statements and the actual `MissingInitializer` in the
binding's `value`. The list extends the statement through its semicolon.
Keep the enclosing group, both neighbors and the exact lexical joins
available at the statement. A catch and an arm also supply their own
blocks. Pass each block through the same child operation. The callback
introducer, handler and arm head need no individual rules for finding
the missing value.

**Local decision.** Before committing any bytes of a fragment, including
its leading gap, inspect the selected node and the joins needed to
resume. Visit reliable children normally. Copy an uncertain child
through the smallest verified boundary and widen to the parent if
necessary. Retain the protected bytes once, including the semicolon,
comment and line endings here. Continue with the actual ending column
and enclosing indentation. In the
[observed result](../workloads/README.md#format-a-file), both calls
format normally and the damaged declaration stays unchanged. A
single copy may cover several distinct children. Never synthesize
a missing token or offer a partial replacement.

**Current traversal.** At [20aacabd](https://github.com/e-wrks/cod/tree/20aacabd4f5ff372ebb380d713c23a70718e6cff)
the command refused the callback. The [reader adapter](../compiler/Concrete.cod)
now checks **every candidate layout**, including ordinary input, in
source order before publishing any copy. It no longer enumerates
statement gaps in a separate `collect_sections` walk.

The [contract projection](../compiler/ConcreteContracts.cod) keeps
references to the selected single-brace groups it reaches, including
empty ones. This temporary index lets `validate` enter a block from
its opening piece. An offset alone cannot establish membership.
Follow the group's actual `body` and `next` links at this delimiter
depth, recursively entering each nested list with its own cursor.
Require all direct members to match, the last by identity with
`Block.last`, and the matching close to end at `Block.past`.
An empty group has neither a first nor a last statement.

A direct missing initializer or source leads to the [statement
operation](../compiler/ConcreteProtection.cod) on that block, statement
and child. Verify both joins before the leading gap can escape.
The [committed payload index](#track-missing-statement-payloads-through-commitment)
still vetoes an incomplete match. Only after the whole traversal
succeeds can the reader install the links the recursive writer follows.
A later uncertain join leaves no partial layout.

**Migration.** Replace the temporary group lookup with direct
containment. Retire the payload index and the [remaining gates](#derive-protection-from-committed-syntax)
as the same tree covers their obligations. An unsupported child can
still prevent a replacement. Keep the CLI responsible for the input
diagnostics. No change to the self-hosting readers is required here.

### Derive protection from committed syntax

**Required invariant.** Holding the source revision and concrete
structure fixed must fix both eligibility and output bytes. This
includes the construction of the layout view. Renaming, suppressing,
reordering, combining or splitting diagnostics, changing their severity
or rendering them differently cannot change either answer. Global
parse success and CoD IR have no role in choosing layout. See the
[language decision](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#derive-layout-from-the-cst-alone).

The production grammar can use pcl failure evidence to choose a branch
and recover. Keep the selected syntax, missing roles, skipped extents
and uncertain remainder on the CST even when no message will be shown.
Determine protection from that structure and its lexical joins. Keep
the CLI responsible for delivering diagnostics for the input revision
separately from the formatted bytes. One displayed message for both
missing brackets in `f(x[y[界)` must leave both children available.

**The regression.** At [0d14924b](https://github.com/e-wrks/cod/tree/0d14924ba2d146983b237fa7c61ab884e865cbaf)
the formatter tolerated a different initializer label. Suppressing
registration still turned `val count   <-   ;` into `val count <-;`.
The retained `ValueBinding` at `[37,55)` had the same empty
`MissingInitializer` at 54. Iterating reports had skipped that child.

**Statement coverage at [08bd9077](https://github.com/e-wrks/cod/tree/08bd9077da04cb1c45882b97fb8cb87e151a3c9b).**
[read_revision](../compiler/Concrete.cod) merges the committed lists
`Unit.statements` and `Unit.first` by written start. Within each
routine, follow the block's direct statements, descending into
`group` and `alternative` in order. A supported empty value leads to
[protect_statement](../compiler/ConcreteProtection.cod) with the actual
parent and the previous fragment. Require the complete declaration or
transfer marker, written semicolon and both lexical joins. Reject a
missing value outside the supported contexts on that walk. Collect
all sections before consuming the diagnostic bundle. This pass gives
an adjacent statement the same start even if its predecessor produces
no message. It also keeps an uncertain later join from publishing a
partial replacement.

`reports.visit` retains the messages in the revision owner. The CLI
requests `render_findings` separately. In-memory clients can inspect or
format the read before rendering any message. The [comparison](../workloads/README.md#format-a-file)
includes suppressing the initializer registration while retaining the
assignment report, and suppressing both. The same protected bytes
survive either choice.

### Track missing statement payloads through commitment

The earlier direct statement walk missed a trailing callback. At [08bd9077](https://github.com/e-wrks/cod/tree/08bd9077da04cb1c45882b97fb8cb87e151a3c9b)
the command refused this input. A private build suppressing initializer
registration changed the binding to `val count <-;`.

```cod
proc   f( ) { visit() {
val count   <-   ;
} }
```

The [grammar](../compiler/Parser.cod) now records the actual statement
after `read_statement` binds its `value` to a `MissingInitializer` or
`MissingSource` returned by `payload`. Keeping the reference matters.
The enclosing list can still extend `past` through the semicolon.
A copy of the bounds at the point of recovery would lose that byte.

Prepend the site to `Draft.gaps`. Only the selected declaration,
knowhow head or module statement publishes the head to `Pending.gaps`
alongside its case sites and chains. A new draft starts with the last
published head. A later abandoned draft can retain a diagnostic without
publishing a site. The factory probe starts empty in its own owner.
See CoD v0.13.1 [commitment](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#committing-to-a-production)
and [reference identity](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#reference-identity).

After collection, `payload_gaps(read)` exposes the committed head,
latest missing payload first. The [reader](../compiler/Concrete.cod)
stages joins in reverse traversal order. Compare those joins with the
committed sites by statement and missing child identity before
publishing them in source order. A leftover site, such as a missing
field without a statement, withholds the entire layout. The index
supplies neither the parent nor the decision to copy. The callback
and the direct `if` group now preserve the same binding even without
its report. See the [observer](../workloads/ffe/Payloads.cod) and
[command comparisons](../workloads/README.md#format-a-file).

### Retain the selected field value

In `return make Box { x <- ; }`, `initializer_source` calls `payload`
without a statement. At [#1363](https://github.com/e-wrks/cod/pull/1363)
the command refused this input but a private build suppressing
initializer registration turned `x <- ;` into `x <-;`.

A name and marker alone cannot establish a field. In
`make Box { x <- 7, 8 }` the comma makes the first input positional.
[prepend_write](../compiler/Grouping.cod) restores the name and
operator to the ungrouped chain. Its argument has no label or marker.
The [grammar](../compiler/Parser.cod) resolves that branch before it
builds a named argument. Only after appending the named argument does
`initializer` pass its actual `value` to `remember_payload`. A later
field and an exception field take the same path.

Use one committed list for statements and fields. Each site requires
the selected empty expression. For a statement also retain the
statement itself. A field keeps its name and marker on the argument.
The [observer](../workloads/ffe/Payloads.cod) compares its value to
the retained expression by [identity](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#reference-identity).
An absent statement cannot authorize a statement copy. Both builds
now withhold output for the missing field, including when it follows
an otherwise protected declaration. This step leaves the enclosing
field boundaries unformatted.

### Visit missing operands before grouping

At [#1364](https://github.com/e-wrks/cod/pull/1364) suppressing the
operand report let ffe change `make Box { x <- , 7 }` to
`make Box { x <-, 7 }`. The comma makes the first argument positional.
The [parser](../compiler/Parser.cod) puts the empty operand in
`Chain.value` before `prepend_write` restores the name and moves
the very same expression to the first step. With a prefix in
`x <- - , 7`, the prefix step already holds the empty operand.

[visit_chains](../compiler/Grouping.cod) visits `Chain.value` and
each private `Step.operand` on the returned chains. Only a present
`MissingOperand` supplies a site. In `items[2..]` the [slice](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Iteration.md#range-and-slice-values)
keeps an `OmittedBound` for its stop. An explicit default request
like `visit(-> result)`
does not start a chain. No rank or callable selection is needed.
See CoD v0.13.1 [symbolic tokens and operations](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#symbolic-tokens-and-operations).

In `visit(7 +   )[0]` the argument's pending `child` already refers
to that operand. Following both paths would count it twice. If
`=>` instead selects an invalid callback head, the rejected draft
publishes no chain for that head. Finish visiting the selected chains
even after finding a gap. [operand_gaps](../compiler/Concrete.cod)
keeps the actual nodes alongside the call and bracket sites on the
same revision. No source order is assumed.

Without verified joins for a damaged chain, withhold the replacement
even if the operand message is absent. This is a temporary limit on
[local protection](#format-by-visiting-the-cst). Direct missing exception
causes and alias places have no such chain guarantee. An empty argument
has its own [list position](#inspect-the-arguments-of-a-selected-call).

### Inspect the arguments of a selected call

At [#1366](https://github.com/e-wrks/cod/pull/1366) suppressing the
argument and label reports in `report_gaps` let ffe rewrite
`visit(   , 7 )` as `visit(, 7)` and `visit(-> )` as `visit(->)`.
Neither gap needs an operator chain of its own.

The [reader](../compiler/Parser.cod) can still reject a provisional
list as a callback head. Follow only the returned chains' call sites.
After [read_revision](../compiler/Concrete.cod) has collected every
suffix, the [shared argument walk](#follow-arguments-through-their-values)
visits each `CallSite.arguments` list. Keep the remaining arguments,
nested calls and other suffixes on the CST even on refusal.

| Written input | Selected argument |
| --- | --- |
| `visit(   , 7 )` | The first value is a zero-width `MissingArgument` at the comma. It has no marker or label. |
| `visit(7 -> )` | The integer keeps the whole arrow. Its label is present and empty at the close. |
| `visit(-> )` | A `DefaultRequest` also keeps the arrow and an empty label. |
| `visit(-> result, )` | The request has a written label. The trailing comma adds no argument. |

Withhold the edit on a missing value or a present empty label until
its enclosing bytes can be protected. A positional argument without
a label has no label site. See CoD v0.13.1 [argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#argument-binding-and-defaults)
and [comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#comma-separated-lists).

The call walk excludes `where` clauses and other lists. In
`init target()(-> )` the second list belongs to the call suffix.
The first belongs to the [initialization](#inspect-direct-constructor-inputs).

### Inspect direct constructor inputs

At [#1367](https://github.com/e-wrks/cod/pull/1367) suppressing the
argument reports still let ffe change `init target(-> )` to
`init target(->)`. The [parser](../compiler/Parser.cod) uses
`constructor_inputs` in four places. None needs a call suffix.

| Written statement | Where the argument list survives |
| --- | --- |
| `init target(-> )` | The `Initialization` expression keeps its arguments. |
| `effect init @slot(-> )` | The installation keeps `InstallationInputs.first` and the parentheses. A block installation has no input list. |
| `throw E(, 7)` or `rethrow E(, 7) from (e)` | The `PositionalException` expression owns the arguments. The statement retains any cause. |
| `val x <- make exception E(, 7)` | The `PositionalException` expression owns the arguments. Its factory site retains any cause. |

Keep the braced fields, block and optional cause separate. See CoD
v0.13.1 [initializing a bits symbol](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#initializing-a-bits-symbol)
and [exception construction](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#exception-construction-and-propagation).

At [#1369](https://github.com/e-wrks/cod/pull/1369) the direct
statement check reached an initialization inside an `if` block.
In `outer(init target(-> ))` it stopped at the outer call argument.
Suppressing the identifier report could still change the inner
list to `(->)`.

### Follow arguments through their values

Use the [contract traversal](../compiler/ConcreteContracts.cod) to
reach the lists. It already follows a group's child, each argument
value, callback bodies, handler blocks and the separate owners of
region options, installation inputs and exception payloads.
[Committed cases](../compiler/ConcreteCases.cod) supply arm guards,
values and bodies. The former direct statement and call checks would
have to repeat these ownership decisions.

When an argument has a `MissingArgument` value or a present empty
label, pass that exact argument to the caller and keep walking.
In `init target(-> , init inner(, 7))` the default request lacks a
label and the inner initializer lacks an argument. Both survive.
A null label on a positional or forwarded argument is ordinary.
A valid request has a written label. A trailing comma supplies no node.

[read_revision](../compiler/Concrete.cod) saves the first incomplete
argument it encounters. Case lists, routines and calls can arrive
out of source order. The saved reference belongs to this revision
and only establishes that some input is unsafe. The byte-indexed
contract marks cannot supply that fact. Check it before choosing
ordinary or protected output. On refusal clear the candidate sections
and skip both occurrence construction and sum marking. A committed
earlier declaration remains available through its payload site.

### Visit selected operand roots

In `init target(-> )()` the initialization owns the first list. In
`init target()(-> )` a call suffix owns the second. At
[#1371](https://github.com/e-wrks/cod/pull/1371) suppressing the label
report could still remove the gap in the first example. The statement
value is `Ungrouped`, so the ordinary child walk never saw that list.

On the [selected chains](#visit-missing-operands-before-grouping)
visit each occupied leading or step operand slot once. Keep the
existing missing sites immediately, even on refusal. For other operands
[read_revision](../compiler/Concrete.cod) saves a temporary list of
references to the actual roots in this revision. Only after the
entry checks below pass does it send each root to
[value_contracts](../compiler/ConcreteContracts.cod). This keeps the
early scan independent of whether the children are safe to traverse.

The [parser](../compiler/Parser.cod) returns either an atom directly
or a chain result. Stop at `Ungrouped` in the ordinary walk. The
chain supplies the atoms, including a prefix operand or a group
before a suffix. Leave the deferred `result.child` alias alone and
take call arguments only from the call site. These are written roles.
[Fixity](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#user-defined-infix-fixity)
and overload selection stay out of the [recursive writer](#format-by-visiting-the-cst).

### Keep the arguments with their brackets

In `table[(init t(-> )) + 1]` the inner chain supplies the group.
In `table[init t(-> )]` only the postfix list supplies the
initialization. With the label report muted, [#1373](https://github.com/e-wrks/cod/pull/1373)
withheld the first replacement but rewrote the second to `table[init t(->)]`.

[append_brackets](../compiler/Grouping.cod) keeps the opening, closing
site and suffix on one selected step. Retain the step's actual first
argument with [its own close](#retain-each-postfix-bracket-close) even
on a damaged read. In `table[][ , 7,]` the first list has no argument.
The second begins with a `MissingArgument` at byte 9 followed by 7.
The [last comma](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#comma-separated-lists)
supplies no further item. The [slice](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Iteration.md#range-and-slice-values)
in `table[2..]` still has a legitimate omitted stop.

**Transitional projection.** [Concrete](../compiler/Concrete.cod)
checks the closing sites before entering the contract walk. It then
visits the existing bracket index to pass each original list to
[argument_contracts](../compiler/ConcreteContracts.cod). Both examples
above now withhold output even without the report. A valid nested
callback receives its usual head spacing and contract marker. Keep
the [comparison](../workloads/README.md#format-a-file) when the
recursive CST traversal takes over. Retire this separate list walk
as the traversal reaches each suffix through its owner.

**Remaining gates.** A malformed piece, unclassified tail, missing
postfix bracket close or retained missing routine input close already
withholds layout structurally. Outside structural coverage, `covered`
can still veto layout on an unmatched report. `completed` checks the
parser outcome and EOF. `placement_only` still uses registration state.
Keep the [diagnostic independence requirement](#derive-protection-from-committed-syntax)
open until recovery coverage can replace the remaining checks.

### Observe a missing initializer inside a routine

The [routine observer](../workloads/ffe/Blocks.cod) reads the damaged
revision after the parse session retires. Follow `Routine.block`, its
`body` and the statements' `next` links. Check the final member against
`Block.last`. These bindings are absent from `Unit.statements`.
[Module-level protection](#format-safe-parts-of-a-damaged-revision)
therefore offers no layout for these examples.

After a completed read through EOF, the [concrete reader](../compiler/ConcreteProtection.cod)
can retain declarations, assignments and transfers directly inside an
ordinary free procedure's single-brace group. Check the written braces
against that block. For a declaration apply the
[module declaration checks](#format-safe-parts-of-a-damaged-revision)
to the committed kind, name, type and exact initializer marker. Match
the empty `MissingInitializer` to the declaration's own semicolon. Detach
the finding into the revision owner while the parse session is live.

| Written declaration | Initializer marker |
| --- | --- |
| `val`, `const val`, `own region` | `<-` |
| `ref`, `const ref`, `ptr`, `raw ptr`, `const ptr`, borrowed `region` | `=` |
| `view` | `:=` |

The leading piece can be `const`, `raw` or `own`. Retain its full
token span and join both ends to the direct child occurrence. Starting
at the following word would move the qualifier outside the copy.
The parser gives `ref count:T;` no initializer child. The checker owns
the [CoD v0.13.1 requirement to bind a reference](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement).

For an assignment or transfer, use the committed destination and
marker on `Statement.transfer`. The leading occurrence in
`items[名].value <-:+ ;` is `items`. The destination extends through
`value`. Match `MissingSource` to the operation and the entire marker. A reference assignment with `=` expects `assignment source`.
A value transfer with `<-` or one of the five augmented markers expects
`transfer source`. In `count <-:++ ;` the longer operator lacks an
operand. The [chain itself](#visit-missing-operands-before-grouping)
withholds layout. See CoD v0.13.1
[symbolic tokens and operations](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#symbolic-tokens-and-operations).
Whether a destination is writable belongs to checking.

For the first statement in the block, take the end of the written
opening brace as the left boundary. Keep the brace editable so both
`proc f(){` and `proc   f( )  {` can become `proc f() {`. Walk the
block's own statement list. Each preceding statement moves the boundary
to its exclusive end. Require the leading whitespace to start exactly
there. An intervening comment breaks the match.

Require LF in each gap. Copy both gaps and any same-line comment
after the semicolon. The next statement must start at the first token
after the trailing whitespace. If there is no next statement, match
the statement to `Block.last` through its written semicolon. The following
token must then be the group's own closing brace ending at `Block.past`.

For a sole statement, the first member at `Block.body` and the last
member have the same written bounds. Apply both checks. The copy
begins just after the opener and ends just before the closer, leaving
both braces editable. A standalone comment at either join withholds
the view. A nested statement group needs its own verified joins.

**Several findings in one group.** The [routine observer](../workloads/ffe/Blocks.cod)
follows four direct members of the same block. The first two each have
a zero-width `MissingSource` at their own semicolon. Their destinations,
markers and expectations distinguish assignment from transfer. The
third binding has a written integer. The last has a `MissingInitializer`.

After the assignment's semicolon the lexical sequence has one space,
the comment `# }` and one whitespace piece through the indentation of
the transfer. The brace in the comment leaves the group open. The first
copy ends at the start of the next destination. Start the second copy
there only if the previous statement's `next` and its verified following
piece both identify this statement. Its leading whitespace has already
been copied. Check its right boundary as usual, including the group's
own closer when the member is last.

Copying through the last finding as one span would freeze the clean
binding. The [three spans](../workloads/README.md#format-a-file) leave
that binding outside the copies. The same revision owns the separate
message list. An unsupported later operand
error still invalidates the whole set.

**Findings in separate procedures.** In the [three-procedure example](../workloads/README.md#format-a-file)
the first and last blocks each contain an empty child. Each block,
including the clean middle one, also contains the same written binding.
Follow the committed routine list and each block’s own direct statements.
The initializer belongs to the first procedure and the assignment source
to the third. The braces in the trailing comments close neither block.

At the root, use `Unit.statements`. Within a routine the protection
guard still requires an ordinary free procedure. Within a reached
[single-brace group](#keep-damage-on-its-grammatical-owner), use
the actual block and its direct statements. A final expression or
full scope cannot substitute for that group. The [adapter](../compiler/ConcreteProtection.cod)
continues the lexical walk from the previous following token. Only
direct successors on the same list can share a gap.

**Joining and writing.** Match the leading occurrence, its preceding
gap, the written semicolon and the following token on the same list.
At a shared gap, use the next leading token directly. A module fragment
must meet the root. A block fragment must meet its actual parent opener
and that list’s matching close at `Block.past`. Stage all joins privately.
A later mismatch must leave no published resume links.

Each verified leading occurrence receives a `Copy` with the bytes,
ending column and next sibling. A resume can itself carry a copy.
[write_items](../ffe/Format.cod) handles that instruction before
ordinary spacing or separator decisions. Flush any preceding text,
append the copy once, clear the prior token and carry the actual
column forward. Each child list keeps its indentation and sum style.
Returning through its closer preserves the real preceding occurrence
and column for the parent. A width failure anywhere leaves no result.

The next spelling can start immediately. If it would overflow, add LF
outside the span and use the current indentation if it fits, otherwise
start at column zero. The next read includes any added bytes in the
protected gap. A subsequent ordinary break uses the group indentation
and a break before the closer uses the parent margin. When resuming
directly at the closer, any indentation already in the protected gap
stays intact.

The [observer](../workloads/README.md#format-a-file) checks both
revisions and identical second output. The CLI reports the original
findings on stderr and delivers the replacement with status 0.

In `proc f() {val x <- ;   val z <- 2;}` the first binding starts just
after the opener. Its empty initializer is at byte 19. The semicolon is
part of the statement and the three spaces after it are a separate gap.
This same-line example lacks both required line breaks.
In `proc f() {val x <- }` the empty initializer is also at 19. Here the
statement ends at 19 and the block owns the closing brace at `[19,20)`.
A future copy cannot include the unexpected token unconditionally.

Match `Block.first` and `Block.past` to the written [delimiter pieces](#retain-the-written-bytes-first)
on the same revision. Under [CoD v0.13.1 adjacent opening braces](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#adjacent-opening-braces),
`proc f() {{val x <- ;} }` has one full scope. Its two closes at 21 and
23 are separate tokens. In `proc f() { {val x <- ;} }` the routine has
a group containing a scoped statement with its own group. A brace in
a comment supplies neither delimiter.

The [reader](../compiler/Parser.cod) also retains the role of a nested
block in a function's final expression. Compare these two inputs.

```cod
func f() -> UInt64 {val x <- ; {{val x <- ; 7}} }
func f() -> UInt64 {val x <- ; {{val x <- ; 7}}; 8 }
```

In each input the empty initializers at 29 and 42 belong to different
blocks. In the first, `ExpressionStatement.value` is an `Immediate`
with a headless literal whose body ends in `7`. In the second, the same
full scope is on `Scoped.group`. The separator extends that statement
through byte 47 and the outer final expression is `8`. Preserve this
membership before considering any local layout.

## Highlight a damaged revision

An editor must be able to color what the author has written while a
member name and the closing brace are still missing. Consider a buffer
ending immediately after the dot.

```cod
proc f() -> T {
    # inspect
    return item.
```

**Syntax first.** Serve both editors from the [shared CST](#format-one-revision)
as soon as syntax is available, even on a failed read or while an import is
unavailable. Keep the written opener, comment, `return`, identifier and dot
as separate occurrences. A missing name or closer can have a diagnostic
site but has no text to color. Preserve the revision and CoD v0.13.1
[byte spans](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#byte-positions-in-a-revision)
around damage. A traversal that requires matching delimiters or visits only
published declarations would lose the unfinished body. Retain recognizable
tokens and comments in skipped text as well as later recovered code.

```cod
val missing <- ; # keep
proc later() -> UInt64 { return 7 }
```

Keep both the semicolon and the comment. The missing initializer
must not take either site or prevent coloring `later`. Keep damaged bytes
in the snapshot without assuming every span is valid UTF-8. Building a
syntax display grants no authority to publish a successful compilation.
[Layout safety](#format-safe-parts-of-a-damaged-revision) is determined
separately for each affected span.

**Refine the same occurrences.** Overlay only current facts from
[the source module's CoD IR](CompilerState.md#display-the-source-modules-answer).
Keep syntax classifications wherever facts are absent, failed or stale.
For example, if a dependency changes while this buffer stays open, fall
back to syntax for affected names until the new analysis is ready. A late
answer must pass the [revision and analysis checks](CompilerState.md#update-an-editor-session).
Use one LSP semantic token provider for both stages. Where supported,
refresh the syntax result with the combined answer. A refresh containing
just resolved names would lose the comment and the rest of the syntax.

**Current limit.** At [a3f9c5f5](https://github.com/e-wrks/cod/blob/a3f9c5f5b9386a5fcea1f3e35ad6de99afbb8174/compiler/Concrete.cod#L431-L450)
both examples returned `Damaged`. After the parse session ended,
`partial.syntax.first` was null for the unfinished routine and named
`later` for the missing initializer. The CLI returned 1 with empty stdout
in both runs. It reported a missing identifier at 3:17 and a missing
initializer at 1:16. The partial tree keeps the revision, owned snapshot,
committed syntax and projected calls.
The caller keeps the rendered diagnostics. At that revision the reader
returned before building the occurrence sequence.

The [lexical observer](../workloads/ffe/Lexical.cod) now finds the
opener, comment, `return`, `item` and dot in the first example and the
semicolon, comment and `later` in the second. Both reads still fail.
These sites can support syntax coloring. Classification for an editor,
structured error nodes and semantic refinement remain open.

**Editor boundary.** Share this two-stage service between Zed and VS Code.
Keep native adaptations in [cod-mate](https://github.com/e-wrks/cod-mate)
limited to verified editor needs. Full coverage by a separate Tree-sitter
grammar is outside the plan. Before removing existing support, check
startup, disabled or unavailable service, bracket handling inside strings
and comments, and ordinary editing in each editor. No installation trial
or removal is part of this work. Neither highlighting stage is a prerequisite
for [independent self-hosting](Bootstrap.md#what-each-build-establishes).

## Complete the production parser

The complete production lexer and parser is the first milestone toward
[independent self-hosting](Bootstrap.md#what-each-build-establishes).
Read the real `cfe` entry and its selected dependencies first.
Both commands share the production lexer and parser built on
[bundled pcl](../bundled/pcl/Inventory.md). Fix any gap that blocks
this build or changes its meaning. Keep the remaining coverage criteria
below for delivery and resume peripheral cases after self-hosting.

A maintainer adding a checked callback must be able to distinguish
`throws` on the callback from `throws` on the enclosing routine. The two clauses
can name the same exception. Replacing both spans with the outer one
would still print the right name. Read both sites after the parse run
ends, then damage just the inner type. The enclosing parameters, outer
clause and a later independent error must remain available.

Track each gap from its caller to a verified revision in the
[reader inventory](../compiler/Inventory.md#completing-the-production-parser).

1. **Cover the release.** [CoD v0.12.1](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/README.md#scope-of-this-edition)
   specifies individual forms. Work through [source](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md),
   the other [language chapters](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/README.md#specification-chapters)
   and [public library interfaces](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/README.md#builtin-modules-and-bundled-libraries).
   Check token boundaries, nesting, source spans and the retained tree.
   Include combinations absent from today's compiler sources. Leave type
   checking, lifetime proofs and execution of input programs to their
   owning stages.
2. **Recover through the input by default.** Use [pcl commitment and recovery](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Parser.md#committing-to-a-production)
   to keep a located error in the [expected role](#recover-in-the-expected-role).
   Preserve later independent findings and reject the damaged read.
   Inspect the retained revision after return and again after repair.
   Check a failed dependency and a checked I/O departure separately.
3. **Read the project in its actual worlds.** Follow requests and
   re-exports, merge contributions to the same identity in the
   [receiving module world](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Modules.md#a-type-in-the-receiving-module-world)
   and keep permissions per route. Trace both aliases of one declaration
   and unrelated declarations with identical spellings. Check operator
   grouping under [both selections](../workloads/worlds/README.md) and
   [competing providers](Packages.md#resolve-the-dictionary-before-reading-its-implementation).
4. **Build the changed reader.** For each new implementation dependency,
   translate the parser, pcl and the caller that exercises it. Check the
   observable operation, including failure and cleanup. Extend the seed
   when authoring the implementation requires it. Run the [frontend
   checks](../workloads/README.md#check-the-production-path) and
   [clean builds](HaskellSeed.md#evidence-for-each-stage) on the
   integrated changes. Count grammar evidence and seed execution separately.

### Recovery before self-hosting

Prioritize valid released forms and building the compiler. Until
[independent self-hosting](Bootstrap.md#what-each-build-establishes)
succeeds, use pcl's existing commitment and recovery operations at a
boundary the enclosing grammar already knows. Keep the smallest
located gap that identifies the missing part. Continue through the
input by default, report later independent errors and fail the read.

For example, in [an opened parameter list](../compiler/Inventory.md#an-open-list-before-the-result),
the parameter consumes its own callable arrows. The routine can then
use its result arrow to locate a missing `)` without consuming the arrow.
A missing callback exception type can occupy the same byte position.
Retain both roles, the outer result and the bad initializer that follows.
A valid [open slice](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Iteration.md#range-and-slice-values)
instead omits a bound by design. It needs ordinary syntax coverage.

Revisit ambiguous repairs, speculative searches for a better edit,
cascade refinement and editor explanations after successful self-hosting.
This timing leaves the [pcl contract](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Parser.md)
and existing diagnostic guarantees intact.

## Use the compiler to improve pcl

Start with [three proposed rules](GrammarRules.md) and derive the
library and seed operations from the CoD an author should write.
Check each capability through its caller.

Use the production lexer and parser shared by `cod` and `cfe` to develop
and demonstrate **industrial reliability and excellent authoring ergonomics
in pcl**. Exercise the library under real edits, failures and load. A grammar
author should be able to see which alternatives can retry, which delimiter
a rule owns and where recovery resumes by reading the rule.
Use the same [bundled pcl](../bundled/pcl/README.md) available to other CoD
programs. Keep the [language contract](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/Parser.md)
and the [delivered subset](../bundled/pcl/Inventory.md) distinct.

Take a real change. In [LocalTypes.cod](../workloads/projects/types/LocalTypes.cod)
the first `const` below starts the binding. The second restricts target access.

```cod
using "ASCII"
const ptr first:const ASCII in here = null
```

A module that also publishes a name `const` can expose a silent error.
Consuming that name as a selector leaves a plausible mutable pointer
declaration. Check the omitted selection, the start of the binding and the
[separate target qualifier](../workloads/projects/README.md#read-a-typed-local-reference).
An explicitly grouped selector still selects the name. The same decision
about a following binding matters when an earlier selector is damaged.

At [07b1ea4](https://github.com/e-wrks/cod/tree/07b1ea46f65c5c77e6585773b78726ff13db2329/compiler),
`Parser.cod` and `Formation.cod` contain 7,800 of 9,035 compiler lines.
Of 164 parser routines, 83 explicitly take `SourceBytes`, `ParseSession`,
`Diagnostic` and `Lexeme` together. The reader already uses `during`,
`item` and `with_recovery`. Its local `comma_list` has 13 calls, while
`binder_list` and `type_arguments` each drive another loop. These are
places to inspect. Judge the change by the work an author can remove,
without file size or combinator quotas.

### Compose production rules

Make pcl combinators the ordinary way to express grammar composition.
Use them in the rules that perform choice, sequencing, optional input,
repetition, lookahead, commitment and recovery. Show the composition
inside the grammar as well as at its entry.

- Let [choice](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/Parser.md#backtracking-at-choice)
  own retries. Probe without publishing when only a decision is needed.
  Commit at the distinguishing evidence in the appropriate
  [recovery item](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/Parser.md#committing-to-a-production).
  Keep the failure position separate from the restored cursor. An abandoned
  selection must never request a module.
  [Checkpoint restoration](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/Parser.md#transactional-parsing-state)
  leaves arbitrary writes intact. Keep draft results private until the rule
  can publish them. A retry must see the token at the restored cursor.
- Share the progress and separator logic for
  [comma lists](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#comma-separated-lists).
  Leave the legal empty case, required first item and recovery role with
  the production. In [ParentGap.cod](../workloads/projects/types/ParentGap.cod)
  `<: [K,,V]` needs an empty parent name and a separate missing argument.
  The opening bracket still starts the list. A trailing comma adds no argument.
  A missing item can have zero width. Consuming the separator can supply
  progress for that step. An unsuccessful probe for the closing delimiter
  must leave the item's diagnostic intact.
- When an ordinary operation needs repeated arguments, manual restoration
  or duplicated hint handling, show the awkward call and the intended CoD
  spelling. Improve the general operation in pcl and use it in the compiler.
  Check an independent caller through the public selection when that interface
  changes. Show the smallest migration if a caller must change. Keep CoD
  token kinds and syntax nodes in the compiler. Identify seed limitations
  and proposed changes to the published contract separately.
- Keep a procedure, loop or recursion when the actual caller makes it clearer
  or measurement shows a material cost. Explain the trade-off at that rule.
  A byte scan or reduction under a selected vocabulary can have such a reason.
  Preserve the same session, commitment and diagnostic behavior.

### Keep grammar decisions in the rules

**Anti-pattern.** The withdrawn `InputQuery` experiment needed a mutable
record, an initializer and a knowhow implementation for each new kind of
grammar observation. The caller then interpreted the output flags.
Using those flags to manage choice, retry or commitment would duplicate
pcl's work and spread one decision across several declarations.
A failed arm could leave an ordinary write visible to the next arm.
An offset of zero can even refer to a different input in a nested parse.
Reject this design under any name, including as a private compiler layer.
There is no such pcl interface.

Start with the result a caller needs. In [Requests](../workloads/rules/Requests.cod)
the two rules return the extension grant. Both succeed on their own keyword.

```cod
action request in G = (using_ <|> import_) >>= module_name
```

The `false` from `using_` reaches `module_name`. A missing quote then fails
at the name. Moving the name read inside both arms would let the choice
retry the other verb. The [quota example](../workloads/rules/Fields.cod)
needs a different boundary. On `on?`, retry can find the legacy form.
A `cut()` after the two letters commits the quota form when the policy
requires it. No caller needs to interpret a flag to restore a checkpoint.

For a grammar edit, write the lexical and grammar functors and their
composition first. Use `look_ahead` when success should leave the input
for another rule. Leave retry to choice and commit only on distinguishing
evidence in the relevant recovery item. In [selection](../compiler/grammar/Selections.cod)
the opening brace after a path commits a grouped selection. Keep the
request private through its closing brace. On damage, check the offending
span, absence of an abandoned dependency and the next independent finding.
Ordinary lexical records, knowhow operations and scanners remain useful
for their own jobs. A [revision](../workloads/revisions/Compare.cod) pairs
bytes with their line index for a location lookup.

### Read words in their grammatical role

CoD v0.12.1 [Reserved words](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#reserved-words)
settles the earlier return, assertion, identity, case and clause questions.
The scanner supplies one whole word. [TokenReader](../compiler/TokenReader.cod)
tests its exact bytes when a rule needs an ordinary name. This also
applies to an alias, a label and the name following a dot. Keep the
word available to rules that require it. For example, `(not)(x)`
uses the explicit operator form. A symbol named `@not` stays a symbol.
A view binder cannot rescue a reserved type name in an earlier result.

After `x == lo ..` an `and` continues the expression. Taking it as a
stop would move `q()` out of the short-circuit path. In `x is not`
both words belong to identity. The missing right operand is at the
following delimiter. In `f(cb -> O)` the argument has a label.
In `f((cb -> O))` the group encloses a projection. Parentheses
do not turn a reserved word into an ordinary name.

### Commit only at a double opener

Apply [Adjacent opening braces](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#adjacent-opening-braces)
at a body choice. The two token spans must touch. Looking only at
successive significant tokens would move an exception handler across
a callback boundary. A nested group can begin immediately after the
pair. Read each closing brace at its own depth. A comment before a
close changes no ownership. Keep the opening of a fixed list with
its caller, including the outer brace of `return {{ k } -> x }`.
See the [retry workload](../workloads/delivery/README.md#which-invocation-retries)
for an observable difference in the handler reached.

### Read committed inputs once

For the [cap procedure and exit reader at 295014a](https://github.com/e-wrks/cod/blob/295014a4128164441c1c5cb51ab60376cef8dbab/compiler/Parser.cod#L4998-L5007),
an author extending the supported input forms has to edit a token scan
as well as the actual rule. Split the decision by what remains possible.

* In `using "./N.cod" X as effect @score(x:T)`, the alias can end at
  `effect` and the following expression can be a call. The exact
  [method arrow](https://github.com/e-wrks/cod/blob/295014a4128164441c1c5cb51ab60376cef8dbab/compiler/Parser.cod#L3430-L3437)
  changes the reading. Probe on another lexeme without registering a
  finding, publishing a request or moving the real cursor.
* In `cap C { proc @score(x:T) }` the member is committed.
  The same applies to `here @reject(site:UInt64) -> ⊥`.
  Read the inputs into the retained signature once. Keep parentheses
  with [`Reader.round`](../compiler/grammar/reader/Reader.cod), progress and separator consumption with
  [pcl's `separated`](../bundled/pcl/README.md#read-a-separated-list),
  and the zero-width position in `(,)` with the input rule.
  [CoD v0.8.8 comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists)
  also admit `()` and `(x:T,)` here, each without a missing item.

Deleting the committed pre-scan alone fails. In a disposable reader at
[#470](https://github.com/e-wrks/cod/tree/38b8b32a6c6f988bd0d8e9938944397b8535eb65/compiler)
`ref x:T` reached the broader parameter reader, then formation silently
dropped the member. A missing input already has a finding. A real input
outside the supported subset needs its own diagnostic. `ref:T` is a
valid label and `x:ref` has a type-name finding.

Compare the ordinary `method_inputs` path with a restriction on the
retained syntax against a dedicated plain item under `Reader.round`.
The latter duplicates part of the parameter grammar and can misreport
`ref x:T` as a missing colon. Checking only at formation lets an outline
reader miss the limitation. Prefer a local syntax check that preserves
the signature and next member, diagnoses the limitation during collection
and prevents admitting an unsupported contract. Check [CapInputs](../workloads/projects/writers/CapInputs.cod),
both tentative readings, later independent errors and withholding a
damaged provider. No new separator operation is needed for this caller.
A list ending at the exact token `->` presents a different question.
A single closing rune `-` would also match a longer operator.

### Borrow the state a grammar rule needs

At [295014a](https://github.com/e-wrks/cod/blob/295014a4128164441c1c5cb51ab60376cef8dbab/compiler/Parser.cod)
113 of 245 routine heads explicitly take all four types below, including
the saved diagnostic in `recover_selection`. Counting only the literal
argument names would miss that distinction.

| State | Who needs it |
| --- | --- |
| `SourceBytes` in I | The scanner reads the immutable revision. The result can outlive this parse. |
| `ParseSession` in P | pcl owns the cursor, checkpoints, cuts and registered findings. |
| `Diagnostic` in P | The current failure can be replaced. Recovery may need the original separately. |
| `Lexeme` in L | [TokenReader](../compiler/TokenReader.cod) refreshes the current token on advance or restoration. Tentative scans need independent scratch. |

[`during`](../bundled/pcl/Parsing.cod) already borrows the source, line
index, session and diagnostic in the private `Parsing::@active`. The CoD
lexeme belongs in the compiler. A useful target for the author is
`method_inputs(inputs, reader)`, with the same borrowed reader used by
the list and token operations. Keep output storage and tentative tokens
separate. A lexical record can group these references. It cannot restore writes to a
token on rejection. Check [transactional parsing state](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Parser.md#transactional-parsing-state),
nested calls at equal offsets and refresh on retry.

A private `view Reader[owner I, owner P, owner L]` over these fields hit
[a seed restriction on allocating view formals](https://github.com/e-wrks/cod/blob/38b8b32a6c6f988bd0d8e9938944397b8535eb65/Seed/Form.lean#L974-L979).
Changing P to `const owner P` loses a real permission. `missing_name`
records an expectation and [registers a snapshot](../bundled/pcl/Session.cod)
in P. The [allocator selection](https://github.com/e-wrks/cod/blob/38b8b32a6c6f988bd0d8e9938944397b8535eb65/Seed/Form.lean#L235-L255)
must identify the actual backing through a component and verify the
caller's authority for that role. A writable field by itself cannot grant
allocation. Implement that support for the allocating lexical record
formal. Check a real grammar edit through the token operations, including
remaining explicit arguments, access checks, recovery and cost.

A disposable comparison installed a second private view in
`declarations` and read its components from a committed cap input.
It translated and matched the plain item's success or failure on twenty
inputs. It still repeated component access and introduced an implicit
requirement. Direct symbol access also needs a procedure. Both
`missing_name` and `recover_selection` are functions. Keep pcl's active
record private and make the explicit borrowed reader usable. Review any
new public pcl operation with an independent caller.

### Recognize the complete dot spelling

For a member wildcard, accept exactly `..`. The first alternative in
[member_list](../compiler/grammar/Selections.cod) checks the complete
[lexeme](../compiler/Lexer.cod) before calling `advance`. It saves both
endpoints before the next scan. Matching a prefix with `token("..")`
alone would consume two bytes of `..=` or `...`.

**Previous baseline.** CoD v0.8.6 [includes ASCII dot in Symbol](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#unicode-names-and-operator-characters)
and requires the [longest symbolic run](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#symbolic-tokens-and-operations).
At [764ab34](https://github.com/e-wrks/cod/blob/764ab340fa307d603507e65302fb734d31b3599d/compiler/Lexer.cod#L94-L133),
`a.+b` has a single `.+` between the names and `1..=-3` has a single
`..=-` between the digits. The digit reader handles integers only.

**Current compiler baseline.** [CoD v0.8.8](https://github.com/e-wrks/cod-lang/releases/tag/v0.8.8)
retains the v0.8.7
[dot tokens](https://github.com/e-wrks/cod-lang/blob/v0.8.7/spec/Source.md#dot-tokens).
Keep the [seed reader](../translator/src/CoD/Body.hs), [production lexer](../compiler/Lexer.cod)
and [pcl character predicates](../bundled/pcl/Characters.cod) aligned.
Dropping dot from the operator alphabet alone would split the wildcard.
Recognize the longest of `.`, `..`, `..=` and `...` outside numerals.
In `1..=-3` the inclusive marker occupies bytes [1,4) and leaves the sign.
The production lexer retains both decimal points in `1.5..=2.5` and the
exponent sign in `1.25e-3`. The seed diagnoses these unsupported numerals
at their first digit. Check `.+` and `+.`
in both operator declarations and expressions, and preserve the middle
dot in `a·b`. Check the [pcl predicate and literal parser](https://github.com/e-wrks/cod-lang/blob/v0.8.7/spec/libraries/Parser.md#rune-predicates-and-lexemes)
independently. A retried wildcard must still see the complete token.

### Separate the compiler modules

Split by responsibility and restrict each module's selections and
publications. The dependency direction should be visible in the CoD sources.

| Responsibility | What a caller needs |
| --- | --- |
| Reading input and tokens | Revision bytes, locations and lexical operations independent of declarations and fixity. |
| Recognizing syntax | Composable rules over one parse session, producing located syntax, requests and pending operator chains. Keep mutable drafts private. |
| Forming a module world | Resolve requests, merge contributions by identity and publish the permitted view. Separate file discovery from decisions about bindings and permissions. |
| Grouping expressions | Reduce saved chains with the completed vocabulary. Keep the token reader out of the grouping interface. |
| Coordinating a revision | Supply dependencies and sequence collection, formation and grouping. Preserve terminal and recovered findings without [restarting a pass](CompilerState.md#never-restart-a-pass-from-entry). |

Keep a shared decision such as recognizing a binding head in one place.
Put common spelling rules below both grammar and formation so a syntax
rule can check a type name without importing alias resolution.
For mutual recursion between expressions, statements and
callback bodies, keep a genuinely recursive group together or supply a
narrow operation at the point of recursion. Show how a nested callback
returns to its enclosing call. Avoid cyclic selections and a common mutable
record that exposes every phase to every rule. Preserve
[one region per world](CompilerState.md#one-region-per-module-world) and the
lifetime of each retained revision.

### Design the namespace interface

A project reader should be able to select `"compiler"`, allocate a syntax
tree, read a project, check the result and use the retained unit. Provide
that interface in `compiler/__modu__.cod`. Select and publish the operations
and types needed for the workflow from their defining modules. A change to
file discovery or binding resolution should leave the reader's selections
alone. Keep mutable drafts and the request machinery out of that interface.

Use [a directory tree of narrow interfaces](CompilerModules.md) when
separating responsibilities. Assemble each namespace in its own
`__modu__.cod`. Select private descendants by name through explicit
relative paths. Keep ordinary implementation files private. Share
an operation through a lower namespace when several rules need it.
Describe each interface with a
[module doclet and default group](https://github.com/e-wrks/cod-lang/blob/main/docs/IdiomaticsGuideline.md#publication-and-module-documentation).
Preserve established direct clients such as specialist observers of
syntax records and published pcl children. A new combinator reaches
users of `"pcl"` when the [namespace entry](../bundled/pcl/__modu__.cod)
publishes it.
[CoD v0.8.8 public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#public-selectors)

Review the boundary with a client that selects its compiler names only
through the namespace. A helper import elsewhere in a large example can
mask a missing export. Check that a client can pass the retained result
to a specialist using the original type, and that selecting an internal
helper through the namespace fails. Keep the implementation modules
independent of the entry that publishes them.

### Accept an architecture change

Start with an edit to a working rule. Show the result, the point of
commitment and the recovery path in the proposed CoD before changing
the seed or pcl. Reject [mutable flags that reimplement parser choice](#keep-grammar-decisions-in-the-rules).
Continue the module split before expanding syntax. Check the shared
list rules and the selector versus binding decision through the production
reader as their callers change.
Apply the [compiler-wide maintenance priority](Bootstrap.md#maintaining-the-compiler-in-cod)
to these three questions.

1. **Can an author change a rule locally?** Compare a real edit before and
   after, such as recognizing the binding above. Show the calling code,
   decisions and modules touched, repeated arguments or control flow removed,
   and what still has to be repeated. Identify the pcl improvements used by
   the compiler and justify remaining procedural paths. Show which unrelated
   modules no longer need to change. For a list rule, a reader should see
   whether the first item is required, who consumes the close and how a
   missing item differs from a legal trailing comma. Check what an independent
   grammar author must learn or reproduce to use the same operation.
2. **Does the same program keep its meaning?** Read the compiler's own
   current sources and real projects through the [file-backed path](#locate-a-span-in-the-read-revision).
   Compare clean, damaged and repaired revisions. Inspect the affected tree,
   byte spans, ordered diagnostics, progress, hints, commitment and later
   independent findings. Check selection isolation, [grouping](#group-with-the-selected-vocabulary)
   and a dependency edit where relevant. A recovered file with errors still
   fails. Keep earlier results usable through another read and release.
3. **Does the cost hold up?** Compare the same fixed inputs and edits on
   identified revisions with matching toolchain, build settings and owner
   widths. Report workload size, timing method, parse throughput, edit time,
   peak live storage and allocation behavior. Separate grammar setup from
   repeated use and distinguish parsing from project I/O and formation.
   Exercise growth and cleanup on affected failure paths. Use the previous
   build to measure the effect of the edit. Say which implementation, if
   any, provides a hand-optimized comparison for equivalent work.
   When both designs meet the machine performance target and preserve
   behavior, let the answer to the first question decide.

Development supplies the before and after evidence with the PRs. Design
reviews the actual caller and dependency changes at each stage. Reuse
[current build and workload checks](../workloads/README.md#check-the-production-path)
and the [reader inventory](../compiler/Inventory.md).
Record unresolved coupling, usability and cost issues alongside syntax coverage.

## Locate a span in the read revision

Read the original bytes through the [bundled file API](Native.md#reading-compiler-source-files). Keep the bytes and line starts together for the lifetime of that revision. In ordinary CoD, record zero and the byte immediately after each LF. Reuse [pcl's locator](../bundled/pcl/SourceStorage.cod) with those bytes and that index for each finding. Preserve [one-based byte columns](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/BuiltinModules.md#source-locations). Splitting text into normalized lines first can move every later span.

**File-backed acceptance.** Read a real file containing `a界!\r\n界🚀!` through the compiler's bundled API path. The CR and LF occupy bytes 5 and 6. The second line starts at 7 and the final `!` at byte 14 is at (2, 8). Check the original span as well as the coordinates. A reader that drops the CR can report the same coordinates for a different byte offset. Check that a read failure releases acquired resources and reports the input failure.

**Current coverage.** [Files.cod](../compiler/Files.cod) reads editable regular files through the [shared POSIX path](../workloads/files/README.md). [SourcePosition.cod](../compiler/SourcePosition.cod) indexes the acquired bytes in CoD. The [file-backed caller](../workloads/sources/README.md) checks both CRLF spans above, retained trees across an edit and a separate outline of the compiler's syntax declarations. The [array caller](../workloads/revisions/README.md) still accepts borrowed input. The [project caller](../workloads/projects/README.md) discovers explicit operators, types, free families and reference symbols under a project root and a bundled root at committed requests. The [compiler project](../workloads/projects/README.md#read-the-project-driver) reads the compiler sources through the installed [pcl entry](../bundled/pcl/__modu__.cod). The [parser edit](../workloads/projects/README.md#read-the-compilers-parser) keeps three revisions live through discovery and grouping. Smaller projects exercise competing providers and re-exports. [Both commands](../compiler/Inventory.md#the-command-entries-read-themselves) now deliver findings from those reads. General package lookup remains open.

**Byte roles.** The compiler and pcl share the [v0.8.8 byte operations](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Bytes.md).
The [reader inventory](../compiler/Inventory.md#trace-a-byte-position)
traces the offset axis and shows where a consumer needs a length.
On the fixed 43-file compiler graph at `bee88bc`, including its damaged
and repaired variants, the checked operations increased median CPU time
per read by about 30% over `906907c` with GCC at `-O1`. Six alternating
batches of ten reads per revision took 106–107 ms before and 139–140 ms
after. Peak live regional backing stayed at 3,863,386 bytes across the
three retained revisions. This comparison includes file input and
formation. It measures the same source bytes in both readers. Keep
the checks when evaluating ways to reduce generated call overhead.

## Keep progress for one module

A child can fail while its caller is still reading a declaration list.
Giving both the same flags would turn the parent into an origin. Putting
the flags in a parser checkpoint would let a retry forget an earlier
committed cause. Following the [CoD v0.9.0 example](https://github.com/e-wrks/cod-lang/blob/v0.9.0/design/SymbolicDynamicScope.md#keeping-diagnostic-progress-across-parser-calls),
[Progress.cod](../compiler/grammar/Progress.cod) keeps both fields on
a private bits symbol of `Grammar extends Parsing`. Each `with_progress`
[initializes](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Calls.md#initializing-a-bits-symbol)
one fresh value. The helper [edits the installed field](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Calls.md#writing-a-field-of-an-installed-bits-value)
and synchronous return restores the earlier installation.

[Revision](../compiler/Revision.cod) owns the scope for `read_module`
and `parse_unit`. Keep collection, formation, grouping and the decision
to publish inside it. Both operations return one finished bundle in
the run's P. Visit that bundle before P retires. The temporary default
check for `parse_unit` uses the [callback's own here](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#lend-a-local-from-its-declaring-full-scope).
[Parser](../compiler/Parser.cod) starts a separate scope for
`read_outline`. A [direct collection caller](../workloads/declarations/README.md#discover-requests-before-dependency-lookup)
supplies its own scope. None of these clients needs access to the symbol.

Inside `during`, `collect` calls `note_syntax` before handing each committed
request to the caller and after the outer `item`. The [pcl query](../bundled/pcl/README.md#observe-registrations-in-the-current-run)
answers whether the active history has registrations. Passing the whole
session to the helper also permits that test but exposes the cursor,
history and retry machinery. Pass only the completed outcome to cover
a terminal rejection independently. Neither observation registers
a diagnostic.

For a [misplaced case item](../workloads/projects/README.md#keep-a-misplaced-call-between-real-arms),
ordinary syntax collection can succeed. Keep its statement with
the case. A private link in the draft makes each such item available
for local checking when its enclosing declaration or statement commits.
The project reader receives these items after `during`. It reports each
placement once even if operator grouping fails. The syntax-only
`collect` caller still sees ordinary errors inside the call. A speculative
suffix, a selector probe or a later abandoned routine cannot contribute
a placement to this read.

A [two-request read](../workloads/declarations/Check.cod) starts clean.
Only the second acquisition sees the missing initializer between them.
Both missing-path reports wait for formation. The first absence already
sets `reported_here` before the second request.

[Discovery](../compiler/Discovery.cod) returns the file route it recorded
at the committed request, or null for a resource. The
[coordinator](../compiler/Revision.cod) observes that outcome immediately
for progress. A conflict and a failed child can both explain an absent
receiving name after normal lookup. Keep their written requests for
diagnosis without granting a binding or retaining the resolver's route.

* A final path failure or a provider conflict is local. So is the edge back to a reading ancestor
  in this synchronous traversal. In-progress status alone would not prove
  a cycle under concurrent acquisition. Presence without a supplied read
  also gives the specialist caller a local failure.
* A completed read without usable entries sets `dependency_failed`.
  Keep `reported_here` unchanged. A completed clean read with an empty
  table can still fail later when the client requests a particular name.

A project miss followed by bundled success, a presence probe alone and a resource
request do not decide either failure. The two flags accumulate independently
for the current installation. Grouping and the default checks finish before the
only propagation report enters this run. Until then all registrations
are local. A terminal failure is already local even without a registration.
The synchronous reader discovers dependencies after starting the
requesting file. It continues through the end or a terminal failure.
Stopping at the first failed child in the [two-client read](../workloads/projects/README.md#keep-the-current-parse-session-private)
would lose the second client's errors and the independent legal use.

[Revision](../compiler/Revision.cod) saves the run's cursor as a byte
offset in the retained source. A visitor can locate the stop after
the run retires. A last selection can reach the byte size with a failed
dependency. A missing brace can also leave the cursor at that size.
The [grammar](../compiler/Parser.cod) returns normally only through
`end_of_input`, so `complete` requires success at the byte size.
A terminal failure there leaves the revision partial. A complete
revision with a dependency report still fails `parsed_cleanly`.
The cursor alone cannot establish completion or resume a run.

## Report a failed dependency

The [damaged compiler read](../compiler/Inventory.md#integrated-reader-after-the-grammar-split)
produced 204 findings across 37 files. Three came from the edit in
TokenReader. A reporter needs the originating findings even when the
entry depends on that revision through several other files.

**Coordination decision.** Start recursive discovery from a committed
request, such as the present arm of [read_request](../compiler/grammar/Selections.cod).
An abandoned choice or recovered null must not open a file. Keep the
current package routing, handling of in-progress requests and reuse of
shared reads under CoD v0.9.0 Modules, [Project roots and entry files](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Modules.md#project-roots-and-entry-files).
Defer the receiving world's formation and grouping until
the relevant facts are available.

[Selections](../compiler/grammar/Selections.cod) calls the supplied operation
after linking the request, updating the tail and counting the publication.
An outline supplies an empty operation. [Revision](../compiler/Revision.cod)
instead connects the operation to [Discovery](../compiler/Discovery.cod).
The selecting file's bytes serve both discovery and formation. The
[resource test](../compiler/formation/Requests.cod) on the same written
span keeps even unknown `std:` resources out of file lookup.

The caller gives `parse_source` one empty `Resolutions` sequence in D. Recursive
reads share the acquisition set there, with independent sequences. Save the
answer at acquisition, including parent access on a successful read.
A pointer to the changing publication alone could turn an observed cycle
into a successful selection when that file finishes. Discovery still owns
the lookup diagnostic. Its `deliver` consumes one answer at the matching path offset when
formation reaches that request. It reports a local lookup failure, leaves
a failed provider for the file-top report or lends the observed entries
and parent access to `select_group`. A complete request can fail while
selecting its members. The [receiving-world transaction](CoDIR.md#commit-the-selected-group-together)
keeps such a request for diagnosis without admitting its names, grants
or ranks. The sequence must be exhausted before grouping. It lives
until D retires. It cannot supply a retained dependency revision.

**Standalone publication marks.** When a completed provider has no
usable entries, keep the failed request in the receiving syntax owner N.
At a standalone mark, look for the real local entry and search the fresh
families as usual. Only the final absence can be a consequence of the
failed read. Match the local spelling of an explicit selection and its
written role. A symbol identity alone leaves either role possible.
A renamed selection gives no evidence for the old name. An omitted list,
a wildcard and a publication-only request give no explicit local name.
See CoD v0.9.0 Modules, [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Modules.md#public-selectors).

The [request comparison](../compiler/formation/Requests.cod) suppresses
that one missing-name finding. It creates no entry and confers no access.
Real conflicts and kind errors remain visible. For nested selections, a cap symbol
can supply the written short name. Either role is possible until the
contract is known. An explicit member alias can bind a knowhow operation
under the receiving spelling. Without an alias a named or operator member
could instead be a type member check that binds no free name. Preserve
that independent miss. See CoD v0.9.0 Modules,
[Selecting method families](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Modules.md#selecting-method-families)
and [Selecting cap members](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/Modules.md#selecting-cap-members).

**Grouping with a failed request.** In the [edited project](../workloads/projects/README.md),
the reader cannot group `a ⊙ b + c` after the file defining the rank
fails. First use the actual vocabulary, or the selected free family for
an explicit bracket call. On a miss, [formation](../compiler/Formation.cod)
can explain the absence by the same written receiving name and role as
for a standalone mark. An admitted operator family, including a selected
knowhow operation, still needs its own rank for infix use. Compare the
entire token. A failed selection of `⊗` cannot explain `⊗+`.

This affects only the missing spelling's diagnostic. [Grouping](../compiler/Grouping.cod)
keeps the result `Ungrouped` and checks later spellings independently.
The failed dependency still prevents publication. See CoD v0.10.0
[Symbolic tokens and operations](https://github.com/e-wrks/cod-lang/blob/v0.10.0/spec/Source.md#symbolic-tokens-and-operations)
and [Selecting user-defined infix operators](https://github.com/e-wrks/cod-lang/blob/v0.10.0/spec/Modules.md#selecting-user-defined-infix-operators).

**One path per dependent.** Keep one link in the current read to a
completed failed publication in D. Each completed publication records
the number of further edges to its cause as `DependencyDepth`. Using a
source offset or the number of requests to compare two routes would
favor a short spelling or a small file. Replace the link only for a
strictly smaller depth. The earlier request wins a tie. Completed links
lead to earlier completions, so the reader needs no path search. A
synchronous back edge is a local error and never becomes such a link.

Gate publication on `!dependency_failed()` before the default checks.
An unusable file can still have an independent bad default. After
those checks, record local causes and add one custom finding at [0,0)
for the chosen route. The bundle fails this revision even when the
note is its only error. A file with a local cause keeps its own note
but ends the path for its parents. Render the chain with the same
[package prefixes](../compiler/formation/Paths.cod) as a declaration
origin. The link uses path bytes in D and outlives the child's run.
It cannot replace [retaining that revision](CompilerState.md#keep-a-request-connected-to-the-revision-it-read)
for later source visits. The [project observer](../workloads/projects/Read.cod)
checks the recorded paths and the original and repaired inputs.

Give each module read its own installation of diagnostic progress.
A dependency failure sets `dependency_failed`. Only finding a cause in
this module sets `reported_here`. Both survive parser rollback within
the read. A child has its own flags. Merely receiving failure or adding
a propagation note cannot make the parent an origin.

- Preserve established work and independent findings in file order.
  Skip unstarted known dependents. A module reporting a local cause
  continues. One with only propagated failure may stop at a natural
  top-level boundary. Keep partial syntax and the actual cursor.
  Never manufacture EOF, a terminal parse error or a usable publication
  for that stop. The compilation fails.
- Suppress cascades attributable to missing dependency facts. Give each
  affected dependent one file-top finding showing a direct or indirect
  path. Replace the recorded path when a shorter one is observed.
  No enumeration or global minimization is required. Parallel schedules
  can differ in the work started and additional findings reached.
- For a known inaccessible declaration, issue a located error at the
  initiating use and a located error at the definition. Each points to
  the other in its [own revision](CompilerState.md#keep-a-request-connected-to-the-revision-it-read).
  Show the written spelling and canonical qualified origin under CoD
  v0.8.9 [Declaration identities](https://github.com/e-wrks/cod-lang/blob/v0.8.9/spec/Modules.md#declaration-identities).
  For methods follow [Method identities in error reports](https://github.com/e-wrks/cod-lang/blob/v0.8.9/spec/Modules.md#method-identities-in-error-reports).
  Keep the project error prominent even for a widely used bundled
  definition. The definition can say
  “Not exported, conflicting with public access requested from Private.cod:1:38.” An unresolved name
  alone supplies no such definition.

For a private cap denial, [formation](../compiler/Formation.cod) records
the position of its committed registration. It runs after grammar choices
have finished. This position has meaning only in the selected history.
[Project.analyze](../compiler/Project.cod) keeps the reached text before
visiting the bundle. At a matching byte it checks that the registered
snapshot `is` the visited diagnosis. See CoD v0.10.0
[Reference identity](https://github.com/e-wrks/cod-lang/blob/v0.10.0/spec/Source.md#reference-identity).
Another registration can have identical contents. A terminal issue has
its own snapshot. Neither should acquire the link. The visit finishes
before the run is changed or disposed. No history loan enters the document.

The same successful match adds the requesting text and site to the
[document's conflict list](CompilerState.md#keep-a-request-connected-to-the-revision-it-read).
Group by the reached provider and its declaration span. Emit one definition
error after the requesting reports, in source order within that provider.
Name the first request on the error and list the others beneath it.
The provider's own bundle and publication remain unchanged. The current
implementation covers selected and qualified private cap members.

These are compiler reporting decisions. Verify them on the private
`Parsing::@active` edit, a diamond with a later shorter path, unrelated
local damage, a rejected selection and a repair. Keep an earlier
revision live while the repair is read.

## Group with the selected vocabulary

For `a ⊗ b + c` let `⊗` multiply and `+` have rank 1500. The same grammar must produce these results for inputs 2, 3 and 4.

| Selected left-associative `⊗` | Grouping | Result |
| --- | --- | ---: |
| 1450 | `2 * (3 + 4)` | 14 |
| 1550 | `(2 * 3) + 4` | 10 |

Publish rank and associativity with the [operator family](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Modules.md#selecting-user-defined-infix-operators)
in the compile-time vocabulary. Renaming a re-export preserves the defining
fixity. Report conflicting origins selected under one spelling even when unused.
Keep explicit grouping and written chains in the CST. Group each body under
the vocabulary of the module that defines it [before overload resolution](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#user-defined-infix-fixity).

**Transition.** In the current [production implementation](../compiler/Grouping.cod),
`group_chain` uses mutable chain and step state. On success `save_value`
writes the grouped expression into `chain.result`, replacing its
`Ungrouped` kind and child links. The concrete reader visits the chains
before this operation. As the [two access patterns](#read-one-tree-in-source-order-and-by-grammatical-role)
converge, keep reduction state separate and put the grouped result
in CoD IR with links back to the written occurrences. A later editor
read must still see the original chain.

Two authors can write the same chain under different vocabularies as above.
Importing the first body into the second world keeps `2 ⊗ (3 + 4)`. Retain
that grouping in CoD IR even when the [import changes a call](ModuleWorlds.md#check-an-imported-helper-before-fusion).
Check the family and selected operation independently. Rank alone cannot
identify multiplication. Execution follows checked operations without
interpreting ranks again.

In `a .. b ⊗ c /- d` the marker can reach the pending range at
1401 for `⊗`. At 1399 the range has closed. Check this on the
[actual stack](../compiler/Grouping.cod) because the spelling alone
cannot determine the stop. Keeping the range row pending through
the operand also catches a later exposed tie at 1400. The marker
itself never needs an operator row or access to a statement list.
See [CoD v0.12.1](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Iteration.md#choosing-the-step-marker)
and [reader evidence](../compiler/Inventory.md#symbolic-slice-steps).

Apply the [production composition rules](#compose-production-rules) in both commands. Production carries its own pcl sources initially. A common home remains open.

Start with a lexical grammar graph. Use an owned region with a grammar root when it must outlive the scope. Persisting a grammar image is optional.

If a [grammar HLVM](https://github.com/e-wrks/cod-lang/blob/main/design/ParserCombinatorLibSupport.md#packaged-production-parser) executes the graph, keep [choice](https://github.com/e-wrks/cod-lang/blob/v0.8.4/spec/libraries/Parser.md#backtracking-at-choice) in the grammar. In `(p <|> q) *> r`, once `p` succeeds a later rejection by `r` cannot make the driver retry `q`.

## Recover in the expected role

```cod
proc answer() -> UInt64 {
    val first <- ;
    val second <- ;
    return 42
}
```

Keep two located initializer error nodes and the later return. Preserve original byte spans. Reject the compilation. Reuse the grammar in independent sessions and release either tree's owner without invalidating the other. See [the recovery example](https://github.com/e-wrks/cod-lang/blob/main/design/ParserCombinatorLibSupport.md#recovering-two-missing-initializers).

In the [manifest reader](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#preserving-diagnostic-hints-after-failed-recovery), failed recovery under `observing` on `frame broken [x]:abc` must leave the caller and eligible `route` hint at byte 0 while preserving the original diagnostic and recovery position at byte 14. Check all four manifest cases when production pcl is available. Record the revision and results before updating the paper.

## Which statements enter the method?

The [type-level HLVM](https://github.com/e-wrks/cod-lang/blob/main/design/TypeLevelProgramming.md#type-evaluation-engine) runs CoD functors from quoted programs against the graph of definitions available during compilation. Selection can contribute to the receiving world. Keep the [effective option](https://github.com/e-wrks/cod-lang/blob/v0.8.4/spec/Modules.md#compile-time-selection-of-ordinary-statements) consistent through a generic library specialization and [cache reuse](Packages.md#decide-whether-a-result-still-applies).

Each complete quoted expression can execute independently. In a vector's indexed read and indexed value transfer the same guard text surrounds two different ordinary blocks. Each block is a `CodeBlock` operand with its own source locations. Both guards can share the implementation of `unless`. Reject a [second semantic language](Execution.md#keep-hlvm-program-meaning-in-the-graph-and-its-operations) such as a compiler-invented `Group` that makes either guard depend on the other.

Evaluate the guard at compilation. With checks enabled, a vector of logical length one must reject index one at runtime even with a spare backing slot. The bootstrap treatment in `cod-seed` cannot determine production behavior.

Follow [diagnostic reporting](Diagnostics.md) after recovery selects its findings.
