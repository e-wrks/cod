# Production source reader

[Parsing decisions](../design/Parsing.md) · [Project client](../workloads/projects/README.md) · [Production reader builds](../translator/README.md#build-both-production-readers) · [Current checks](../workloads/README.md#check-the-production-path) · [Earlier builds](../design/LeanSeed.md) · [Bundled pcl inventory](../bundled/pcl/Inventory.md)

[CoD v0.12.1](#reserved-words-and-body-openings) · [Symbolic slice steps](#symbolic-slice-steps) · [Earlier survey](#reader-survey-for-cod-v0110) · [Released syntax and current limits](#released-syntax-and-current-limits)

## Completing the production parser

Apply the [delivery criteria](../design/Parsing.md#complete-the-production-parser)
to both commands. This first milestone serves the real compiler build. Fix blockers on the [self-hosting path](../design/Bootstrap.md#what-each-build-establishes)
first. Revisit other recorded cases after that build succeeds. Keep three questions separate. What can the
production parser read? What can a project publish in its receiving
module world? Which operations inside the parser and its libraries can
the seed translator and the production compiler each build and run?

### Supply the filename array to discovery

[Parsing a source](Revision.cod#L183-L193) first copies the path
to an array in the module world W. The request callback needs this
array along with the source bytes and the current request. Equal
lengths do not make these inputs interchangeable. See CoD v0.13.1
[Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#argument-binding-and-defaults).

[Supply](checking/Entries.cod#L237-L257) retains the fixed declaration.
[Argument checking](checking/Locals.cod#L383-L437) can select it in
the immediate callback without occupying the callback’s own array
binding. [Preparation](Values.cod#L3978-L3995) checks the producing
call and allocator in the supplying activation. The [saved pair](Values.cod#L4163-L4190)
carries the controller and offset. A [forwarded argument](Values.cod#L4446-L4465)
continues to use its own formal.

The [shared record positions](GroupCalls.cod#L319-L350) must be
independent of that optional capture. At [e8165f31](https://github.com/e-wrks/cod/commit/e8165f3110f800e881f62203d2ec0ff31b82ccd8)
a nested callback using a separate `Resolutions` in D read component
13, where the outer callback stored the filename in W. The callee
entry check failed before the write. Keeping the records first
puts the record at 13 and the filename at 14 in that example. The
nested check then passed 4,392 cases at both packaged levels combined.

At [b02f461b](https://github.com/e-wrks/cod/tree/b02f461b31f2964b9046933f40074c6e53e9681a)
the [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `6e1d0219` and cod `8c6b6567`.
Both read 137 sources including 24 pcl through EOF (2,505,506
and 2,505,488 bytes), then stopped at preparation with status 1
and no successor. Both [protected saves](../design/Building.md#run-the-protected-project-read) passed.

Eleven private 32-bit saves passed 759 checks per command. The
request cases kept the shortened declaration reader below and used
a full callback scope. Seven instrumented modules passed 30,168
checks at packaged `-O0` and `-O2`, moving W at callee entry and
refusing each allocation in turn. With `界界界界/__main__.cod` and
`using "a" x; import "a" y`, both arrays contained 25 bytes.
The filename remained the same across two different request targets.
Exchanging the source and filename positions preserved both.

These saves include the seven actuals of [discovery](Discovery.cod#L338-L347)
with a shortened body returning null. They do not invoke
[the file request](Discovery.cod#L229-L241). The original request
braces, the intact callee and a direct byte subscript each withheld
output in separate controls.

### Pass a committed request to discovery

The [selection reader](grammar/Selections.cod#L358-L381) links
each request before notifying the [declaration reader](Parser.cod#L5120-L5130).
When the [next callback](Revision.cod#L190-L207) passes that request
on, the original match belongs to a different invocation. See CoD
v0.13.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#argument-binding-and-defaults).

[Checking](https://github.com/e-wrks/cod/blob/1554ad98dd59abbeee6dd684d98a84b17ceda039/compiler/checking/Locals.cod#L429-L448) follows the received
parameter. Its [formal](checking/Calls.cod#L935-L958) determines
the product and permissions. The [owner check](checking/Calls.cod#L645-L673)
can follow that same input to the supplying unit. [Preparation](https://github.com/e-wrks/cod/blob/1554ad98dd59abbeee6dd684d98a84b17ceda039/compiler/Values.cod#L3868-L3921)
loads the controller and offset of the current parameter. Only
a direct match reads the original arm slot.

At [1554ad98](https://github.com/e-wrks/cod/tree/1554ad98dd59abbeee6dd684d98a84b17ceda039)
the [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `943eaf20` and cod `dbd65724`.
Both read 137 sources including 24 pcl through EOF (2,500,891
and 2,500,873 bytes), then stopped at preparation with status 1
and no successor. Both [protected saves](../design/Building.md#run-the-protected-project-read) passed.

The private 32-bit saves kept the declaration loop, used
`read_request` with a false factory answer and shortened the
module statement. The discovery comparisons used a full callback
scope and a shortened callee returning null. Seven saves per
entry passed 504 checks each, including an empty callback control.
Four instrumented modules passed 11,456 checks at packaged
`-O0` and `-O2` with relocation and allocation refusal. On
`using "a" x; import "a" y` the two arguments were distinct,
each the current tail, with path starts 7 and 21. The unfinished
second request produced no second visit. Reordering the arguments
kept the identities. An extra unit in N worked, one in D was withheld.

The original single-brace callback, the captured array from
`text_bytes(path)`, actual dependency discovery and the intact
grammar remain outside this execution result.

### Visit misplaced statements after parsing

[read_declarations](Parser.cod#L5116-L5144) leaves the installed
parser before loading `pending.misplaced`. A rejected token can
return normally with a diagnostic. That still permits the walk.
A failed call must bypass it. After a checked void call with a
supplied body, [checking](checking/Sequence.cod#L1712-L1724) can
now continue at a pointer declaration. The [ordinary step](checking/Sequence.cod#L1305-L1316)
still selects the exact declaration and checks its source.

Each [misplacement report](Revision.cod#L207-L211) now has a full
callback scope. It fills the same scratch diagnostic, registers it
in the live session and marks the current module. There is no
supplier return, loop transfer or cleanup to redirect. The
[request callback](Revision.cod#L190-L207) still uses single braces.
See CoD v0.13.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).

A private 76-source seed client called the intact collector on
`case x of { 1 -> lo ..; audit(); true -> 1; log(  ); }` and
again with the same spelling for both statements. It checked the
two identities, visits at bytes 44 and 24, the change to
[local progress](grammar/Progress.cod#L24-L52) and two sorted
reports at 24 and 44. Both brace forms returned 86 at packaged
`-O0` and `-O2`. With [only the scope change](https://github.com/e-wrks/cod/commit/1360f54aac9c780c38c41f0a249a286e9dba80a1)
the saved production walk ran in isolation but still stopped
after `during`.

At [389db0b5](https://github.com/e-wrks/cod/tree/389db0b55d96a5921a5570560f946000b177ac65)
the [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `c9a11a0f` and cod `aabd23af`.
Both read 137 sources including 24 pcl through EOF (2,500,295
and 2,500,277 bytes). Both stopped at preparation with status 1
and no successor. Both [protected saves](../design/Building.md#run-the-protected-project-read) passed.

Thirteen private 32-bit saves per entry passed 728 checks each.
The combined cuts replaced the declaration rule with a token
expectation for `proc` and optionally constructed two misplaced
statements. Ten modules passed 17,500 instrumented checks at
packaged `-O0` and `-O2`. The observer made the head available
only on normal return, forced movement between visits and
checked restoration of nonzero cuts. All 720 failures of
the preceding call skipped both visits. Five controls withheld
output including the earlier single braces and unequal widths.
The bounded rule did not invoke discovery. Restoring the full
collector still withheld output in the shortened command.

### Pass the misplaced statement to the callback

[read_declarations](Parser.cod#L5132-L5144) calls `misplaced(check.item)`.
It must pass the statement selected by the current link. The
[record created by collect](Parser.cod#L5053-L5070) supplies the
owner through its allocator. Neither record is the statement.
See CoD v0.13.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [Relocation and publication](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#relocation-and-publication).

[Field selection](checking/Scalars.cod#L1632-L1660) and
[loan checks](checking/Calls.cod#L841-L857) are shared with ordinary
reads and arguments. The [callback](checking/Installations.cod#L405-L457)
requires a visible binding in this arm, the selected product,
the declared access and the actual owner. If the owner input
was [created by the relay](checking/Installations.cod#L215-L254),
its [creation](checking/Calls.cod#L152-L165) must belong to that
activation and its allocator must be one of the relay inputs.
[Preparation](https://github.com/e-wrks/cod/blob/1554ad98dd59abbeee6dd684d98a84b17ceda039/compiler/Values.cod#L2284-L2317) checks the identical field
read on the received input. [Invocation](https://github.com/e-wrks/cod/blob/1554ad98dd59abbeee6dd684d98a84b17ceda039/compiler/Values.cod#L2436-L2455)
passes the current offset once with its controller.
[Ordinary analysis](FileResponse.cod#L290-L296) already requires
matching document and lexical widths. It now records the document
width [while preparing that call](FileResponse.cod#L356-L372)
and restores the prior width before inspecting the result.

At [f5901464](https://github.com/e-wrks/cod/tree/f5901464b5b19f7ee19223d4be11aebe110821e8)
the [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `c56a9754` and cod `c6e434dd`.
Both read 137 sources including 24 pcl through EOF (2,500,179
and 2,500,161 bytes) and stopped at preparation with status 1
and no successor. Both [protected saves](../design/Building.md#run-the-protected-project-read)
passed.

Fifteen shortened 32-bit saves per command passed 720 checks
each. The isolated walk omits the grammar and can prepend two
statements with byte positions 24 and 44. The callback receives
44 then 24. Reversing construction reverses delivery. Thirteen
modules passed 15,336 instrumented checks at packaged `-O0` and
`-O2`, including moving storage between visits, refusing each
allocation and checking release. The observer compared each
received target with the corresponding statement allocation.
A writable parameter, a different target, a nullable field and
a wider run each withheld output.

The three [reporting operations](https://github.com/e-wrks/cod/blob/f5901464b5b19f7ee19223d4be11aebe110821e8/compiler/Revision.cod#L207-L211) ran
in a private full scope. The original single braces still stop
at [the fallthrough check](https://github.com/e-wrks/cod/blob/f5901464b5b19f7ee19223d4be11aebe110821e8/compiler/checking/Sequence.cod#L1935-L1977).
A separate cut kept `during`, `item` and a token expectation but
stopped when followed by the pointer declaration, even without
the callback. The intact reader and successor remain pending.

### Receive a nullable result beside an earlier pointer

[parse_source](Revision.cod#L183-L211) declares `failed` before
calling `collect` to initialize `cursor`. Previously checking
stopped before the next consumer. Removing `failed` exposed a
store to an undefined slot even when the answer was null. See
CoD v0.13.1 [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement).

After checking the [selected owner](checking/Links.cod#L259-L293),
all three call paths [declare the slot](checking/Links.cod#L199-L219).
Only [a supplied body](checking/Sequence.cod#L1594-L1611) can start
with an inherited pointer. [Checking the next statement](https://github.com/e-wrks/cod/blob/bec44e76dee7aed8ac6ffe464d530ca2c7984207/compiler/checking/Sequence.cod#L1813-L1831)
keeps that boundary. [Preparation](https://github.com/e-wrks/cod/blob/bec44e76dee7aed8ac6ffe464d530ca2c7984207/compiler/Values.cod#L4667-L4709) admits
an ordinary call alongside one earlier local with an owner input.
Placed and specialized results keep their existing restrictions.

At [bec44e76](https://github.com/e-wrks/cod/tree/bec44e76dee7aed8ac6ffe464d530ca2c7984207)
the [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `8a26822f` and cod `8d662806`.
Both read 137 files including 24 pcl through EOF (2,495,241 and
2,495,223 bytes) and stopped at preparation with status 1 and no
successor. Both [protected saves](../design/Building.md#run-the-protected-project-read)
passed.

Twelve private 32-bit saves per entry passed 480 checks each.
One cut kept [collection](Parser.cod#L5053-L5070) through pending
state, the token and the return of `pending.latest`. It skipped
`read_declarations`, so neither supplied body ran. In particular
it did not exercise [the write to failed](Revision.cod#L201-L204).
Another cut omitted just the callback from the misplacement loop
after skipping the grammar. Restoring that call withheld output.

The twelve modules passed 11,112 instrumented checks at packaged
`-O0` and `-O2`, with forced growth and each allocation refused.
The earlier pointer retained the incoming unit while the later
call delivered a fresh unit or null. A separate variant returned
operators in the world. The observer checked the destination
after delivery and on exit, including a marker retained when the
call failed. A different owner and an enclosing pointer alongside
an inner declaration still withheld output.

A separate mixed-storage limit remains. With an earlier null
pointer in `here` and a later null pointer in N,
[activation](https://github.com/e-wrks/cod/blob/1554ad98dd59abbeee6dd684d98a84b17ceda039/compiler/Values.cod#L2705-L2714) sees only the latest link.
LLVM rejected the undefined `%scratch` and no executable was
produced. Neither pointer in the real caller needs lexical storage.

### Pass the launch path through the progress group

[parse_source](Revision.cod#L183-L190) receives the original
path. [text_bytes](Spelling.cod#L73-L78) copies it into the
world. Substituting the joined name used to open the file would
change the spelling. The launch vector and the image each keep
their own bytes in place. Readonly access alone gives no such
guarantee. See CoD v0.13.1 [Immutable text](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/String.md#immutable-text)
and [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).

The [indexed argument](https://github.com/e-wrks/cod/blob/1554ad98dd59abbeee6dd684d98a84b17ceda039/compiler/checking/Entries.cod#L295-L300)
retains its read through each [relay](https://github.com/e-wrks/cod/blob/1554ad98dd59abbeee6dd684d98a84b17ceda039/compiler/checking/Locals.cod#L697-L743).
[Preparation](GroupCalls.cod#L84-L98) follows the same read
back to the expression that established it. The existing
[supplied input](https://github.com/e-wrks/cod/blob/c180bc941f5a5b9fb38357ef4586306ddb125b4d/compiler/Values.cod#L4049-L4086) carries the parameter’s
bytes and count together. This does not admit local snapshots.

At [c180bc94](https://github.com/e-wrks/cod/tree/c180bc941f5a5b9fb38357ef4586306ddb125b4d)
the [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `23e08c3e` and cod `336e26cf`.
Each read 137 files including 24 pcl through EOF (2,494,795 and
2,494,777 bytes), then stopped at preparation with status 1 and
no successor. Both [protected saves](../design/Building.md#run-the-protected-project-read)
passed.

A private 32-bit comparison kept the thirteen arguments and
shortened the parser after copying the path and declaring
`failed`. It returned a fresh scope. Thirteen saves per entry,
including variants registering a diagnostic on a matching byte
count, passed 520 checks each. Six instrumented modules passed
4,320 checks at packaged `-O0` and `-O2`. Path, project root and
bundled root could have equal lengths and different bytes.
The observer checked the incoming pair and the copy before and
after growth, reordered formals, literals at either call, every
refused allocation and final release. The earlier two literal
controls passed 1,440 checks on the parent as well. Reading a
byte directly in a private condition and the following `collect`
call with both callbacks emptied still withheld output.

### Pass records created in the progress group

[read_module](Revision.cod#L130-L141) makes `pending` and
`bodies` after entering the callback. Neither could have been
saved when the caller supplied it. Both have the same application
as the supplier, so [argument preparation](https://github.com/e-wrks/cod/blob/0557edfd9e40f0322d86865057f34183a75db678/compiler/Values.cod#L4439-L4456)
also asks whether the current computation checked this creation.
[The local read](https://github.com/e-wrks/cod/blob/0557edfd9e40f0322d86865057f34183a75db678/compiler/Values.cod#L3813-L3835) matches the record by
identity and uses its own declaration. Earlier captures and
forwarded inputs keep their existing paths. See CoD v0.13.1
[Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [Relocation and publication](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#relocation-and-publication).

At [0557edfd](https://github.com/e-wrks/cod/tree/0557edfd9e40f0322d86865057f34183a75db678)
the [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `e4dbd0d6` and cod `55f1adda`.
Each read 137 sources including 24 pcl through EOF (2,494,435
and 2,494,417 bytes). Both stopped at preparation with status 1
and no successor. Both [protected saves](../design/Building.md#run-the-protected-project-read)
passed.

With the [shortened reader](#borrow-the-world-root-inside-the-progress-group)
at 32 bits, a call returning the operators accepted all twelve
other arguments when the path was omitted. Ten saves per entry
passed 400 checks each. Five instrumented modules passed 4,104
checks at packaged `-O0` and `-O2`, including reversed arguments,
exchanged owners, earlier and later records of the same type,
moving storage, refused allocations and release. A separate pair
made before entering the callback still withheld output. So did
adding the launch path and calling the full parser.

### Borrow the world root inside the progress group

[read_module](Revision.cod#L130-L141) acquires a world before
supplying the progress group. The last argument of `parse_source`
selects a root of that world. Saving the backing address would lose
the root on growth. Saving a single field offset would confuse two
roots of the same type. See CoD v0.13.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [Relocation and publication](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#relocation-and-publication).

[The component](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/GroupCalls.cod#L154-L195) belongs to the immediate
supplier’s own acquisition when the group names its declaration.
[Capture](https://github.com/e-wrks/cod/blob/2cb074b8e42ca04c4e5f2d1e606b7e24338cdea0/compiler/Values.cod#L4204-L4217) stores its controller before the
optional borrowed view. [Argument preparation](https://github.com/e-wrks/cod/blob/2cb074b8e42ca04c4e5f2d1e606b7e24338cdea0/compiler/Values.cod#L4245-L4281)
checks the received binding and finds the selected field in the
same layout used for construction. The supplier still owes release.
An inherited acquisition alone gives a nested group no component.

At [2cb074b8](https://github.com/e-wrks/cod/tree/2cb074b8e42ca04c4e5f2d1e606b7e24338cdea0)
the [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `9a577b4c` and cod `08d48556`.
Each read 137 files including 24 pcl through EOF (2,494,241 and
2,494,223 bytes) before stopping at preparation with status 1 and
no successor. Both [protected saves](../design/Building.md#run-the-protected-project-read)
passed.

A private 32-bit caller replaced the long parse with a short call
taking the operators and finished diagnostics inside the group.
Eleven saves per entry including controls passed 440 checks each.
Nine instrumented modules passed 6,228 checks at packaged `-O0`
and `-O2` with movement and each allocation refused in turn.
The original and spare roots at offsets 12 and 8 shared one
controller. A returned fresh target had its own offset. The final
backing retired on success and failure. The mixed width, nested
capture, Boolean initializer and a group-local record argument
still withheld output, as did the full argument list.

### Capture the allocator for a local construction

In [read_module](Revision.cod#L130-L141), the progress callback
asks for a unit in N, resolutions in D and bodies in N. The owner
argument of `new_unit() where [N -> N]` supplies no value expression
that would cause the body to load the document controller. Previously
the supplier saved the component but LLVM rejected its undefined use.
Fixing the unit alone exposed the same omission at `make Resolutions`.
See CoD v0.13.1 [Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#owner-qualified-construction).

[Construction](https://github.com/e-wrks/cod/blob/2f246beb0cb4a303e9525258a1af6bd5ba83aba1/compiler/Values.cod#L3616-L3665) uses the selected call’s
allocator or the [actual record creation](https://github.com/e-wrks/cod/blob/2f246beb0cb4a303e9525258a1af6bd5ba83aba1/compiler/Values.cod#L3738-L3753).
The unfinished function receives the [same component](https://github.com/e-wrks/cod/blob/2f246beb0cb4a303e9525258a1af6bd5ba83aba1/compiler/Values.cod#L172-L209)
as an explicit value use of that formal. Identity comes from the
checked supplier and argument. No second pass over the names visible
at group exit is needed. That list can omit a branch-local declaration.
Allocation stays at the original step, and the owning routine retains
cleanup. A forwarded result destination keeps its separate position.

At [2f246beb](https://github.com/e-wrks/cod/tree/2f246beb0cb4a303e9525258a1af6bd5ba83aba1)
the [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `8a8a0942` and cod `b48b29fa`.
Each read 137 files including 24 pcl through EOF (2,489,974 and
2,489,956 bytes), then stopped at preparation with status 1 and no
successor. Both [protected saves](../design/Building.md#run-the-protected-project-read)
passed. A private 32-bit comparison kept the world and progress group
through `Bodies`, then returned `run.finish_diagnostics(issue)`.
With the earlier outer bounds and `analyze` testing an empty bundle,
17 variants per saved entry passed 680 checks each.

Fifteen emitted modules passed 11,200 additional checks at packaged
`-O0` and `-O2`. The observer checked controller identity and zero
links through growth, refused each allocation and checked release.
The normal components 1 and 6 exchanged positions with the formals.
Omitting the request callback put the document at 0. Other variants
changed the grants, allocated two units in different owners, named
the document separately or reserved resolutions only for seven bytes.
An assertion directly after the fixed bodies binding remains pending.
The actual `parse_source` still needs the world root in that group.

### Use the analysis result in the saved command

The [present file arm](Project.cod#L112-L123) notifies the source
list before calling `analyze`. Presence alone cannot decide the
result. The [ordinary call](FileResponse.cod#L314-L413) pairs each
checked input with its prepared parameter in order. The matched bytes
and document share a controller but start at different offsets.
`SourceRole` comes from the argument, even when the derived `Demand`
has different bits. The [rejection workspace](Preparation.cod#L256-L291)
belongs to [compile](Command.cod#L124-L132). Passing the joined
filename instead would change the text reported on false.

[Emission](ReadEmission.cod#L129-L232) tests delivery first. Only a
delivered answer joins the separate missing-file result. On false,
[reporting](Build.cod#L204-L239) keeps the current message bytes live
through the write, including a failed write. See CoD v0.13.1
[Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#argument-binding-and-defaults)
and [Relocation and publication](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#relocation-and-publication).

At [d49d2e0f](https://github.com/e-wrks/cod/tree/d49d2e0f8406be0968ab606de32ae068e2e37742)
the [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `20721699` and cod `77888f2e`.
Each read 137 sources including 24 pcl through EOF (2,488,109 and
2,488,091 bytes), then stopped at preparation with status 1 and no
successor. The [saved-command comparison](../design/Building.md#run-the-protected-project-read)
kept the literal at both widths and varied the present answer at
32 bits. The 1,040 private checks across both saved entries included a short
module reader that registered a diagnostic for three lines. The returned
bundle then made the same call reject `界\r\nX\n` and accept empty
input. Other variants exchanged the first two arguments, compared
roles, varied the path and changed the absent answer. An actual read
error still reached the I/O handler.

A separate 1,032 native checks at packaged `-O0` and `-O2` moved the
backings and refused each allocation in turn. A payload injected at
call entry reached stderr only on false, with no live blocks left.
Writing through the forwarded builder in CoD remains open. Ordinary
analysis requires one edge for the managed inputs, including 32-bit
lexical `Sources`. Projected run roots must match too. The intact
[revision case](Project.cod#L82-L90), the complete module reader and
propagation of nested I/O exceptions through a scalar call remain open.

### Keep the line table through analysis

[Analysis](Project.cod#L74-L91) lends the source to
[source_lines](SourcePosition.cod#L44-L53) and grants the document
as destination. Even when both refer to the same owner, the source
offset and the table offset differ. Counting bytes or copying them
would miss the start of the empty line after a final LF. See CoD
v0.13.1 [Relocation and publication](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#relocation-and-publication).

At [6f7db632](https://github.com/e-wrks/cod/commit/6f7db63226871663da3ec583d9766c30bf1a30a2)
the [checked array receipt](checking/Regions.cod#L664-L674)
can use [the ordinary call](https://github.com/e-wrks/cod/blob/6f7db63226871663da3ec583d9766c30bf1a30a2/compiler/Values.cod#L3680-L3700) when the
destination is a formal of this activation and the widths agree.
[Operand preparation](https://github.com/e-wrks/cod/blob/6f7db63226871663da3ec583d9766c30bf1a30a2/compiler/Values.cod#L3557-L3614) passes the allocator's
controller and retains the returned offset. A placement alone does
not supply a formal. The intrinsic string copy still uses its own
counted bytes. [Checking](https://github.com/e-wrks/cod/blob/6f7db63226871663da3ec583d9766c30bf1a30a2/compiler/checking/Sequence.cod#L1793-L1812) now
reaches a return immediately after the fixed module result. A
following assertion or the actual revision case stays pending.

A private 137-source observer `f7badb2b` asked for the ordinary
scalar body at the checked nine-argument call. It emitted the
prepared functions for a native caller. Fourteen modules passed
68,160 comparisons with packaged `-O0` and `-O2`. The caller varied
source offsets and alignment, moved every growing backing, refused
each allocation in turn and checked the final run release. The
source size still selected the answer with the first two formals
exchanged. For `界\r\nX\n` the table held 0, 5 and 7. One shortened
`read_module` at 64 bits registered one issue for three lines. Testing its
returned bundle for zero issues gave false there and true on an
empty file. Failure returned no value. Separate comparisons at
both widths checked zero and one registration. Projecting the
run roots at a different width from the document withheld output.
A direct count on the saved array in the caller also remains open.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `cb2365f9` and cod `52e32f0a`.
Each read 137 sources including 24 pcl through EOF (2,477,109 and
2,477,091 bytes), then returned 1 at preparation without a successor.
Both [protected saves](../design/Building.md#run-the-protected-project-read)
passed at both widths. They used the [literal answer](https://github.com/e-wrks/cod/blob/6f7db63226871663da3ec583d9766c30bf1a30a2/compiler/FileResponse.cod#L240-L289).
The [next comparison](#use-the-analysis-result-in-the-saved-command) calls the ordinary function from that file read.

### Retain findings during the parse session

[Project analysis](Project.cod#L74-L103) keeps the client text,
then visits the bundle before asking whether the revision parsed
cleanly. [Matching the denial](Project.cod#L229-L248) uses its
registration and the original error's identity. A retained copy
at the same offset would lose the declaration note. Each visit
[retains the issue](Project.cod#L287-L302) in the reached project
and links the declaration while the session is live.

At [ceab03d8](https://github.com/e-wrks/cod/commit/ceab03d8f09aedaebb0ea68af8f1af3180b034ee)
the helper receives the session and bundle under one readonly owner.
The [visitor](../bundled/pcl/DiagnosticBundles.cod#L137-L152) gets
a fresh local for each render and checks its answer before advancing.
The old shared Boolean had no other use. There is no enclosing return,
loop exit or cleanup to redirect in this callback. See CoD v0.13.1
[Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).

Compared with [a2db2785](#borrow-a-result-from-the-local-parse-run),
both commands gave the same exact diagnostics in 12 runs per revision.
The [private input](../workloads/projects/__main__.cod#L619-L620)
as `__main__.cod` reported the request at 1:35, the declaration
at 13:6 and the provider conflict under LF and CRLF. The
[damaged dependency](../workloads/launch/commands.py#L15) retained
both errors and the failed request. Each case returned 1, or 74
with standard error closed, without producing a file.

The [project fixture](../workloads/projects/prepare.sh#L679-L684)
now copies Entry's ByteCopy dependency. With the
[two initializers removed](../workloads/projects/prepare.sh#L713-L718)
and the file named `compiler/__main__.cod`, both commands reported
only 78:32 and 100:25. A private 89-unit seed client at packaged
`-O0` returned 86 on the clean and damaged trees. It checked the 25
routines, both zero-width missing initializers on damage and the
retained full callback with a following statement. The complete
[project observer](../workloads/projects/Read.cod#L1638-L1661)
remains unrun. Its entry stops in the seed at the top-level binding
on line 11, and a narrower attempt using Results stops at `byte_at`
in the symbol check.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `4b990b64` and cod `beb6f174`.
Each read 137 sources including 24 pcl through EOF (2,476,277 and
2,476,259 bytes), then returned 1 at preparation without a successor.
Both [shortened saves](../design/Building.md#run-the-protected-project-read)
passed at both widths. These stop after line indexing. Preparing
the actual module read and visitor in a saved command remains open.

### Borrow a result from the local parse run

In [project analysis](https://github.com/e-wrks/cod/blob/a2db2785ab322792f4f75cbbbdd8d3b51cd94e6a/compiler/Project.cod#L74-L96) the session can witness
the owner of the returned bundle. Its root offset would select
the wrong record. The call must deliver the bundle's own offset,
and subsequent access must follow the live controller. See CoD
v0.13.1 [Relocation and publication](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#relocation-and-publication).

At [a2db2785](https://github.com/e-wrks/cod/commit/a2db2785ab322792f4f75cbbbdd8d3b51cd94e6a)
[the selected argument](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L775-L800) can carry a
managed numeric offset for an unforwarded, uncaptured root.
[Its preparation](https://github.com/e-wrks/cod/blob/a2db2785ab322792f4f75cbbbdd8d3b51cd94e6a/compiler/Values.cod#L4169-L4196) already matched the
acquisition and located the field at the [acquired width](RegionStorage.cod#L143-L152).
The binder names the local controller. Ordinary numeric operands
cannot supply it. [Cleanup](ValueEmission.cod#L1430-L1437)
still releases the backing current at exit.

Private 129-source observers `17eb4fb4` and `9e989f4c` used a
shortened Boolean caller opening a 32-bit or 64-bit run. The
producer registered an error at 4,294,967,313 and finished with
a terminal error at 13. Its bundle survived a further allocation.
Twenty-four modules passed 5,900 checks at packaged `-O0` and
`-O2`, including reversed root arguments, a fixed or direct result,
changed assertions, refusal at every reserve and retirement order.
Ten of these modules passed another 2,600 checks at callback entry.
A private helper received the session and bundle under one formal
owner. The [original visitor](../bundled/pcl/DiagnosticBundles.cod#L137-L152)
received targets 192 then 144 at 32 bits and 232 then 160 at
64 bits, including when the second invocation failed. Both
incompatible widths, a direct callback under the acquisition
and a two-argument call in single braces withheld output.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `a1eff36a` and cod `6268edf4`.
Each read 137 sources including 24 pcl through EOF (2,475,913 and
2,475,895 bytes), then returned 1 at preparation without a successor.
Both shortened protected saves passed at both widths. The
[protected read](../design/Building.md#run-the-protected-project-read)
still stops its analysis at the line table. Executing the actual
module read and retaining its findings remain open.

### Visit each sorted diagnostic through a fixed bundle

[The visitor](../bundled/pcl/DiagnosticBundles.cod#L137-L152)
passes the diagnostic inside each entry. A different diagnostic
at the same byte cannot replace it. [Project analysis](https://github.com/e-wrks/cod/blob/bc1346bd9abcd3468de4886ef2fcbf0df8e07f48/compiler/Project.cod#L74-L96)
supplies the parameter after the call's parentheses. See CoD v0.13.1
[Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#argument-binding-and-defaults)
and [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).

At [bc1346bd](https://github.com/e-wrks/cod/commit/bc1346bd9abcd3468de4886ef2fcbf0df8e07f48)
a [trailing member callback](Entry.cod#L232-L255) with a written
head uses the [positional parameter scope](Entry.cod#L87-L116).
The [member call](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/checking/Entries.cod#L518-L543) keeps its receiver
first and [supplies the group](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/checking/Entries.cod#L685-L706)
before the other explicit arguments. When the receiver is a
fixed result, [checking](https://github.com/e-wrks/cod/blob/bc1346bd9abcd3468de4886ef2fcbf0df8e07f48/compiler/checking/Installations.cod#L232-L281)
finds that exact loan among the saved declarations and requires
its owner to resolve to a formal of the supplier. The [received
parameter](https://github.com/e-wrks/cod/blob/bc1346bd9abcd3468de4886ef2fcbf0df8e07f48/compiler/checking/Installations.cod#L346-L372) keeps the selected
access and the actual matched slot. Single braces remain limited
to [ordinary fallthrough](#propagate-failure-from-a-request-callback).

Private 129-source observer `43d8fb73` extended the
[complete sort](#merge-diagnostic-entries-in-stable-order)
with the unedited visitor. Thirteen modules passed 87,104 checks
at packaged `-O0` and `-O2` across both widths, shared and separate
input, moving storage and refusal at each reserve. Callback entry
observations matched the owner and every diagnostic offset in order,
including equal source positions, a terminal copy and an extra
allocation after saving the bundle. Positional and trailing bodies
agreed. A full body wrote the last visited offset to the live issue.
A failing assertion in the body or a helper skipped all later entries.
A second parameter, an explicit annotation, a single-brace return,
local declaration or field write each withheld output (203).

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `47e744ed` and cod `000f9302`. Both read
137 sources including 24 pcl through EOF (2,475,376 and 2,475,358
bytes) and returned 1 at preparation without a successor. Both
shortened protected saves passed at both widths. The local acquisition
in `analyze` and its complete rendering callback remain separate.

### Merge diagnostic entries in stable order

The [merge](../bundled/pcl/DiagnosticBundles.cod#L30-L74) compares
two entries before advancing one cursor. A nested match must keep
the left entry available while reading the right. Both offsets can
change on the next iteration. See CoD v0.13.1
[Matching and control](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#matching-and-control)
and [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement).

At [7a96b51a](https://github.com/e-wrks/cod/commit/7a96b51afbb3a2b1a3dba454656526d4ef4faa06)
[expression matches](checking/Scalars.cod#L1019-L1043) and
[statement matches](checking/Sequence.cod#L832-L853) share the
[declaration, access and owner checks](checking/Locals.cod#L226-L261).
For a local pointer, [preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L1652-L1730) finds
the exact subject and binding. A term gains one optional link so
[the arm](ValueEmission.cod#L321-L341) can use the formal's controller
with the offset just loaded from the cursor. Both exits of
`offset_of` must return the selected numeric brand. Both exits
of the merge must return an entry.

Private 129-source observer `bafa2efe` replaced the declaration walk
with a call through `with_progress`. The fixed binding and direct
return both ran the unedited [bundle construction and sort](../bundled/pcl/DiagnosticBundles.cod#L76-L135).
Seven modules passed 46,592 checks at packaged `-O0` and `-O2` across
both widths, shared and separate input, moving storage and refusal
at each reserve. Zero to nine entries included repeated offsets,
a terminal copy and offsets above 2³². Checks followed each target,
the resulting links, head and tail and the original history. Controls
reordered the cursors, changed access and names, reversed the
comparison or always chose a present left entry.

Seven more modules passed 1,880 checks with two owners, including
offsets 7 and 4,294,967,303, growth in each owner and independent
clears. A different role, target or numeric brand, a writable match
through a readonly pointer and incomplete terminal arms withheld
output. So did the trailing visitor, even with an empty callback.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `2d5bfe71` and cod `6a264cc5`. They read
2,473,088 and 2,473,070 bytes. With [#1396](https://github.com/e-wrks/cod/pull/1396)
at [d2db6eee](https://github.com/e-wrks/cod/commit/d2db6eeef5f3b346e07d84151ecf5bc74a6407b0)
the four revised inputs added 512 bytes per command. Observer
`f285cb9f` reproduced all fourteen modules byte for byte and repeated
both sets of checks. Cfe `40ffa2d5` and cod `8b03d2e5` read 2,473,600
and 2,473,582 bytes. Each build read all 137 sources including
24 pcl through EOF, then returned 1 at preparation without a
successor. Both shortened protected saves passed at both widths.

With [#1397](https://github.com/e-wrks/cod/pull/1397) integrated at
[d9205b36](https://github.com/e-wrks/cod/commit/d9205b36aa1fcf375307464898c0e93535937fec),
the same paths include revised `Syntax.cod` and
`grammar/signatures/actions/Action.cod` (2,473,855 and 2,473,837
bytes by inventory). Observer `74fb173e` reproduced both complete
sort modules unchanged and passed 13,312 checks. The full command
runs above remain on their respective earlier inputs.

### Pass recursive results to the diagnostic merge

After [separating the halves](../bundled/pcl/DiagnosticBundles.cod#L76-L100),
the two calls to `sort_entries` can return different heads. Both
belong to the same owner. The first argument that witnesses that
owner for `merge_entries` is itself a nested result. See CoD v0.13.1
[Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#argument-binding-and-defaults).

At [b329ce8b](https://github.com/e-wrks/cod/commit/b329ce8b9ba8c24d335be5c3a42c932ef19b4f5d)
[the nested argument](checking/Scalars.cod#L454-L467) keeps the
selected application and the [actual matching its result role](https://github.com/e-wrks/cod/blob/b329ce8b9ba8c24d335be5c3a42c932ef19b4f5d/compiler/checking/Calls.cod#L1168-L1191).
[Checking the return](checking/Locals.cod#L254-L272) follows that
actual back to the enclosing activation. A [relay](https://github.com/e-wrks/cod/blob/b329ce8b9ba8c24d335be5c3a42c932ef19b4f5d/compiler/checking/Locals.cod#L652-L698)
still uses the intervening formal. [Preparation](https://github.com/e-wrks/cod/blob/b329ce8b9ba8c24d335be5c3a42c932ef19b4f5d/compiler/Values.cod#L4207-L4219)
keeps each nested call and its own operands.

Private 129-source observer `de507300` used the shortened reader,
the recursive sort and a merge returning either argument. Seven
modules passed 22,944 checks with packaged `-O0` and `-O2`, both
owner widths, shared or separate input, moving storage and refusal
at each reserve. Instrumented entries recorded controllers, offsets
and counts through the complete call tree. Exchanging the two written
calls reversed evaluation order. Moving the draft before the first
entry in the signature preserved its identity. With five entries an
assertion at count two failed on the left and skipped the right.
Failure at three followed a completed left half. Neither reached the
outer merge or returned a bundle. The actual merge still withheld
output at the nested match on the local pointers.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `d3e26518` and cod `859499cb`.
Each read 137 sources including 24 pcl through EOF (2,469,324 and
2,469,306 bytes), then returned 1 at preparation without a successor.
Both shortened protected saves passed at both widths.

### Receive the diagnostic head and split the list

The [diagnostic method](../bundled/pcl/DiagnosticBundles.cod#L102-L135)
receives a readonly session. Its owner permits allocation of a
writable draft. The [sort](../bundled/pcl/DiagnosticBundles.cod#L76-L100)
needs writable entries to separate the halves, then returns a head
that can differ from the original. See CoD v0.13.1
[Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement)
and [Normal tails in a void context](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context).

At [eb635ad6](https://github.com/e-wrks/cod/commit/eb635ad69d0165eef2fc6b98e504fbeb293e1e96)
the [matched binding](https://github.com/e-wrks/cod/blob/eb635ad69d0165eef2fc6b98e504fbeb293e1e96/compiler/checking/Calls.cod#L877-L888) determines access
to the entry. Its owner witness supplies the allocation check.
A [required input](checking/Links.cod#L18-L76) can initialize the
nullable cursor. A presence test still needs a nullable subject.
[Grouped writes](checking/Sequence.cod#L1409-L1425) use the selected
slot and the ordinary field or call assignment checks. Only successful
delivery replaces the saved offset.

Private 129-source observer `ea2a5fb6` used the shortened reader and
the actual head assignment. At packaged `-O0` and `-O2`, with both
owner widths, shared or separate input, moving storage and each
reserve refused in turn, the comparisons covered three stages.

- 26,112 checked the arguments, prior head and delivered first or
  last entry with shortened sort bodies. An assertion or failed
  reserve in the callee preserved a nonzero head. A readonly field
  or binding could not supply a writable entry.
- 23,296 checked the cursor and split on lists up to nine entries,
  including odd lengths, repeated spans and offsets above 2³².
  Returning either side exposed the selected node. When the halves
  were separated, the left tail stayed clear even on a later bundle
  allocation failure. The diagnostic history remained intact.
- 6,656 followed one recursive call at a time down the left or right
  side. Passing both recursive results to a shortened merge and
  running the full merge over the two halves still withheld output.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `49a9aa8a` and cod `4dfd2457`.
Each read 137 sources including 24 pcl through EOF (2,469,037 and
2,469,019 bytes), then returned 1 at preparation without a successor.
Both shortened protected saves passed at both widths.

### Return the diagnostic method result

One reader [keeps the bundle](Revision.cod#L148) while another
[returns the method result](Revision.cod#L257) from the supplied
body. Both require the selected method’s actual receiver, argument
and result owner. See CoD v0.13.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).

At [c2081fef](https://github.com/e-wrks/cod/commit/c2081fefb3e0984232a8f5fbd9b358fc584438d4)
both use [one selection](checking/Sequence.cod#L446-L462).
[Checking the return](checking/Sequence.cod#L1027-L1059) records the
application once and compares the result key, access and owner role.
[Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2160-L2191) admits that required member
result in the directly supplied body. The method returns the selected
offset. The existing progress call carries the controller independently.
Placements and relayed suppliers remain separate.

Private 129-source observer `087e1587` returned the
[unsorted draft](#collect-the-diagnostic-history) through progress
using the direct call (`bedbdb6a`) and a fixed local. Eleven modules
passed 28,096 comparisons at packaged `-O0` and `-O2`, both owner
widths and shared or separate input. The run followed an unrelated
input in another owner or exchanged positions with the diagnostic.
After saving twice, a terminal report selected the snapshot at 41
while the working issue was at 73. Moving storage preserved the
targets. Each refused reserve left the result untouched.
Selecting the unrelated owner withheld output. Both callers with
the actual sort still stopped at the assignment of its result.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `875b0e5c` and cod `4504430d`.
Each read 137 sources including 24 pcl through EOF (2,466,556 and
2,466,538 bytes), then returned 1 at preparation without a successor.
Both shortened protected saves passed at both widths.

### Collect the diagnostic history

[Finishing the module read](Revision.cod#L145-L149) needs a separate
view of registered reports. At [ddd82cbd](https://github.com/e-wrks/cod/commit/ddd82cbd88c8a6c04fdff8546ff3cbea87f0fb45)
each [entry](../bundled/pcl/DiagnosticBundles.cod#L16-L28) and the
[draft](../bundled/pcl/DiagnosticBundles.cod#L106-L127) retain their
targets. Both targets remain writable. Only the cursor changes its
binding as it walks back through history. The loop has no result
receiver, so its final case arm can advance the cursor directly.
See CoD v0.13.1 [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement)
and [Normal tails in a void context](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context).

**Seed.** A private 33-source adaptation of [Review](../workloads/bundles/Review.cod)
used `fresh_run` at both widths, one session selection, in-place
checks instead of named receipts and `&&` for the identity test.
The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
produced identical C++ on the parent and this revision. Packaged
`-O0` and `-O2` returned 86 after checking the empty visit, six
sorted reports (starts 144447, ends 276658), the two distinct
snapshots at [4,6) and the restored singleton [4,5). This comparison
includes sorting and visiting. The unmodified workload still uses
forms outside seed coverage.

**Production.** Private 129-source observer `424065af` kept the
fixed result under [progress](grammar/Progress.cod#L24-L27) and
returned the draft head and count immediately before sorting.
Module `65c1afd9` passed 2,368 comparisons at both levels and
owner widths. They checked all four parser outcomes, up to five
registrations, offsets above 2³², movement and each failed reserve.
The draft links ran from the optional terminal copy through newest
to oldest, with the last link null. The original history and working
issue were unchanged. A failed reserve withheld delivery.
The explicit discard of a local pointer update and rebindable
make results remain outside this path. The assignment of the sorted head and
[direct method return](Revision.cod#L257) still withheld output.

**Commands.** The same seed and packaged `-O2` built cfe `de940b46`
and cod `4c1a1908`. Each read 137 files including 24 pcl through
EOF (2,465,930 and 2,465,912 bytes), then returned 1 at preparation
without a successor. Both shortened protected saves passed at both
widths.

### Return a diagnostic through progress

[Module reading](Revision.cod#L130-L166) installs progress while it
works and returns a loan from the parser owner. The run can identify
the controller while the supplied body selects a different target.
See CoD v0.13.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).

At [4ea9a514](https://github.com/e-wrks/cod/commit/4ea9a514af5682342165cef42806d6fb9a4fc910)
[checking](checking/Sequence.cod#L869-L894) records the result of
the selected application and keeps its substitution on the
[returned invocation](https://github.com/e-wrks/cod/blob/4ea9a514af5682342165cef42806d6fb9a4fc910/compiler/checking/Sequence.cod#L1864-L1880).
[Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3456-L3491) takes the controller for a
readonly required loan from the selected managed formal when there
is no placed destination. The [supplied body](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2160-L2183)
can return an input or a fixed loan of its own. The borrow confers
no allocation right. Nullable forwarding remains separate.

Private 129-source observer `424065af` used the actual
[with_progress](grammar/Progress.cod#L24-L27) in a shortened reader
returning a diagnostic. Across 19 modules, packaged `-O0` and `-O2`,
both owner widths and shared or separate input, 9,504 comparisons
checked the controller and the delivered offsets through the callback,
installer and caller. Reordering bindings, renaming the owner and
moving the run behind other inputs preserved the target. Earlier
and later snapshots stayed distinct after movement. Refused reserves
and a failing helper before or after saving left the receiver intact.
An inline assertion after the fixed loan still withheld output.

Returning a [fixed bundle](Revision.cod#L145-L149) still stopped
inside `finish_diagnostics`. A [direct method return](Revision.cod#L257)
also lacked a checked call. Neither whole reader ran in this probe.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `de940b46` and cod `4c1a1908`.
They read 137 files each including 24 pcl through EOF (2,465,925 and
2,465,907 bytes), then returned 1 at preparation without a successor.
Both shortened protected saves passed at both widths.

### Run nested progress installations

A [syntax note](grammar/Progress.cod#L37-L44) needs both the current
parser session and the current module’s progress. A callback supplied
by a parent can run with a different installation active. See CoD
v0.13.1 [Symbol declarations and installations](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#symbol-declarations-and-installations).

At [85b7cf8f](https://github.com/e-wrks/cod/commit/85b7cf8f1e2eafc20284e7cc9875fe13f4637566)
[preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L1758-L1774) uses the checked constructor
writes and the declared field positions. The first statement installs
the pair in [activation storage](ValueEmission.cod#L944-L952).
Each [dependent call](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2769-L2784) takes the invoking
function’s storage separately from the parser view. A [write](ValueEmission.cod#L913-L928)
replaces just the selected word. The caller retains its own pair
across a nested installation. This covers synchronous calls with one
plain provider and up to two Boolean fields.

The 129-source private observer `0dd43eec` produced nine modules for
a void counterpart to [with_progress](grammar/Progress.cod#L24-L27).
At both packaged optimization levels (`-O0`, `-O2`) and both owner
widths, 4,320 comparisons observed the pair and its address on each
store. Reversing constructor writes preserved field order. A group
supplied outside the child saw the child’s dependency flag and set
its local flag. A later parent read still saw only its earlier local
report. Assertions failed before the setter, inside the child and
after resumption as intended. The syntax note distinguished zero
from one and 8,589,934,621 retained registrations.

The [bounded declaration](#forward-the-received-request) kept
`note_syntax` at the request, omitted the next notification and
returned false for factory lookahead. Another 13,200 comparisons
checked publication, links and spans through movement and refused
reservations. The actual generic return through `with_progress`
remained pending, even for a supplied body returning its input.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `64f355c7` and cod `dc9b2671`. Each
read 137 sources including 24 pcl files through EOF (2,463,239 and
2,463,221 bytes), then returned 1 at preparation without a successor.
Both shortened protected saves passed at both widths.

### Check the active diagnostic flags

[read_module](Revision.cod#L130-L166) installs diagnostic progress
for one module. A child read starts with its own flags. After the
child returns, its diagnostic must not turn the parent into the
source of the error. See [module progress](https://github.com/e-wrks/cod/blob/1f3db47c9522b3ce7fa8178d155f4e0c3de01f54/design/Parsing.md#L2303-L2319)
and CoD v0.13.1 [Symbol declarations and installations](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#symbol-declarations-and-installations).

At [eaaddeac](https://github.com/e-wrks/cod/commit/eaaddeac0ece6c8895ceae58a5cb9830a38859ad)
[formation](Formation.cod#L498-L516) retains the defining capability
and member site for a plain symbol read. [Checking](checking/Installations.cod#L126-L141)
keeps the selected installation with its constructor writes.
The [dynamic walk](checking/Effects.cod#L33-L80) finds the nearest
matching activation. Its product determines the [Boolean field](checking/Scalars.cod#L1407-L1445).
Writes still require a [nonfixed field](checking/Scalars.cod#L1954-L1961).
[Callers](checking/Bodies.cod#L754-L773) retain that provider
separately from the parser’s installed view.

Two private 129-source observers checked the following paths.

- `b6500bfa` shortened the supplied body of [with_progress](grammar/Progress.cod#L24-L52)
  to the setters and getters. Each field and provider matched
  (77 for one use, 78 for two, 79 for four). A second installation
  between the two pairs of calls had its own provider. Both
  variants, including the same field on both sides, resumed the
  outer provider (80).
- `8eda7e66` kept the [bounded declaration](#forward-the-received-request)
  and restored the [syntax note](Parser.cod#L5107-L5110). The
  supplied module body, `parse_source` and `collect` needed the same
  provider (121). Omitting the note removed that requirement from
  the latter two in this comparison (119). Discovery remains pending.

Separately a 90-source [seed](../translator/README.md#read-boolean-slots-at-cleanup)
client ran [acquire and origin](../workloads/declarations/Check.cod#L736-L829)
at packaged `-O0` and `-O2` (86). Private helpers took the acquired
document, session and issue as formals. Direct placement using
`where [tree -> W]` and the presence binding `in run` stopped this
seed on the workload. The adapted client checked registration
before a later request and the parent’s flags after a failed
child. Production preparation still withholds the installation
and calls requiring its storage.

The verified seed and packaged `-O2` built cfe `c4eb8a20` and
cod `b62c9f5d`. Both read 137 files including 24 pcl through EOF
(2,458,692 and 2,458,674 bytes) and returned 1 at preparation
without a successor. Both shortened protected saves passed at
both widths.

### Forward the received request

[read_declarations](Parser.cod#L5116-L5131) calls
`committed(request)` with the target it received. The matching
arm in [read_request](grammar/Selections.cod#L358-L381) belongs
to another activation. Its slot cannot serve as a local of this
callback. See CoD v0.13.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).

At [47fd18f5](https://github.com/e-wrks/cod/commit/47fd18f523c50469c48eccf1df5c7e862823b3fe)
[checking](checking/Installations.cod#L174-L198) uses the current
invocation parameter. It checks the [received target and rights](https://github.com/e-wrks/cod/blob/47fd18f523c50469c48eccf1df5c7e862823b3fe/compiler/checking/Calls.cod#L896-L920)
even if the original grant was stronger. The [owner witness](https://github.com/e-wrks/cod/blob/47fd18f523c50469c48eccf1df5c7e862823b3fe/compiler/checking/Installations.cod#L227-L338)
follows the same relay as the supplied group. Its role has a
local spelling at the supplier. Only the [argument slot](https://github.com/e-wrks/cod/blob/47fd18f523c50469c48eccf1df5c7e862823b3fe/compiler/checking/Installations.cod#L340-L364)
provides the offset. [Preparation](GroupCalls.cod#L245-L261)
retains a component for the supplied unary reference procedure.
Each invocation still supplies its own argument.

The private 129-source observer `bbced931` kept one declaration,
the false factory answer and the forwarding call. It omitted
`note_syntax` there and replaced the [discovery callback](Revision.cod#L190-L207)
with a bounded full scope. Empty, field and path reads, a write
through the argument, a reordered `pending` before `unit`, a
double-brace relay and a failing receiver passed 92,400 checks
at packaged `-O0` and `-O2`, both widths, moving storage and each
refusal. The write changed the linked request. Receiver failure
kept the prior publication and returned no normal answer. The
[ordinary helper](#propagate-failure-from-a-request-callback)
passed another 13,200 checks.

In 39,600 further comparisons instrumentation at both callback
entries confirmed the actual controller, offset, list links and
both advanced counts on delivery, including a prior request.
Neither callback ran on failure before publication. Restoring
the syntax note or the discovery body separately still withheld
output (203).

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `13dae8d0` and cod `044acd83`.
Both read 137 files including 24 pcl through EOF (2,454,868 and
2,454,850 bytes) and returned 1 at preparation without a
successor. Both shortened protected saves passed at both widths.

### Propagate failure from a request callback

The [request callback](Parser.cod#L5107-L5110) calls two
procedures and falls through. A single brace pair keeps the
supplier’s control destinations. Turning an explicit return into
a local success would change the caller. See CoD v0.13.1
[Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).

At [20838cc4](https://github.com/e-wrks/cod/commit/20838cc43adeec3e86312e5f6bc40f59dc610592)
[checking](checking/Sequence.cod#L1906-L1960) admits a void
single-brace body containing only named calls with one positional
name or field on a name. It still checks each call. Once the
[callee effects](checking/Bodies.cod#L800-L839) are known,
[preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2187-L2195) withholds this form if it
needs an outward transfer. Otherwise the existing
[call result](ValueEmission.cod#L267-L277) propagates failure.

The private 129-source observer `2e19eaf7` kept the
[one-declaration comparison](#deliver-the-matched-request-to-the-callback)
and false factory answer. A helper toggled the publication flag
through the request in single and double braces. Two calls restored
it. A Boolean helper read the field directly. A failing helper
left the request linked and both counts advanced, with no normal
answer. Those five variants passed 66,000 checks at packaged
`-O0` and `-O2` across both widths, moving storage and each refusal.
An explicit return and a call transferring to rejection withheld
output (203). The rejection helper in a full scope emitted.
Each written call in isolation still withheld output, leaving the
next request relay and diagnostic progress separate.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `b6473b49` and cod `92d7dd0c`.
Both read 137 sources including 24 pcl files through EOF
(2,452,803 and 2,452,785 bytes) and returned 1 at preparation
without a successor. Both shortened protected saves passed at
both widths. After #1375, [2207420a](https://github.com/e-wrks/cod/commit/2207420a50b9f7b51f2e1dcfd8cabd13b4e03609)
changed only Grouping in those inputs (+427 bytes). All 139
generated files per command matched. The reads and saves above
belong to the earlier revision.

### Deliver the matched request to the callback

[read_request](grammar/Selections.cod#L358-L381) links a request
and updates the visible and published counts before invoking
`committed(list)`. The arm already has the target. Loading the
nullable pointer again could lose it. The granting unit and the
request also have different offsets. See CoD v0.13.1
[Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Regions.md#graph-edges-and-backing-movement).

At [2ae3ae73](https://github.com/e-wrks/cod/commit/2ae3ae73e37bbb8c2fefcb887758598b604afb42)
[checking](checking/Installations.cod#L174-L186) uses the selected
binding and owner. The [owner and callback](https://github.com/e-wrks/cod/blob/2ae3ae73e37bbb8c2fefcb887758598b604afb42/compiler/checking/Installations.cod#L197-L241)
follow the same checked applications back to the supplier.
Only there does the owner have its local spelling. The
[received input](https://github.com/e-wrks/cod/blob/2ae3ae73e37bbb8c2fefcb887758598b604afb42/compiler/checking/Installations.cod#L262-L312) retains
the matched slot and the selected formal’s access and allocation
permissions. [Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2122-L2160) requires
that slot on the argument, or the identical fixed loan on the
separate diagnostic path. [Invocation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2250-L2287)
passes the actual controller and offset.

The private 129-source observer `29e52d85` restored the
notification in the [one-declaration comparison](#forward-the-recovery-synchronizer),
keeping the false factory answer. It replaced the
[outer relay](Parser.cod#L5116-L5131) with a full scope. Five
variants observed entry in 66,000 checks at packaged `-O0` and
`-O2` across both widths, moving storage and each refusal. They
used an empty body, read the publication flag or path, reordered
the inputs and renamed the owner in `declarations`, or cleared
`accepted` just before notification. On entry the controller,
offset, both links, prior tail’s next link when present, and both
counts agreed. Rejection and failure before publication made no
call. Another 13,200 checks toggled the flag through the argument
and observed the change on the linked request.

The written single-brace relay still withheld output (203).
So did separate full scopes with only `note_syntax(run.outcome)`
or only `committed(request)`. The progress installation and
the next invocation remain separate work.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `cf6905f7` and cod `0d95886c`.
Both read 137 sources including 24 pcl files through EOF
(2,450,695 and 2,450,677 bytes) and returned 1 at preparation
without a successor. Both shortened protected saves passed at
both widths.

After #1373, [bc0ec733](https://github.com/e-wrks/cod/commit/bc0ec73336a0a867b44bb4a21a766f1e24a48ca3)
changed the Grouping reader input by 13 bytes. The source lists
and all 139 translated files per command matched. The rebuilt
observer matched byte for byte, as did the reordered and cleared
request modules. The written relay still withheld output. The
read totals above belong to the earlier pin.

### Forward the recovery synchronizer

[read_request](grammar/Selections.cod#L358-L381) supplies a
Boolean group that takes a byte offset. [recover_committed](../bundled/pcl/Parsing.cod#L167-L199)
forwards it to `recover_one`. Only after a cut does the nested
item call it with the saved diagnostic offset. Replacing that
argument with the live issue can duplicate a report or skip a
different damaged token. See CoD v0.13.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).

At [f85794a7](https://github.com/e-wrks/cod/commit/f85794a7b8b3bc2644b9ee65c86b320c90ff14e1)
the [supply position](https://github.com/e-wrks/cod/blob/f85794a7b8b3bc2644b9ee65c86b320c90ff14e1/compiler/GroupCalls.cod#L203-L250) can carry a
supplied unary Boolean group with a branded UInt64 parameter.
[Checking](checking/Scalars.cod#L732-L762) compares the actual
brand and retains the single argument. [Invocation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2238-L2276)
evaluates it at the call. The [result controller](https://github.com/e-wrks/cod/blob/f85794a7b8b3bc2644b9ee65c86b320c90ff14e1/compiler/GroupCalls.cod#L131-L150)
still uses the niladic test.

A private 129-source observer `98ec84d6` used the
[short producer](#capture-the-enclosing-diagnostic-in-a-nested-item)
with the actual `recover_one`. A custom failure moved the working
issue to byte 7 after the snapshot. Five modules compared equality
and inequality with 7 using the saved or live offset and included
rejection before a cut. Across both widths, packaged `-O0` and
`-O2`, moving storage and each refused reservation, 12,032 checks
passed. Another 12,032 observed the argument and call count at
entry. The synchronizer ran once on reaching committed recovery
and never on parser success or before a cut. True registered the
original and allowed the caller to advance. False left the cursor
at the failure and retained the prior registration count.

Restoring the [selector and synchronization rule](grammar/Selections.cod#L314-L356)
passed 13,200 checks on one declaration with a false factory
answer and the final `committed(list)` call omitted. The observer
checked names, aliases, links, both counters and a prior request.
Another 2,336 checks included 0xff at byte 18 alone, at 18 and 20,
and at 18 and 32 across a comment, plus shifted UTF-8 prefixes.
Successful recovery recorded each offset once, left the semicolon
current and published no request. This caller stops before the
following declaration. Restoring notification withheld output
(203). The minimal request producer paired with the real
synchronization rule also withheld output.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `b7f7ca7f` and cod `ca2adfaf`.
Each read all 137 sources including 24 pcl files through EOF
(2,447,632 and 2,447,614 bytes) and returned 1 at preparation
without a successor. Both shortened protected saves passed at
both widths.

### Capture the enclosing diagnostic in a nested item

[recover_one](../bundled/pcl/Parsing.cod#L167-L191) receives
`original` from [with_recovery](../bundled/pcl/Choice.cod#L420-L449).
The nested `item` must read the same diagnostic even if another
failure has changed `issue`. Both can have the same owner and type.
See CoD v0.13.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Regions.md#graph-edges-and-backing-movement).

At [6ae50662](https://github.com/e-wrks/cod/commit/6ae50662ead059f48da375f858a30101cc25360e)
[preparation](https://github.com/e-wrks/cod/blob/6ae50662ead059f48da375f858a30101cc25360e/compiler/GroupCalls.cod#L112-L129) uses the existing
[enclosing invocation check](checking/Locals.cod#L164-L184).
The [inner supply](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3742-L3788) retains the borrowed
result controller and adds the received parameter. This path
excludes additional local records, loans and other used slots.
The [fixed target](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3927-L3946) travels as a controller
and offset without a writable slot or any new allocation right.
The [field read](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3569-L3593) uses the
[position of that input](https://github.com/e-wrks/cod/blob/6ae50662ead059f48da375f858a30101cc25360e/compiler/GroupCalls.cod#L291-L307).

A private 129-source observer (`9b611cf8`) kept the
[shortened producer and restored defer](#restore-the-enclosing-cut-count).
It replaced the working issue with a custom failure at byte 7
after saving the token failure. In place of synchronization the
inner item registered the working issue if the saved offset was 7.
The surrounding group then registered the original. On `import`
at bytes 0, 2, 7 and 9 only 7 gave both reports. Reading the live
offset gave both every time. Comparing the two offsets in either
order and renaming the parameter preserved the original result.
`using` bypassed recovery. Five modules passed 13,312 checks at
packaged `-O0` and `-O2` across both widths, shared and separate
input storage, moving backing and each failed reservation.
Passing the whole received reference again inside the nested
item still withheld output, as did calling the actual synchronizer
with either offset.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `16da4c91` and cod `dd45a708`.
Both read 137 sources including 24 pcl files through EOF
(2,446,961 and 2,446,943 bytes), returned 1 at preparation and
produced no successor. Both shortened protected saves passed
at both widths.

### Restore the enclosing cut count

[with_recovery](../bundled/pcl/Choice.cod#L420-L449) saves the
enclosing cut count and registers a write before resetting it.
A successful parser returns early. A failed one can move the
session backing before returning. In both cases the deferred write
must read the saved slot at exit and reach the current session.
The enclosing installation can restore its own count later and
hide a missed write here. See CoD v0.13.1 [Deferred registration
and execution](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#deferred-registration-and-execution).

At [959d40a2](https://github.com/e-wrks/cod/commit/959d40a2dce8c1e4abb6b7506cf4b9339e07c5b4)
[preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2591-L2626) admits an ordinary void
procedure with the existing [single restoration](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2363-L2382).
The destination is a field on a slot. The source is a slot or number.
This leaves the installed and reporting paths unchanged. The
[drain](ValueEmission.cod#L1388-L1402) tests registration and
disarms before executing the write.

The private 129-source observer kept the [shortened request and
direct registration](#receive-the-saved-diagnostic-in-recovery)
and restored the defer. Five variants passed 17,760 comparisons
at packaged `-O0` and `-O2` with both owner widths. Another
17,760 observed the count and current backing immediately after
cleanup inside `with_recovery`. The observations included early
success, recovery, an empty failure after registration, moving
storage and refusal at each reserve. Initial counts included
4,294,967,311. Changing the saved local to 97 before recovery
restored 97 inside the helper, then the caller restored its own
count. Returning at 99 before registration skipped cleanup.
Restoring [the inner item](../bundled/pcl/Parsing.cod#L182-L189)
still withheld output.

The same comparisons passed with observer `3dedeb91` on
`959d40a2` and `8b903816` on [b3b7a338](https://github.com/e-wrks/cod/commit/b3b7a338129f3ab11b647df360fa89792554304c)
after the Grouping update. The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built both command pairs. Each read 137 sources
including 24 pcl files to EOF, returned 1 at preparation and
produced no successor. Both shortened protected saves passed at
both widths on each revision.

| Source | cfe and bytes read | cod and bytes read |
| --- | --- | --- |
| `959d40a2` | `e887fa0a` · 2,443,554 | `aa403c90` · 2,443,536 |
| `b3b7a338` | `bb194641` · 2,444,179 | `c0015fae` · 2,444,161 |

### Receive the saved diagnostic in recovery

[Recovery](../bundled/pcl/Choice.cod#L420-L449) snapshots a
diagnostic before calling the recovery group. The group can still
see the live issue. After a new report, reading the issue in place
of the snapshot would register the wrong offset and expectation.
See CoD v0.13.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Regions.md#graph-edges-and-backing-movement).

At [d781b990](https://github.com/e-wrks/cod/commit/d781b990afc7204d45e550be238b50f93cdf26f9)
[preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2122-L2149) requires a nonwritable
[received parameter](checking/Installations.cod#L235-L254) and
the identical fixed loan on the argument, with matching storage
widths. [Invocation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2238-L2272) passes its controller
and offset. The [entry slot](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L416-L431) belongs to this
invocation. [Unpacking](Values.cod#L166-L169) skips it when restoring
captures. [Passing it on](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L4087-L4104) uses that slot
even when the issue has the same owner and product type.

A private 129-source observer shortened the declaration loop and
request producer to cut, require `using` and return a request.
It omitted the cut restoration and replaced the inner synchronization
in [recover_one](../bundled/pcl/Parsing.cod#L167-L193) with direct
registration. Nine emitted variants passed 22,016 comparisons at
packaged `-O0` and `-O2`, with both owner widths, UTF-8 prefixes,
shared and separate input, moving storage and each refused reserve.
On `import`, the original retained the token expectation for
`using` at the first token even after a custom failure at byte 7.
Registering both in either order preserved their distinct contents,
history and count. Successful parsing skipped recovery. Restoring
the defer alone or the inner synchronization alone still withheld
output. These are separate remaining uses.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built each pair below. Both commands read all 137
sources including 24 pcl files through EOF, returned 1 at preparation
and produced no successor. The shortened protected saves passed at
both widths. The nine variants ran separately on each revision.
After the extra pending link, the narrow unit and pending record
end at 260 bytes and the next request starts at 264.

| Source | Observer | cfe and bytes read | cod and bytes read |
| --- | --- | --- | --- |
| [d781b990](https://github.com/e-wrks/cod/commit/d781b990afc7204d45e550be238b50f93cdf26f9) | `bfcfb0e3` | `5a7a2fbc` · 2,441,559 | `0cc8b2f2` · 2,441,541 |
| [a65829b4](https://github.com/e-wrks/cod/commit/a65829b469ed617a94a2e98375ce8273916b4722) | `f895b49d` | `eb6c673e` · 2,442,782 | `3175fab0` · 2,442,764 |
| [e0b5fd24](https://github.com/e-wrks/cod/commit/e0b5fd24d61efe6f878bf2273390da9fa3de5794) | `9b01c2f4` | `9579dadb` · 2,443,032 | `4600c478` · 2,443,014 |

### Forward the draft through a supplied group

[Bracket arguments](Parser.cod#L329-L337) use a draft passed
through several procedures. In [a constructor](Parser.cod#L978-L991),
`constructor_value` also returns an expression under the draft's
owner. Reading the offset alone would lose the controller needed
by [the result](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L764-L785). See CoD v0.13.1
[Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Regions.md#graph-edges-and-backing-movement).

At [d06c7ee8](https://github.com/e-wrks/cod/commit/d06c7ee82413dd105054a255288b61c222e2f844)
[forwarding](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/checking/Locals.cod#L644-L678) retains the original
loan and identifies the immediate parameter. [Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L4062-L4087)
requires the same fixed loan, required product input and uniform
width. It finds [that input's position](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/GroupCalls.cod#L195-L240)
and reads the [unpacked slot](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3943-L3971) with its
controller. A direct fixed declaration still uses its own entry.

Two 129-source observers `d6084894` and `0f1d157b` prepared one
width apiece. A shortened factory body called `value_brackets`
with a shortened expression reader that made a leaf and started
a chain for each name. The narrow variant used a private 32-bit
ParseRun. With a spare draft before or after the parameter,
changing the selected argument moved every chain to the other
draft. At packaged `-O0` and `-O2`, 48,128 comparisons covered
empty and repeated arguments, UTF-8, moving storage and each
failed reserve. They checked both draft heads, previous links,
argument tails, leaf bounds and publication.

The wide observer also emitted `d9669977` with the original
[factory probe](Parser.cod#L2026-L2051) and `make_exception`.
The private driver entered one declaration, observed the lookahead
answer and advanced. Other statement and declaration paths were
shortened. The packaged `-O0` build passed 710 checks on sixteen
inputs with shared or separate source and refusal at each reserve.
These included `throw make exception E(make T(名), make T(x[y])).f`,
a constructor without a suffix, causes and rejected prefixes.
Restoring [request recovery](grammar/Selections.cod#L358-L381)
in the bounded driver still stopped at [the reference argument](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2122-L2132)
of `recover(failure)`.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `767fdf15` and cod `7ed35355`.
Both read all 137 files including 24 pcl sources through EOF at
2,440,250 and 2,440,232 bytes respectively. Both returned 1 at
preparation without a successor. Both shortened protected saves
passed at both widths.

### Discard the factory result after receiving the view

[The factory probe](Parser.cod#L2038-L2051) needs the cursor after
`make_exception` even though it discards the expression. The group
receives its own Reader. The enclosing procedure supplies the
original start and fixed draft. See CoD v0.13.1 [Direct lexical
access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [Normal tails in a void context](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context).

At [3617f03a](https://github.com/e-wrks/cod/commit/3617f03aed545e1b8026af0120657484d2ea2a18)
[receipt checking](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/GroupCalls.cod#L459-L508) identifies the call
inside the discard and requires that invocation's view on a uniform
layout. [Unpacking](Values.cod#L212-L235) leaves the group-local view
alone. The [supply](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3691-L3784) carries the fixed loan
and immutable branded start at their own positions. [Ordinary call
preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L4222-L4260) preserves argument evaluation,
the callee's cleanup and failure even when the caller ignores the
normal result.

Two 129-source observers `ad14a984` and `b968cf66` prepared one
width apiece. The narrow comparison used a private 32-bit ParseRun.
A shortened declaration observed the probe answer. A shortened
`make_exception` consumed the keyword and name, checked Destination
and returned a leaf from the supplied start to the name end. Eight
variants per width included an adjacent second offset, selecting
it instead, a renamed parameter, a second scan with local scratch,
early return and failure before or after allocating a result.
A second view declaration remained pending at 203.

At packaged `-O0` and `-O2`, 54,720 comparisons checked the leaf
bounds, next token, publication, movement, refusal at each reserve
and retirement on success and failure. The intact callee still
stopped preparing a forwarded draft in [the bracket
callback](Parser.cod#L329-L337).

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `b26698c7` and cod `10063849`.
Both read all 137 sources including 24 pcl files through EOF at
2,438,368 and 2,438,350 bytes respectively. Both returned 1 at
preparation without a successor. The shortened protected saves
passed at both widths.

### Borrow the probe roots across growth

[The probe](Parser.cod#L2034-L2048) takes the session and issue
from the same private ParseRun. Creating a draft may move the
backing before either root is read again. The token belongs to
a separate lexical allocation. See CoD v0.13.1 [Graph edges and
backing movement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Regions.md#graph-edges-and-backing-movement)
and [Root access and owner roles](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Regions.md#root-access-and-owner-roles).

At [0df1d03c](https://github.com/e-wrks/cod/commit/0df1d03cf60ab32a734a083f16d816d9941247e8)
[the checked acquisition](https://github.com/e-wrks/cod/blob/0df1d03cf60ab32a734a083f16d816d9941247e8/compiler/checking/Sequence.cod#L1873-L1881)
belongs to the computation that opens it. [File response](https://github.com/e-wrks/cod/blob/0df1d03cf60ab32a734a083f16d816d9941247e8/compiler/FileResponse.cod#L265-L284)
reads the same fact. A [direct argument](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3890-L3916)
must identify that exact acquisition. [Forwarding](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L4114-L4149)
keeps using the intervening formal. The [declaration walk](RegionStorage.cod#L87-L164)
computes the aligned start for both initialization and borrowing.
The [call](ValueEmission.cod#L1104-L1115) gets the live controller
and offset. No backing address crosses the call.

The 129-source observers `5d1d56ad` and `6d1048d0` each prepared
one input width. Both opposite-width calls withheld output at 203.
The ordinary call still requires one layout for its managed fields.
Lexical scratch stayed narrow in both. For each width six shortened
probe bodies covered cursor and issue readback, reversed argument
order, draft allocation, writing the issue after growth, failure
after writing and another diagnostic declared first but initialized
last. That spare retained offset 99. The probe session kept the
start of `exception` and the issue received the start of `make`
only on the paths that wrote it.

At packaged `-O0` and `-O2`, 13,296 comparisons checked both
roots, the outcome, lexical token bounds, retirement of the current
backing and delivery or its absence. They included shared and
separate input, forced movement and refusal at each allocation.
The intact call inside the nested group still withheld output.
The next preparation stop is the explicit discard following
`current_reader`.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `4777a446` and cod `bd57149d`.
Both read 137 sources including 24 pcl files through EOF at
2,435,539 and 2,435,521 bytes respectively, returning 1 at
preparation without a successor. Both shortened protected saves
passed at both widths. Both inventories matched after
[#1357](https://github.com/e-wrks/cod/pull/1357).

### Retire the local parse run

[Factory lookahead](Parser.cod#L2026-L2036) may return before opening
the probe. It may also fail to acquire the probe after allocating
a token. A direct allocation failure return here would skip release
of the token. CoD v0.13.1 [Storage](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement)
leaves release responsibility with the owning variable.

At [da92a2aa](https://github.com/e-wrks/cod/commit/da92a2aad4d82b4d2df5f98c1e9fa2a43491c216)
[prepare the declaration](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L1716-L1735) only for its
own checked acquisition. Reuse the [region layout](RegionStorage.cod#L87-L151)
and [initial stores](TreeEmission.cod#L35-L76). Root positions
follow declaration order, writes follow construction order.
The layout reads checked facts directly, avoiding a dependency
back on function preparation. The [supported activation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2547-L2569)
has one outer acquisition and a scalar result, optionally with
lexical scratch, without a delayed group or handler.

Start with an empty controller. [Acquire](ValueEmission.cod#L1075-L1088)
at the declaration, including the header and fields at the selected
width. On failure leave the controller empty and go to the ordinary
failure path. Hold the result across [cleanup](ValueEmission.cod#L1400-L1414).
Release the current backing if present, then the lexical storage.
A skipped acquisition needs no release.

The private observer now takes 129 sources (`ec90ab02`). It kept
the factory prefix and used the returned Boolean to count publication
instead of parsing a declaration. Seven cuts covered the prefix
alone, 64-bit and 32-bit runs, returning false or failing an assertion
after acquisition, acquisition without local scratch, and a later
lexical allocation. The 12 inputs included each early return,
a multibyte name and a damaged operand. The prefix alone establishes
no decision about the suffix or cause.

Packaged `-O0` and `-O2` passed 14,256 comparisons across both
external widths, shared and separate input and three leading trivia
variants. The harness moved storage on growth and refused each allocation
in turn. The observer checked the Boolean effect or preserved
delivery sentinel, each allocation and retirement, and the live
bytes just before release. A 32-bit ParseRun used 144 bytes and
a 64-bit one 160. Both retained their header, zero fields, absent
links and EmptySuccess. The lexical token used its own storage.
Restoring the call to probe_factory still withheld output at 203.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `1c7bbf1d` and cod `307586e4`.
They read 137 sources each including 24 pcl files to EOF at
2,432,611 and 2,432,593 bytes respectively. Both stopped at
preparation with status 1 and no successor. Both shortened protected
saves passed at both widths. The command inputs matched after
[#1354](https://github.com/e-wrks/cod/pull/1354).

### Pass the roots of the factory probe

[Factory lookahead](Parser.cod#L2026-L2051) must distinguish
`throw make exception E().field` from a field on the cause in
`throw make exception E() from cause.field`. Only the first continues
the factory expression. Keep the prefix scans, token and private
ParseRun in the caller. Pass the two roots to the procedure that
tries the grammar. Its draft and diagnostic use the probe region.
Its writable lookahead token stays in lexical storage. Only the
Boolean leaves the probe.

At [1d942369](https://github.com/e-wrks/cod/commit/1d942369f993cad752cc88e489ca668bebf80be7)
[argument checking](checking/Scalars.cod#L628-L658) checks the
[direct field base](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/checking/Locals.cod#L617-L625) against the
current use before trying the [acquired roots](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/checking/Locals.cod#L688-L726).
Consume that use only on success. This shares the root lookup
with local calls and leaves other field operands to their existing
checks. The declaration selects the acquisition and the field
identifies the root. See CoD v0.13.1 [Root access and owner roles](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Regions.md#root-access-and-owner-roles).

A 128-source observer `995895e0` found both checked bodies and the
ParseSession and Diagnostic on the same acquisition. Reversing
their argument and parameter order, renaming and changing the
acquired width kept the correspondence. Duplicating the session
or naming an unknown root withheld it. Observer `9b340f68` also
checked the distinct lexical loan for the token.

A 76-source seed client exposed the procedure before and after
factoring at [7857f999](https://github.com/e-wrks/cod/commit/7857f999cd992a283fbcef5a3ed76ceb2411529e)
and 1d942369. Both returned 86 at packaged `-O0` and `-O2`.
Ten inputs included a second call, UTF-8, nested causes, a
rejected operand and a prefix mismatch. With both live session
widths, cuts before and after lookahead reached the same session.
Its cursor, publication and registration counts, outcome,
diagnostic offset and input token bounds survived the probe.

The [bounded nested choice](#check-the-choice-inside-a-request)
with lookahead returning false still passed 20,736 grouped and
12,144 single-selector comparisons. Restoring the probe withheld
output at 203, as did the intact request. Preparing even the
prefix with the local acquisition remains separate.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `ac609182` and cod `4986352a`.
Each read 137 sources including 24 pcl files through EOF
(2,429,808 and 2,429,790 bytes respectively), stopped at
preparation with status 1 and produced no successor. Both
shortened protected saves passed at both widths. Both inventories
matched after [#1352](https://github.com/e-wrks/cod/pull/1352).

### Check the choice inside a request

In `using "A" { T { .. }, X { a, b } }`, the [outer choice](grammar/Selections.cod#L210-L226)
must return one Request. Each [inner choice](grammar/Selections.cod#L84-L106)
returns its own SelectedMembers. Both pass through [the same two
wrappers](../bundled/pcl/Parsing.cod#L97-L114). Comparing just the
wrapper expressions stopped checking at the inner combine. Treating
every new activation as distinct could expand a recursive call forever.

At [4dc8ec44](https://github.com/e-wrks/cod/commit/4dc8ec44fe411d343e2b22800b2f88b3d158f837)
[the recursion check](checking/Bodies.cod#L181-L264) starts from
the supplier of the matching expression. [Supplying](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/checking/Entries.cod#L237-L258)
records the enclosing activation and [forwarding](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/checking/Locals.cod#L641-L685)
retains it. Follow each wrapper's leading group until reaching a
substituted call. Two different written call expressions justify
checking afresh. If either origin is missing or both are the same
site, this comparison adds no distinction. The set of written sites
is finite. Other group positions do not extend this search.

The origin decides only whether to check another body. Each invocation
retains its actuals, specialization, owner, active handlers and live
captures. See CoD v0.13.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).
A private trace distinguished combine, ordered_choice, the inner
non-generic choose, child and delivered. Repeating combine inside
the same producer gave the same origin. Two plain choices and a
plain choice on either side of a generic one demonstrated the
three missing-origin cases. All four controls withheld output at 203.

The 128-source observer `ba7d759c` kept [shortened recovery](#supply-the-unit-grant-to-the-request-producer),
returned false for factory lookahead and stopped publication after
both counters, before committed. Five variants covered the grouped
branch, reversed generic clauses, an independently renamed member
owner, an extra local in the wildcard producer and the restored
ungrouped and omitted branches. They passed 103,680 comparisons
including repeated inputs. The last variant passed 12,144 more on
single selectors. Inputs included a UTF-8 alias, a trailing comma,
an alias interrupted by `export F { x, y }`, repeated names, empty
members and missing closes. The observer followed each selector,
its members and their aliases, checked both list ends and preserved
a previous request on failure. Packaged `-O0` and `-O2` exercised
both widths, shared and separate input, moving storage and refusal
at each allocation.

Restoring [factory lookahead](Parser.cod#L2024-L2046) withheld
output. The prefix through the scratch token scans emitted in
isolation. Adding the acquisition of the local ParseRun required
further preparation. The intact request remains pending.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `dd0e886f` and cod `de1d9c4f`.
They read 137 sources each including 24 pcl files through EOF at
2,429,242 and 2,429,224 bytes respectively. Both stopped at
preparation with status 1 and no successor. Both shortened protected
saves passed at both widths. The two inventories matched after
integrating [#1348](https://github.com/e-wrks/cod/pull/1348).

### Keep the start of an operation list

After `as`, the [selector](grammar/Selections.cod#L160-L169)
can encounter the next declaration. In `export F { x, y }` the
[receipt probe](grammar/heads/bindings/Bindings.cod#L249-L256)
advances the scratch token before it fails. [Operation lookahead](grammar/heads/publication/Publication.cod#L404-L456)
must scan again from just after `{`. Saving the byte offset lets
it recognize both names. Reading the advanced token's end instead
misses the list.

At [bce159cb](https://github.com/e-wrks/cod/commit/bce159cb6578f7bfdc7301670cf31babcb17b742)
the [statement check](checking/Sequence.cod#L1228-L1236)
keeps explicit product construction on its existing path.
[Scalar initialization](checking/Scalars.cod#L2076-L2096) checks
the initializer before adding its slot, keeps the ByteOffset type
and sets write access from the binding. A fixed scalar cannot supply
a [writable word](checking/Calls.cod#L1295-L1323). See CoD v0.13.1
[Values and member types](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#values-and-member-types)
and [Units and nominal scalar domains](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#units-and-nominal-scalar-domains).

The 128-source observer `12e9ed18` called interrupted_alias and
isolated operation_mark at the same site. Five modules passed
12,384 native comparisons including a renamed binding, a mutable
copy and the changed scan start. Inputs included UTF-8 trivia,
symbolic operations, a receipt, a missing comma and a default
group. A writable UInt64 passed by reference and read back after
assignment passed 4,960 more. Passing a fixed copy to that writer,
writing `inside` or giving `scan` a ByteLength withheld output at 203.
A separate increment through that writable word also stayed pending.
The [member and export controls](#capture-the-inner-list) passed
34,416. These runs used packaged `-O0` and `-O2`, both widths,
shared and separate input, movement and each refused allocation.

The grouped request emitted with factory lookahead returning false,
the nested member branch omitted and [recovery shortened](#supply-the-unit-grant-to-the-request-producer).
Restoring the member branch stopped at the inner choice. Both
producers use the same [wrapper expressions](../bundled/pcl/Parsing.cod#L106-L114)
for distinct calls. The full request still withheld output.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `e8d1e862` and cod `cc2ec249`.
Each read all 137 sources including 24 pcl files through EOF
at 2,427,784 and 2,427,766 bytes respectively. Both returned 1
at preparation without a successor. Both shortened protected saves
passed at both widths. The two source inventories remained identical
after integrating [#1346](https://github.com/e-wrks/cod/pull/1346).

### Append to the request from the comma body

The second [request producer](grammar/Selections.cod#L217-L226)
allocates a list. The comma callback needs that particular result
even after earlier appends moved the storage. The grouped and single
paths share [read_selector](grammar/Selections.cod#L183-L187).
It reads one selector with the same factory callback, site and live
level, then appends it. The writable list supports the helper's N.
The caller provides authority in that owner through its placement.
Reading a captured reference alone confers no right to allocate.
See CoD v0.13.1 [Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#owner-qualified-construction)
and [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).

A 49-source seed client compared the original calls at
[cee61372](https://github.com/e-wrks/cod/commit/cee613722b10515303b45e29fee5b5be9f80cb7e)
with the helper at [221d119a](https://github.com/e-wrks/cod/commit/221d119aeda19301fe9df5cf85200f1937eb1172).
Both used the unchanged selector body. Starting with a prior tail,
`A as 名` with or without `{ x, y }` appended the alias at [5,8)
and restored the enclosing level. With `{ }` the prior tail stayed
last with no next link. The level remained SingleMembers or
NestedMembers according to the site. Both clients returned 86 at
packaged `-O0` and `-O2` exercising 32 and 64 bits.

At [09d08ac6](https://github.com/e-wrks/cod/commit/09d08ac6a5f55b4ccb28b7cd128dc6feaeef770e),
[preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3636-L3699) checks the immediate producer,
its lexical facts and the allocator of the fixed result. The new
environment copies incoming components from their enclosing positions.
It [saves the list](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3808-L3827) from its own declaration
only when used. The [argument](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3950-L3986) reads both
controller and offset at the inner position. An unused earlier result
needs no load.

The 128-source observer `44f6e785` used [shortened recovery](#supply-the-unit-grant-to-the-request-producer)
and publication through both counters. It kept the wildcard and
grouped list, shortened the individual selector to take one name,
and omitted the ungrouped suffix and committed callback. Six modules
passed 32,352 native comparisons. An unused list, a spare allocated
before or after the list, appending to the spare alone and retaining
both distinguished the captures. Inputs included a trailing comma,
a three-name list with a UTF-8 name and a failed close. Each completed
append preserved the earlier links. Failed reads left the unit's
previous tail and counters intact. The [member and export](#capture-the-inner-list)
controls passed 34,416. These ran at both levels and widths with
shared and separate input, moving storage and each refused reservation.

The earlier inline placement of the nested selector still withheld
emission at 203. The intact selector and full request also withheld
output. The [alias lookahead](grammar/heads/publication/Publication.cod#L404-L427)
needs a fixed scalar position. Nested member choice, factory lookahead
and full recovery remain separate.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `318f34d9` and cod `b1849a1e`. Both
read 137 sources including 24 pcl files through EOF at 2,427,728
and 2,427,710 bytes respectively. Both exited 1 at preparation
without a successor. Both shortened protected saves passed at both widths.


### Allocate a request in either choice branch

The [wildcard and list](grammar/Selections.cod#L210-L227) both
allocate a request in the result owner of `selection`. The enclosing
procedure receives that controller. Its supplied branches run in
their own activations and read the controller from their lexical
environment. See CoD v0.13.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement).

For a [placed call](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3165-L3191) in a producer, check
that the exact supplier provided the group's destination and that
the allocation uses its allocator. A borrowed controller alone
gives no allocation authority. A [fixed result](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3241-L3255)
must belong to this invocation. A direct return has no fixed slot.
[Call preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3328-L3351) uses the controller already
[unpacked at group entry](Values.cod#L138-L156). An ordinary placed
routine still forwards its incoming destination.

At [a479f467](https://github.com/e-wrks/cod/commit/a479f46738b2a16bf4685addfd369ff288996e42)
the 128-source observer `bcd16080` emitted seven bounded readers
with [shortened recovery](#supply-the-unit-grant-to-the-request-producer)
and publication through both counters, omitting `committed`. Three
kept the original wildcard arm and shortened the list arm to take
one token and return its fixed request. One renamed the owner and
reversed the bindings. Another allocated a spare before returning.
Four more used the selected token's bounds for the path, crossing
direct calls and fixed loans on the two sides.

For using and import, `..` linked one wildcard with both spellings
on the dots. A name retried after the cut. A previous request kept
its identity and linked the new tail. A failed close or reservation
kept the old ends and counters, including failure between creating
the request and appending the wildcard. The seven passed 29,664
comparisons at packaged `-O0` and `-O2` across both widths, shared
and separate inputs, movement and each failed reservation.
The [member and export](#capture-the-inner-list) controls passed
34,416. Selecting P instead of N in the second producer withheld
output at 203. The intact request also stopped at 203. The comma
body still needs the list created inside the second branch.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `58a1018a` and cod `77d7ff4e`. Each
read 137 sources including 24 pcl files to EOF at 2,425,801 and
2,425,783 bytes respectively. Both stopped at preparation with
status 1 and no successor. Both shortened protected saves passed
at both widths.


### Increment the active cut counter

An [opening selector](grammar/Selections.cod#L203-L210) commits a
request before its local choice. In [cut](../bundled/pcl/Parsing.cod#L58-L61)
the declared alias selects the installed session's counter once.
Updating a temporary copy would let the enclosing rule retry.
See CoD v0.13.1 [Declared place aliases](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#declared-place-aliases)
and [Symbolic tokens and operations](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#symbolic-tokens-and-operations),
and the [project caller](../workloads/projects/README.md#keep-the-current-parse-session-private).

[Entry](Entry.cod#L812-L906) visits the operand before introducing
the local. [Checking](checking/Scalars.cod#L1964-L2001) requires a
writable field and the exact binding at the immediately following
terminal `<-:+` update. The [literal and addition](checking/Scalars.cod#L1863-L1898)
checks are shared with local counters. With only a UInt64 field and
an integer literal, nothing can change the active session between
selection and addition. [Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L1349-L1386) uses
the same field for the read and write. [Emission](ValueEmission.cod#L917-L936)
evaluates its receiver once, checks overflow and stores through
the same controller and offset on success.

At [daef65a1](https://github.com/e-wrks/cod/commit/daef65a15ae1e228d5277153fd269c15ea577b7c)
the 128-source observer `6f18ff41` emitted the original cut in a
shortened selector returning a new request after the opener. The
[shortened recovery](#supply-the-unit-grant-to-the-request-producer)
still used two nested items. No brace or a double opener skipped the
cut. Private variants renamed the alias, added 9 or 4,294,967,339,
called cut twice, rejected after commitment or fed the brace to
`member_list` after the cut. That last choice accepted `..`, retried
on `x, y,` and `x as y`, and rejected the empty list.

Six modules passed 21,840 native comparisons. Another 21,840 observed
the controller, value and number of stores. Overflow skipped the
failing store, including after a successful first increment. Leaving
`during` restored the prior counter even on failure. A default member
list with a cut before its choice passed 6,576 more. These runs used
packaged `-O0` and `-O2`, both widths, shared and separate input,
moving backing and refusal at each reservation.

An intervening assertion, a statement after the update or a different
destination still withheld output. General alias lifetimes remain
open. The intact request branch stopped at 203 without emission.
The [choice after cut](grammar/Selections.cod#L210-L227) still needs
the supplier's result controller for the fixed request. Full recovery
also needs delivery of the saved diagnostic argument.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `7c740feb` and cod `4da43360`. Each read
137 sources including 24 pcl files through EOF at 2,424,732 and
2,424,714 bytes respectively. Both exited 1 with preparation pending
and no successor. Both shortened protected saves passed at both widths.


### Supply the unit grant to the request producer

[The supplied producer](grammar/Selections.cod#L358-L365) returns
`selection(...) where [N -> N]`. It never reads `unit` as a value.
Its placement still needs the actual allocating formal under N.
Borrowing N through recovery does not grant allocation. See CoD
v0.13.1 [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement)
and [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).

[Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2024-L2084) checks the returned call's
destination against the supplier and the exact input selected for
the required result. [Group entry](Values.cod#L138-L162) unpacks
the grant from that managed formal's existing position. A placed
supplier retains its separate controller component.

At [bb48ee98](https://github.com/e-wrks/cod/commit/bb48ee98a124bb3b3ea05f16bc4f1d384426274d)
the 128-source observer `9a02bd12` emitted five bounded request
readers. They kept the actual producer, stopped selection after
reading the quoted path and returned `new_request` there. They used
[the nested items](#share-the-selected-slot-with-the-nested-item)
in place of full recovery and omitted the final committed callback.
With the reader and unit exchanged, a renamed owner, reversed clause
entries or an extra diagnostic in P, the unit still received the
request. Another variant allocated a second request before linking.

For using and import, the path bounds excluded the quotes and the
extend bit distinguished the two. A previous tail linked to the new
request while the first stayed unchanged. Without a prior request
both ends identified the new node. A missing quote or failed reserve
left both links and both publication counters unchanged. The five
readers passed 9,024 native comparisons. Another 9,024 observed the
controller and receiving slot directly. A failure after delivery
preserved the received offset even when publication failed.
The [list and export](#capture-the-inner-list) controls passed
34,416. All used packaged `-O0` and `-O2`, both widths, shared and
separate input, moving storage and each refused reservation.

The full request branch still withheld output at 203. In a separate
cut with the shortened recovery, the [opening selector](grammar/Selections.cod#L203-L210)
reached the level update. Adding `cut()` withheld emission.
The saved diagnostic argument to full recovery also remains pending.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `bd9c2a8b` and cod `90f28f51`. Each read
137 sources including 24 pcl files through EOF at 2,419,997 and
2,419,979 bytes respectively. Both stopped at pending preparation
(status 1, no successor). Both protected saves passed at both widths
with analysis shortened before the module read.


### Share the selected slot with the nested item

[The producer](../bundled/pcl/Parsing.cod#L167-L184) writes
`selected` inside `item`. The enclosing group can then clear it.
Both operations need the pointer in `recover_one` even when the
outer group first uses it after supplying the inner body. See CoD
v0.13.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).

[Sharing](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/GroupCalls.cod#L295-L365) checks the supplier and enclosing
invocation. For a pointer under the captured result controller, both
sites must identify the same receipt. Its declaration selects the
component of the outer descriptor. A prior clear can expose another
local slot description in the enclosing group without changing that
receipt. [Unpacking](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L267-L310) uses the original grant
and the same nonzero component position. This covers one enclosing
group. The separate inner record path remains unchanged.

At [4dfb1152](https://github.com/e-wrks/cod/commit/4dfb1152be1ce3c2e54b1ff7b1ad2932e3a47dd1)
the 128-source observer `735662ab` emitted five private variants of
the [placed member comparison](#relay-the-borrowed-request-controller).
Two nested items stood in for the recovery boundary and its parse
body. With or without a clear before the inner item, the returned
list survived growth. It also survived a clear of a different
pointer declared first. With that other pointer declared last,
returning it gave absence whether cleared before or after the item.
Returning the earlier pointer in this order remains pending at
[the return check](checking/Sequence.cod#L1347-L1354).

The five modules passed 3,480 native checks. Another 3,480 observed
the receiving slot directly, including the unchanged marker on a
failure before delivery. The [list and export](#capture-the-inner-list)
checks passed 34,416. All used packaged `-O0` and `-O2`, both widths,
shared and separate input, moving storage and each failed reservation.
The request branch still stopped at 203 without output. Its producer
needs the unit's formal grant for the placed call to
[selection](grammar/Selections.cod#L358-L366).

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `ce338b70` and cod `3af45227`. They read
137 sources each including 24 pcl files through EOF at 2,418,336 and
2,418,318 bytes respectively, stopping at pending preparation (status
1, no successor). Both protected saves passed at both widths with
analysis shortened before the module read.


### Relay the borrowed request controller

[read_request](grammar/Selections.cod#L358-L381) receives a possible
Request under the unit's owner. [recover_committed](../bundled/pcl/Parsing.cod#L167-L199)
forwards that owner to `recover_one`. The session and live diagnostic
can be in a different region. A zero offset still has the selected
owner. Only normal delivery can replace the receiving slot. See
CoD v0.13.1 [Establishing a callable result](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#establishing-a-callable-result)
and [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement).

[Receiving the call](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L4045-L4072) requires the same input
as the selected substitution. [The relay](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L949-L965)
checks that input against its own borrow before forwarding.
[Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3163-L3223) takes the controller from the
actual formal, the matching destination or the incoming borrow.
The hidden controller grants no allocation. Ordinary calls still use
their formal roles. Generic reentry and mixed layouts remain outside
this path.

At [db08d39e](https://github.com/e-wrks/cod/commit/db08d39e0ec32fb4a0dbddbc2f64c9e50abbb60d)
the 128-source observer `2fcd5936` emitted five bounded readers.
All kept the forwarding call and shortened `recover_one`. The request
cut returned the initially absent local without running the producer.
Four private member readers used a placed supplier. They returned
a wildcard list, cleared it before returning, rejected after reserving
the member, or skipped the producer. A later allocation moved the
backing before the list read. The synchronizer was unused.

The five modules passed 2,880 native comparisons. A second 2,880
observed the incoming controller and the receiving slot directly
in private instrumented copies. Normal delivery wrote offset 320
or 456 for the list and zero for absence. Rejection or failure before
delivery left the initial marker 136 unchanged. Reordering the unit
and reader, renaming the binders and reversing clause order together
or separately added 864 checks of the actual unit controller.
The [list and export](#capture-the-inner-list) controls passed
34,416. These runs used packaged `-O0` and `-O2`, both widths,
moving storage, each refused reservation and shared or separate input.
The request branch with the original recovery still withheld output
at 203. The nested item needs the live selected slot. Successful
synchronization in that branch remains unverified in emitted code.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `9f9051f2` and cod `673f5b95`. They
read 137 sources each including 24 pcl files through EOF at 2,416,370
and 2,416,352 bytes respectively. Both stopped at pending preparation
(status 1, no successor). Both protected saves passed at both widths
with analysis shortened before the module read.


### Reset depth after a member separator

When a semicolon and a member close precede a comma,
[recover_separator](grammar/Selections.cod#L280-L291) leaves that
comma for the outer list. [The synchronizer](grammar/Selections.cod#L314-L356)
sets depth to zero before looking for the next sibling. Retaining
the old depth can make it consume the caller's close too.

[Value transfer](checking/Scalars.cod#L1956-L1966) first checks
the writable destination. For a bare integer assigned to UInt64
or UInt8 it uses the [existing range check](checking/Scalars.cod#L136-L145)
and records the value with that type. The written type still
governs an annotated operand. No strict brand is inferred from
the destination. See CoD v0.13.1 [Numeric inference and text literals](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#numeric-inference-and-text-literals).

At [70b29ed3](https://github.com/e-wrks/cod/commit/70b29ed312874688d518c7013413430ac6188497)
the 128-source checker observer `ba7a67a9` reached the checked body
of `recover_selection` through the [saved offset](#use-the-saved-offset-inside-item)
(131). The two explicit UInt64 resets 0 and 4294967296 also reached
131. An explicit UInt8 zero still withheld that body (130).

In a bounded default reader, a private member rule called the
original synchronizer at NestedMembers and checked the next token.
After `; }, x } }` or `; }, U as Box {a} } }`, both the actual
and explicitly typed reset left the final close for the caller.
Forcing depth to one failed the boundary assertion before publication.
All three agreed without the comma. The 3,504 native comparisons
included comments and multibyte names.

Observer `a72dd932` also passed 34,560 comparisons using the readback
to enable aliases. The writes covered zero, 4294967339, a second
write of 8589934605, and bytes 3 and 255. Explicit UInt64 zero
passed 6,912 more. Byte 256 and bare zero for ByteOffset withheld
emission. The [list and export](#capture-the-inner-list) controls
passed 34,416. These checks used packaged `-O0` and `-O2`, both
widths, shared and separate input, moving storage and each refused
reserve. Preparing the request branch still stopped at 203 without
output.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `97839abd` and cod `3136b937`. Each
read 137 sources including 24 pcl files through EOF at 2,413,951
and 2,413,933 bytes respectively. Both stopped at pending
preparation (status 1, no successor). Both protected saves passed
at both widths with analysis shortened before the module read.


### Use the saved offset inside item

[The synchronizer](../bundled/pcl/Parsing.cod#L184-L190) receives
`original.offset` inside a nested `item`. [Selection recovery](grammar/Selections.cod#L332-L335)
uses that byte position to avoid reporting the same malformed token
twice. A different malformed token still needs its own finding.

[Supply](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/checking/Entries.cod#L237-L256) saves the visible slots and
the enclosing invocation. [Checking the group](checking/Bodies.cod#L806-L828)
installs its scope before following nested calls. [Local lookup](checking/Locals.cod#L162-L208)
uses the visible declaration only when it is the received loan
parameter of that exact invocation with the same supplier.
The slot retains the [checked target and owner](#bind-the-saved-diagnostic-in-recovery)
under CoD v0.13.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).

At [4fe076cb](https://github.com/e-wrks/cod/commit/4fe076cbabd19f6a62475364fd00e04e4294cd78)
the 128-source observer `24b09a88` in a shortened declaration
reader found the nested scope (122, previously 121). Observer
`576ec69c` followed the second callback's ByteOffset argument to
a field read on the received input. It reached the selected
`recover_selection` without a checked body (130). Renaming the two
owner roles independently, saving a later snapshot or reading
`issue.offset` first preserved that result. Passing the live field
instead identified the separate issue input (126). Omitting the
[depth reset](grammar/Selections.cod#L325-L332) or explicitly typing
the zero let the check pass that branch. Reference delivery remains
pending. The request observer `2bec00d0` withheld emission (203).
Its separate [list and export](#capture-the-inner-list) controls
passed 34,416 native comparisons with moving storage and refused
reserves.

A separate 77-source seed client used the original `collect` on a
damaged selector followed by a valid request. Byte 0xff at 18
produced one registration. With another at 20, history contained
each offset once. Only the following request was published (86
at both region widths and packaged `-O0` and `-O2`).

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `e8be3fad` and cod `0ced10f9`. Each
reached EOF on 137 sources including 24 pcl files, 2,413,548 and
2,413,530 bytes respectively, then stopped at pending preparation
(status 1, no successor). Both protected saves passed at both widths
with analysis shortened before the module read.


### Bind the saved diagnostic in recovery

[with_recovery](../bundled/pcl/Choice.cod#L441-L448) saves the
failure before calling the recovery body. When synchronization
succeeds, [recover_one](../bundled/pcl/Parsing.cod#L184-L190)
registers that snapshot with the session. Registering the live
diagnostic instead could report a different token.

[The received input](checking/Installations.cod#L197-L254)
keeps the fixed loan checked at the invocation. Its anchor leads
through the forwarded diagnostic to the supplying routine's own
formal. Only the owner binder changes with that context. The selected
callback determines the target, readonly access and allocation
requirement under CoD v0.13.1 [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement).
[Checking the literal](checking/Sequence.cod#L1914-L1944) binds a
nonwritable parameter. [Argument lookup](checking/Sequence.cod#L40-L72)
can then forward the received loan to the member.

At [e80a436f](https://github.com/e-wrks/cod/commit/e80a436f5212c4fe25bf90ebcbfe35cbf7652b2c)
the 128-source observer `0030d0ea` checked the recovery group in
a shortened declaration reader. It found the actual run input as
receiver and the snapshot as the argument of the checked
`register_diagnostic` call. The nested `item` still lacked a
checked scope (121). Removing that item left the same registration
(113), including with independently renamed owner roles, a renamed
parameter or a later snapshot. The full request branch of this
reader withheld emission (203). [Group entry](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2000-L2011)
must carry both controller and offset before it can execute this
reference parameter, even if the body ignores it.

A separate scalar callback took a ByteOffset from a diagnostic
field and tested it against zero in a bounded default reader.
It passed 6,576 native comparisons, alongside 34,416 [list and
export](#capture-the-inner-list) controls at packaged `-O0` and
`-O2`, both widths, shared and separate input, moving storage
and each refused reserve. A private Boolean helper with only a
scalar alongside the callback stayed pending on parent and pin.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `1fed45de` and cod `005d8aeb`.
Both read 137 sources including 24 pcl files to EOF at 2,412,437
and 2,412,419 bytes respectively, then stopped at pending preparation
(status 1, no successor). Both protected saves passed at both widths
with analysis shortened before the module read.


### Read the saved path in both alternatives

The [wildcard and explicit list](grammar/Selections.cod#L207-L228)
each call `new_request` with the [same saved path](#save-the-quoted-path-before-advancing)
as the ungrouped request. Each call copies the two words when it
runs. The choice body reads the slot belonging to the supplying
activation under CoD v0.13.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).

[Local lookup](checking/Locals.cod#L119-L136) accepts a fixed
product initialized by BuildBits, with no incoming formal.
The [initialization check](checking/Initialization.cod#L762-L778)
has already established the pair layout. [Preparing an argument](checking/Sequence.cod#L40-L72)
looks up the visible slot for a name or the base of a field.
The [existing supply](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3643-L3660) passes the slot,
preserving its read access. No additional copy or new owner is
needed at capture.

At [5025bc14](https://github.com/e-wrks/cod/commit/5025bc143348bb27b483b6477428196b671cc5c9)
the 128-source checker observer `41730901` reached both producer
scopes in a shortened declaration reader. It followed all three
selected `new_request` calls and found a BitsInput reading the very
same nonwritable slot (78). The full request branch still withheld
emission (203).

The separate bounded [member list](grammar/Selections.cod#L84-L106)
observer `e622d404` passed 52,608 native comparisons. Eight variants
read the pair in one or both producers, changed the name and passed
both a whole value and a field. Two pairs one byte apart stayed
distinct in both declaration orders. The [received level](#use-the-received-level-in-a-list-element)
and [list and export](#capture-the-inner-list) controls passed
65,760 and 34,416 more. These comparisons used packaged `-O0` and
`-O2`, both widths, shared and separate input, moving storage and
each refused reserve. Capturing a writable pair or a pair initialized
by a conditional stayed pending. An assertion immediately after the
supplied comma group also stayed pending, even with `true`.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `5afc97c7` and cod `f0504493`.
Both reached EOF on 137 sources including 24 pcl files at 2,409,131
and 2,409,113 bytes and stopped at preparation (1) without a successor.
Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.


### Save the quoted path before advancing

[Selection](grammar/Selections.cod#L190-L201) saves the two bounds
inside the quotes. Reading either bound from the live token after
`advance` could give a selector or even the next item. The
[ungrouped request](grammar/Selections.cod#L228-L231) needs the
saved pair by value. See CoD v0.13.1 [Payload transfer and place selection](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#payload-transfer-and-place-selection).

[Entry](Entry.cod#L812-L841) resolves the initializer before
[adding the name](Entry.cod#L898-L908). The [sequence check](checking/Sequence.cod#L1228-L1238)
uses the same product initialization as a writable local. For this
fixed binding [require two inline words](checking/Initialization.cod#L762-L778)
and [retain readonly access](checking/Scalars.cod#L43-L55).
[Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L1936-L1952) uses the same local store for
both. A return would incorrectly end the procedure at the binding.

At [09a85202](https://github.com/e-wrks/cod/commit/09a852024b83c1713192b5c73e3f076ff9ae90a1)
three private 128-source observers followed the real request branch
in a shortened declaration reader. `2aefffd5` reached checked actions
on selection (78), including the [earlier cut](#lend-the-selection-level)
through the fixed path. `7f09922e` found one nonwritable ByteSpan
initialized by BuildBits, with no formal input. It reached both
choice branches (78). Following the actual assignments inside
delivery, `914cffea` found no checked scope for the first request
producer (86). The full request branch still withheld emission (203).

Separately `1906d32b` produced bounded [member list](grammar/Selections.cod#L84-L106)
modules. Five variants passed 32,880 comparisons after movement,
including reversed field order, two different spans across the opener,
direct field reads, a helper taking the pair and the writable control.
Two more moved `r.take()` into the first-bound initializer. Writing
the past bound first saved the opener’s end. Writing it second saved
the following token’s end. Both orders passed 13,152 comparisons.
The [list and export controls](#capture-the-inner-list) passed 34,416.
These runs used both widths, shared and separate input, each refused
reservation and packaged `-O0` and `-O2`. Reading the fixed pair in
either supplied alternative still withheld output (203).

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
and packaged `-O2` built cfe `8e95490f` and cod `60f88085`.
Both read 137 sources including 24 pcl files to EOF at 2,408,746 and
2,408,728 bytes. Both stopped at preparation (1) without a successor.
Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.


### Use the received level in a list element

[Selection](grammar/Selections.cod#L207-L223) receives a writable
level and passes it to the [selector](grammar/Selections.cod#L167-L178)
from inside a comma element. A local copy in either supplied body
would hide a failed member read from [recovery](grammar/Selections.cod#L314-L341).
CoD v0.13.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
keeps the supplying activation’s slot live.

A [received slot](checking/Locals.cod#L128-L171) must be writable,
with a checked WordPlace and the declared WordReference scalar.
It uses its [formal position](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/GroupCalls.cod#L195-L226) once.
[Preparing the supply](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3522-L3549) passes the slot itself.
A nested list reads its earlier component from the outer supply.
That index can differ from the inner one because the outer producer
also receives a result controller. [Unpacking](Values.cod#L156-L190)
keeps the slot live. Passing the enum by value still reads its
current code.

At [86409e83](https://github.com/e-wrks/cod/commit/86409e83a64fdd8190179df199ad1b48a7f74f65)
the private 128-source reader observer `fbabdce3` used bounded
[member lists](grammar/Selections.cod#L84-L106). Fourteen variants
passed 92,064 comparisons with packaged `-O0` and `-O2`, both widths,
shared or separate input, moving storage and each refused reserve.
They included a write through a received parameter in another group
(previously 203), writing in the outer producer and reading in each
element, and changing two received slots then restoring just the
second. Permuting the parameters moved the level relative to the
reader and its sibling. The [earlier list and export comparisons](#capture-the-inner-list)
passed another 34,416.

The full request branch still withheld emission (203). The
separate checker observer `6392c314` still reached the selected
call without checked actions (76). Cutting before the [fixed
path](grammar/Selections.cod#L200) gave 78 and including its
initializer gave 76. In the bounded list, inserting an assertion
between the element’s write call and read_member also stayed
pending (203).
Packaged `-O2` cfe `f365af2e` and cod `ceb7e60a` built with
[the verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
read 137 sources including 24 pcl files to EOF at 2,408,043 and
2,408,025 bytes. Both stopped at preparation (1) without a successor.
Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.


### Lend the selection level

The [request producer](grammar/Selections.cod#L358-L366) passes a
writable SelectionLevel. The [selector](grammar/Selections.cod#L167-L178)
changes it before reading members and restores it only on success.
On failure [synchronization](grammar/Selections.cod#L314-L341)
takes the current value. A copy made before the selector ran would
lose the distinction between an inner close and an outer one.
See CoD v0.13.1 [Typed enum domains](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#typed-enum-domains)
and [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement).

[WordReference](formation/Methods.cod#L35-L39) carries its
[declared scalar type](formation/Methods.cod#L568-L589) through
[header copying](formation/Methods.cod#L145-L156) and
[parameter binding](checking/Scalars.cod#L77-L96). Const owner R
provides no allocation permission. Keep the [original slot](checking/Locals.cod#L328-L350)
available while [testing the candidate](checking/Calls.cod#L1294-L1320).
Only [selection](checking/Calls.cod#L1564-L1586) changes a read
to a loan. The existing [slot argument](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3677-L3689)
then passes the slot itself.

At [06141795](https://github.com/e-wrks/cod/commit/06141795aecd2fccc55bd1bd7707832f6e2ca3a6)
a private 128-source observer `451d21dc` followed the producer to
the selected fourth argument, a writable SelectionLevel, with the
request still allocated under the unit input. The unedited selection
had a body but no checked actions (76). Returning a request just
before [the fixed path](grammar/Selections.cod#L200) gave 78.
Including that binding gave 76 even without the span arithmetic.
Changing only `const val` to `val` in that cut gave 78.

The bounded reader observer `725b0548` supplied these separate native
comparisons at packaged `-O0` and `-O2` with both widths, moving
storage and each refused reservation.

- 26,304 exercised a direct write, a forwarded write, a later read
  by value and a local captured by both choice arms.
- 13,152 preserved two different writable slots and a saved value
  with the two reference parameters in either order. Another 13,152
  advanced a UInt64 past 2³²−1 directly and through a second call.
- The [five earlier list modules](#capture-the-inner-list) passed
  34,416. A different enum with identical labels, another supplied
  group over the received reference and the full request branch
  each withheld emission (203).

A private 77-source [seed](../translator/README.md#read-boolean-slots-at-cleanup)
client observed the level immediately before recovery during collect.
In `using "./A.cod" { T { } }; using "./B.cod"` it saw NestedMembers.
Replacing the selectors with `{ T { x }, Z as }` gave OuterSelectors.
Each registered one finding and published only the second request.
The 32-bit cases and 64-bit variants with 名 and no first semicolon
passed at both levels (86). These runs used the seed-built parser.

Packaged `-O2` cfe `b5d340f8` and cod `e6dea660` reached EOF on
137 sources including 24 pcl files at 2,406,679 and 2,406,661 bytes.
Both stopped at preparation (1) without a successor. Both
[shortened saves](../workloads/launch/commands.py#L550-L600) passed at both widths.


### Follow the request producer

[read_request](grammar/Selections.cod#L358-L381) supplies a required
Request in the unit’s owner. [recover_committed](../bundled/pcl/Parsing.cod#L196-L199)
passes the producer to [recover_one](../bundled/pcl/Parsing.cod#L167-L192).
Its assignment uses the inner substitution. Reading the inner
`O -> O` spans against the grammar file would look up unrelated text.

[Follow the exact input](checking/Substitution.cod#L105-L151)
that [relay](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/checking/Locals.cod#L583-L616) forwarded. Require the
same supplier, group, captured slots and owner input. Check both
required producer results for the same defining key and access.
The nullable routine result cannot stand in for either one.
Use the supplier’s clause and source to [resolve the role](checking/Substitution.cod#L82-L103).
Only that activation supplies allocation authority. A second relay
remains pending.

[selection](grammar/Selections.cod#L189-L190) declares five owners.
Name its request destination with `where [N -> N]`, as in the
[member list call](grammar/Selections.cod#L174-L177).
The earlier `where [N]` works because N is first. With
`∀[const owner I, owner N]` it would bind I instead.
[Placement](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/checking/Entries.cod#L626-L656) still requires a label.
General positional placement needs the declaration order.
See CoD v0.13.1 [Binder positions](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#declaration-and-call-clauses)
and [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
translated a private 77-source collect client before and after
[4e3d1a07](https://github.com/e-wrks/cod/commit/4e3d1a07057fce58db4ee7a18736f081f973a1b6)
to identical C++ trees. Two using requests with the semicolon after
either one delivered the linked targets and updated counters at the
callback. Both widths passed at packaged `-O0` and `-O2` (86).

At [033a6be7](https://github.com/e-wrks/cod/commit/033a6be7322622bf2008e2dfe5e5a8c9e1381875)
a private 128-source observer `ccc60e38` followed the supplied scope
to the unit input on a direct make (181) and a fixed record (182).
Both held under exchanged and renamed bindings and moving the unit
to position three. Both had stopped before the scope (180) with
the [previous checker](#restore-the-parser-checkpoint).
Making the request in the session owner still stopped there.
Keeping the call with a shortened callee and passing the level by
value admitted the scope. The actual writable level alone still
blocked it. Neither that contrast nor the bounded list runs establish
execution of the supplied producer.

The [five list modules](#capture-the-inner-list) passed 34,416
comparisons. Including the request branch withheld emission (203).
Packaged `-O2` cfe `aa12b4db` and cod `cc715eb8` reached all 137 EOFs
including 24 pcl files at 2,405,812 and 2,405,794 bytes. Both stopped
at preparation (1) without a successor. Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.


### Restore the parser checkpoint

A [request producer](grammar/Selections.cod#L358-L381) can return a target
and still report failure. [The supplied parser](../bundled/pcl/Parsing.cod#L167-L192)
clears that target. After a cut it also restores the report count and
history before [synchronization](../bundled/pcl/Choice.cod#L437-L471).
Keeping the new head while restoring just the count would leave a
speculative report in the next diagnostic bundle. See CoD v0.13.1
[Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [Committing to a production](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#committing-to-a-production).

Use the [pointer declaration](checking/Links.cod#L124-L147) even when
the first local use is a [clear](checking/Sequence.cod#L1250-L1262)
or the [source of a field write](checking/Initialization.cod#L284-L293).
The [writable check](checking/Scalars.cod#L1994-L2011) still applies.
The [live count](checking/Locals.cod#L121-L124) takes the initialized
writable slot route. Its full UInt64 value is independent of link width.

At [b7425886](https://github.com/e-wrks/cod/commit/b74258860005c66976682e1e8fa7cc29f562d498)
a private 128-source observer `00c5a915` found the first supplied scope,
the null Request write and both saved reads. It followed the inner item
to the producer assignment. Both clause orders and four renamings
reached this point (180). Changing the producer, access, owner or
synchronization brand withheld the relay (77). The producer invocation
still lacked its own checked scope, as did the synchronization body.

A separate observer `9af8ef33` emitted bounded readers with the request
branch omitted. At packaged `-O0` and `-O2`, both widths, shared or
separate source, moving storage and each refused reservation, the comparisons covered these cases.

- 14,448 comparisons exercised the operations in private supplied groups.
  Registering another diagnostic then restoring the saved slots kept
  the original head (including null) and count. Omitting the history
  write left the new head linked to the old. Clearing the selected
  wildcard after its allocation prevented publication. The other
  controls changed the count through the group or cleared the session
  before restoring it.
- 6,576 comparisons wrote 2³² over 2³²−1 in either member producer.
  The five [list controls](#capture-the-inner-list) passed another 34,416.
  Including the request branch still gave 203 without emission.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
ran the separate 34-source [recovery clients](../workloads/context/Recovery.cod)
with original and renamed parameters at both levels (85). Synchronization
after a cut delivered absence and report order 135. Refusal retained the
earlier target and order 13. Before a cut there was no synchronization.

Packaged `-O2` cfe `ffe91620` and cod `92ef42bc` reached all 137 EOFs
including 24 pcl files, 2,403,704 and 2,403,686 bytes. Both stopped at
pending preparation (1) without a successor. Both
[shortened saves](../workloads/launch/commands.py#L550-L600) passed
at both widths.


### Pass the saved diagnostic

[with_recovery](../bundled/pcl/Choice.cod#L420-L471) takes a
[snapshot](../bundled/pcl/DiagnosticStorage.cod#L31-L41) before
attempting synchronization. Passing the live diagnostic instead
would let a later finding change what the callback sees.
The fixed binding keeps the selected target even as its region grows.
See CoD v0.13.1 [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement)
and [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).

[Find the fixed declaration](checking/Installations.cod#L157-L225)
in the current activation. Check its [grant](checking/Locals.cod#L247-L257)
against the callback’s own role. [Ordinary calls and supplied bodies](checking/Calls.cod#L878-L927)
share the checks on the product, target access and allocation permission.
Keep the exact loan on the record read. [Consume the two uses together](checking/Installations.cod#L236-L268)
only once the argument matches. A typed arm still reads its saved slot.

At [b56e743f](https://github.com/e-wrks/cod/commit/b56e743fa3354ed0e56003a15def76f6f33d9133)
the private 128-source observer `7c0aa794` followed the
[request relay](#relay-the-recovery-callbacks) into `with_recovery`.
It found the saved loan under the diagnostic input (89), including
after renaming the binding or role and after changing the diagnostic.
Two calls passing the same snapshot shared the loan (92).
Passing snapshots taken on either side of the change gave distinct
loans (93). Requiring a writable target withheld the actions (87).
Neither [supplied body](../bundled/pcl/Parsing.cod#L172-L189)
had a checked scope. Emission with the request branch still stopped
at 203. The five earlier list modules matched exactly and passed
34,416 comparisons.

A separate 33-source seed client called `with_recovery` directly.
After 256 new expectations in the same region the live diagnostic
held B at byte 5 and the snapshot held A at byte 3. Both success and
refusal restored A and the enclosing cut count. Only success retained
the advanced cursor. Both session widths passed at packaged `-O0`
and `-O2` (84).

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
built cfe `07175aef` and cod `81ac5329` at packaged `-O2`.
They read 2,401,692 and 2,401,674 bytes at `b56e743f`.
Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths. After integrating the [lexer export](Lexer.cod#L31)
at [432e0c2d](https://github.com/e-wrks/cod/commit/432e0c2dcf16d62fed64e482cbf46c58cb63c4e4)
all 139 translated files per command matched. The same binaries
read 2,401,699 and 2,401,681 bytes. Each run reached EOF on all
137 inputs including 24 pcl files, returned 1 pending preparation
and produced no successor.


### Relay the recovery callbacks

[read_request](grammar/Selections.cod#L358-L381) needs a Request
in the unit’s region. [recover_committed](../bundled/pcl/Parsing.cod#L165-L199)
passes both callbacks to `recover_one`. Its session and working
diagnostic share P. Choosing P for the result would make a request
offset refer to the wrong storage. The producer must return a target
on normal delivery even if its parse failed. Successful recovery
can then return null. Rejection must leave the receiving slot alone.
See CoD v0.13.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [Committing to a production](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#committing-to-a-production).

[Look for P](formation/Methods.cod#L614-L658) on the formals after
checking the result parameters. In `T -> T, O -> O` the labels name
the candidate’s parameters and the values name the caller’s.
[Check the correspondence](checking/Calls.cod#L1321-L1405) during
selection, including the producer’s access and the synchronizer’s
numeric brand. After selection, [use the same label lookup](checking/Substitution.cod#L13-L79)
to bind the selected product and actual owner under the callee’s own
role. [Check the nullable return](checking/Sequence.cod#L1000-L1047)
against the caller’s key, access, binder and borrowed input.
Forwarding gives no new allocation permission.

At [fe3467e8](https://github.com/e-wrks/cod/commit/fe3467e8a5f594d542cfba1806d877e2437ae716)
the private 128-source observer `bbf1bdd7` kept the
[short declaration](#check-the-committed-request). Both recovery
procedures had checked actions. Each relay kept its original supplier
and argument. Both substitutions shared the Request key and unit input
under distinct binders. Reversing the clause, renaming either side,
renaming both including P and exchanging T and O gave the same result
as the original (87). A different synchronizer brand, changed producer
access or unrelated owner or type withheld the outer actions (77).
Stopping [with_recovery](../bundled/pcl/Choice.cod#L420-L448) after
`succeed(session)` on line 446 gave checked actions there (88).
Adding just `recover(failure)` left them pending. The request branch
still withheld emission (203). The five earlier member list modules
matched byte for byte and passed 34,416 comparisons across both
widths and packaged optimization levels.

Separately, the [seed clients](#receive-a-recovered-request) passed
again at packaged `-O0` and `-O2` (85), with the original names and
with independently renamed and reordered bindings. They saw null
and findings 1, 3, 5 after synchronization, the prior target and
findings 1, 3 on refusal, and no synchronizer visit before a cut.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
built cfe `7b66b63f` and cod `cbcd565f` at packaged `-O2`.
Both read 137 files including 24 pcl files through EOF (2,400,292
and 2,400,274 bytes), returned 1 pending preparation and produced
no successor. Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.


### Check the committed request

[read_request](grammar/Selections.cod#L358-L381) calls `committed(list)`
only after linking the request and advancing both counters. The arm
binding names the target saved on entry. Reading the live `accepted`
pointer again could pass a different target. See CoD v0.13.1
[Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement)
and [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).

The [resolved local callee](checking/Locals.cod#L36-L56) supplies
the signature. Check the [one positional argument](checking/Scalars.cod#L704-L729)
as for the Boolean callback. For a reference, use the
[matched slot](checking/Installations.cod#L157-L186) and check its
owner against the formal’s binder in this activation. The ordinary
[match check](checking/Calls.cod#L872-L876) covers the product key,
access and allocation permission. [Record the call](checking/Installations.cod#L227-L296)
with that slot read. A [scalar parameter](checking/Sequence.cod#L1903-L1919)
alone cannot supply the reference’s controller.

At [db16a324](https://github.com/e-wrks/cod/commit/db16a3249617704f5754da8709807b7d57d78ce8)
the 128-source observer `55510a8b` kept the
[short declaration](#receive-a-recovered-request) and restored
all of `read_request`. It found one invocation of the first formal
with the writable Request binding and unit input (77). Renaming
the binding, moving the unit before the reader or clearing
`accepted` just before the call kept the same result. Calling twice
around that clear produced two sites (78). Omitting the callback
kept the receipt alone (117). The [single-brace relay](Parser.cod#L5054-L5067)
still has no checked invocation scope. The
[recovery body](../bundled/pcl/Parsing.cod#L196-L199) remains pending.
Emission still stops at 203 with that branch.

For the previous scalar path, a private Boolean callback took the
opening brace’s start or end from a Lexeme. Tests at byte 12 or 13,
including an inverted test with exchanged branches, controlled
whether the member list accepted aliases. All 20,064 comparisons
passed at both widths and packaged `-O0` and `-O2` combined. The
five earlier list modules matched exactly and passed 34,416 checks.
A separate 77-source seed client called [collect](Parser.cod#L5003-L5020)
on two using requests, with a semicolon between them or at the end.
Each callback saw the new tail, null next, both counters already
advanced and the same target at the head or its next link. With
32-bit and 64-bit sessions it returned 86 at both levels.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
built cfe `b692e111` and cod `c8617420` at packaged `-O2`.
Both read 137 sources including 24 pcl files through EOF (2,394,739
and 2,394,721 bytes), returned 1 pending preparation and produced
no successor. Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.


### Receive a recovered request

In [read_request](grammar/Selections.cod#L358-L381), the producer
must return a target on normal delivery. Its parse outcome can still
indicate failure. [Successful synchronization](../bundled/pcl/Parsing.cod#L167-L199)
then returns null. Publishing the failed producer’s target would link
a discarded request into the unit. Rejection leaves the receiving slot
alone. See CoD v0.13.1 [Committing to a production](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#committing-to-a-production).

Keep [the declared result mode](formation/Methods.cod#L679-L690) on
the generic header. The [producer](formation/Methods.cod#L367-L388)
shares its product, role and access and still requires a target.
[Specialize both](checking/Substitution.cod#L13-L26) from one selected
key and borrowed owner. Use the [required type](checking/Installations.cod#L139-L158)
for the supplied call and the procedure’s own type for the caller.
[Receiving the pointer](checking/Links.cod#L234-L263) retains the
actual owner input even at zero. Its written argument belongs to
the caller’s source, where the receiving slot also names its owner.

At [09e4981b](https://github.com/e-wrks/cod/commit/09e4981b4fab60199f7ee4edac295face7078786)
the private 128-source observer `06019d36` extended the
[one declaration cut](#capture-the-inner-list) through the request
branch. Omit only `committed(list)` inside `read_request`. Previously
the caller lacked checked actions (104). Now both clause orders and
a renamed owner select a writable required producer and nullable
`Request` with the same key and role. The pointer takes its owner from the
unit at input four (117). Moving the unit before the reader selects the
third (119). The caller checks both list updates and both counter
writes. The selected `recover_committed` has a body and names but no
checked actions. Restoring the callback alone or with the writes
withholds caller actions (104). The emission observer `b6936415`
still withholds the request branch (203). All five preceding list
modules matched byte for byte and passed 34,416 comparisons.

Separately, two 34-source seed clients adapted
[Recovery](../workloads/context/Recovery.cod) to text bytes and bound
each result to a fresh pointer before assignment. Direct reassignment
with a two-binding clause still stops in the seed. With a 32-bit
session, failed synchronization retained the prior target and report
order 13. Successful synchronization delivered null and order 135.
A 64-bit session with only an enclosing cut skipped synchronization
and kept the prior target. Both clients returned 85 at packaged
`-O0` and `-O2`.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
built cfe `30466899` and cod `828d6576` at packaged `-O2`.
Both read 137 sources including 24 pcl files through EOF (2,390,818
and 2,390,800 bytes), returned 1 pending preparation and produced
no successor. Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.

After [integrating #1297](https://github.com/e-wrks/cod/commit/0bbbc9f5c7b13f2841e52399be65cfc6b321376c)
the two comment lines shortened Parser by two bytes. Both source
lists and all 139 generated C++ files per command matched. The same
binaries read that revision to EOF at 2,390,816 and 2,390,798 bytes
and reached the same pending result. The focused comparisons above
use the original archive.


### Capture the inner list

In [member_list](grammar/Selections.cod#L84-L106), only the second
producer makes the explicit list. Its comma reader needs that list
alongside the enclosing reader and alias permission. Reusing the
producer’s environment as it stands would omit the list. See
CoD v0.13.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).

Keep [sharing](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/GroupCalls.cod#L314-L354) when the required positions
agree. Otherwise [check the nested capture](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3473-L3514)
against the same supplier and the immediate invoking scope. The
[record declaration](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3333-L3346) must identify the build
in that scope’s own facts. Limit the added path to one fixed record
and positional inputs. Recompute each inner position. The
[original index](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3516-L3549) can differ because the
outer producer has a result controller. Copy [the whole pair](ValueEmission.cod#L74-L118)
from the incoming position and store the list with its own controller
and offset. A later append can move the backing.

At [81115108](https://github.com/e-wrks/cod/commit/811151088958d1a3b6762b8b8f6c3b4520c3694e)
the 128-source observer `c862e95e` kept the
[one declaration cut](#finish-a-void-match), restoring the whole
member list including both alternatives and the comma reader.
[default_entry](grammar/Selections.cod#L241-L259) accepts
`default { T { x, y, } }` with two entries on the member list.
The wildcard has one member covering the dots. Empty braces reject.
A written alias stops at `as`. Changing just the private caller’s
alias setting retains the marker and new name. Repeat both orders
of the reader and flag. The four modules (`55b4f1fa`, `2564cc91`,
`e9e29ad5`, `238d1718`) passed 26,976 executions. Restoring the
[export_name](grammar/Selections.cod#L383-L397) branch as well
(`b60e77fc`) passed 7,440 more. Check UTF-8 extents, first, last,
next, cursor, diagnostic and publication through movement and
refusal at each reserve, both owner widths and shared or separate
source at packaged `-O0` and `-O2`. Adding [read_request](grammar/Selections.cod#L358-L381)
still withheld output at 203.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
built cfe `9c1899d2` and cod `a595ad49` at packaged `-O2`.
Both read 137 sources including 24 pcl files through EOF (2,389,076
and 2,389,058 bytes), returned 1 pending preparation and produced no
successor. Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.


### Deliver the selected loan

In [choose](../bundled/pcl/Parsing.cod#L106-L114), the first producer
can deliver a target and still leave a failed parse outcome. The second
producer must then write the same live slot. If it departs before
delivery there is no second write and no result for the caller.
See CoD v0.13.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement).

[Keep the selected input](checking/Sequence.cod#L1844-L1849) with
this activation. Its [controller](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L1512-L1532) is borrowed.
[The signature](ValueEmission.cod#L153-L158) carries it like a placed
result, but the choice has no grant to allocate there. In this path
[the caller’s own placement](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3146-L3168) must match.
Reserve [a separate component](GroupCalls.cod#L123-L140) for the
controller beside the ordinary inputs and live slot. The producer
[checks its actual destination](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L1994-L2016).
After normal delivery the assignment keeps the new offset. The
[returned loan](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3124-L3142) follows that same owner.
Generic recursion and delivery through an unrelated placement
remain outside this route.

At [c8efdd99](https://github.com/e-wrks/cod/commit/c8efdd99a4e15ccf5a540667169c7ed6eba6e81d)
the private 128-source observer `1791fb26` kept the
[one declaration cut](#finish-a-void-match) and both producers in
[member_list](grammar/Selections.cod#L84-L106). Keep the wildcard
intact. In the second producer skip the comma reader and return
the local empty list. Only this private cut accepts an empty list
here. The emitted reader `f231bc40` passed 3,384 executions with
wildcards, retries, EOF and bad closes. Restoring the inner callback
still gives 203 without output. It needs the list created in the
producer alongside the original reader and alias flag.

Five private variants used member starts 17 and 23. First success
published 17. After EmptyFailure with delivery or a rejection
before delivery the retry published 23. Two failed outcomes or a
rejection after the second list allocation published nothing.
There were 5,976 executions plus the same 5,976 on copies recording
each assignment to the selected slot. The former retry wrote both
offsets to one slot. The late rejection wrote only the first.
Use packaged `-O0` and `-O2`, both owner widths, shared and separate
source, moving storage and refusal at every observed reservation.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
built cfe `7649fb29` and cod `f451de4d` at packaged `-O2`.
Both read 137 sources including 24 pcl files through EOF (2,386,323
and 2,386,305 bytes), returned 1 pending preparation and produced no
successor. Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.


### Finish a void match

[require_wildcard](grammar/Selections.cod#L74-L78) checks the dots
under an empty label. [resume_with_hints](../bundled/pcl/Choice.cod#L57-L94)
may return early or finish by matching the saved continuation.
Neither arm owes the caller a value. Both still leave through
cleanup. See CoD v0.13.1 [Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#deferred-registration-and-execution).

[The local pointer change](https://github.com/e-wrks/cod/pull/1270)
recorded even this last match as a returned value. That lost the
[earlier wildcard path](#deliver-an-earlier-hint-on-outward-return)
at [activation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2379-L2386). Use the same
[final nonvoid test](checking/Sequence.cod#L1106-L1111) for
[checking both exits](checking/Sequence.cod#L1191-L1196) and
[recording the local match](checking/Sequence.cod#L1765-L1776).
Leave the received input and explicit return paths alone.

At [ca3d6e5e](https://github.com/e-wrks/cod/commit/ca3d6e5e6edfd1ca29cdfc8bfac71d998cf93d2b)
the private 128-source observer `03bbb35a` emitted `d7d15e0e`
where the same input at 242f4916 stopped at 203. Take one declaration,
shorten unrelated statements, declaration alternatives and the
misplaced walk, and use the wildcard body directly with its closing
check. Keep the actual label, hint and cleanup path. In a successful
`default { T { .. } }` the published member names the dots.
A missing wildcard suppresses the token expectation. A later
rejection at the inner close keeps the expected brace.

Two private copies marked the final arms (`b88e9d43`) and also
forwarded a saved expectation through the continuation
(`a1f2c1a0`). A live earlier H reached the diagnostic on empty
failure. Across the three modules 15,744 executions passed at
packaged `-O0` and `-O2`, both owner widths, shared and separate
source, moving storage and refusal at each reserve. Check the
answer, publication, cursor, diagnostic and scratch releases.
Separately `3c21f721` saw the returned match in
[choose](../bundled/pcl/Parsing.cod#L106-L114) and both checked
producer scopes in both binding orders (78). Letting either
terminal arm fall through withheld the actions (120).
Preparing the actual producer calls and retry remains open.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
built cfe `dc72fe91` and cod `2df2cba9` at packaged `-O2`.
Both read 137 sources including 24 pcl files through EOF (2,379,983
and 2,379,965 bytes), returned 1 pending preparation and produced no
successor. Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.


### Return under the supplier’s owner

Both producers in [member_list](grammar/Selections.cod#L84-L106)
return SelectedMembers. The wildcard builds its list at return.
Explicit members return the list they just filled. The supplier can
allocate in N. [choose](../bundled/pcl/Parsing.cod#L106-L114) borrows
the same owner as O. Its result binder has a position in a different
source. See CoD v0.13.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement).

Keep the [selected substitution](checking/Installations.cod#L260-L268)
on this invocation. On [entry to the group](checking/Sequence.cod#L1855-L1875)
use the written owner argument in the supplier's source. Match the
[actual input](checking/Substitution.cod#L70-L115) and retain the
selected product and access under its local binder. An ordinary
formal can supply that binder even when the routine has a separate
result placement. Requiring a placed result everywhere lost the
[readonly progress callback](Revision.cod#L132-L142).

Continue through the [group's return](checking/Sequence.cod#L1697-L1716).
A [direct make](checking/Sequence.cod#L1412-L1452) needs the grant
for its own role. Neither an unrelated result destination nor a
placement in here can supply it. A [fixed local](checking/Sequence.cod#L1055-L1067)
keeps the anchor checked at construction.

At [9ea81ea4](https://github.com/e-wrks/cod/commit/9ea81ea4830a36a8a64ddb69e49c860d8b978d43)
the [one-declaration comparison](#check-the-producer-at-each-assignment)
with a private 128-source observer (`d710a355`) reached 78 in both
clause orders and after renaming the producers, slot and roles.
Both scopes ended with a checked return, one build and one read,
under the actual supplier's destination. Exchanging the calls reached
192 at the input comparison. A separate observer (`6796fe35`) gave
79 on eight cases. The producer owner came from a third input, the
working diagnostic, while the supplier returned another list under
a separate placement or here. Both anchors named that third input
and both results used its formal binder, including Left versus Lift
and O in both sources.

The output observer (`11f895ff`) still withheld output at 203 in
both orders. Preparation of the returned choice loan in
[member_list](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3046-L3077) and delivery across a retry
remain open. Relayed generic producers are outside this check.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
built cfe `40c457cc` and cod `9e2e8c86` at packaged `-O2`.
Both read 137 sources including 24 pcl files through EOF (2,380,051
and 2,380,033 bytes), returned 1 pending preparation and produced no
successor. Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.

### Check the producer at each assignment

[Parsing.choose](../bundled/pcl/Parsing.cod#L106-L114) shares one
pointer between two supplied groups. The first parser can return a
target with a failed outcome. The second assignment must call the
second producer and retain its own delivery and departure paths. See
CoD v0.13.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [Backtracking at choice](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#backtracking-at-choice).

Consume the [captured destination](checking/Sequence.cod#L1231-L1241)
before selecting the [bound invocation](checking/Installations.cod#L271-L296).
Check the [specialized result](checking/Sequence.cod#L384-L409)
against the slot's product key, access and local owner. The two
spellings of O belong to choose. The caller binds N to O through
its own [clause](grammar/Selections.cod#L84-L106). Keep the invocation
on the pending call at this expression. The ordinary assignment in
a nested branch still uses its existing call check.

At [4e4a33c7](https://github.com/e-wrks/cod/commit/4e4a33c7edc940236665d40b28b6c93ec8f7461b)
a private 128-source observer (`a0f7a55c`) followed one declaration
through member_list, combine, ordered_choice and both child deliveries.
It shortened unrelated statement and declaration work and omitted the
misplacement walk. Both clause orders reached 185 with distinct
invocations of the first and second inputs, the same captured slot and
the selected result at each call. Exchanging the calls reached 192
at the first input comparison. Renaming the slot and producers, the
supplier's owner and both generic parameters retained 185. A statement
after the first assignment still left a continuation. Both producer
scopes stopped at their returns. The ordinary output probe withheld
output at 203 in both orders. Checking the direct make and the fixed
list return under the supplier's grant, then delivering the result,
remain open.

Separately a 33-source seed client ran the original choice under
during and item at both widths and packaged `-O0` and `-O2` (85).
It received a writable box with 17 on first success and 23 on retry
after the first returned 17 with a failed outcome. Two failures and
a second rejection after allocation both left EmptyFailure.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
built cfe `3f41e516` and cod `0cee7b80` at packaged `-O2`.
Both read 137 sources including 24 pcl files through EOF (2,376,820
and 2,376,802 bytes), returned 1 pending preparation and produced no
successor. Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.

### Choose the diagnostic after retry

When [both alternatives fail](../bundled/pcl/Choice.cod#L321-L354),
the reader can rewind to entry while retaining a deeper error. Use
[one decision](../bundled/pcl/WorkingDiagnostics.cod#L223-L256) for
the diagnostic and the saved recovery position. Only full replacement
by the left failure restores its recovery position and expected byte.
A tie can add messages to the right failure. The public output parameter
is still cleared before any fallible merge. See CoD v0.13.1
[Backtracking at choice](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#backtracking-at-choice).

[Custom messages](../bundled/pcl/WorkingDiagnostics.cod#L185-L221)
compare by bytes. A duplicate returns the existing head. A new message
prepends a node. Collect [both operands](Entry.cod#L697-L709) of the
grouped assignment, keeping the matched head’s [owner](checking/Locals.cod#L195-L227)
separate from its saved offset. Check the [formal loan](checking/Sequence.cod#L903-L932)
against the result key, access and local role. Both arms of the
[final match](checking/Sequence.cod#L1081-L1089) must return. Prepare
the [recursive call](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L1770-L1792) on the new head and
the next message. Only publish the final head on success. See
[Reference assignment and swap](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#reference-assignment-and-swap).

At [a2876071](https://github.com/e-wrks/cod/commit/a2876071d6f3e382d370bcc46507ed4701eac041)
a private 128-source observer (`07cf7a80`) replaced the declaration
walk with a direct ordered_choice. The trailing left parser rejected
with the initial issue. The second copied a distinct issue from
history and rejected. The production output (`a5941659`) passed
25,080 comparisons at packaged `-O0` and `-O2`, both widths, including
relocation and each refused reserve. At a tie, left A B A C and
right B D gave C A B D. Failure on the second prepend kept B D.
Renaming the inner role, also exchanging the two inputs, and clearing
the destination after matching added 75,240 comparisons. Ordinary
expectations on the original module added 14,560, including visible
earlier prepends after later failure. Removing either terminal return
withheld output.

Before and after the change a separate seed client of
select_choice_failure and merge_choice_failure returned 85 at both
levels and widths. The actual [member list](grammar/Selections.cod#L84-L106)
still withheld output in both clause orders. Its generic
[assignments](../bundled/pcl/Parsing.cod#L106-L114) remain open.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
built cfe `4f78061e` and cod `6870939f` at packaged `-O2`.
Both read 137 sources including 24 pcl files through EOF (2,374,982
and 2,374,964 bytes), returned 1 pending preparation and produced no
successor. Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.


### Keep the choice snapshot through cleanup

After saving the left diagnostic, [choose](../bundled/pcl/Choice.cod#L290-L314)
can leave through the right parser or continue through failure
selection. Save the outward mode at entry to the right arm. Check
[delivery](../bundled/pcl/Choice.cod#L359-L366) and the live outcome
at choice exit. Running that group as soon as the right parser
finishes could precede the normal suffix. See CoD v0.13.1
[Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#deferred-registration-and-execution).

A failure before snapshot acquisition can reach the same drain.
The result of the acquisition is unavailable on that path. For a
[direct argument](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2165-L2223) from an earlier fixed call
result, reuse the supplier's controller and offset representation.
The single registration belongs to an ordinary function with no
incoming group environment. [Reserve the slots](ValueEmission.cod#L1406-L1418)
on entry, [fill them](ValueEmission.cod#L1108-L1116) before arming,
and [test and disarm](ValueEmission.cod#L1345-L1356) before invoking
the group. Mutable slots stay live. No general deferred exception
handling or repeated registration follows from this case.

At [e8e8bbd8](https://github.com/e-wrks/cod/commit/e8e8bbd83fcdfd31eaf440a184a88064277d297c)
a private 128-source observer (`f5d39dc9`) retained the ordinary
false flags in two controls (`da383218`, `ceaedaa1`). Short parsers
called ordered_choice. One cut ended after right, the other after
remember_entry before final selection. Eight private outward
variants exercised delivery, a changed mode, a cleared earlier
pointer, an early return and two saved diagnostics in both orders.
The ten modules passed 61,200 comparisons at packaged `-O0` and
`-O2`, both widths, including relocation and every failed reserve.
A private rebind of earlier from session.retry after right still
withheld output.

Separately, seed clients of the original and revised ordered_result
and Parsing.choose returned 85 at both levels and widths. They
covered normal and outward completion, absent delivery, consumption,
first success and retry. Production execution of the generic
assignments and final failure selection remains open.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
built cfe `d0ada06a` and cod `8e25a0d1` at packaged `-O2`.
Both read 137 sources including 24 pcl files through EOF (2,373,118
and 2,373,100 bytes), returned 1 pending preparation and produced no
successor. Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.


### Restore the choice checkpoint

[Choice](../bundled/pcl/Choice.cod#L272-L301) saves the history and
continuation before the left parser runs. Its failure can register
another diagnostic or clear either field. Looking up the session
fields again would lose the checkpoint. [Declare the local pointer](checking/Links.cod#L202-L214)
once its source and owner are checked, whether the source is a field
or a name. The [assignment](checking/Initialization.cod#L235-L243)
can then read the saved offset without requiring a preceding match.
Zero is a saved value under the same owner. See CoD v0.13.1
[Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement).

At [2499dc13](https://github.com/e-wrks/cod/commit/2499dc13d28fd69bf2226944c5f4974fd2790741)
a private 128-source observer (`3fc98850`) passed two short parsers
to [ordered_choice](../bundled/pcl/Choice.cod#L367-L371) in place of
the declarations loop. It kept choose through the second succeed,
then called the right parser directly. Seven emitted modules passed
18,000 comparisons at packaged `-O0` and `-O2` across both widths,
shared and separate source storage, moving growth and each refused
allocation. The left parser cleared one or both links, kept them,
registered a different diagnostic, or changed the cursor and hint.
After retry both saved offsets and the count were restored. A successful
left parser kept its own writes. Failure to save the diagnostic left
the earlier writes visible and skipped the right parser. The parent
observer stopped at 203 without output on all seven.

The outward cleanup, final failure selection and assignments inside
[choose's suppliers](../bundled/pcl/Parsing.cod#L106-L114) remain
separate demands. The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
built cfe `36ce55cd` and cod `35f3567f` at packaged `-O2`. Both
read 137 sources including 24 pcl files through EOF (2,368,752 and
2,368,734 bytes), returned 1 pending preparation and produced no
successor. Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.


### Specialize the local choice pointer

[choose](../bundled/pcl/Parsing.cod#L106-L114) saves a producer's
target in a pointer and returns it through a presence binding. Writing
the first concrete type into the shared declaration would give another
call the wrong result. Retain the [declared parameters](Formation.cod#L1073-L1114)
of the actual family entry and the two written uses, including each
binder's access. [Instantiate these sites](checking/Substitution.cod#L98)
in the selected call. The pointer enters scope at its declaration,
and the [present name](Entry.cod#L560) only in its own arm. Check the
[terminal match](checking/Sequence.cod#L1149) for an exit on both
paths. The callee borrows O even when the supplier can allocate there.
See CoD v0.13.1 [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement)
and [Establishing a callable result](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#establishing-a-callable-result).

At [a5afea8a](https://github.com/e-wrks/cod/commit/a5afea8afb3b74b852321d5ac9f3d7dcbacb7ad7)
a private 128-source observer (`a51aab8e`) followed the shortened
default declaration into [member_list](grammar/Selections.cod#L84-L106).
It found the writable SelectedMembers key on the pointer and binding,
the placement owner on the pointer and both terminal exits (84).
Renaming T and O and reversing the clause, or naming T after a visible
product, gave the same result. Two calls on one declaration selected
SelectedMember then SelectedMembers and retained distinct checks (86).
Changing either local access or leaving either final arm without an
exit withheld the check (120). An unrelated owner on the binding
withheld the matching site (117).

This checks the enclosing body. Tracing its children separately found
the first missing body at [choice rollback](../bundled/pcl/Choice.cod#L297)
when restoring history. With combine shortened to invoke either
supplier directly, its invocation had no checked scope for the
assignment. Preparation (`fe3e2936`) stopped at 203 without output in
both clause orders. Neither alternative has run through this path.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
built cfe `12791c63` and cod `ddd08344` at packaged `-O2`.
Both read 137 sources including 24 pcl files through EOF (2,368,844
and 2,368,826 bytes), returned 1 pending preparation and produced no
successor. Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.


### Bind both member alternatives

[member_list](grammar/Selections.cod#L84-L106) borrows the result of
[choose](../bundled/pcl/Parsing.cod#L104-L114). Each supplier can
allocate in N. The callee borrows that owner as O and can return a
writable target. Its binding in the caller is fixed. See CoD v0.13.1
[Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement).
Assuming a readonly result throughout would lose the declared access.
[Check each callback](formation/Methods.cod#L360-L381) against the
result access and both declared parameters. Resolve [named arguments](Entry.cod#L227-L279)
for parenthesized and trailing groups alike. [Match the labels](checking/Substitution.cod#L41-L67)
at selection. A [placement](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/checking/Entries.cod#L626-L646) by itself
still requires just one argument. The [owner of the loan](checking/Locals.cod#L222-L247)
can come from the enclosing result even with no corresponding input.

At [5e5171ed](https://github.com/e-wrks/cod/commit/5e5171ed058674c41a062400a42f71ed2f187139)
a private 128-source observer (`effc9f09`) followed a shortened default
declaration to the actual member list. Both clause orders and a
renaming of T and O to Item and Doc returned 85. Both callbacks and
the fixed loan selected writable SelectedMembers under the exact
placement allocator. The caller reached its return. In the same read,
[with_progress](Revision.cod#L135) kept the readonly DiagnosticBundle
and the fifth input as owner. Attempting production preparation on
the same shortened path (`49838287`) still stopped at 203 without
output. Executing the alternatives and their local pointer remains open.

Separately a private seed client under `during` and `item` returned
85 at packaged `-O0` and `-O2`, both widths and both clause orders.
It received a box holding 17 on first success. When that producer
returned its box with empty failure, the second supplied 23. The
caller wrote and read 31 through the selected reference in both
cases. A variant borrowing the session owner directly from a void
caller still stops in the seed at the owner argument. The real
member list passes its result owner.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
built cfe `6535f129` and cod `458acc1b` at packaged `-O2`.
Both read 137 sources including 24 pcl files through EOF (2,361,983
and 2,361,965 bytes), returned 1 pending preparation and produced no
successor. Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.


### Deliver an earlier hint on outward return

[resume_with_hints](../bundled/pcl/Choice.cod#L58-L94) saves the
outward flag before invoking the parser once. A delivered return can
leave the supplier before normal resumption. At cleanup the
[continuation](../bundled/pcl/Choice.cod#L96-L106) checks delivery on
the live record. It merges an earlier hint only on empty success at
the original cursor with a matching hint position. Prior consumption
still counts after movement. A parser that returns a failed outcome
uses the ordinary failure path. See CoD v0.13.1
[Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#deferred-registration-and-execution).
[Check the delayed operands](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2170-L2199) inside the
managed pair for the nullable hint. The controller is available at
entry and the offset comes from the live slot. A fixed record acquired
later still lacks that entry guarantee.

At [8d996903](https://github.com/e-wrks/cod/commit/8d99690363208c5e9e3c17a9a5d7f5f4f1ad1656)
a private seed client called [resume_result](../bundled/pcl/Choice.cod#L107-L114)
with earlier consumption. A return from its single-brace supplier
skipped the statement after the call. Changing outward after entry
in either direction preserved the original decision. Returning before
delivery left no hint. Advancing before delivery retained consumption
alone. A normal empty failure kept the expectation and became consumed.
Both versions returned 89 at both widths and packaged `-O0` and `-O2`.
A separate label, ordered choice and repetition client returned 93
at `-O0`.

A private 128-source production observer (`71c2b24d`) took the wildcard
arm directly in a shortened default declaration, before the misplaced
walk. Empty and named labels passed 7,872 checks (`883c0524`,
`b4264c6e`). Earlier and later hints passed 3,232 (`c975e1bd`,
`f93317f0`). A private **local** early return with delivery, without
delivery and with outward disabled at entry passed 4,416 (`06828061`,
`732ce5c4`, `a8302267`). The comparisons included moving storage,
refusing reservations, shared and separate input, both widths and
both optimization levels. Production execution of the supplier-directed
return remains open. Restoring [choose](grammar/Selections.cod#L88-L104)
or the whole parser withheld output at 203.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
built cfe `5307e65b` and cod `74f14446` at packaged `-O2`.
Both read 137 sources including 24 pcl files through EOF (2,361,218
and 2,361,200 bytes), returned 1 pending preparation and produced
no successor. Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.


### Drain registered work on an early void return

The [continuation](../bundled/pcl/Choice.cod#L58-L81) can finish before
it uses the earlier hints. A direct return from a procedure without
scratch storage used to bypass registered work. [Hold the answer](ValueEmission.cod#L1395-L1410)
whenever the function has cleanup, including for an explicit void
return. The [drain](ValueEmission.cod#L1316-L1356) tests registration
on every exit. It disarms the group before any fallible work, so
a failed report cannot repeat or deliver the saved success.
See CoD v0.13.1 [Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#deferred-registration-and-execution).

At [49a6555f](https://github.com/e-wrks/cod/commit/49a6555fa22431038798e58c3880f7e8ca8e4de3)
a private 128-source observer (`99bc5228`) used the
[unlinked operand comparison](#report-an-unlinked-operand) without
the enclosing list report. In 4,800 checks the original
[incomplete_argument](Parser.cod#L553-L564) suppressed the operand
report on successful linkage (`a8715346`). In another 5,280
(`20e3acf7`) a private variant called `supplied` and returned before
registration at `)`. Otherwise it returned just after `supplied`
while `linked` was still false. On `make exception E(- -> a) after`
the earlier emitter skipped all five diagnostic reservations. The
corrected emitter ran the report once. The same variant made none on
`E(-)`. Both comparisons included rejection, moving storage and each
refused reservation, shared and separate input, both link widths and
packaged `-O0` and `-O2`. This covers early returns in branches.
A terminal bare return in the same delayed procedure still withheld
output at 203.

The [verified seed](../translator/README.md#read-boolean-slots-at-cleanup)
built cfe `13520c2a` and cod `e648bf69` at packaged `-O2`.
Both read 137 sources including 24 pcl files through EOF (2,358,125
and 2,358,107 bytes), returned 1 pending preparation and produced
no successor. Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths. Preparing the deferred call with a nullable
hint argument remains separate.

### Refresh a continuation hint

On empty success a [named parser](../bundled/pcl/Choice.cod#L153-L178)
can replace a live hint. A missing hint stays absent. The
[scalar choice](checking/Scalars.cod#L1016-L1099) tests the full
offset of a nullable field against zero when neither arm binds
the target. A plain inline product cannot supply this test.
[Continuation labels](../bundled/pcl/WorkingDiagnostics.cod#L52-L58)
allocate text in the diagnostic’s owner, then return the item
holding that text. With matching widths, [prepare the buffer](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3938-L3963)
under the actual input grant and [return the checked result](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L1814-L1844).
In an earlier draft the caller received the text at 368 instead
of the item at 384. Only the placed array producer returns its
buffer directly.

[Resolve the right operand](Entry.cod#L715-L720) of the discarded
assignment and [check the field write](checking/Sequence.cod#L1297-L1316)
inside the arm as for the ordinary assignment. This covers both
the new label and [the merged list](../bundled/pcl/Choice.cod#L188-L207).
See CoD v0.13.1 [Backtracking at choice](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#backtracking-at-choice)
and [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Regions.md#graph-edges-and-backing-movement).

At [8109342d](https://github.com/e-wrks/cod/commit/8109342d33cd030273095a8a71ecb8ef0cb0e0a3)
the 128-source observer `43bed0d6` selected the wildcard directly
in the shortened default group caller. In 28,672 checks it called
the supplied parser and refreshed the label. Compare quiet and
named misses (`0273f8e3`, `a06478bf`), no continuation and a
supplied one (`01f06e81`, `68e7a6a7`), clearing a live hint,
inverting the test and changing the text (`536fcd5b`, `ee890238`,
`ce49e9ab`). The observer copied the selected link back to the
diagnostic on success before the next advance.

Another 5,088 checks restored the hint handling around the ordinary
parser call. Compare no earlier hint, one earlier hint, two hints
and an empty label (`f07bf32b`, `dac84ff2`, `b6cb7214`, `26a35e42`).
The list kept 保存 before 字段 and omitted a duplicate 字段.
Both runs used packaged `-O0` and `-O2`, both link widths, shared
and separate input, moving storage and every refused reservation.
The earlier link survived a failed text or item allocation.
Restoring outward delivery stopped at 203 and intact collection
at 184 without output.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `9751ab9f` and cod `de6bd47d` at packaged `-O2`.
Both read 137 sources including 24 pcl files through EOF (2,358,288
and 2,358,270 bytes), returned 1 pending preparation and produced
no successor. Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.

### Give each parser fresh return flags

The [label](../bundled/pcl/Choice.cod#L147-L151) needs a record
whose lifetime covers its supplied parser. A stale delivery bit
could run another invocation’s hint handling. Use the same
[ordinary producer](../bundled/pcl/Choice.cod#L14-L21) for
[continuation](../bundled/pcl/Choice.cod#L49-L55),
[choice](../bundled/pcl/Choice.cod#L361-L366) and
[each repetition step](../bundled/pcl/Choice.cod#L504-L515).
The explicit lexical destination belongs to the caller. Keep
[outward returns](../bundled/pcl/Rules.cod) separate. See CoD v0.13.1
[Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#owner-qualified-construction).
For a [placed field](checking/RegionResults.cod#L81-L121) of
Boolean type, [check the literal](checking/Scalars.cod#L200-L213)
as for an ordinary operand. Implicit local construction of this
record remains pending.

At [6a14199d](https://github.com/e-wrks/cod/commit/6a14199d22a4961151c81e51d7d593fe79ef0d3d)
and on the preceding reviewed tree, a 32-source seed client
returned 93 at packaged `-O0` after both widths. On `abcc!` it
checked quiet and named misses, a failed labelled alternative,
successful sequencing of a and b, then two items and the closer.
These calls used the complete pcl implementations.

The 128-source production observer `1f82ca70` selected the wildcard
directly as in the [label check](#check-the-outcome-of-a-labelled-parser). It called the supplied parser immediately
after acquisition (`0adc55e7`) or through a shortened
`resume_with_hints` (`3efa0b63`). Reading both fields before
and after the parser distinguished the original pair (`2e8e7b99`)
from changing only delivered (`4f0fef1d`) or outward (`5398978f`).
All 18,880 checks passed at packaged `-O0` and `-O2`, including
both widths, moving storage, shared and separate input, rejection,
every refused reservation and release. Repeating the last three
with direct byte checks at release confirmed offsets 8 and 9
after the lexical header. Full hint handling stopped at 203 and
intact collection at 184 without output.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `697b6832` and cod `9256fb97` at packaged `-O2`.
Both read 137 sources including 24 pcl files through EOF (2,350,752
and 2,350,734 bytes), returned 1 pending preparation and produced
no successor. Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.

### Check the outcome of a labelled parser

The [wildcard](grammar/Selections.cod#L74-L104) uses an empty
description so an empty miss need not advertise the dots.
[described](../bundled/pcl/Parsing.cod#L201-L204) calls
[label](../bundled/pcl/Choice.cod#L143-L148) with a supplied parser,
then tests for failure to deliver the rejection. Stopping after
the call would omit that test. Continue [checking the branch](checking/Sequence.cod#L1596-L1606)
after selecting a void call. Admit the explicit `ref` on
[spelling](formation/Methods.cod#L523-L579) with the existing
readonly String and nonallocating owner checks. See CoD v0.13.1
[Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [Backtracking at choice](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#backtracking-at-choice).

At [0cd4dee1](https://github.com/e-wrks/cod/commit/0cd4dee11d31204184368bd3a366d9016b629c09)
the 128-source observer `3f663367` selected the wildcard directly
in a shortened declaration reader. Compare direct require
(`70f310f2`) with a label calling only its parser (`bc511439`).
Adding just the empty failure expectation update cleared the
expected token for an empty title (`b715a65f`) and replaced it with
the label 字段 for a named one (`beabc418`). Separate assertions
checked zero and six bytes (`1c884448`, `f1b61cb5`). A miss in
the second list of a default group still prevented publication.
The 19,136 checks at packaged `-O0` and `-O2` included both link
widths, shared and separate input, moving storage and every
refused reservation. The direct control skips the supplied item’s
success reset before reading the second wildcard.

Restoring the whole label or its full expectation refresh stopped
at 203 without output. Intact collection stopped at 184.
The [choice checkpoints](../design/GrammarRules.md#choosing-a-result-and-recovering-a-committed-item)
remain in production. The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `d910bf97` and cod `e60f9b53` at packaged `-O2`.
Both read 137 sources including 24 pcl files through EOF
(2,350,421 and 2,350,403 bytes), returned 1 pending preparation
and produced no successor. Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.

### Carry alias permission into the member list

The [selector](grammar/Selections.cod#L172-L181) allows aliases.
[Default entries](grammar/Selections.cod#L241-L258) and standalone
publication do not. For the [explicit alternative](grammar/Selections.cod#L52-L104),
each invocation supplies the immutable Boolean in its
[formal position](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/GroupCalls.cod#L179-L213). Store it as a
[scalar word](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3305-L3344) and [read that slot](Values.cod#L153-L182).
A writable local still needs live storage. The element procedure
takes the list as an input, giving the member read its allocation
grant before appending the returned member. See CoD v0.13.1
[Selecting cap members](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Modules.md#selecting-cap-members)
and [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).

At [6c8cfbdd](https://github.com/e-wrks/cod/commit/6c8cfbddfd42b64238a0708109074d1007515a1d)
a 128-source observer `5c758f76` retained the declaration prefix
through the default group and selected the explicit branch directly.
With `default { T { ok as alias } }`, the closing check found
`as` and the group stayed unpublished (`8f07fa25`). Passing true
at the same site for comparison saved the marker and alias apart
from `ok` (`ad822940`). Putting the Boolean first preserved both
answers (`26bcc3ca`, `96d3fa6b`). These 18,432 checks include
several members, comments and a second list.

Another 4,320 checks with the nested rule shortened to an empty
list between braces covered one and two declarations (`1afbaa8a`,
`5a2c64ea`). A completed initial `default {}` received its doclet.
A failed second close preserved that group, span and publication
count. All comparisons ran at packaged `-O0` and `-O2` with both
link widths, shared and separate input, movement and every refused
reservation. Production keeps the [ordered choice](../design/GrammarRules.md#choosing-a-result-and-recovering-a-committed-item).
Restoring it in the observer stopped at 203 without output.
Intact collection stopped at 184.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `1bd38374` and cod `75f24bf6` at packaged `-O2`.
Both read 137 sources including 24 pcl files through EOF (2,349,014
and 2,348,996 bytes), returned 1 pending preparation and produced
no successor. Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.

### Append one transfer field

[One element](Parser.cod#L3488-L3509) reads a field and appends
it under the list’s owner. The comma rule still owns the separator
and tests for an outside item. The new procedure takes the list
as an ordinary input. This keeps the grant and current offset
together across the read. The earlier inline write through the
captured record stopped at 203. [Preparing that projection](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3173-L3198)
looks for the construction in the invocation, but the supplying
procedure made the record.

[Link the policy](Parser.cod#L3510-L3521) only after the closing
span and policy are available. This is syntax for CoD v0.13.1
[Transfer declarations](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#transfer-declarations).
[Mapping selected edges](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Transfer.md#mapping-selected-edges)
is a later operation.

At [002f89b2](https://github.com/e-wrks/cod/commit/002f89b224fa6c18da69db50538cb799d4692fb1)
a 76-source seed client ran the original declarations loop at
packaged `-O0` with both widths (exit 95). It read `transfer Entry { tree, next }`,
two complete policies with two rejected paths in the first,
and a second policy stopped at the dot in `next. }`. The last
case left the first policy as the only publication.

The separate 128-source observer `9698d1c0` shortened collection
to one or two calls. Direct policy reads (`55aca8ec`, `4651b623`)
and [declaration prefixes](Parser.cod#L4284-L4340) through transfer
(`0359dac1`, `314549f2`) passed 34,816 comparisons at packaged
`-O0` and `-O2`. They checked both link widths, shared and separate
input, field order, missing entries, rejected paths, failed closes,
the previous tail, publication count, relocation and every refused
reservation. Intact collection stopped at 184 without output.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `3acd16b2` and cod `c66b9786` at packaged `-O2`.
Both read 137 sources including 24 pcl files to EOF (2,348,676
and 2,348,658 bytes), returned 1 pending preparation and produced
no successor. Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.

### Return the original transfer field

A [transfer declaration](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#transfer-declarations)
names fields. The [field rule](Parser.cod#L3452-L3486) checks for a
longer invalid path before consuming a separator. If either lookahead
test fails, it returns the incoming span. [Check the product key](checking/Initialization.cod#L779-L809)
and use [the same slot distinction](checking/Calls.cod#L79-L85) in
[preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L1156-L1173). A value initializer or a
copied formal supplies both words to [delivery](ValueEmission.cod#L912-L944).
A product loan supplies an offset instead.

At [5b531884](https://github.com/e-wrks/cod/commit/5b531884f072c8b133a1cf663514307a21c2fcc0)
a 128-source observer `956ab35a` read one field from a shortened
policy. In `next. }` and `next::,` the identifier was absent. In
`next.tree ;` the list boundary was absent. Each left the separator
current and kept [0,4) without a finding. In `next.tree,` and
`Entry::tree }` the rule saved [0,9) and [0,11), left the delimiter
and registered the finding at [4,5) and [5,7) respectively.

The field rule (`72341309`), exchanged formals (`ab3e3a60`) and
reconstructed early answers (`e9147cab`) agreed. Returning the input
unconditionally (`301d545f`) also left complete paths unconsumed.
All 17,728 comparisons passed at packaged `-O0` and `-O2` with
both link widths, shared and separate source, relocation, scratch
release and every refused reservation. Passing the span as a loan
or restoring the list writes through the captured record stopped at
203 without output. Intact collection stopped at 184.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `33c28dad` and cod `e21e31b0` at packaged `-O2`.
Both read 137 sources including 24 pcl files to EOF (2,348,547
and 2,348,529 bytes), returned 1 pending preparation and produced
no successor. Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.

### Return the leading doclet

At the [start of a declaration](Parser.cod#L4276-L4284),
[leading_doclet](grammar/reader/Reader.cod#L50-L62) saves both token
bounds in the document before advancing. The [enclosing rule](Parser.cod#L4348-L4362)
decides where to attach the result. See CoD v0.13.1
[Module and definition doclets](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#module-and-definition-doclets)
and [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement).

For a [fixed local](checking/Sequence.cod#L1230-L1246) returning
a nullable link, check the [loan and access](checking/Initialization.cod#L477-L495)
under the [result role](checking/Sequence.cod#L988-L1010).
[Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2966-L3009) also accepts explicit absence
after the [role check](checking/Links.cod#L251-L278), and a terminal
call such as `saved` in `retained` only with the [selected destination](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2927-L2945)
of this activation.

At [8cc4919a](https://github.com/e-wrks/cod/commit/8cc4919ac88513d448a71b0044ded4c8586d0371)
the private 128-source observer `5208ae0e` called the declaration
rule once with its body cut after the read (`14cfe059`). Test
stores copied a present span (`5c29a87a`) or the nullable result
(`9a8d59e9`) into the unit. With `"""a""" """b"""` the first
span was [0,7) and the token [8,15). A refused span allocation
left the first token current. Other variants renamed the callee’s
role (`092f3365`), read twice (`6f285cac`) or returned null after
saving and advancing (`2dd312a7`). All 10,848 comparisons passed
at packaged `-O0` and `-O2` with both link widths, shared and
separate input, moving storage and every allocation refusal.

These stores do not establish attachment. Extending the cut
through the documented definition check emitted a module.
Adding the transfer policy stopped at 203 without output.
Intact collection stopped at 184. The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `916db4ba` and cod `3feff9e9` at packaged `-O2`.
Both read 137 sources including 24 pcl files to EOF (2,348,666
and 2,348,648 bytes), returned 1 pending preparation and produced
no successor. Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.

### Forward the committed request callback

After [receiving the reader](Parser.cod#L4895-L4903),
[declarations](Parser.cod#L4855-L4869) forwards `committed` to
the declaration rule. Its use as an argument does not read a
product in the document. [Check the literal’s invocation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/GroupCalls.cod#L358-L434)
against the receipt. Keep the product layout check on the other
captured loans. [Relay the selected formal](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3535-L3559)
through its own slot. See CoD v0.13.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).

At [c1add2a0](https://github.com/e-wrks/cod/commit/c1add2a0b0ea16909b20db7ee589455096ffe7bc)
a private 128-source observer retained the loop with the short
statement builder and just an advance in the declaration rule
(`86eeb020`). One call with the original signature (`28f37921`),
then with reader and group exchanged (`37b7af7e`), left the next
token current. An assertion in the uncalled request body had no
effect. A niladic contrast called the supplier to increment the
publication count once (`cb2c1def`), or left an asserting body
unused (`f663d775`). All 9,728 comparisons passed at packaged
`-O0` and `-O2`, including both link widths, shared and separate
input storage, movement and every refused reservation.

The [actual request notification](grammar/Selections.cod#L358-L381)
after publication remains beyond this comparison. Adding the
initial doclet read, substituting a fresh group for the relay,
or using the niladic body to advance the captured token stopped
at 203 without output. Intact collection stopped at 184.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `d1ba8a8f` and cod `4763e508` at packaged `-O2`.
Both read 137 sources including 24 pcl files to EOF (2,347,475
and 2,347,457 bytes), returned 1 pending preparation and produced
no successor. Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.

### Reuse an accessor on a borrowed product

[Lexeme](Lexer.cod#L15-L19) and [ByteSpan](../bundled/pcl/IndexedSource.cod#L12-L16)
both offer `byte_length`. Their bounds occupy different positions.
[Select the accessor](checking/Scalars.cod#L1244-L1275) against
the effective rows at every use. The [ordinary preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2563-L2696)
can reuse the published function with the same declaring body,
link width, result and kind of computation. The [file ordinal](Formation.cod#L399-L412)
distinguishes methods even within one file. The [body lookup](checking/Definitions.cod#L13-L39)
must still agree with the actual interpretation. This route takes
one borrowed product as receiver. Copied pairs, supplied and
installed contexts, transfers and specializations stay outside it.
[Prepare the receiver](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L997-L1015) on every call.
See CoD v0.13.1 [Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#argument-binding-and-defaults).

At [3956c744](https://github.com/e-wrks/cod/commit/3956c74403c7d6841d63f071e2f36726bb641642)
the private 128-source observer repeated the [request contrast](#publish-the-unresolved-request-selector)
(`fd49b002`). A helper measured the word, read the saved path,
scanned again into the same lexeme and measured the opener and
the path (`f3c36fc8`). Reading the path first (`13bf8801`) gave
the same answer. Returning the later end (`78e4f718`) changed
both selection spans while the diagnostic still covered the word.
The emitted calls used separate targets for the two declarations
at each width. All 39,968 comparisons passed at packaged `-O0`
and `-O2` with movement, separate and shared source storage and
each failed reservation.

An earlier private reader run exhausted its allocation allowance
before emission. To measure the work, keep the full
[statement reader](Parser.cod#L4810-L4853) under a single call
in `declarations` and a shortened `collect`. In a private copy of
the generated observer, count completed preparations and graph
bytes, stopping before emission after one four-byte layout.
Against [ff2a12e7](https://github.com/e-wrks/cod/commit/ff2a12e7fed281f8b5c50f8557b46ad646b62bdd)
the count fell from 1,814,027 to 1,611,797 across the same 386
sites. The token accessor alone went from 201,232 preparations
to one. The graph fell from 3,201,293,976 to 3,050,834,920 bytes.
Peak RSS remained about 7.5 million KiB. The two layouts together
still exceed this observer’s four-byte storage. No native run of
that graph is claimed.

With the shorter statement builder, the declaration loop reached
emission when its declaration arm just advanced. Restoring the
full declaration call stopped at 203. Intact collection stopped
at 184. Neither stop produced output. With the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `4b367f4c` and cod `756b4a2f` each read
137 sources including 24 pcl files to EOF (2,347,459 and 2,347,441
bytes), returned 1 pending preparation and produced no successor.
Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.

### Publish the unresolved request selector

In [after_path](Parser.cod#L4790-L4807) the candidate name gives
both ends of a span. [Pass the pair by value](checking/Sequence.cod#L101-L137)
through the ordinary argument path. [Build its fields](checking/Initialization.cod#L698-L730)
in written order. An explicit placement still needs its own offset.
The [matched request](Parser.cod#L4814-L4821) can supply the
[grant](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/checking/Locals.cod#L495-L520) through a formal with allocation
permission. [mark_unresolved](grammar/Selections.cod#L127-L143)
uses that grant to place the selection and append it before the
diagnostic. See CoD v0.13.1 [Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#argument-binding-and-defaults)
and [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement).

At [ff2a12e7](https://github.com/e-wrks/cod/commit/ff2a12e7fed281f8b5c50f8557b46ad646b62bdd)
the private 128-source observer supplied the request and kept the
[short name and argument builder](#return-the-single-grouping-input).
It ran the full request check (`7b3abb3b`) and then the complete
`module_statement` (`fd49b002`) with no prior type or statement.
After the quoted path, `unit(k)()` selected exactly `unit` for
both spans. An intervening semicolon, an existing selection or
a trailing comma excluded the finding. Refusing the selection
reserve left both request links empty. Refusing the first diagnostic
reserve preserved both links to the new selection and prevented
statement publication.

Separate comparisons stopped after placement (`9e2fb734`), appended
the direct result (`50b4b05e`) or a fixed local (`8bd771e8`), or
reported without marking (`d7a0b213`). All 31,968 comparisons passed
at packaged `-O0` and `-O2` with both link widths, separate and shared
input storage, movement and each refused reservation. Intact
collection stopped at 184 without output.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `abbd324d` and cod `bac0f3b4` at packaged `-O2`. Both read
137 sources including 24 pcl files to EOF (2,345,817 and 2,345,799
bytes respectively), returned 1 pending preparation and produced
no successor. Both [shortened saves](../workloads/launch/commands.py#L550-L600)
passed at both widths.

### Scan from the supplied argument end

[statement_suffix](Grouping.cod#L193-L215) asks whether the token
after the single argument is a close. [before_statement](Parser.cod#L4737-L4757)
supplies the source and the full callback. In `unit(k,)()` the
comma is absent from the argument list but still at the end of
`k`. Scanning from the enclosing parentheses would lose it.

The [formal](formation/Methods.cod#L382-L435) establishes one
branded word and a Boolean answer. [Check the actual](checking/Scalars.cod#L695-L732)
against that brand and keep it on the invocation. Bind the literal’s
[own parameter](checking/Sequence.cod#L1770-L1800) in that scope.
[Pass the evaluated word](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2015-L2052) after the hidden
arguments. Only the source comes from the supplier in this callback.

The [lexical placement](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/checking/Entries.cod#L648-L656) retains the
specific invocation as well as the application. While checking,
[compare those identities](checking/Calls.cod#L515-L586) before the
invocation’s scope is complete. [During preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2213-L2260)
require that scope’s facts for the local loan. Stop the search for
local scratch at inherited loans. Each full call saves its answer
and releases its own lookahead, including on failure. See CoD
v0.13.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).

At [78081dd5](https://github.com/e-wrks/cod/commit/78081dd5b20e2ab02f780003c91a8a7e6868bd0c)
the private 128-source observer kept the [bounded call builder](#return-the-single-grouping-input)
and request marker. It restored both the call and the supplied
scan (`dcc2e2ee`). A comment containing `界` before the close
preserved the answer. A comma after that comment changed it.
Renaming the parameter (`414e1e25`) preserved the answer. Passing
the start (`bf36fd5c`) instead of the end changed it.

Two written calls took the end twice (`834f07fc`) or the end then
the start (`c06d262d`) under short circuit. A loop (`75d7c1b1`)
reached the same site twice. The first scratch was released before
the next opened. A failed second opening suppressed success and
preserved the supplying cursor. All 31,008 comparisons passed at
packaged `-O0` and `-O2` across both link widths, separate and shared
storage, movement and each refused reservation. Adding a failing
assertion between scan and return still stopped at 203 without
output, as did restoring `mark_unresolved`. Intact collection
stopped at 184.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `d949d095` and cod `f9311c52` at packaged `-O2`. Both read
137 sources including 24 pcl files through EOF (2,345,348 and
2,345,330 bytes respectively), returned 1 pending preparation and
produced no successor. Both [shortened saved commands](../workloads/launch/commands.py#L550-L600)
passed at both widths.

### Return the single grouping input

[statement_suffix](Grouping.cod#L193-L215) needs the expression
inside a call. [single_input](Grouping.cod#L158-L169) returns the
argument saved by the match on `args.first` only after checking its
ellipsis and next links. [group_input](Grouping.cod#L180-L188)
can then return the required `item.value` as a nullable result if
the marker is absent. Neither operation inspects the closing token.

[Check both arms](checking/Sequence.cod#L1046-L1056) when a final
match on a field or a bound call supplies the result. [A present
target](checking/Sequence.cod#L874-L920) keeps its selected key,
access and local grant. A nullable field still needs a nullable
result. For the call on matched `args`, [resolve the controller](checking/Calls.cod#L597-L612)
from the match, or from the intervening formal on relay.
[Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L407-L419) uses that same choice. The
[offset](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3157-L3175) comes from the actual slot. See
CoD v0.13.1 [Matching and control](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#matching-and-control)
and [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement).

At [03db0cef](https://github.com/e-wrks/cod/commit/03db0cefbb001b26ff98d573bbe26a1cbde07a64)
the private 128-source observer built call steps for simple names
after a quoted path. It used `begin_chain`, `args.append` and
`append_postfix`, recording success on the request in place of the
diagnostic. It replaced the callback with `item.first < input.past`
(`87938383`). Both `unit(k)()` and `unit(k,)()` therefore passed.
An empty or multiple input list, a marker, an ellipsis or an absent
second step prevented that answer.

Reversing the comparison (`3d31b1e7`), returning absence instead of
the field (`03674a68`), allowing a marker (`41018866`) and failing
just before field delivery (`859cd49d`) distinguished the paths.
All 18,400 comparisons passed at packaged `-O0` and `-O2` across
both link widths, separate and shared storage, movement and each
refused reservation. Restoring the unary callback stopped at 203
without output. Intact collection stopped at 184.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `0baad722` and cod `91730c87` at packaged `-O2`. Both read
137 sources including 24 pcl files through EOF (2,339,945 and
2,339,927 bytes respectively), returned 1 pending preparation and
produced no successor. Both [shortened saved commands](../workloads/launch/commands.py#L550-L600)
passed at both widths.

### Match the leading statement operand

[before_statement](Parser.cod#L4737-L4757) walks the chains from
newest to oldest. A chain starting later than the statement does
not decide the answer. At the same start, the suffix test decides
whether to return the chain’s value. Even if this link is absent,
the walk ends. [after_path](Parser.cod#L4797-L4806) only checks the
kind and bounds of a present result. See CoD v0.13.1
[Matching and control](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#matching-and-control)
and [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement).

[Check a projected nullable result](checking/Sequence.cod#L874-L897)
against the declared key, access and local role. A call with a
[presence binding](checking/Sequence.cod#L1084-L1097) uses the same
[actual input](checking/Scalars.cod#L971-L992) as an expression
match. The [checked subject](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L1511-L1520) identifies
the controller for [binding the returned offset](ValueEmission.cod#L802-L816).
A failed call reaches neither arm.

At [5c2fa4da](https://github.com/e-wrks/cod/commit/5c2fa4dabd6e38597f81f581f605604b361ca20c)
the private 128-source observer used a quoted path and a one-token
statement with two chains. It returned the value directly at equal
starts, omitting the suffix test. It recorded the arm and comparison
on the request in place of reporting ambiguity, with a further
allocation before reading the matched name.

The older chain supplied the name (`0befd311`), including with
the draft and statement inputs exchanged (`f6db3318`). Moving just
the name start changed the comparison (`6a3f8312`). A matching
newer chain with no operand returned absence (`5d10f8ec`). An
assertion before return bypassed both arms (`da6ddd7e`). All
28,992 comparisons passed at packaged `-O0` and `-O2` across both
link widths, separate and shared storage, movement and each refused
reservation. Restoring the suffix test stopped at 203 without output.
Intact collection stopped at 184.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `69efd611` and cod `756eafe7` at packaged `-O2`. Both read
137 sources including 24 pcl files through EOF (2,338,025 and
2,338,007 bytes respectively), returned 1 pending preparation and
produced no successor. Both [shortened saved commands](../workloads/launch/commands.py#L550-L600)
passed at both widths.

### Release lookahead on void exits

[after_path](Parser.cod#L4790-L4806) returns before acquiring scratch
when the request already has a selection. Otherwise it reads the next
token from the path end. A separator or non-identifier can end the
check early. Reaching the end of the procedure also succeeds.
See CoD v0.13.1 [normal tails in a void context](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context).

[Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2262-L2276) admits void procedures with
lexical storage, retaining the exclusions for handlers and deferred
work in that combination. With a [held void result](ValueEmission.cod#L1403-L1410),
initialize the answer to ordinary success. An explicit return still
saves its result. [The drain](ValueEmission.cod#L1318-L1365) selects
failure independently of that initial answer and releases acquired
storage once. Builder storage has the earlier restrictions.

At [d1d32fb0](https://github.com/e-wrks/cod/commit/d1d32fb0793b7f6fd1e549c50266ef9cd39a6e5b)
the private 128-source observer advanced past a quoted path and an
optional semicolon, read a one-token statement and retained the
request adjacency check. On reaching the call to `before_statement`
it set a marker on the request instead. The fallthrough (`2e28babd`),
explicit return (`f46a9429`) and assertion after marking (`77abf690`)
each passed 3,360 comparisons at packaged `-O0` and `-O2` combined.
A second token allocation in the same scratch (`1e259134`) passed
3,424. Both matching link widths, shared and separate input, moving
storage and each failed reservation were checked, including release
after a failed growth. No allocation for the lookahead occurred on
the first return.

Restoring the full request check stopped at 203 without output.
Intact collection stopped at 184. The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `558149d2` and cod `1770fc3a` at packaged `-O2`. Both read
137 sources including 24 pcl files through EOF (2,337,008 and
2,336,990 bytes respectively), returned 1 pending preparation and
produced no successor. Both [shortened saved commands](../workloads/launch/commands.py#L550-L600)
passed at both widths.

### Append the qualifications of a module statement

For `A::f(); B::g();`, [qualify](Parser.cod#L1138-L1149) appends
a node to each statement’s draft. [Publication](Parser.cod#L4839-L4848)
stores the first matched offset in the unit or the preceding tail’s
next field. It then copies the draft’s last link to the pending tail.
Each qualified expression still points to its own node. With only
one qualification the first and last links agree.

After checking the destination’s target, [product_link](checking/Initialization.cod#L219)
uses [slot_target](checking/Initialization.cod#L197) to distinguish a
matched binding from a parameter. A present binding supplies the offset
saved at the match. Check the binding’s access and the owner recorded
by that match. An ordinary parameter still uses its selected formal.
See CoD v0.13.1 [matching and control](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#matching-and-control)
and [binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement).

At [d9ddadf8](https://github.com/e-wrks/cod/commit/d9ddadf844e2c86b3726837cdcb783e55af50059)
the private 128-source observer called module_statement twice, omitting
the adjacency checks. It kept the expression statement path, the
qualified head and the call list, shortening ordinary names and omitting
attachments. The splice (`ebb71465`), clearing `draft.uses` just after
matching (`10ca6abd`) and exchanging unit and pending inputs (`0a3dd4a8`)
passed 16,896 comparisons at packaged `-O0` and `-O2`. They varied which
heads were qualified, UTF-8 and comments, final semicolon, both matching
link widths and shared or separate input. Storage moved on growth.
Each failed reservation preserved the links already published.

Restoring the ambiguity checks still stopped at 203, including the
lookahead in [after_path](Parser.cod#L4790). Intact collection stopped
at 184. The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `ee27aa44` and cod `9f4dc5ec` at packaged `-O2`. Both read
137 sources including 24 pcl files through EOF (2,336,826 and
2,336,808 bytes respectively), returned 1 pending preparation and
produced no successor. Both [shortened saved commands](../workloads/launch/commands.py#L550-L600)
passed at both widths.

### Test adjacency against the previous statement

Before publishing a statement, [module_statement](Parser.cod#L4814-L4833)
checks a preceding selection and a preceding type separately. With no
previous statement, either candidate is adjacent. Otherwise its start
must be strictly after the previous statement’s start. Equality fails
that test. The two candidates can give different answers.

[Entry](Entry.cod#L509) resolves a field subject in the enclosing scope.
Both statement and value matches now use [the same check](checking/Scalars.cod#L949)
on a stored nullable link. The field must refer to the requested product
and permit the binding’s access. Check the owner against the binding’s
role before introducing the [present arm’s slot](checking/Scalars.cod#L1086).
[Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L1060) keeps the receiver’s controller and the
loaded offset. [The branch](ValueEmission.cod#L276-L309) tests that
whole offset once and [binds it](ValueEmission.cod#L782) only on the
present path. See CoD v0.13.1 [matching and control](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#matching-and-control).

At [16a2077d](https://github.com/e-wrks/cod/commit/16a2077d31f6b10b900543b67068922f16601858)
the private 128-source observer supplied earlier statements and types
from the unit, read one token as a statement and stopped before
publication. Instead of calling the diagnostic helpers, each true
branch wrote its candidate’s start to a distinct word on the statement.
The two original decisions (`c30a67e7`), exchanged unit and pending
inputs (`a431d54b`), inverted absent answers and reversed comparisons
(`493dbc7c`) and exchanged decision order (`8e0d6ef1`) passed 20,736
comparisons at packaged `-O0` and `-O2`. They covered absent and present
links, equal and unequal starts, both matching link widths, shared and
separate input, moving storage and each failed reservation.

Restoring the diagnostic calls or the separate qualification splice
still withheld output at 203. Intact collection stopped at 184.
The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `a103aaf6` and cod `0f79a5a8` at packaged `-O2`. Both read
137 sources including 24 pcl files through EOF (2,336,262 and
2,336,244 bytes respectively), returned 1 pending preparation and
produced no successor. Both [shortened saved commands](../workloads/launch/commands.py#L550-L600)
passed at both widths.

### Publish the statement returned through a draft

[Module statement publication](Parser.cod#L4809-L4852) writes the
offset of `current` into the unit or its previous statement and then
into `pending.last_statement`. The result of `read_statement` borrows
its owner from `draft`. In turn `new_draft` takes `pending.latest`
first. After `assert ok;` this link is still absent. The next statement
needs its controller even then.

[argument_anchor](checking/Locals.cod#L192-L231) follows each fixed loan
back to the earlier declaration in its own activation. For a projected
link it shares [the receiver lookup](checking/Calls.cod#L589) with
argument checking and requires a formal in that activation. The two
destinations use different inputs with the same owner. This check
neither substitutes a later input for the original grant nor changes
the returned offset. See CoD v0.13.1 [binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement).

At [6c23dc96](https://github.com/e-wrks/cod/commit/6c23dc9695b1fa4fb9210a53bd7a3de52ce8d89d)
the private 128-source observer shortened declarations to one or two
calls. With a one-token statement and only the statement links, extent
and count after the read, `8b7a2ecc`, `94834fec` and `e5f799a1` passed
1,728 comparisons, including another draft allocated before linking.
Refusing the second statement allocation left both ends on the first
statement, its next link empty and the count increased only once.

Restoring expression and assertion paths with a shortened primary
and copying the draft history back gave `594a1472`. Exchanging the
unit and pending inputs gave `3fd3e60c`. Together they passed 8,320
comparisons with and without a final semicolon. In `f(); g();` the
statements cover [0,4) and [5,9), their values [0,3) and [5,8).
In `assert ok; g();` only the second value has a chain. Both sets
ran at packaged `-O0` and `-O2` with both matching link widths,
moving storage, shared and separate input and each failed reservation.

The cuts omit both adjacency checks and qualification splicing.
Restoring either part or forwarding the result through an extra
identity helper still stopped at 203 without output. Intact collection
stopped at 184. The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `96e19038` and cod `94161959` at packaged `-O2`. Both read
137 sources including 24 pcl files through EOF (2,335,429 and
2,335,411 bytes respectively), returned 1 pending preparation and
produced no successor. Both [shortened saved commands](../workloads/launch/commands.py#L550-L600)
passed at both widths.

### Keep the label and marker of each cause

[The loop reader](Parser.cod#L3314) calls [required_expression](Parser.cod#L77)
with `generator`. The [cause](Parser.cod#L1857) inside that expression
calls it again with `exception cause`. At the opening brace in
`for exception e:Error <- make exception E() from {} ;`, the inner
call registers that second label at [49,50) and inserts an empty
operand at 49. Without the construction, the generator itself is
missing at 25. Either way the loop keeps its body.

In `throw Outer() from make exception E() from root ;`, the
[statement](Parser.cod#L1925) passes the value of `r.take()` to
`exception_cause`. The [inner construction](Parser.cod#L1872) passes
a saved local instead. The two keyword spans are [14,18) and [38,42).
A comment after the first keyword can move only the second one.

[Reentry](checking/Bodies.cod#L325) compares the formals in the selected
declaration, including access and owner requirements. On this
required-result path, [each actual](checking/Bodies.cod#L299) must
supply a direct literal for the readonly text or a copied value for
the ownerless product of the same key. Each invocation supplies its
own bytes or span. A forwarded text descriptor alone cannot establish
a literal's lifetime. A product loan has a different representation.
See CoD v0.13.1 [immutable text](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/String.md#immutable-text)
and [argument binding](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#argument-binding-and-defaults).

At [ada9dc86](https://github.com/e-wrks/cod/commit/ada9dc8665e3f3ba9dbc50ddf00e9c1f8a775cd4)
the private 128-source observer isolated the two statement paths.
It shortened primary, accepted empty constructor parentheses directly
and omitted fresh regions and field lists. The generator comparison
used a shortened typed holder. Separately counted packaged `-O0`
copies observed the same active target at both calls in each nested
example. The bare gap invoked only the generator call.

At packaged `-O0` and `-O2`, the generator pair `27c026ea` and
`28ab7099` passed 4,096 comparisons including changed labels.
The throw pair `fcde25b8` and `2a4bf450` passed 2,592 including a
local for the first marker. These checked both matching link widths,
the document and diagnostic bytes, the unconsumed delimiter, moving
storage and each refused reservation. Restoring the constructor,
fresh-region and field rules in those cuts produced `f84c784c` and
`e0304401` for the generator, `01e64b77` and `023bcec6` for throw.
The same 6,688 comparisons passed again.

Restoring [module_statement](Parser.cod#L4809) with the complete
statement and primary in the otherwise shortened caller still stopped
at 203. Intact collection stopped at 184. A separate experiment that
skipped publication and prepared just the statement reached the
first width under a larger private memory allowance. That measurement
establishes neither emission nor execution of the full statement.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `801e19af` and cod `dfc187d3` at packaged `-O2`. Both
read 137 sources including 24 pcl files through EOF (2,335,232 and
2,335,214 bytes respectively), returned 1 pending preparation and
produced no successor. Both [shortened saved commands](../workloads/launch/commands.py#L550-L600)
passed at both widths.

### Return the end of a nested call

In `init slot() { g() { h() }; k() }` the [initializer](Parser.cod#L1341)
and each [call suffix](Parser.cod#L763) ask [attachments](Parser.cod#L692)
where they end. The answer can move past the input parentheses. Each
invocation starts with its own close, then returns its own last byte
boundary. Reusing the outer close would change even the bare `k()`.

Under [CoD v0.13.1, Units and nominal scalar domains](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#units-and-nominal-scalar-domains),
a shared word representation does not establish the result type.
[Reentry](checking/Bodies.cod#L449) compares the defining key of the
`ByteOffset` result via [same_scalar](checking/Calls.cod#L1092).
[Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L946) uses the checked ancestor and the
current call's arguments. The path, installation and exit checks
are unchanged.

At [e33fcecb](https://github.com/e-wrks/cod/commit/e33fcecb96b601df728572ba4d48959742f5bb30)
a private 128-source observer entered the shortened primary directly
at `init` under the installed reader. It retained the original init
branch and attachments, with a shortened statement reader inside the
groups. In a separately counted copy of `20e994ec` at packaged
`-O0`, primary entered the same target once and call_suffix called
back into it three times per width. This held both with and without
a UTF-8 comment after `k()`. Only the outer body end moved. In
`d216ac8c`, returning the close instead shortened the enclosing
expressions while preserving the group bounds. The two uninstrumented
modules passed 3,264 comparisons at packaged `-O0` and `-O2`, including
shared and separate storage, moving growth and each failed reserve.

Entering through the statement instead also exercised a following
field and a return. In `return init target() { g() { h() }; k() }.field ;`
the initializer ends at 41 and the field at 47. The two short versions
`82559294` and `310f366e` passed 10,944 comparisons at both levels.
The wider statement selection `f3e65f5c` passed 2,736 at `-O0`.
These are span and cleanup checks. Fresh calls suffice on these inputs.

Restoring both the complete statement and primary in this observer
stopped at 203 without output on the [exception cause](Parser.cod#L1857)
inside the [generator](Parser.cod#L3314). Intact collection stopped
at 184. The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `40a5d30c` and cod `3aa8a6eb` at packaged `-O2`. Both
read 137 sources including 24 pcl files to EOF (2,333,361 and
2,333,343 bytes respectively), returned 1 pending preparation and
produced no successor. The [shortened saved commands](../workloads/launch/commands.py#L550-L600)
passed at both widths.

### Preserve the owner of nested action contracts

An [action contract](grammar/signatures/actions/Action.cod#L62)
can contain another one as an input or as its result. In
`action target:[action[-> I] in A, R -> action[-> J] in B] in O`
all three share storage but need distinct offsets. Removing A before
the outer arrow or B before the outer bracket should leave the
[boundary](grammar/types/Summaries.cod#L20) unread for the enclosing
rule. The owner of each syntax node is separate from the owner name
in the source. See CoD v0.13.1
[Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#owner-qualified-construction).

At [72c9b464](https://github.com/e-wrks/cod/commit/72c9b4643b8e7afc8f1e8e13d5849c78c626b5f7)
the [element rule](grammar/signatures/actions/Action.cod#L51)
checks for a preceding pack, reads one input using the list's grant,
then links it. This replaces the single-purpose append helper.
The former inline call inside the supplied group needed access to
the supplier's result-only grant. That capture remains unsupported.
No search through earlier local records is needed here.

[Reentry](checking/Bodies.cod#L429) requires the same active body,
placement form, inputs and result contract, including access and the
role of the declaration. [Ordinary reuse](checking/Bodies.cod#L353)
still excludes a placed call. Each [invocation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2933)
carries its own arguments. Forwarding a result destination checks
[the current activation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2870). The [lookahead](grammar/signatures/actions/Action.cod#L26)
uses lexical storage. [Saving the result](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2262) through
cleanup preserves the offset in the caller's owner. A failed reserve
or rejection skips the append.

The [installed procedure comparison](#discard-a-parameter-after-appending-it)
restored the full parameter rule. The private 128-source observer
produced `4d756423`, `04097c79` with the result role renamed, and
`de52e582` with the clause site before the reader. At packaged `-O0`
and `-O2`, 26,016 comparisons covered both matching widths, separate
and shared storage, movement at each growth, each failed reservation,
both inner boundaries and rejection of a new input after a pack.
Another 5,376 compared the parameters from
[ActionOwners](../workloads/projects/types/ActionOwners.cod) and a
version with both missing owners filled in the same procedure wrapper.
These are syntax observations.

Restoring the whole statement with the shorter primary produced
`cb2de0b8` for the two widths together. Packaged `-O0` ran 4,128
checks on that module with empty procedure bodies. Restoring primary
as well stopped at 203 without output. Intact collection stopped at
184. The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `c9b1925f` and cod `c4e4ce6f` at packaged `-O2`. Both read
137 sources including 24 pcl files through EOF (2,333,174 and
2,333,156 bytes respectively), returned 1 pending preparation and
produced no successor. Both [shortened saved commands](../workloads/launch/commands.py#L550-L600)
passed at both widths.


### Discard a parameter after appending it

An [installed procedure](Parser.cod#L2946-L2968) such as
[score](../workloads/projects/writers/scoring/Use.cod#L4) needs
its whole parameter list. Each [element](grammar/signatures/Parameters.cod#L41-L53)
calls `parameter(r, inputs):void`. The [producer](grammar/signatures/Parameters.cod#L117)
links a node and returns a required reference. Removing the call
would lose the link. Treating the producer as void would lose its
result contract and could select the wrong method.

At [dc7459dc](https://github.com/e-wrks/cod/commit/dc7459dcab49564b2840b975d45e3cc277b96155)
[checking](checking/Sequence.cod#L228-L256) selects the ordinary call
before testing for explicit discard and [its result owner](checking/Sequence.cod#L332).
[Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3572) uses the [same result path](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3766)
as a used reference in an input owner. It keeps the provider,
executes the call once and ignores the offset only on normal delivery.
See CoD v0.13.1 [Normal tails in a void context](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context).
That rule also admits the implicit tail. Removing only `:void` here
is still unsupported in [seed translation](../translator/src/CoD/Resolve.hs#L401)
and stopped the bounded production observer at 203 without output.

The private 128-source observer kept the installation and list rules.
It limited statements to the installation and a simple return, and
parameters to a gap or a name, colon and type. Explicit discard
(`51ca7575`) and binding the result to a fixed local (`26e50fb0`)
passed 5,408 comparisons at packaged `-O0` and `-O2` across both
matching link widths, shared and separate source storage, movement
on every growth and failure at each reservation.

- With `,y:UInt64` the first name was empty at byte 19. The list
  consumed the comma, kept y second and registered one finding.
- Without the colon after a third name the first two links survived
  rejection and the installation did not receive a completed header.

Restoring the full parameter or the full statement separately stopped
at 203, intact collection at 184. The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `e2e7a855` and cod `26d83da0` at packaged `-O2`. Each read
137 sources including 24 pcl files to EOF (2,332,430 and 2,332,412
bytes respectively) and stopped with status 1 pending preparation,
without a successor. Both [shortened saved commands](../workloads/launch/commands.py#L550-L600)
passed at both widths. They stop before the grammar.


### Choose the written or missing reference comma

The [reference header](Parser.cod#L3035-L3045) in
[LinkTarget](../workloads/projects/types/LinkTarget.cod#L24)
copies both bounds of a written comma before the list consumes it.
With `ref a:Node, b:Node, c:Node {}` the last comma is absent.
The reader reports it once, saves [27,27) and starts the body at
the same brace. Evaluating both alternatives would report a missing
comma even on the written path.

At [77b76191](https://github.com/e-wrks/cod/commit/77b76191ce0b324db29c9e937a93544a79dea035)
the [local initializer](checking/Initialization.cod#L723) checks
the condition and each alternative in source order. The
[common choice](checking/Scalars.cod#L1094) needs two copies of
the same product with the supported word layout. A loan alone
does not supply a copy. See CoD v0.13.1
[Payload transfer and place selection](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#payload-transfer-and-place-selection).
[Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L878) keeps the construction on its arm.
The [pair builder](ValueEmission.cod#L946) used for returns now
also supplies a [branch result](ValueEmission.cod#L319). It evaluates
fields in written order and puts each word in its declared position.
Only the selected arm can reach the join with a normal result.

The private 128-source observer restored the whole reference group
inside the [same statement cut](#advance-the-live-reference-list-tail).
Three modules passed 16,144 comparisons at packaged `-O0` and `-O2`
with both matching link widths, separate and shared document and
input storage, movement at every growth and each reservation refused
in turn. Checks covered links, cursor, diagnostic history and the
bytes left on failure. The original rule (`e32069a1`) and the reversed
test with exchanged arms and reversed field writes (`6b096170`)
agreed. An extra allocation after linking and before rebinding
(`5e7869a9`) left the new link in place even on failure.

Capturing the earlier copied label and restoring the wider statement
reader separately stopped at 203. Intact collection stopped at 184.
The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `f7af41aa` and cod `537978b4` at packaged `-O2`. Both read
137 sources including 24 pcl files to EOF (2,332,142 and 2,332,124
bytes respectively), returned 1 with preparation pending and produced
no successor. Both [shortened saved commands](../workloads/launch/commands.py#L550-L600)
passed at both widths. Their entry path stops before the grammar.


### Advance the live reference list tail

In [reference_group](Parser.cod#L3025-L3045) the header needs
`first` after the list. Each element needs the latest `last`.
Copying the initial offset into the callback on every invocation
would overwrite `first.next` on the third name. CoD v0.13.1
[Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement)
allows writing through the fixed binding. [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
keeps the supplying activation's mutable slot live.

At [2c1afbaa](https://github.com/e-wrks/cod/commit/2c1afbaaa08666821b8d65c7244e127fc1a73fa5)
[bind the reference](checking/Initialization.cod#L390) from the
selected earlier fixed record. Save its offset in a required slot.
[Rebinding](checking/Initialization.cod#L430) requires a matching
product and owner and changes only that slot. The [controller](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L260)
comes from the original grant even when the supplied element never
names that parameter. The [field access](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L570) reads the
current offset. This handles fixed record sources in the same
activation. It does not generalize to nullable sources.

The [supply positions](GroupCalls.cod#L202) leave the three unused
copied spans empty. The type, reader and draft retain their original
positions. Changing the later name to the outer copied label needs
a capture that is still unsupported. That case stopped at 203
without output.

The private 128-source client kept the [first-slot cut](#keep-the-first-reference-comma)
in the surrounding statement reader. It restored the loop with the
written comma span in place of the missing-token choice. Three
modules passed 6,144 comparisons at packaged `-O0` and `-O2`, both
matching widths, shared and separate input storage, movement at
every growth and each failed reservation.

- In `ref a:Node, b:Node, c:Node, {}` (`062f1fd7`) the header kept a,
  a linked to b and b to c. The final link stayed empty.
- An additional span allocation before linking (`4db3e54b`) or
  between linking and rebinding (`9c08ffa6`) moved the backing.
  Failure there preserved precisely the links already written.

The full comma choice and restored statement reader stopped at
203, intact collection at 184. The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `040e1cae` and cod `df1e085e` at packaged `-O2`. Each
read 137 files including 24 pcl sources through EOF (2,329,697 and
2,329,679 bytes respectively). Both reported pending preparation
with status 1 and no successor. Both [shortened saved commands](../workloads/launch/commands.py#L550-L600)
returned 37 on local input at both widths.


### Keep the first reference comma

In the [reference header](Parser.cod#L3181-L3184) the comma after
`ref a:Node` selects a group. While [constructing its first slot](Parser.cod#L3028-L3030),
[Reader.take](grammar/reader/Reader.cod#L112) consumes that comma.
Reading the token again would give the following name or brace.

At [b406c92a](https://github.com/e-wrks/cod/commit/b406c92ac726f496667d52b34a801f5c86209758)
the [inline initializer](checking/Initialization.cod#L80) uses the
[ordinary copy check](checking/Scalars.cod#L1811) on the selected
operand. Require the field's product key and two-word layout. A
managed link to the same product cannot supply those bits. The
[field value](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2710) is evaluated at its written position,
after the slot reservation. The [store](ValueEmission.cod#L462)
uses the current backing after successful delivery. An explicit
nested make still uses its own field writes. See CoD v0.13.1
[Payload transfer and place selection](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#payload-transfer-and-place-selection).

A private 128-source observer shortened `read_statement` to the
reference path, required a first comma and omitted `ref last` through
`r.commas`. The header and body followed the first slot. Five modules
passed 7,168 comparisons at packaged `-O0` and `-O2` across matching
32- and 64-bit links, separate and shared input storage, moving
growth and each failed reservation.

- With `ref a:Node, {}` and missing types such as `ref a:, {{}}`,
  the original writes (`a030f69e`), an earlier saved value
  (`9a69af98`) and comma written first (`4305edf1`) distinguished the
  cursor at allocation failure from the saved comma on success.
- Requiring a colon at the comma (`ddfea16b`) rejected after the
  target write. A private assertion after advancing to the brace
  (`c3856412`) left the token advanced. Neither wrote the comma or
  the following link.

Restoring the tail binding alone or the complete list stopped at
203 without IR. Intact collection stopped at 184. The [verified
seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `e1d9fb3a` and cod `a3ec8be1` at packaged `-O2`. Each
read 137 sources including 24 pcl files through EOF (2,322,726 and
2,322,708 bytes respectively) and stopped at pending preparation
with status 1. Both shortened [saved commands](../workloads/launch/commands.py#L550-L600)
returned 37 on local input at both widths. That comparison stops
before reading a module. Neither full command produced a successor.


### Store the generator in the loop statement

The [exception loop](../workloads/projects/prepare.sh#L858-L865)
reads `batch.exceptions.drain()` before the body. The
[assignment](Parser.cod#L3314) has already selected a statement when
the expression reader starts allocating. Holding a field address
across that call would write through stale storage after growth.

At [21152b57](https://github.com/e-wrks/cod/commit/21152b572dfb7eecc1fe563095382078b9d31d62)
[check the destination](checking/Initialization.cod#L345) once.
For an [ordinary call](checking/Sequence.cod#L358), check its required
result against the field's product and access. The grant established
through `draft` must agree with the field owner. Explicit placement
still checks the written destination. The [store](ValueEmission.cod#L462)
uses the selected offset under the current base after normal delivery.
See CoD v0.13.1 [Payload transfer and place selection](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#payload-transfer-and-place-selection).

A private 128-source client reached `read_statement(FunctionBody, …)`
after the draft in `module_statement`. It kept the iteration assignment
and body reader, shortened the header to the exception form and used
a reduced primary and an expression for the inner statement. The
direct assignment (`e0ce366a`) and a separate fixed local followed by
assignment (`a4008f4c`) passed 14,208 comparisons at packaged `-O0`
and `-O2`. These compared both matching link widths, separate or
shared source and document storage, moving every growth and failing
each reservation in turn.

- The generator and the following group kept distinct extents. A
  failed call left the generator link empty.
- In `for exception e:Error <- {{}}` the missing generator and full
  scope both start at byte 25. With the type also missing in
  `DrainGaps`, history records byte 20 ahead of byte 17. The trailing
  semicolon stays with the caller.

These observations concern reading the loop. They do not exercise
[generator execution](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Iteration.md#generator-and-loop-body).
Restoring the statement reader with the shorter primary left preparation
pending at 203. Intact collection stopped at 184. Neither emitted IR.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `c70795af` and cod `df74c83f` at packaged `-O2`. Both read
137 files including 24 pcl sources through EOF (2,322,667 and 2,322,649
bytes respectively). Both reported pending preparation with status 1
and produced no successor.


### Reuse checks within one installation

Checking both [case items](Parser.cod#L2765-L2766) expands two paths
through the same grammar. In a private build with the proposed
[generator assignment](Parser.cod#L3314) enabled, the combined primary
and statement comparison stopped during checking. At that point
771,357 visits had reached 320 distinct bodies, at most 63 deep.
The intact commands also grew during checking. We stopped concurrent
runs. The private address-space allowance was 7,400,000 KiB.

At [ea11e49b](https://github.com/e-wrks/cod/commit/ea11e49b2efba76b5161996ffa0e305ab1f75789)
the [completed checks](checking/Bodies.cod#L1066) include ordinary
procedures and [member calls](checking/Bodies.cod#L234). Keep the
selected body, header, member and input forms together. A parent
needs [positive evidence](checking/Bodies.cod#L1091) that its member
calls completed. The receiver still comes first on each call. A new
[installation](checking/Bodies.cod#L393) separates its children's
checks so that a previously selected rejection destination remains
valid. The caller still joins that effect at every use.

For two [void calls in the same parent](checking/Bodies.cod#L1156),
the path to each active ancestor is identical. The first visit has
already joined that path. Header copies must agree under the recursive
call checks, including the domains, owner sites, grants and access.
Both mechanisms exclude supplied inputs, lexical views and returned
loans. See CoD v0.13.1 [callable selection and storage](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#callable-selection-and-storage)
and [bottom-returning here symbols](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#bottom-returning-here-symbols).

In private 128-source comparisons the earlier and new LLVM text
matched. Packaged `-O0` and `-O2` covered matching 32- and 64-bit
layouts, moving backing and each failed reservation.

- 5,760 checks moved two cursors and recorded different UTF-8 messages
  on distinct or shared diagnostics, then exchanged the receivers.
- 4,096 checks included `A -> a; x; B -> b`. The misplaced statement
  prevents B from inheriting the earlier terminator as its prefix.
- 4,992 checks took one or two [child](../bundled/pcl/Parsing.cod#L85)
  calls, with and without restarting the outcome between calls.
  A failed diagnostic reservation bypassed delivery. A separate
  nested `item` inside the statement stayed pending at 203 on both
  builds.

With the experimental assignment restored, the combined check
finished in 555,934 visits to 334 bodies and reached preparation
before stopping at 203. Intact collection stopped at 184 after
556,442 visits. Guarded cfe reached the ordinary pending diagnostic,
using 3,790,808 KiB peak resident memory. These are observations of
the combined sources. The assignment is separate work.

On the checking change alone the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `ebfb2711` and cod `ed378ccf` at packaged `-O2`. Each
read 137 sources including 24 pcl files through EOF, 2,321,130 and
2,321,112 bytes respectively. Both stopped at preparation with
status 1. There is no successor yet.

### Search only reusable functions

The [throw reader](#report-gaps-in-their-own-argument-list) with
transfers emitted 94,800 prepared functions and seven support definitions.
Looking for one earlier body
walked past every intervening function, even those with no key.
In separate private samples stopped at 28,000 body entries, the
same 29,615 queries inspected the same 2,377,704 keys. Including
end checks, the old walk took 407,991,719 steps and the new one
2,377,822. These counts describe this caller.

Keep the [same eligibility and key](#share-completed-functions-in-one-read)
within one interpretation. [Search](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2558) a list of keys
and their prepared functions in the graph owner. Both [body](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2358)
and [decision](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2683) inherit that list at
[publication](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2277), after any descendants have finished.
Only a [reusable ordinary call](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2598) adds a key. No
earlier head changes, so restoring the completed function list also
removes all the keys that could refer to an unfinished ancestor.
Checking, input evaluation and lexical storage still belong to their
existing operations. See CoD v0.13.1 [Callable selection and storage](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#callable-selection-and-storage).

At [6e45c3b8](https://github.com/e-wrks/cod/commit/6e45c3b8fe6965eb7021d29db336edc11500475b)
a rebuilt 128-source observer reproduced the positional, transfer
and combined handler modules byte for byte (`7b4163ba`, `a540e044`,
`b08ae210`). The positional and combined readers passed 5,152
comparisons at packaged `-O0` and `-O2` and 2,576 at `-O0` respectively.
In a separate private build, forcing activation to fail after preparing
the wide root’s descendants preserved the narrow root. Retrying the
wide root in that graph gave new function numbers and passed another
5,152 comparisons (`1927bcf7`). Intact collect stopped at 184.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `5922eb4b` and cod `ee39d90b` at `-O2`. Both read 137 sources
including 24 pcl files to EOF, 2,316,759 and 2,316,741 bytes respectively.
Both stopped at preparation with status 1.


### Report gaps in their own argument list

In `throw E(,f(,x)) ;` the [constructor](Parser.cod#L2981) enters
[call_argument](Parser.cod#L563) and the [nested call](Parser.cod#L725)
enters it again. Each invocation answers whether its own caller needs
to report gaps. The inner list reports the comma at byte 11 before
the outer one reports byte 8. The semicolon remains current.

The [recursive check](checking/Bodies.cod#L405) accepts a Boolean
answer from an ordinary ancestor after checking the selected body,
both result types, the ordered inputs and the path between invocations.
[Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L922) uses the same ancestor lookup as for
a required loan. Each call still evaluates its own arguments and
updates the flag in its own supplying scope. See CoD v0.13.1
[Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#deferred-registration-and-execution).

At [671ae36c](https://github.com/e-wrks/cod/commit/671ae36c9defdb10154a0ce1b01c52853960b926)
a private 128-source observer entered `read_statement(FunctionBody)`
with a shorter entry, primary and statement, keeping the positional
exception path. This stopped at 203 before the change. The emitted
reader (`7b4163ba`) and two variants answering true on a comma only
at the constructor (`e27a9bac`) or only in the nested call (`ad47ecfc`)
passed 14,496 comparisons at packaged `-O0` and `-O2`. They covered
matching narrow and wide layouts, shared and separate source storage,
movement and each failed reservation. A 76-source seed client checked
five original statements independently.

Restoring the throw, transfer and payload paths (`a540e044`) passed
2,576 comparisons at `-O0`. Adding the handler paths (`b08ae210`)
passed those and 1,600 handler comparisons. These checks cover parsing only.
Intact collect still stopped at 184.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `f34a9e23` and cod `371cf7eb` at `-O2`. Both read 137 sources
including 24 pcl files to EOF, 2,316,216 and 2,316,198 bytes respectively.
Both stopped at preparation with status 1.


### Keep the first catch clause

`defer catch (e:const E) {}` has no group. In `defer {} catch (e:const E) {}`
the group exists and is empty. In `try {} ;` the [reader](Parser.cod#L2843)
records one missing handler at the semicolon and leaves it for the caller.
See CoD v0.13.1 [Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#deferred-registration-and-execution).
These comparisons cover parsing only.

The first [catch](Parser.cod#L2808) has no predecessor. Write `null in N`
to give that argument the owner of the returned clause. Bare `null`
at this call still stops preparation. For [first = last](Parser.cod#L2858),
[check](checking/Initialization.cod#L426) the selected source slot,
product, access and owner. Copy its offset into `first`, whose target is readonly.
Rebinding `last` leaves `first` pointing at the original clause.
Each later catch links from its predecessor. The handler span ends at
the last body or the finalizer. See [Payload transfer and place selection](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#payload-transfer-and-place-selection).

At [583c7832](https://github.com/e-wrks/cod/commit/583c78320de49e3460e8adab872a6d3912a666fe)
a private 128-source observer entered `read_statement(FunctionBody)`
with the defer and try paths, complete handler routines and shorter
entry, statement and primary paths. The emitted reader (`b6e25a48`)
passed 3,200 comparisons at packaged `-O0` and `-O2`. They included
successive catches, a finalizer, a rejected annotation and a deferred
call, matching narrow and wide layouts, shared and separate source
storage, movement at every growth and each reserve failing in turn.
Moving the two declarations (`72e248bb`) and copying back between
two writable targets (`17b15d10`) passed another 6,400 comparisons.
A separate 76-source seed client checked the original statements.
Restoring the throw and transfer branches stopped at 203 without
output. Intact collect stopped at 184.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `8e4d6b5a` and cod `8e2fcecc` at `-O2`. Both read 137 sources
including 24 pcl files to EOF, 2,316,167 and 2,316,149 bytes respectively.
Both stopped at preparation with status 1.


### Keep the first named return item

In `return {{ k } -> x, other -> y }` the [reader](Parser.cod#L2115)
has already parsed the first block when it reaches the comma list.
Its first invocation labels that block and clears `initial`. The second
reads `other`. A space between the braces gives the same two values
through ordinary list parsing. In `return {{ f(g -> n) }}.field`
the field belongs to an immediate block and there is no named list.
See CoD v0.13.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [Payload transfer and place selection](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#payload-transfer-and-place-selection).

The [block result](Parser.cod#L1819) can start a chain with a required
loan as the initial nullable value. Check its key, access and owner.
For the assignment to `initial`, follow the [selected body argument](checking/Sequence.cod#L316)
back to its grant. The [match arm](checking/Sequence.cod#L741) keeps
the selected value independently of the pointer. The [supplied rule](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L252)
borrows that live slot and receives its controller even if the granting
parameter has an empty offset. A nullable input can anchor the layout
of the list without proving a present record.

A call that skips the adjacent braces never acquires the earlier
lookahead or body. Use the [bound names](GroupCalls.cod#L151) of the
rule and its nested rules to [pass](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3189) only the fixed
loans they read. Before [sharing](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/GroupCalls.cod#L297), check the
positions used by the inner rule, including later live slots and views.

At [de93d280](https://github.com/e-wrks/cod/commit/de93d280ac6f11c43964778fb000a028e3797ce3)
a private 128-source observer entered `read_statement(FunctionBody)`
with the return guards, full payload and shorter statement, primary
and entry paths. Clearing the slot before passing the matched value
(`67ca6375`) preserved the result of the original order (`e4077973`).
10,624 comparisons at packaged `-O0` and `-O2` covered matching narrow
and wide owners, separate and shared source storage, movement at
each growth and each reservation failing in turn. A separate 76-source
seed client checked the original statements. Two extra fixed leaf
results passed to a helper from the rule still stopped at 203 without
output. Intact collect stopped at 184.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `c4bd6a32` and cod `affe152a` at `-O2`. Both read 137 sources
including 24 pcl files to EOF, 2,315,132 and 2,315,114 bytes respectively.
Both stopped at preparation with status 1.


### Keep the owner of an optional span

In a typed symbol result `Box[T]`, both mode and qualifier are absent.
The reader still needs the destination for the type, its arguments and
the output record. In `exception: const Box[T]` the two spans instead
denote `exception:` and `const`. In both cases the output ends after
`]`. See CoD v0.13.1 [Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#owner-qualified-construction).

[function_type](grammar/types/Summaries.cod#L156) receives that owner
through its result placement. It has no ordinary parameter for it.
For each [link argument](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3299), use its formal when present.
Otherwise require the [exact allocation grant](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L370) of the
current placed result. Pass that controller with each independently
evaluated offset to [symbol_output](grammar/types/Applications.cod#L122).
An empty offset cannot supply an owner by itself.

At [1f64cfef](https://github.com/e-wrks/cod/commit/1f64cfef483504a14ae30e695628cf1edca4da06)
the private 128-source [arm comparison](#keep-the-selected-spelling-through-nested-choices)
restored the full [named_type](grammar/targets/Targets.cod#L69).
Ordinary arm annotations use plain functions (`4848882a`). Changing
only the site at [arm_annotation](Parser.cod#L2551) to `SymbolType`
exercised typed results (`0a353883`). The two modules passed 7,872
checks at packaged `-O0` and `-O2` across matching narrow and wide
layouts, including moving growth, failure at each reservation, missing
inputs and repeated arms. Restoring all of [primary](Parser.cod#L1230)
alongside the ordinary type reader (`4a70ed38`) added 3,056 checks
including lookahead on simple names. The return payload, statement
and entry rules remain shortened. Intact collect stopped at 184.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `e2c08e1d` and cod `04e5f362` at `-O2`. Both read 137 sources
including 24 pcl files through EOF (2,309,357 and 2,309,339 bytes
respectively). Both stopped at preparation with status 1.


### Resume field writes after a nested construction

In `- make T {x <- - make U {y <- z}; w <- h} ;` the two minus signs
belong to different expressions. Removing either still leaves `y` in
`U` and `w` in `T`. In `a + make T {x <- y + z; w <- h} + b ;`
the inner right operand is `z`. The outer chain receives the completed
construction and then `b`. Rejection inside `U` skips the outer attachment.

The [first field](Parser.cod#L837) can call three active procedures.
[initial_atom](Parser.cod#L1665) can succeed without an atom. The
[local pointer](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3567) receives the result under its checked
owner. Absence runs [operand](Parser.cod#L1397). Both paths can run
[suffixes](Parser.cod#L1647) before deciding whether a comma changes the
grouping. Preserve each call's ordered inputs and fresh invocation.
See CoD v0.13.1 [Callable selection and storage](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#callable-selection-and-storage)
and [Scalar result reception](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#scalar-result-reception).

[Checking](checking/Bodies.cod#L405) now admits matching nullable results
and ordinary void calls back to an ancestor. Check the product key,
result role and access separately from nullability. Keep the selected
body, formal correspondence and [path checks](checking/Bodies.cod#L477).
[Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L1476) finds that ancestor with its own result
form, storage width and required installation and departure inputs.
A void call can occur inside a routine that returns a link.
The direct self call still has its own check.

At [1df1f100](https://github.com/e-wrks/cod/commit/1df1f100f63ff4407aaf25b20ea1465b0fbf6721)
the private 128-source [comparison](#keep-the-selected-spelling-through-nested-choices)
restored all of [primary](Parser.cod#L1230). It kept the shorter type,
return payload, statement and entry rules. Both builds emitted the same
module `459d4e41`. Its first root reaches all three calls back through
construction and the first initializer. 10,864 comparisons at packaged
`-O0` and `-O2` covered both matching widths, shared and separate source
storage, movement at every growth, each failed reservation and inner
and outer rejections. Intact collect still stopped at 184 without output.

A separate recursive `last_operand` called itself once before matching
the answer. Using the scalar self call without the [selected controller](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L861)
left an undefined `%data0` on the present arm at [d05b2b9d](https://github.com/e-wrks/cod/commit/d05b2b9d861042244bcd5010d29e5ba7d7efeda0).
Resolve the result input and its owner before selecting the ordinary
or recursive nullable function. At both widths and levels 288 direct
checks distinguished the initial value from a later step's operand,
including absence and equal or different bounds above 2³².

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `4ba03ba6` and cod `06952f96` at `-O2`. Each read 137 sources
including 24 pcl files through EOF, 2,309,237 and 2,309,219 bytes
respectively. Both stopped at preparation with status 1.

### Keep the selected spelling through nested choices

In `M::( + ) (x)` the [qualified name](grammar/qualifications/Qualifications.cod#L21)
keeps the key [5,6). The [callee](Parser.cod#L1302) ends at 8 and
the next opener starts at 9. For `M::( []<- ) (a,b)` those positions
are [5,9), 11 and 12. [Record](Parser.cod#L1138) each use in order.
These are syntax observations. Method selection follows CoD v0.13.1
[Type-qualified methods](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#type-qualified-methods).

The [conditional](checking/Scalars.cod#L1114) can take its answer from
another choice or a saved pair as well as a call. Require a copy source
on each arm, the same product key and the supported two-word layout.
[Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L759) checks both immediate results.
[Emission](ValueEmission.cod#L319) takes the whole pair from the selected
normal predecessor. Two loans to the same product would not establish
a copy. See [Bits payloads](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#bits-payloads).

At [1ed24abe](https://github.com/e-wrks/cod/commit/1ed24abe98d462c29d929ab2422a656898755a8b)
the private 128-source [direct arm comparison](#read-a-direct-case-arm)
restored qualification in `primary`. Reversing the outer choice kept
the answers. After consuming the same ordinary name, returning the
saved qualifier or separator changed the key accordingly. Separately
restoring [owner names](grammar/targets/Targets.cod#L142) in `named_type`
with the function branch omitted kept the end of `in` before a comment
when the owner was missing. The empty name and finding were at the
delimiter. A written `Doc` ended the type at that name.

Five modules matched on rebuild. 21,472 comparisons at packaged
`-O0` and `-O2` covered both matching widths, shared and separate
source storage, moving growth and each failed reservation.
Restoring all of `primary` or `named_type` separately still stopped at
203 without output. Intact collect stopped at 184.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `617443af` and cod `01d25f11` at `-O2`. Each read
137 sources including 24 pcl files through EOF, 2,307,864 and 2,307,846
bytes respectively. Both stopped at preparation with status 1.


### Read a direct case arm

In `case x of { T { val x } -> ; B -> b }` the [direct arm](Parser.cod#L2531)
reports a missing case result at the first semicolon. Delete the
first arrow too and it reports only the missing arrow. Both leave
the separator and the next arm to the enclosing rule.

For `_ | -> throw;` the [fallback](Parser.cod#L2517) spans just
`throw`. The guard is present but has no test. With `_ | ok -> throw;`
the test rules out the fallback before any lookahead allocation.
The ordinary expression reader rejects the [reserved word](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#reserved-words).
See CoD v0.13.1 [case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#case-heads-and-control)
and the [syntax workload](../workloads/syntax/README.md#distinguish-an-explicit-throwing-fallback).
A separate 76-source seed client confirmed the missing result,
omitted arrow and fallback distinctions through the original parser.

At [d7d5eb07](https://github.com/e-wrks/cod/tree/d7d5eb070c1232ff3b74ee1db98cb669e1b3a076)
the [nullable parameter](checking/Sequence.cod#L962) has a slot
even on absence. [Check](checking/Links.cod#L18) the same key,
access and owner as for a local copy. On presence the arm borrows
that offset and controller to test the stored link. The binding
ends with the arm. A local pointer still has its own rebindable slot.

The private 128-source [receipt comparison](#keep-the-arrow-on-the-case-receipt)
restored all of `read_arm`, keeping the shorter type reader and
surrounding cuts. Moving the guard to the last parameter preserved
the decisions. Reversing the inner test then changed only the
present-guard decisions. All three modules matched on rebuild.
18,240 checks at packaged `-O0` and `-O2` covered both matching
widths, shared and separate source storage, moving growth and each
failed reservation. Restoring `named_type` or `primary` separately
stopped at 203 without output, as did adding a second absent guard
argument. Intact collect stopped at 184.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `f3764320` and cod `2a7a803f` at packaged `-O2`. Both read
137 sources including 24 pcl through EOF, 2,307,956 and 2,307,938 bytes
respectively. Both stopped at preparation with status 1.

### Keep the arrow on the case receipt

In `case x of { T { val x, val y <- kind, val z }  -> a } ;`
the [receiver rule](Parser.cod#L2164) records one finding on `<-`.
Changing the second item to `ref y = kind` selects just `=`.
After a labeled first item the positional `val 名:Tag` gets a finding
covering that entire item. A gap leaves the style unchanged. The
[receipt](Parser.cod#L2254) ends just past `}` and its [marker](Parser.cod#L2700)
covers the later arrow. A separate 76-source seed client confirmed
the mixed lists and both bounds through the original parser. See CoD
v0.13.1 [case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#case-heads-and-control).

At [a90446ff](https://github.com/e-wrks/cod/tree/a90446ff054686acb5c3b082e55344433d186611)
each delivered element returns the style for the next one. The
[marker length](Parser.cod#L2246) uses the selected accessor on the
matched span. Saving only its offset would leave the receiver without
a controller. [Bind both](ValueEmission.cod#L806) in the present arm
when the checked loan supplies an owner. The later receipt match
uses its own saved target for the whole span write, even across
growth. See [payload transfer and place selection](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#payload-transfer-and-place-selection).

A private 128-source observer extended the [slice comparison](#keep-the-binding-on-the-slice-endpoint)
through the receiver list and then through the marker write, retaining
the shortened type reader and a free expression for the arm body.
Three variants copied the head instead, grew storage before the write
or changed the marker width used for the finding. All five modules
matched on rebuild. 31,392 checks at packaged `-O0` and `-O2` covered
both matching widths, shared and separate source storage, moving growth
and each failed reservation. A rejected closer left the marker untouched.
Restoring the full arm stopped at 203 without output. Intact collect
stopped at 184.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `0fad0492` and cod `584d6599` at packaged `-O2`. Both read
137 sources including 24 pcl through EOF, 2,307,730 and 2,307,712 bytes
respectively. Both stopped at preparation with status 1.

### Keep the binding on the slice endpoint

In `case x of { (val lo:Index .. /+ val k:Step) -> a } ;`
the [start](Parser.cod#L2655-L2659) keeps `lo` and its type after
the arm clears its own two slots. The step keeps `k` and its type.
`(..)` has a slice with neither endpoint. `(val x)` has an ordinary
binding and no slice. Writing both endpoints retains both and
registers one finding at the second. A separate 76-source seed client
confirmed these distinctions through the original parser. See CoD
v0.13.1 [matching a stored step](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Iteration.md#matching-a-stored-step).
This exercises parsing. Matching a runtime slice remains separate.

At [04fc6236](https://github.com/e-wrks/cod/tree/04fc6236b0b1a18ac23d8e053653f9846beab58e)
[select the slot](checking/Sequence.cod#L325) before checking the
call. The first argument to [slice_pattern](Parser.cod#L2574)
supplies the owner even with offset zero. Only successful delivery
replaces the slot. [Clearing](checking/Scalars.cod#L1884) writes
zero to the local and leaves its former target alone. The
[Boolean case](Parser.cod#L2666) uses the [ordered scalar choices](checking/Scalars.cod#L971)
to compare the entire offset with zero. Its wildcard introduces no loan.

A private 128-source observer retained the [annotation comparison](#receive-an-arm-annotation)
through the slice, followed by the closing parenthesis when enclosed,
a required arrow and a free expression. One comparison kept the
outer binding too. Two more included the Boolean case and set the
head start to its end on true, reversing just the answers. All four
modules matched on rebuild. 16,960 checks at packaged `-O0` and
`-O2` covered both matching widths, shared and separate source
storage, movement and each failed reservation. Including the receiver
list stopped at 203 without output. Intact collect stopped at 184.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `d3e3677a` and cod `8ae26551` at packaged `-O2`. Both read
137 sources including 24 pcl through EOF, 2,304,013 and 2,303,995 bytes
respectively. Both stopped at preparation with status 1.

### Receive an arm annotation

In `case x of { ref x -> y } ;` the [annotation](Parser.cod#L2551)
is absent. With `ref x:Name` the name covers [18,22). With `ref x:`
the empty type is at 19 and the arrow covers [19,21). With
`(val x:)` the type is again empty at 19 and the arrow covers [21,23).
Both missing types register one finding. A separate 76-source seed
client confirmed these positions through the original parser.

At [818b8c3e](https://github.com/e-wrks/cod/tree/818b8c3edd35b16fd2b7d681a4248d7a13cc1039)
the [boundary test](grammar/targets/Targets.cod#L44) uses the received
Reader and the selected site. [Rebinding the slot](checking/Links.cod#L407)
requires the matching target, access and grant even when the returned
offset is zero. Failed allocation prevents the assignment. See CoD
v0.13.1 [owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#owner-qualified-construction).

The [match on exits](grammar/targets/Targets.cod#L106) exposed a read
of the caller’s role span in another file. At 87b45612 this could abort
the check. [Compare the local binder](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/checking/Locals.cod#L441) of the
placed result or a local formal in the current source. For a matched
field [check the supplying input](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L469) and read the offset
of that match. The full target reader in this comparison now stops at
203 without output.

A private 128-source observer kept [read_arm](Parser.cod#L2596)
through the receiver, closing parentheses, a required arrow and a
free expression. It returned the named type after its qualifier,
omitting function types, applications, quantities and placement.
24,064 checks at packaged `-O0` and `-O2` included changing the
boundary site, changing each [stored Boolean](ProductStorage.cod#L25)
independently, reading a matched qualifier and renaming the result
role. Both matching widths included moving storage and each failed
reservation. Slice patterns remained pending at 203 and intact
collect at 184.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `d98293ba` and cod `e9d99346` at packaged `-O2`. Both read
137 sources including 24 pcl through EOF, 2,300,121 and 2,300,103 bytes
respectively. Both stopped at preparation with status 1.

### Share a written arm separator

In `case x of { A -> a; B -> b } ;` the [first arm’s terminator](Syntax.cod#L143)
and the next prefix point to the same [18,19) span. With `;;` the prefix
points to [19,20). With `; x; B` the misplaced statement interrupts
the pair and B has no prefix. A separate 76-source seed client confirmed
these results through the original parser.

At [f4ddcab6](https://github.com/e-wrks/cod/tree/f4ddcab611d0181eadabdc3e9658a0d5988f7508)
both calls to [arm_separator](Parser.cod#L2474) use the document
grant. [Check the written placement](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/checking/Entries.cod#L583)
against the selected result’s binder and [receive the offset](checking/Links.cod#L218)
under the caller’s owner. Absence returns zero. For a written separator,
`take` advances first. A failed reservation keeps that advance and
prevents delivery. See CoD v0.13.1 [owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#owner-qualified-construction).

The [nested match](Parser.cod#L2446) can finish a Boolean function.
The next [pattern boundary](Parser.cod#L2483) uses a wildcard on
`prior.body`. [Check both terminal arms](checking/Sequence.cod#L578)
and [retain their returns](ValueEmission.cod#L818) even without a
binding. Dropping that fact reached an assertion during emission.
See [matching and control](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#matching-and-control).

A private 128-source observer kept [case_item](Parser.cod#L2744)
and both ends of [read_arm](Parser.cod#L2596). With a name, a token
and a free expression in between, 16,384 checks included renaming
the callee role, exchanging list and draft, and changing only the
misplacement test. Another 13,984 restored pattern names, signed
digits and parentheses, with and without integer annotation handling.
These kept a required arrow and a direct expression. Packaged
`-O0` and `-O2` covered both matching owner widths, moving storage
and each failed reservation. The full arm still stopped at 203 on
the receiver annotation. Intact collect stopped at 184.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `8945824c` and cod `40ffb307` at packaged `-O2`. They read
137 sources each including 24 pcl through EOF, 2,298,265 and
2,298,247 bytes respectively. Both stopped at preparation with status 1.

### Share completed function checks

The 128-source [bounded reader](#follow-the-grant-of-a-local-record)
with all of [primary](Parser.cod#L1230) reached 23,089,284 KiB resident
at [014701b0](https://github.com/e-wrks/cod/tree/014701b031eb79fc5971da908479a48eeac88b83)
when stopped. Four separate samples stopped at 24,000 fresh body
checks each. They included the conditional branch alone and then
added case, qualification or make separately. Each reached only
190–196 distinct bodies. About 8,800 checks were of `read_rune`.

At [9373931a](https://github.com/e-wrks/cod/tree/9373931a4e231103e75b7c18253bfc01ba0f614b),
siblings [within one demand](checking/Bodies.cod#L384) can share
[completed checks](checking/Bodies.cod#L1039). Keep the [selected
arguments](../design/Checking.md#receive-each-argument-under-its-formal)
and their grants on each call. For example, the two predicates of
`rune_end` affect scanning even though they have no runtime slots.
The [ordinary inputs](checking/Bodies.cod#L994) exclude them. See
CoD v0.13.1 [callable selection and storage](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#callable-selection-and-storage).

The conditional comparison completed with 6,561 fresh checks and
byte-identical LLVM output on both revisions. Adding make reached
25,405 checks before preparation stopped. Restoring all of primary
reached 30,108 checks and stopped with status 203 and no output.
The last run used 517,472 KiB without counters. These private runs
kept the declaration and statement cuts. Intact collect stopped at
184. Neither stop establishes execution of the full reader.

At packaged `-O0` and `-O2`, 6,912 conditional and parenthesis checks
covered movement and each failed reservation in matching narrow and
wide layouts. In [the projection caller](../workloads/projects/README.md#separate-a-projected-owner-from-a-delivery-label)
`use((cb -> ) -> arena)`, the inner name was empty at 11 with one
finding. The outer arrow [13,15) and label [16,21) survived. A
76-source seed client agreed. Another 256 checks reversed the calls
with different rune limits and spellings and scanned `a9`, `@9a` and
`++` in both orders.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `1160a139` and cod `bc549ea3` at packaged `-O2`. Both read
137 sources including 24 pcl through EOF, 2,294,646 and 2,294,628 bytes
respectively, then stopped at preparation with status 1.

### Follow the grant of a local record

At [098223da](https://github.com/e-wrks/cod/tree/098223dae8dd70780ac27e948fd7a4d6d58807d5),
`f(x) { {} ; y } ;` has a scoped statement [7,11) with a group [7,9)
and no value. In `f(x) { {} } ;` the expression statement keeps the
same group under its value’s literal. Its own group link stays empty.
The [scoped branch](Parser.cod#L3353) copies a required body link into
a nullable field. [Check the selected field](checking/Initialization.cod#L53)
for a stored link with the same owner and product, preserving readonly
access. See CoD v0.13.1 [adjacent opening braces](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#adjacent-opening-braces)
and [reference assignment](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#reference-assignment-and-swap).

In a transfer, [payload](Parser.cod#L3384) receives the current
statement before the draft. The first witness for its result owner is
that statement. Both a [received result](checking/Locals.cod#L182) and
a [forwarding return](checking/Sequence.cod#L761) can follow a local
record to the formal that granted its placement in this activation.
Keep the record’s own offset when [passing it](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L292).
The [array return](Parser.cod#L1239) uses the same rule with the
arguments record. In `f([a[i], b][j]) ;` the array [2,11) holds
`a[i]` and `b`. The postfix [11,14) holds only `j`.

A 76-source seed client confirmed both block cases and the array.
The [bounded reader](#keep-the-destination-on-its-statement) restored
the scoped branch and transfer payload, including a missing source.
It still omits braced returns, other statement kinds and most primary
arms. Five modules matched on rebuild. At packaged `-O0` and `-O2`,
25,392 statement and 10,784 array comparisons passed with matching
32 and 64 bit layouts, shared and separate source storage, moving
growth and each reservation refused in turn. Both direct and bound
array results left the enclosing `)` available after a missing `]`.
Intact collect still withheld output.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `d558fd39` and cod `d132e753` at packaged `-O2`. Both read
137 sources including 24 pcl through EOF, 2,288,792 and 2,288,774 bytes
respectively, then stopped at preparation with status 1.

### Keep the destination on its statement

At [d81cf095](https://github.com/e-wrks/cod/tree/d81cf095d5e159d03a303993046b53f80044d344),
the bounded reader enters [statement](Parser.cod#L3390) in
`f(x) { a[i] <- g(y); g(y) } ;`. Only the destination [7,11) has a
[split](Parser.cod#L1721) pointing to the statement [7,20). The marker
covers [12,14). The following call is an expression statement [21,25).
A 76-source seed client of the original reader confirmed all four
chains. Passing absence instead of the current statement lost the split.

The [host case](Parser.cod#L3346) uses the checked Edge domain to
[select the member](Formation.cod#L992) even beside another enum with
the same names. Keep the [ordered answers](checking/Scalars.cod#L967)
and [compare the saved subject](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L770) without rereading
the slot. Only the selected answer runs. This path covers direct arms
with implicit byte codes, the same enum result and a final wildcard.
Explicit codes and aliases without a known code remain pending. See
CoD v0.13.1 [expected enum members](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#expected-enum-members)
and [typed enum domains](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#typed-enum-domains).

The [current record](Parser.cod#L3351) supplies a present target to
the nullable formal. [Reentry](checking/Bodies.cod#L296) checks the
formal role, key, access and grant. Each invocation passes its own
controller and offset. The earlier entrance with an absent statement
cannot supply this call's target.

The [128-source comparison](#attach-a-callback-to-the-right-call)
kept statement classification and append, shortened `read_statement`
to the transfer path without scoped literals and used a Source
expression for its payload. A second cut checked each host before
reading the expression. The earlier declaration and primary cuts
remain. Restoring the scoped branch, payload call or intact collect
withheld output. The two comparisons passed 60,160 checks at packaged
`-O0` and `-O2` with matching 32 and 64 bit layouts, including moving
growth, each failed reservation, reversed arms and a failing helper
on reached and skipped paths. A competing enum passed another 20,016.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `858e801c` and cod `8b92f8e9` at packaged `-O2`. Both read
137 sources including 24 pcl through EOF, 2,288,210 and 2,288,192 bytes
respectively, then stopped at preparation with status 1.

### Attach a callback to the right call

At [e0bc7911](https://github.com/e-wrks/cod/tree/e0bc79118177fcf5c7c6ad5657bb5c82ca2971c5),
[attachments](Parser.cod#L692) keeps the parentheses [1,4) in each of
three calls. In `f(x) {} ;` the group extends the call to byte 7. In
`f(x) (a,b) => {{}} ;` the names belong to the header [5,10) and the
full scope ends at 18. Without the arrow, `f(x)(a,b) ;` has two calls
[1,4) and [4,9). An independent 76-source seed client of the original
reader confirmed all three. See CoD v0.13.1 [adjacent opening braces](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#adjacent-opening-braces)
and [effect installations in callbacks](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#effect-installations-in-here-callbacks).

A list element can reenter the seven-input expression reader. A
[callback name](Parser.cod#L1089) can also reach the six-input reader
that called it. Keep each call's own target. [Join the waiting scopes](checking/Bodies.cod#L428)
at the outermost active root, including earlier siblings. No scope on
the path may introduce a handler or installation. [Gather and distribute](checking/Bodies.cod#L518)
the installed record and rejection destination, requiring agreement
on each. A missing name at a comma returns before acquiring lookahead.
A written name can [save the pair](ValueEmission.cod#L899) across
[lexical storage release](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2071). A failure or rejection
delivers no name.

The [128-source comparison](#keep-the-two-argument-lists-distinct)
keeps both attachment paths and limits group bodies to empty by
putting an assertion at the statement call. It passed 44,480 checks
at packaged `-O0` and `-O2` across matching 32 and 64 bit layouts,
including moving growth and each failed reservation. Controls entered
at seven inputs, forced a binding through the expression rejection path,
returned the lookahead end or failed after reading a name. The earlier
declaration, primary and payload cuts remain. Restoring the statement
call or intact collect withheld output.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `7e38b9d8` and cod `11a9543f` at packaged `-O2`. Both read
137 sources including 24 pcl through EOF, 2,281,195 and 2,281,177 bytes
respectively, then stopped at preparation with status 1.

### Keep the two argument lists distinct

At [44c43d1b](https://github.com/e-wrks/cod/tree/44c43d1b819da9ee2ff85135ed3f7f38c079c03f),
[call_clause](Parser.cod#L485) and [type_arguments](grammar/types/Applications.cod#L115)
both use the square list reader. In `f(x) where [T[,W],,Z] ;`, the
inner rule reports “application argument” at [14,15), then the outer
one reports “generic argument” at [18,19). In
`f(x) where [T[U[V],W] -> outer,Z] ;`, only T receives the label.
Z remains the tail. The parentheses end at 4 and the call ends at 33.
An independent 76-source seed client of the original expression reader
confirmed both examples.

[Compare the supplied rules](checking/Bodies.cod#L184) at their written
positions along the active path. Check the two different element calls
to `type_argument` separately. Deeper applications can still return
through the existing recursive `type_arguments` call. Each invocation
keeps its own supplier. The [assignment](checking/Initialization.cod#L385)
to `args.clause` uses the checked N grant for the [new record](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L1246).
[Publish the offset](ValueEmission.cod#L462) only after the writes,
using the current backing. A repeated `where` rejects before publication.
See CoD v0.13.1 [call clauses](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#a-call-clause-or-an-indexed-read),
[direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement).

The [bounded observer](#keep-the-enclosing-round-list) now keeps
attachments through the clause. Its 128-source build passed 35,200
comparisons at packaged `-O0` and `-O2` with matching 32 and 64 bit
layouts, moving storage and each failed reservation. Controls exchanged
the links, reversed the writes, assigned through a pointer in an arm
or changed only the outer diagnostic. The shortened declaration path,
primary and payload remain. Restoring trailing callbacks or intact
collect withheld output.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `6d1f0aab` and cod `b4ee977a` at packaged `-O2`. Both read
137 sources including 24 pcl through EOF, 2,279,662 and 2,279,644 bytes
respectively, then stopped at preparation with status 1.

### Keep the enclosing round list

At [1dfe5fda](https://github.com/e-wrks/cod/tree/1dfe5fda243cb4bc3547a9cd3e3dc189dc86c032),
the two rules in [value_brackets](Parser.cod#L319) read the same local
`item`. The element passes the selected Edge to its expression. The
closing test uses it to decide whether a parenthesis belongs to an
outer call. In `f(x[y[界) ;`, both bracket lists register a missing
`]` at [9,10). The call consumes the parenthesis and ends at byte 10.
In `f(x[y[界]]) ;` it ends at 12 with no findings.

[Select the live slot](checking/Locals.cod#L112) by the supplying
activation and declaration. Preserve the enum domain at the
[ordinary argument](checking/Locals.cod#L265) and use the same
[slot position](GroupCalls.cod#L91) on receipt. The explicit discard
of [bracket_suffix](Parser.cod#L682) still runs the [selected call](checking/Sequence.cod#L228)
through [pair delivery](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3387), including append on success
and propagation of a failed reservation or rejection. See CoD v0.13.1
[direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [normal tails in a void context](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context).

The [earlier observer](#report-gaps-on-the-owning-suffix) now keeps
the full postfix dispatch. The 128-source build passed 27,976 comparisons
at packaged `-O0` and `-O2` across both matching layouts. They included
nested brackets and calls, moving growth and each failed reservation.
Controls changed the live edge after the element, selected another
local for the element alone or failed before append or after discard.
The shortened primary, payload and declaration path remain. Restoring
the clause or all attachments withheld output. Intact collect still
withheld output.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `f641a579` and cod `8422842b` at packaged `-O2`. Both read
137 sources including 24 pcl through EOF, 2,276,019 and 2,276,001 bytes
respectively, then stopped at preparation with status 1.

### Report gaps on the owning suffix

At [a1837a9f](https://github.com/e-wrks/cod/tree/a1837a9fbc26a4eb0bf663a57d8c8c3fc6f01804),
[postfix](Parser.cod#L769) allocates the argument list before entering
[call_suffix](Parser.cod#L720). The helper takes the live Reader and that
list. This makes the list available to cleanup on every exit, including
a failed span or step allocation. A failed list allocation never enters
the helper. A direct use of a fixed local in cleanup still needs its
acquired target available on the cleanup path. See CoD v0.13.1
[deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#deferred-registration-and-execution).

Under ModuleItem, `f(, - -> @x)` retains the identifier error at [9,11).
The inner argument registers the missing operand at [6,8), then the
suffix registers the earlier gap at [2,3). In `f(界, ,z) =>`, the header
takes over before rejection. No gaps are registered. The error covers
[7,8) and the cursor stays at 11. In `f(界, -> label) =>` the offending
arrow spans [7,9) and the cursor stays at 17.

[Check the local values](checking/Sequence.cod#L1372) after registration,
the list cursor in its arm and the ordinary [binary argument](checking/Sequence.cod#L165)
for the one-byte error. The parentheses and destination can have
[different parameters for the same owner](checking/Initialization.cod#L502).
Store the new span's offset on the selected list. See CoD v0.13.1
[binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement).

A 76-source seed client returned 95 at packaged `-O0` with both widths.
It ran the full expression reader on those three inputs, the semicolon
recovery in `f(, - -> ;)` and `x.y:Z:void ;`. The 128-source observer
instead prepared the expression under a shortened collect and declaration
path. It kept the terminal part of primary, shortened payload and omitted
the bracket suffix and attachments. At `-O0` and `-O2`, 39,968 comparisons
covered matching widths, separate and shared source storage, moving growth,
each failed reservation, nested calls and controls changing reporting
or the error extent. Restoring either omitted suffix path separately
withheld output, as did intact collect.

The [verified seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `95f1da55` and cod `5d0ec3b2` at packaged `-O2`. Each read
137 sources including 24 pcl through EOF, 2,275,487 and 2,275,469 bytes
respectively. Both stopped at preparation with status 1.

### Read the required capacity list

At [ceb48ce9](https://github.com/e-wrks/cod/tree/ceb48ce90ba34dac8b9fb8bcd97fae945ac9ca39),
[make_exception](Parser.cod#L1946) runs through [the cause](#return-the-selected-cause),
[fresh_region](Parser.cod#L1879) and [exception_fields](Parser.cod#L1936)
in the shortened primary. In `make exception E() in region ()`,
RequireFirst gives one missing argument at 30, one “exception capacity”
finding and options [29,31). In
`make exception E() in region (, a -> capacity, b -> capacity,)`,
the gap leaves the flag clear for a. The second written value at 47
gets the duplicate diagnostic. Three entries remain in order and
the options end at 62. The trailing comma adds no fourth argument.

[Check the trailing group](checking/Sequence.cod#L1401) with its
selected member. Reader.commas returns a Boolean. Discard it only
after the call runs, preserving the receiver and the supplied rule's
effects and departures. The free procedure prefix keeps its own
limit. Continue through [local values](checking/Sequence.cod#L1461)
in supplied bodies, including the arrow and label after the guards.
See CoD v0.13.1 [member selection and receiver access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#member-selection-and-receiver-access)
and [normal tails in a void context](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context).

The 128-source observer passed 55,008 comparisons at packaged
`-O0` and `-O2` across matching widths. They covered shared and
separate input, moving growth, each reservation failure, missing
inputs, labels and initializers, and two field markers. Controls
admitted an empty list or kept the flag clear while swapping the
keyword and region name. In [Revision](Revision.cod#L142) checking
also passed usable and public_bindings and reached the pointer
declaration after the bundle. This measures checking separately
from execution. The surrounding declaration path and primary
remain shortened, postfix is a stop and intact collect withheld
output. Runtime exception handling is separate.

With the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `bcb6c8ef` and cod `b6b7d8cb` read all 137
sources including 24 pcl through EOF, 2,275,067 and 2,275,049 bytes.
Both stopped at preparation with status 1.

### Return the selected cause

At [ce45ec2f](https://github.com/e-wrks/cod/tree/ce45ec2fc41d2a9a676b7687e3c9f65765762cc3),
[make_cause](Parser.cod#L1858) follows the [positional list](#report-linked-arguments-before-delivery).
In `make exception E() from -> label`, the arrow stays current.
The reader registers “exception cause” at [24,26), builds the missing
operand at [24,24) and returns a new clause. In
`make exception E() from - ;` the operand rule reports “operand” at
[26,27). The parser retains the ungrouped expression [24,26) and
returns the clause it already created. Both keep the parentheses
[16,18) and the keyword [19,23).

[Check a direct construction](checking/Sequence.cod#L1156) on its
return expression. [Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2717) selects that
expression in the reached arm. Only the terminal expression can
satisfy the existing terminal placement and lexical checks.
After checking the owner, assignment and return [read the same
fixed target](checking/Initialization.cod#L363) with the required
key and access. The pointer can later change independently of the
binding used for clause.value.past. See CoD v0.13.1
[scalar result reception](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#scalar-result-reception)
and [owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#owner-qualified-construction).

The 128-source observer passed 19,168 comparisons across packaged
`-O0` and `-O2`, both matching layouts, separate and shared input,
moving storage and each failed reservation. Controls reordered the
clause fields and changed the pointer to a second clause while
keeping the first end. Under ConstructorArgument, `from - ,` waits
until after the clause reserve to report the missing operand. The
observer still shortens other expression and declaration paths.
Fresh regions and field construction remain separate. Rebuilding
another clause directly from cause.value, full make_exception and
intact collect withheld output.

With the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `e304c113` and cod `a39bcb71` read all 137
sources including 24 pcl through EOF, 2,274,580 and 2,274,562 bytes.
Both stopped at preparation with status 1.

### Report linked arguments before delivery

At [6889dfbe](https://github.com/e-wrks/cod/tree/6889dfbef268f33c78e96315e6aa9ebb2ade16f3),
[constructor_inputs](Parser.cod#L2975) runs both registrations in
the [bounded reader](#report-an-unlinked-operand). In
`make exception E(, - -> ;)` the working issue keeps the identifier
rejection at [24,25). The inner report registers “operand” at [21,23).
The [outer report](Parser.cod#L589) walks the linked list and adds
“expression” at [17,18) as the newest entry. In `E(- -> ok)` the
argument was linked. Only the outer report records the operand and
the caller receives the original span including both parentheses.

The [required link](checking/Calls.cod#L779) supplies item.value
under the argument's document owner. The [matched arrow](checking/Scalars.cod#L1345)
and [returned diagnostic](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/checking/Entries.cod#L427) select their
own receiver methods in the visible rows. The diagnostic stays
writable in the session despite the fixed binding. See CoD v0.13.1
[binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement).

[Save the pair](ValueEmission.cod#L899) before the
[drain](ValueEmission.cod#L1297). A successful report resumes the
pending return or rejection. A failed reserve retains prior findings
and delivers neither. Each activation still has one registration.
Attached clauses and catchable failures during cleanup remain open.
See [deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#deferred-registration-and-execution).

The 128-source observer passed 128,784 comparisons across packaged
`-O0` and `-O2`, matching 32- and 64-bit layouts, separate and shared
input storage, moving growth and individual reservation failures.
Controls changed the arrow accessor, started at the tail, returned a
saved pair or forwarded it through a call. The surrounding parser still
shortens expression and declaration paths and omits cause, fresh and
field forms. Full make_exception and intact collect withheld output.

With the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `7c0bb93b` and cod `901df581` read all 137
sources including 24 pcl through EOF, 2,272,932 and 2,272,914 bytes.
Both stopped at preparation with status 1.

### Report an unlinked operand

At [2b68d8f3](https://github.com/e-wrks/cod/tree/2b68d8f385af93bd7c4af0b3eda1b273b8653c32),
the [positional list](#consume-the-opener-once) runs
[call_argument](Parser.cod#L563) with the actual element rule.
In `make exception E(- -> ;)`, the label rejection leaves an
identifier expectation at [22,23). The operand was never linked.
[Its deferred report](Parser.cod#L550) registers a separate finding
at [19,21), using the width saved on the arrow. A linked argument
skips this report. The comparison omits the outer registration in
constructor_inputs, which still has to report linked gaps.

[Registration](Entry.cod#L690) binds the visible names. The
[checker](checking/Sequence.cod#L1361) uses ordinary block checking
for the delayed statement. The selected accessor on r.token supplies
the width. The live linked slot controls whether
[diagnostic_scratch](../bundled/pcl/WorkingDiagnostics.cod#L18)
allocates. Its fixed local still returns a writable Diagnostic.
The next call relays that loan with the same P and offset through
growth. See CoD v0.13.1 [binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement)
and [deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#deferred-registration-and-execution).

[Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2009) admits one guarded report with
entry slots and calls that cannot transfer outward. The
[drain](ValueEmission.cod#L1292) disarms the registration and
saves and clears the pending departure marker. It restores the
marker only after successful reporting. A failed reservation keeps
earlier effects and bypasses the handler. Attached clauses and a
second registration remain outside this path. Allocation failure
here exercises no catchable deferred exception.

The 128-source observer gave 25,488 comparisons across packaged
`-O0` and `-O2`, matching 32- and 64-bit layouts, separate and shared
input storage, moving growth and each reservation failure. Controls
failed before registration, changed the saved width after registration
or kept linked false after appending. An attached finally, the full
outer report and intact collect withheld output.

With the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `81e29b77` and cod `3b609c8f` read all 137
sources including 24 pcl through EOF, 2,270,375 and 2,270,357 bytes.
Both stopped at preparation with status 1.

### Consume the opener once

At [9a86a0e8](https://github.com/e-wrks/cod/tree/9a86a0e8948e8b0163b9d104d80163f534883925),
[constructor_inputs](Parser.cod#L2975) checks the opener and saves
its first byte. [value_list](Parser.cod#L307) then evaluates
`r.take():void`. The [selected result](checking/Calls.cod#L1570)
keeps its ByteSpan contract. [Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3318) uses
the ordinary pair result, so the advance has to succeed before the
list begins. Only the caller ignores the delivered span. The
[free call](checking/Scalars.cod#L781) supplies the trailing element
as the first formal and keeps the outside test last. See CoD v0.13.1
[normal tails in a void context](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context)
and [argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#argument-binding-and-defaults).

The [bounded exception caller](#update-a-copy-of-the-exception-name)
now uses the actual value_list and boundary test. It still omits
cause, fresh and field forms. The comparison advances one token per
element and omits deferred gap reporting. In `(; )` and `(x,; )`
that element consumes the semicolon with ConstructorArgument as host.
Changing only the host to ModuleItem leaves the semicolon current
and records a missing close at its first byte. In `(x;` the decision
after the element distinguishes rejection from that same insertion.
A forced failure after advancing over the opener kept the advance
and bypassed list execution and the final records.

The 128-source observer gave 24,864 comparisons across packaged
`-O0` and `-O2`, both matching widths, shared and separate source
storage, moving growth and each failed reservation. The deferred
reports in incomplete_argument and constructor_inputs, full
make_exception and intact collect still withheld output.

With the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `43d56254` and cod `c62b6264` read all 137
sources including 24 pcl through EOF, 2,269,050 and 2,269,032 bytes.
Both stopped at preparation with status 1.

### Update a copy of the exception name

At [0702642f](https://github.com/e-wrks/cod/tree/0702642f32be88b888ae12dec107064f8a0777ee),
[primary](Parser.cod#L1349) selects [make_exception](Parser.cod#L1940)
for this input.

```cod
make exception E[T] ( # comment
 ) after
```

The label retains E at [15,16). The copy in target ends after the
bracket at byte 19. The positional call replaces inputs with [20,34),
including the parentheses and comment. The next word starts at 35.
A 76-source reference built by the verified seed at packaged `-O0`
observed those bounds using the original rules under during and item
with both link widths.

The [checker](checking/Scalars.cod#L1724) requires a writable copy
and a writable declared field for the component update. For the whole
pair it checks the nominal product. The [prepared component](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L700)
uses its declaration position. The [store](ValueEmission.cod#L868)
waits for the new value before preserving the other word and writing
the updated pair. See CoD v0.13.1 [payload transfer and place selection](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#payload-transfer-and-place-selection).

The [bounded caller](#link-unit-steps-in-the-result-owner) restored
the exception call. It omitted the cause, fresh region and field paths
in make_exception and used Reader.round with one advance per element
in place of constructor_inputs. At each packaged level (`-O0`, `-O2`),
four sets of 2,752 comparisons checked the three spans, saving target
instead of the name, omitting the target update and reversing the
ByteSpan fields. Another 1,296 checked missing closes. Rejection
bypassed the final records. Allocation failures retained earlier
effects with shared or separate input storage and both matching link
widths. Restoring make_exception in full and trying intact collect
both withheld output. The actual positional list remains open.

With the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `ef10d25a` and cod `3ac5c5c0` read all 137
sources including 24 pcl through EOF, 2,268,419 and 2,268,401 bytes.
Both stopped at preparation with status 1.

### Link unit steps in the result owner

At [809f6831](https://github.com/e-wrks/cod/tree/809f6831544546afb976cbc41b94deaedfc9d7bb),
the [bounded construction caller](#keep-the-unit-separate-from-the-parentheses)
uses the complete [quantity rule](grammar/types/Applications.cod#L24).
The ordinary type argument supplies PlainType and rejects a star at
the required close. Changing only the site argument to FormalType
distinguishes three spellings. In `T(m)` the conversion link is absent.
In `T(m*)` it points to a conversion with no steps. In
`T(m* <- cm <- mm)` the list records cm and then mm. This tests the
reader. Choosing the conversion to apply at a call remains separate.
See CoD v0.13.1 [units and nominal scalar domains](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#units-and-nominal-scalar-domains).

The [checked body](checking/Sequence.cod#L1569) retains the result
owner supplied by its caller. The [placement](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L369)
requires that grant and a placed result. The [function entry](ValueEmission.cod#L1339)
names the incoming controller once using the routine's own declaration
site. Each reached make reserves in that document. The present arm
keeps the offset selected by matching last. Its write to previous.next
uses the current backing. A failed conversion allocation leaves the
linked steps in place and delivers no Quantity. See CoD v0.13.1
[owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#owner-qualified-construction).

At each packaged level (`-O0`, `-O2`), 2,848 comparisons used PlainType
and 4,192 used FormalType. Three further sets of 4,192 per level moved
both links to the front of their records, selected last instead of
first in the conversion, or rebound last to the new step before writing
previous.next. Only the second changed the list reachable from the
conversion. Checks included UTF-8, missing units, comments, nested
arguments, matching 32- and 64-bit links, movement and failure at each
reservation. A separate attempt to clear last to null in that arm and
the intact collect caller both withheld output.

With the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `f4fc9955` and cod `e04a6cfc` read all 137
sources including 24 pcl through EOF, 2,265,154 and 2,265,136 bytes.
Both stopped at preparation with status 1.

### Keep the unit separate from the parentheses

At [7167adb9](https://github.com/e-wrks/cod/tree/7167adb9bfb43e9cf559f9e2c63d3d75c23ebff0),
[quantity](grammar/types/Applications.cod#L25) saves the span returned
by unit_name. It consumes the close before building Quantity in the
caller's document. In `make Link[T(界), W]`, the unit covers 界 alone.
[type_argument](grammar/types/Applications.cod#L96) passes the span
of both parentheses and their contents to type_operand. The Expression
ends just after the close even with trivia between 界 and the close.

The [store](checking/Initialization.cod#L79) and
[argument](checking/Scalars.cod#L486) check the selected product.
For a plain pair of word fields the [copy](ValueEmission.cod#L475)
uses both declaration positions. The [projected argument](Values.cod)
reads both words when that argument runs. Neither use retains an
address into the document. The [placement](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/checking/Entries.cod#L599)
and nullable conversion slot follow the same result owner. See CoD
v0.13.1 [bits payloads](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#bits-payloads)
and [owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#owner-qualified-construction).

The [bounded caller](#resume-the-outer-type-argument-list) restored
the quantity branch with only the FormalType conditional removed.
At each packaged level (`-O0`, `-O2`), 3,024 comparisons covered
matching 32- and 64-bit links, shared and separate source storage,
movement and allocation failures. `T()` reported a missing unit and
saved an empty span at the close. `T(kg *)` rejected at the star
before building Quantity. Three more sets of 3,024 per level reversed
the ByteSpan declarations, exchanged the stored spans in the layout
or passed unit_name instead of parentheses. Only the last change moved
the expression end to the unit end. Restoring the conversion arm and
trying intact collect each withheld output.

With the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `38040413` and cod `4e7e5a62` read all 137
sources including 24 pcl through EOF, 2,263,385 and 2,263,367 bytes.
Both stopped at preparation with status 1.

### Resume the outer type argument list

At [47590d24](https://github.com/e-wrks/cod/tree/47590d24dafc87fcd694e32fd7e7b2b4a2531751),
[the applied branch](grammar/types/Applications.cod#L101) of type_argument
can call type_arguments again. In `make Link[U[V], W]`, the inner
invocation produces the span of `[V]`. Its caller passes the original
head U, that span and the first inner link to [type_operand](grammar/types/Applications.cod#L56).
The new Expression retains the label U and the list containing V.
W follows U in the outer list.

The [recursive call check](checking/Bodies.cod#L330) compares the
selected product and the [ordered Reader roles](checking/Bodies.cod#L231)
within the same interpretation. The [active function](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L1348)
must deliver the immediate result. Each call retains its own arguments
and supplied bodies. The [field read](checking/Scalars.cod#L485)
starts at the local inner record. Its [owner](checking/Locals.cod#L177)
is the input that authorized construction. That controller accompanies
the copied offset through the call and anchors the result even when
the link is absent. See CoD v0.13.1 [owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#owner-qualified-construction)
and [bits payloads](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#bits-payloads).

The [bounded construction caller](#construct-an-argument-at-the-call)
omitted only the quantity branch within type_argument. At each packaged
level (`-O0`, `-O2`), 5,016 comparisons checked nested lists, modes,
gaps, comments, UTF-8, following positional arguments, moves and
allocation failures at both matching widths. Replacing inner.first
with inner.last and exchanging head and extent each passed 5,016
comparisons against their respective changed lists or spans. Another
6,328 selected InParentheses. On `make Link[U[V)` both missing
brackets produced diagnostics at the same parenthesis, which stayed
current. The observer withheld output on restoring quantity and
on intact collect. Passing a projected link from a formal directly
as the result owner also remains open, as does forwarding a freshly
constructed Argument through a free helper before append.

Using the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `d29b77f9` and cod `925aae89` read all 137
sources including 24 pcl through EOF, 2,259,128 and 2,259,110 bytes.
Both stopped at preparation with status 1.

### Construct an argument at the call

In [b1f41881](https://github.com/e-wrks/cod/tree/b1f418815295068721f0f82061bb5ae64d03460c),
[type_argument](grammar/types/Applications.cod#L88) can save the
mode in N before reading the name. A [pointer assignment](checking/Links.cod#L375)
and a [field write](checking/Initialization.cod#L191) check the same
placed result against the destination owner. The pointer changes
only on successful delivery. The new Argument reads that slot when
evaluating its mode field.

A make inside a call uses the [ordinary product walk](Entry.cod#L115).
The [positional check](checking/Sequence.cod#L100) records the selected
grant and ordered initializers at that operand. The [argument](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3069)
uses the existing [reservation and stores](ValueEmission.cod#L498).
Only then does [append](Grouping.cod#L23) receive the controller
and new offset. For `make Link[T,ref U]`, a failed reservation for
the second Argument leaves the saved mode and Name for U allocated.
The list still starts and ends at T, whose next link remains absent.
This follows CoD v0.13.1 [owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#owner-qualified-construction)
and [relocation and publication](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#relocation-and-publication).

The [bounded caller](#keep-type-arguments-across-the-closing-bracket)
restored type_argument except its quantity and applied branches.
At each of packaged `-O0` and `-O2`, 6,368 comparisons checked the
two matching link widths, separate or shared source and document
storage, moves and each failed reservation. They included ptr, val
and ref, comments, UTF-8 names, missing elements and subsequent
positional arguments. The same count passed for each of three changes
made separately. Reordering writes preserved the list, exchanging
the declarations of mode and next moved their offsets, and writing
null for mode left its saved span unlinked. Another 3,056 per level
placed the Name producer inside the value initializer with no modes.
Failure there left a reserved but unlinked Argument. The observer
withheld output with the two remaining branches restored and on the
intact collect input.

With the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `5f75d454` and cod `f800faef` read all 137
sources including 24 pcl through EOF, 2,256,642 and 2,256,624 bytes.
Both stopped at preparation with status 1.

### Keep type arguments across the closing bracket

At [e23f6669](https://github.com/e-wrks/cod/tree/e23f6669b7f986fba698bb23e7582e1554c3cc7f)
[construction](Parser.cod#L941) takes a copy of the first type
argument link, clears the builder and can append positional arguments
to a separate list. The [link read](checking/Links.cod#L18) still
starts at args. Its [owner](checking/Locals.cod#L189) follows the
record’s anchor in the current activation, including at [assignment](checking/Links.cod#L331).

The [two rules](grammar/types/Applications.cod#L114) supplied to
squares use the same Reader and immutable ArgumentSite. The
[close test](grammar/reader/Reader.cod#L165) after a comma can
invoke outside from inside another full group. [Checking](checking/Bodies.cod#L607)
follows each site with the current installation. The [environment](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2937)
carries the enum value and the pointer for the [selected niladic
formal](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/GroupCalls.cod#L149) at separate positions. The [callee](ValueEmission.cod#L1114)
uses that pointer for the reached invocation. A closing bracket
skips outside in both tests. Under InParentheses, a right parenthesis
instead stays current. [missing_site](grammar/reader/Reader.cod#L79)
returns an empty span at the [starting offset](checking/Scalars.cod#L1514).
Its diagnostic uses the token’s byte length via the [component
accessor](checking/Scalars.cod#L1181).

See CoD v0.13.1 [direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access),
[member selection](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#member-selection-and-receiver-access)
and [place selection](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#payload-transfer-and-place-selection).

The [private caller](#use-the-lexical-reader-for-a-positional-label)
restored construction and type_arguments. After the actual gap guard,
type_argument read a name and appended a Name leaf with append_value.
At each of packaged `-O0` and `-O2`, 3,056 comparisons used the
original site and 3,952 selected InParentheses at the construction
call. Another 3,456 used `@界` as the enclosing boundary and checked
all four bytes. A further 424 put a failing assertion in a helper
called by the observer. A trailing comma before the close skipped
the failure and a comma before a second name reached it. The runs
compared both matching widths, moving storage, failed reservations,
both lists, diagnostics and the remaining token. An assertion
followed by a return directly in the supplied Boolean body still
withheld output. The full argument make, applications and quantities
remain open. The intact collect caller also withheld output.

With the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `6a6a05b0` and cod `d54da040` read all 137
sources including 24 pcl through EOF, 2,253,440 and 2,253,422 bytes.
Both stopped at preparation with status 1.

### Use the lexical Reader for a positional label

At [dd0e9d75](https://github.com/e-wrks/cod/tree/dd0e9d758714d6a28aaf87fb1e34702ada5a6a42)
the [element](Parser.cod#L956) uses the Reader received by
construction. When [supplied](Parser.cod#L532) sees an arrow, it
saves that span and lends the same Reader to argument_label. In
`make Link (x -> , y)` the comma is still current when the parser
appends x with an empty label at the comma and registers a finding.
The list then consumes the comma. In `make region (x -> , y)`
the first arrow commits to options and a missing name rejects
before that append.

The [supplying expression](checking/Entries.cod#L251) keeps the
receipt visible [inside the group](checking/Sequence.cod#L1276).
The [trailing position](GroupCalls.cod#L109) lets a nested group
share the earlier positions when it has no use for that view.
[Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L3013) checks the producer and passes
the live record pointer. Each [invocation](Values.cod#L181)
identifies it by its declaration. The [call in the initializer](checking/Scalars.cod#L498)
relays the view formal with its existing roles and access. This
keeps the lexical receipt separate from the installed Context.
See CoD v0.13.1 [direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [reception under a view binder](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#reception-under-a-view-binder).

The [bounded caller](#append-a-value-or-gap-inside-round) restored
the entire element. After round, private result tags exposed
option_list and ordinary, with an assertion against setting both.
The full enclosing parser remains open. At each of packaged `-O0` and `-O2`, 4,256 comparisons
covered the two matching layouts, nested labels, comments before
a delimiter, gaps, rejection and every allocation failure. They
checked both owners, the token at release and delivery. Another
736 used a single r.advance() as the element. The intact
caller withheld output.

A second run restored [construction](Parser.cod#L925) except for
an assertion in the type_arguments arm. In the same bounded caller
2,368 comparisons per level used the actual result and checked the
[option list](Parser.cod#L980). After the close, a root initializer
gets a fresh list in the same builder. Its first append leaves the
last option's next link empty. The options keep the parentheses'
bounds even with trivia before the brace. Empty parentheses before
`{}`, `{} := x` and `{{}}` distinguished options, reception and scope
lookahead. A positional argument on a type named region left the
following brace alone.

With the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `0552cbb8` and cod `8b76956e` read all 137
sources including 24 pcl through EOF, 2,251,039 and 2,251,021 bytes.
Both stopped at preparation with status 1.

### Append a value or gap inside round

At [b8c20980](https://github.com/e-wrks/cod/tree/b8c20980eeab9fdb1836e8b4a06ebb106b216317)
the [positional element](Parser.cod#L956) receives its own Expression
from [constructor_value](Parser.cod#L910). In `make Link (,x)` the gap
registers a diagnostic, appends a missing argument and returns to
round with the comma still current. The next invocation appends x.
A failed document reservation can leave the diagnostic in place.
A rejection inside a nested make skips the unfinished outer append.

The [element's names](Entry.cod#L79) retain the enclosing scope's
effective receiver rows. The [receiver](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/checking/Entries.cod#L419)
uses the checked Arguments product key. Its [input](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2994)
comes from the supplier's record position and retains the controller
and offset across growth. The new Expression belongs to the current
invocation. Matching link widths allow the [document role](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/GroupCalls.cod#L409)
alongside the session role. Width alone cannot establish a grant.
The earlier received-view route already checks which inputs are
used. Requiring equal widths again on unused document inputs broke
the crossed-width declarations comparison at `e2a45328`.

The return to primary now crosses [round and commas](checking/Bodies.cod#L184).
Member and free calls in one [invocation](checking/Bodies.cod#L554)
share its checking path. This keeps the existing free ancestor
available without admitting recursive member selection. See CoD
v0.13.1 [direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [member selection](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#member-selection-and-receiver-access).

The [private observer](#keep-the-first-written-elements-decision)
restored constructor_value, report_operand and the missing branch.
For written values it set ordinary and called `args.append_value(value)`.
The actual label and option paths remain open. At each of packaged
`-O0` and `-O2`, 2,608 comparisons covered both matching layouts,
separate or shared input bytes, moves and each reservation failure.
They included repeated gaps, `make Link (make Box (x), y)` and
a prefix before a nested make with an inner rejection. They compared
the whole document and session, the released token and status.
The earlier lists and crossed-width controls passed. The intact
caller withheld output.

With the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `41325811` and cod `ae21e1d4` read all 137
sources including 24 pcl through EOF, 2,247,039 and 2,247,021 bytes.
Both stopped at preparation with status 1.

### Keep the first written element’s decision

At [56c2e37f](https://github.com/e-wrks/cod/tree/56c2e37fdfb28f28feb7ef3af80fec0cd5150bfd)
the supplied element in [construction](Parser.cod#L953) reads
`region_head` and `ordinary` each time it chooses a site. After the
first ordinary value, even a type named region takes the ordinary
path. A leading gap leaves the decision open. A copy of the flags
at supply would lose both the first write and the caller's final read.

[Checking](checking/Locals.cod#L108) uses the declaration span in the
supplying activation's visible slots. [Preparation](GroupCalls.cod#L91)
assigns a position only to a used Boolean local. A [shared record](GroupCalls.cod#L193)
must contain each needed slot at the same position. The [environment](ValueEmission.cod#L67)
carries a pointer to the supplier's private word for the duration of
the synchronous call. [Unpacking](Values.cod#L149) keeps a local
declared inside the element private to that invocation. Fixed values
and controller/offset loans retain their existing paths. See CoD
v0.13.1 [direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).
Other mutable captures remain open.

The [round observer](#pass-an-element-through-reader-methods) kept
the actual site test and shortened the element to skip gaps, test
the word `label` in place of parsing an option, update the flags
and advance. After round it asserted that both flags could not be
set together and exposed their values as distinct expression kinds.
With a region head, `(, label)` and `(label, x)` chose options,
`(x, label)` stayed ordinary and `(,)` set neither flag. With Link,
`label` was ordinary. These tags are private observations. Parsing
the real values and attaching them remains open.

At each of packaged `-O0` and `-O2`, 2,432 comparisons covered both
matching layouts, moving growth, each reservation failure, separate
or shared source bytes, trailing trivia and a missing close. The
earlier delimiter, nested and list checks also passed. The intact
caller withheld output. With the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `a830cbf2` and cod `8273a0e2` read all 137
sources including 24 pcl through EOF, 2,244,220 and 2,244,202 bytes.
Both stopped at preparation with status 1.

### Pass an element through Reader methods

At [b7545108](https://github.com/e-wrks/cod/tree/b75451085de15b7fd1045c61ac293741c8d5dd80),
[round](grammar/reader/Reader.cod#L184) saves the opening position from
the first expect and the end from the second. In `make Link (界, ) after`
the token has reached `after` by the time the extent returns. Each
[projection](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L613) selects its field from the one successful
answer. In `(x unseen)` the closing check rejects at `unseen` and
delivers no extent.

[Trailing groups](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/checking/Entries.cod#L658) and explicit callback
arguments use the same supplied input after the receiver. The two
[commas methods](grammar/reader/Reader.cod#L142) pass on the element,
supply the Boolean close test and supply the refresh. Each [invocation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L1745)
uses its own supplier's names, including those of a member body.
The [supply record](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2886) follows the visible fixed record
chain. The counted close text can cross these calls because [its
source](GroupCalls.cod#L84-L98) traces back through the actual inputs
to an image literal. Readonly access alone would permit a moving
backing. See CoD v0.13.1 [immutable text](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/String.md#immutable-text)
and [effect installations in here callbacks](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#effect-installations-in-here-callbacks).

The private 128-unit observer kept the [earlier bounds](#return-to-the-outer-initializer-list)
and restored the positional choice in [construction](Parser.cod#L955).
The shortened element advanced one token or rejected `bad` expecting
an item. A separate result exposed the opening position. At each of
packaged `-O0` and `-O2`, 2,472 comparisons checked empty lists, trivia,
successive elements, trailing commas, both rejections and each failed
reservation. They compared both backings, status, restored cuts and
token at release with moving storage, shared or separate input bytes
and matching 32- or 64-bit links. Another 3,264 nested and 1,520 earlier
list comparisons passed per level. The actual option decisions and
mutable captures remain open. The intact caller still withheld output.

With the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `6b528c01` and cod `37ecf02d` each read 137
sources including 24 pcl through EOF, 2,239,225 and 2,239,207 bytes.
Both stopped at preparation with status 1.

### Return to the outer initializer list

At [32bae4a1](https://github.com/e-wrks/cod/tree/32bae4a143955a1428739d23abcfd33e2aacb61d)
an element of `make Link {a, - make Box {x}, c}` can call
[primary](Parser.cod#L1224) again before the outer call has returned.
[initial_atom](Parser.cod#L1659) returns a simple primary directly.
With the prefix, [operand](Parser.cod#L1430) first gets the primary
for the step, then attaches it. In `- make T {a,;}` the step stays
linked with no operand. The rejection skips the outer attachment
as well. A reservation failure before rejection still fails the call.

[Bodies](checking/Bodies.cod#L287) matches the active method body,
its formal roles and access, and the required result's nominal key,
role and access. It records the intervening scopes, including the
supplied element. After the remaining calls have been checked, a
single visit to those scopes passes on the required installation
and rejection destination. This lets a later sibling supply evidence
without checking the statements twice. At that revision Boolean and void
recursion were limited to self calls. The [first field](#resume-field-writes-after-a-nested-construction)
now needs an earlier void invocation.

[Values](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L1280) finds the private function on the active
preparation path. Each call still prepares its own ordered inputs and
enters with fresh locals. The nullable result path also passes the
installed input. If preparation of the ancestor fails, its descendants
cannot stay in the completed list. This covers one recursive target
per segment, matching layouts and ordinary calls without an intervening
installer. Member recursion and overlapping cycles remain open.
See CoD v0.13.1 [argument binding](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#argument-binding-and-defaults)
and [effect installations in here callbacks](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#effect-installations-in-here-callbacks).

The private 128-unit observer used the [previous bounds](#append-initializer-elements-through-the-supplied-rule)
with module_statement entering primary after new_draft. It restored
the make branch ahead of the terminal forms and substituted a leaf
for make_exception. At each of packaged `-O0` and `-O2`, 3,264
comparisons checked both routes, up to four nested constructions,
subsequent siblings, rejection before and after a completed inner
value, moving growth and every failed reservation. They compared
both backings, the token at release and the returned status with
matching 32- or 64-bit links and source bytes shared with the
document or separate. Another 1,520 earlier list comparisons passed
per level. The intact caller still withheld output.

With the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `bcffe7e3` and cod `2f88c789` read 137
sources each including 24 pcl through EOF, 2,235,932 and 2,235,914
bytes. Both stopped at preparation with status 1.

### Append initializer elements through the supplied rule

At [92ebb374](https://github.com/e-wrks/cod/tree/92ebb3747ff5fcec82c0eeb8d972b54cc0aacff4),
[init_inputs](Parser.cod#L872) supplies its actual element rule to
[comma_list](Parser.cod#L157). In `make Link {a,, b,}` the middle
gap records an expected initializer in the parser session and adds
a zero-length MissingArgument at the comma in the document. The
trailing comma adds nothing. A failed document reservation can
leave the diagnostic registered and only the earlier arguments linked.

[GroupCalls](GroupCalls.cod) selects the Reader slot from the lexical
supplier. [Values](Values.cod) unpacks that live record before using
its components. Each loan keeps its controller and offset. The
ordinary expression result uses the selected draft input. The gap
uses the explicit placement from args. [Bodies](checking/Bodies.cod)
joins the invoked rule's demand for an installed input and its
departure destination with the caller's. [ValueEmission](ValueEmission.cod)
lets intervening full scopes drain and pass the departure on. Only
the invocation under the selected installer owns the marker for
rejection. A failed diagnostic allocation leaves that marker clear.
See CoD v0.13.1 [effect installations in here callbacks](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#effect-installations-in-here-callbacks)
and [bottom-returning here symbols](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#bottom-returning-here-symbols).

A private 128-unit observer retained the earlier
[shortened declarations and collect](#pass-the-installed-input-to-list-helpers).
After new_draft the test caller takes the keyword and enters
[construction](Parser.cod#L923) directly. It restores all of
init_inputs and the three expression overloads. The test keeps the
terminal part of primary. Type arguments, nonempty positional inputs,
postfix and the last brace path of payload remain outside this run.
Separate comparisons shortened the six- or eight-input expression
or rejected a selected word. With the terminal rule, `make Link {x,;}`
records the expected expression at the semicolon, skips attachment
and returns through delivered with ConsumedFailure. Both this path
and allocation failure restore cuts before releasing token storage.

At each of packaged `-O0` and `-O2`, 4,128 comparisons covered the
lists and rejection, plus 3,480 [close tests](#run-the-list-close-tests).
They included both matching link widths, separate or shared source
and document storage, moving growth and failing each reservation in
turn. The intact caller withheld output. Nested construction through
primary remains open. With the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `7b394d66` and cod `46dd3c94` each read 137
sources including 24 pcl to EOF, 2,229,319 and 2,229,301 bytes.
Both stopped at preparation with status 1.

### Run the list close tests

At [587e8c95](https://github.com/e-wrks/cod/tree/587e8c953a659b056caf0cf96652c03b76eb0199),
[comma_list](Parser.cod#L157) runs both
[separated overloads](../bundled/pcl/Parsing.cod#L370) on the
installed parser input. The first test can skip the whole list.
Inside the loop a comma advances the cursor, then look refreshes
the token before the next test. With `x, # comment` followed by
a newline and `}`, the caller gets the closing token back.

[GroupCalls](GroupCalls.cod) uses the positions in the original
supplier. One rule takes the fixed Rune input of the first overload.
Another takes the source, run and token loans of comma_list.
[Values](Values.cod) unpacks the used inputs on each full body
entry. A loan keeps its controller and offset across movement.
[ValueEmission](ValueEmission.cod) holds a normal Boolean answer
through cleanup. Failure cannot publish it. A reached rejection
still goes to its selected handler. Discarding the Boolean overload's
answer preserves the effects. See CoD v0.13.1
[effect installations in here callbacks](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#effect-installations-in-here-callbacks)
and [scalar result reception](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#scalar-result-reception).

The private 128-unit observer used the earlier
[shortened declarations and collect](#pass-the-installed-input-to-list-helpers).
A helper supplied advance as the element. RequireFirst on `}`
consumed it. AllowEmpty left it alone. An asserting observer helper
failed at entry only with AllowEmpty. With RequireFirst on `a, }`
it failed after the refresh, leaving the token at the close.
Separate checks supplied an empty or failing element, changed the
delimiter to `界` and matched it to the separator to force the real
diagnostic. Both matching owner widths, shared or separate input
storage, moving growth and each failed reservation passed 3,480
comparisons per level at packaged `-O0` and `-O2`, plus 5,664 earlier
helper and initializer cases at each level.

A direct assertion followed by a return in the supplied group still
stops at the checked prefix. Mutable captures and the initializer's
borrowed Reader with nested product arguments remain pending.
With the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `38c4b2e8` and cod `95d595a4` each read 137
sources including 24 pcl to EOF, 2,226,399 and 2,226,381 bytes.
Both stopped at preparation with status 1.

### Check the supplied list rules

At [9b1df198](https://github.com/e-wrks/cod/tree/9b1df1987562d6357c3caee4055160ec1d758615),
[init_inputs](Parser.cod#L872) supplies an element to
[comma_list](Parser.cod#L157), which supplies a lookahead refresh.
The first [separated](../bundled/pcl/Parsing.cod#L370) adds a close
test and calls the Boolean overload. Discarding its answer keeps
the selected call. RequireFirst skips the initial test. After a
separator, the next test sees the cursor after look. Joining these
sites would lose the short circuit or reuse a stale answer.

[Sequence](checking/Sequence.cod) checks positional inputs in order.
[Scalars](checking/Scalars.cod) links a Boolean invocation to its
operand and statement. The two uses select the same formal and
supplier but each has its own full scope. Each list_step invokes a
different forwarded rule. [Entry](Entry.cod) retains the lexical
parameters' receiver methods while collecting fresh uses in the group.
This lets the element call r.at and args.append_value. A missing
value uses explicit placement in N. The other branch passes the
readonly result of expression under draft's role. Both must agree
with the Arguments owner. See CoD v0.13.1
[effect installations in here callbacks](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#effect-installations-in-here-callbacks)
and [normal tails in a void context](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context).

A private 128-unit observer retained the earlier
[initializer bounds](#read-later-and-missing-initializer-values)
and restored init_inputs in full. Both overload orders gave 82.
Changing || to && gave 107, negating the later test 109, replacing
the first or second use with true 105 or 170. These are checks of
selected operations. Preparing the list still stopped at 203
without IR. In particular an ordinary nested product needs its
selected controller beside the returned offset. With the list cut
restored, the earlier initializer and list helper executions passed
5,664 comparisons each at packaged `-O0` and `-O2`.

Keep the enum variable first on the ordinary local argument path.
The observer checked its exact binder. Routing every named enum
through a computed argument at `3c6fce04` also lost the evidence
[Filename](Filename.cod) and [FileResponse](FileResponse.cod)
use to identify the same demand in load. The shortened protected
read then failed to save. Restoring the local path preserves both
uses. With the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `e9e05104` and cod `381c4160` read 137
sources each including 24 pcl to EOF, 2,222,038 and 2,222,020 bytes.
Both stopped at preparation with status 1.

### Pass the installed input to list helpers

At [f8664c9d](https://github.com/e-wrks/cod/tree/f8664c9d49190584cc50f626617e702e3e840771),
[past_if](../bundled/pcl/Parsing.cod#L338) reads a Rune at the
current cursor and returns the next byte offset only on a match.
The helper leaves the cursor alone. Both the source and its size
come from the active Context. [Scalars](checking/Scalars.cod) checks
size on the existing receiver read and keeps the array's index type.
[Sequence](checking/Sequence.cod) uses checked operands for Rune and
UInt8 arguments, including the expected byte of finish_error.

A caller can need the record even when it reads no fields itself.
[Effects](checking/Effects.cod) resolves the cap and member on the
invocation path. After linking the calls, [Bodies](checking/Bodies.cod#L370)
collects the installing scope required by direct reads, free calls
and methods. A supplied body contributes its demand after its own
check. The demand stops at the installer. In this path delivered
handles rejection and passes the outer Context through to the group
whose lexical supplier is collect. [Values](Values.cod) checks the
provider at preparation even on a relay with no direct loans.
Two different required providers in one activation remain pending.
See CoD v0.13.1 [effect installations in here callbacks](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#effect-installations-in-here-callbacks),
[bottom-returning here symbols](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#bottom-returning-here-symbols)
and [bounded input](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#bounded-input).

The private 128-unit observer exposed the two helpers in its input
and called each from a shortened declarations under the forwarded
reader. It returned absence after during. An explicit move_cursor
made the result observable. The markers `}`, `界` and `🚀` moved by
one, three and four bytes respectively. Mismatch, end, malformed
and truncated input kept the offset. The token still held the span
from look. Another ordinary procedure relayed the brace check.

[list_failure](../bundled/pcl/Parsing.cod#L349) copied "expected 界"
into the session owner. Failure at either reserve left the original
diagnostic and bypassed reject. Successful publication reached the
handler and restored cuts before token release. Using the token's
past instead of offset() and 247 instead of zero changed the saved
position and expected byte. Each of packaged `-O0` and `-O2` passed
4,032 comparisons across both matching layouts, shared or separate
input storage, moving allocations and failures. The complete
[comma list](Parser.cod#L157) still needs both callbacks and the
Boolean close test.

With the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `9db2cb9e` and cod `e3e1e0db` read 137
sources each including 24 pcl to EOF, 2,216,875 and 2,216,857 bytes.
Both stopped at preparation with status 1.

### Read later and missing initializer values

At [29f04d62](https://github.com/e-wrks/cod/tree/29f04d62a0fdf559a30ff0efaa5739ee618f9c00),
[initializer_source](Parser.cod#L820) sends later writes and missing
values through [payload](Parser.cod#L2048). In `make Link { a=; b=c }`
the first value is a zero-width MissingInitializer at the semicolon.
The enclosing loop still consumes that semicolon and attaches b.

The optional Statement is absent here. Its owner still comes from
the document grant. [Links](checking/Links.cod) checks the target,
access and owner before copying the parameter into an independent
local slot. Clearing the local leaves the parameter alone.
[Sequence](checking/Sequence.cod) checks a returned name at its use
and follows the chosen role through the expression call even when
its first witness is a null link. [Values](Values.cod) reads the
current offset at the argument. See CoD v0.13.1 [binding, access and
placement](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#binding-access-and-placement)
and [relocation and publication](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#relocation-and-publication).

The private 128-unit observer restored the whole initializer_source
in [the first-write comparison](#group-the-first-initializer).
It stopped payload before the braced return path. The terminal
primary, postfix and comma list limits remain. With and without a
semicolon after a complete first write, the second value reached
the same field. Omitting a value before a semicolon or closing brace
registered "initializer". Changing the supplied statement kind to
ReferenceAssignment selected MissingSource and "assignment source".
A DirectItem variant cleared the already empty local. This caller
does not exercise a nonempty provisional statement.

The label, ExpectedItem, snapshot and history entry were allocated
in the session. Only the completed registration advanced the count
from 76 to 77 and linked the old history. Failing the next document
reservation preserved that update without attaching an Argument.
Packaged `-O0` and `-O2` each passed 3,968 comparisons and 10,576
first-write replays with both matching layouts, shared or separate
input storage, movement and each failed reservation. With the
[verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `c80aa3dd` and cod `137c4dc0` read 137
sources each including 24 pcl to EOF, 2,214,263 and 2,214,245 bytes.
Both stopped at preparation with status 1.

### Group the first initializer

At [35945894](https://github.com/e-wrks/cod/tree/3594589414fdfe17f628786ec262c189b243ac38),
[initializer_source](Parser.cod#L820) can return the atom in
`make Link { field <- x }` immediately. A comma after x keeps the
expression open. [prepend_write](Grouping.cod#L76) makes the field
name the first operand and the arrow the first Binary step.
With `field <- x + y,` this step holds x and points to the old step
holding y. With `field <- -x,` it has no operand and points to Negative
holding x. Either way the tail stays on the original step.

[Sequence](checking/Sequence.cod) checks the ordinary arguments of
initial_atom before [Links](checking/Links.cod) receives its nullable
result. A required answer from primary must agree with the target,
access and owner role. Each match reads the slot anew and binds atom
only in its own arm. The wildcard test on chain.last reads the current
field without a binding. [Values](Values.cod) keeps the activation for
the nullable call so rejection in primary bypasses delivery. The base
of chain.result.past supplies the controller and the result offset.
Returning chain.result uses the same owner check as a link write.
See CoD v0.13.1 [matching and control](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#matching-and-control),
[scalar result reception](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#scalar-result-reception)
and [relocation and publication](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#relocation-and-publication).

The private 128-unit observer extended [the initializer comparison](#append-the-first-initializer-and-later-writes).
After taking make it entered construction directly. It kept primary
from the terminal classification onward with the original token bounds,
and used operand, suffixes and continuation. Assertions bounded postfix
and the other payload route. The comma list still stopped at AllowEmpty.
Failures after linking the new head but before allocating the field-name
leaf kept the old value, result start and edge. Exchanging field and
marker moved both ranges. Removing the comma condition returned the
atom early. A closing parenthesis or bracket where primary expected an
expression reached the installed rejection after diagnostic preparation.

Packaged `-O0` and `-O2` each passed 26,256 checks across both equal
layouts, shared and separate source storage, moves, reservation failures,
token position and cut restoration. With the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `bf14e52e` and cod `26df0627` read all 137
sources including 24 pcl to EOF, 2,211,405 and 2,211,387 bytes.
Both stopped at preparation with status 1.

### Append the first initializer and later writes

At [b39a7b99](https://github.com/e-wrks/cod/tree/b39a7b990098e6750bc5219bdeaf0688898ef624),
[initializer](Parser.cod#L855) reserves an Argument, then saves its
name and marker in the document. Each save can move the Argument.
[Initialization](checking/Initialization.cod) checks the selected
result and owner at the link write. [ValueEmission](ValueEmission.cod)
reads the target base after evaluating the source. If the second
save fails, the first link is present on the new Argument but the
list still ends at the previous item. A successful append updates
that item's next link before replacing last.

[Entries](checking/Entries.cod) prepares an ordinary method activation
for both append and [Reader.accept](grammar/reader/Reader.cod).
The comma test uses the Boolean answer. At the semicolon the caller
discards that answer after the call succeeds. An advance and a
subsequent failure still take effect. Accessors and primitive builder
operations keep their separate paths. See CoD v0.13.1 [member selection](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#member-selection-and-receiver-access),
[normal tails in a void context](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context)
and [relocation and publication](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#relocation-and-publication).

The private 128-unit observer extended [the marker comparison](#keep-the-initializer-name-and-marker)
with the real initializer and loop. It shortened initializer_source to
take one word and return a Name leaf. At comma_list it checked AllowEmpty
and returned PositionalInit. In `make Link {word=x,} after`, append_value
links the value without either saved span. With or without a semicolon
between `a=b` and `other <- x`, both writes remain in order. A four-write
case followed all three next links. Exchanging only the operands changed
the saved ranges. Reversing the saves changed which link survived a
failed second save. An assertion after advancing over the semicolon
failed the enclosing operation with the new token still visible.

Packaged `-O0` and `-O2` each passed 4,344 checks across equal 32 and
64 bit layouts, shared and separate input storage, moves, each failed
reservation and cut restoration. Grouping the first value and reading
the remaining comma list stay open. With the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `e8598125` and cod `7d377644` read 137 sources
including 24 pcl through EOF, 2,210,521 and 2,210,503 bytes. Both
stopped at preparation with status 1.

### Keep the initializer name and marker

At [c8ca73ca](https://github.com/e-wrks/cod/tree/c8ca73cad01c0a61f5ba6df22dac42eaf5771a25),
[`init_inputs`](Parser.cod#L872) returns immediately on empty braces.
For `make Link { label = rhs }`, the first named initializer takes
the equals sign. For `make 名 { 甲 <- 乙 }` it requires both bytes
of the arrow before taking it. The field and marker still denote
their original byte ranges after the token advances to the close.

[Scalars](checking/Scalars.cod) checks a selected method at its use
in a binding, condition, argument or return. In [Reader.expect](grammar/reader/Reader.cod#L116),
`self.take()` uses the implicit receiver and the method rows in
that scope. [Bodies](checking/Bodies.cod) follows the selected
member and free calls to the same installed rejection. An invoked
full group keeps its own departure check. [Values](Values.cod)
copies both words from a bits parameter or initialized value slot
when passing the saved span. A matched product loan still carries
its target offset. See CoD v0.13.1 [member selection](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#member-selection-and-receiver-access),
[bottom-returning here symbols](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#bottom-returning-here-symbols)
and [bits payloads](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#bits-payloads).

The private 128-unit observer extended [the manager comparison](#store-the-manager-spans-inline)
through the empty and first named paths and the closing brace.
After the real marker choice, it checked the first flag, advanced
over one word and saved both spans in the document. The remaining
list paths stopped at an assertion. Exchanging only the saved
operands exchanged the spans. Passing both through a helper kept
their order. A separate caller passed false and checked that value.
Forcing name on a non-identifier or requiring the arrow at an
equals sign reached the installed handler before either save.

At packaged `-O0` and `-O2`, 3,456 checks per level included both
equal widths, shared or separate input storage, forced moves,
each failed reservation, token bounds and cut restoration. Full
initializer grouping, attachment and the comma list remain open.
With the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `3f1ca769` and cod `b463bf9f` read 137 sources
including 24 pcl to EOF, 2,210,814 and 2,210,796 bytes.
Both stopped at preparation with status 1.

### Store the manager spans inline

At [76a54c7f](https://github.com/e-wrks/cod/tree/76a54c7fee1f1e428d223bc1ec541358913778d0),
[construction](Parser.cod#L997) reads `make Link in D by manager.field next`.
ManagerField saves the dot and field name. ManagerClause saves by and
manager and links to that field. The reader leaves next available.
An extra dot after field reaches the installed rejection with the
expectation “manager name or field” before the clause is allocated.

[Initialization](checking/Initialization.cod) checks each inline
ByteSpan against the selected field. [ProductStorage](ProductStorage.cod)
adds the component position to the enclosing field position.
[Values](Values.cod) visits the writes in source order. The first
store supplies the size and alignment for reservation, so even a
nested first write needs the enclosing layout. The field occupies
32 bytes and the clause 40 at both link widths. A failed clause
reservation leaves the earlier field in the document. See CoD
v0.13.1 [bits payloads](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#bits-payloads)
and [relocation and publication](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#relocation-and-publication).

The private 128-unit observer restored the manager branch in
[the handle comparison](#keep-the-handle-extent-and-placement).
The same dispatch, bracket, positional and initializer limits apply.
At packaged `-O0` and `-O2`, 4,272 checks per level covered original
and reordered writes and declarations, both equal widths, separate
or shared input storage, moves, reserve failures, rejection and
cut restoration before token release. A failed diagnostic allocation
propagated failure before the handler could answer. Executing a parsed
manager remains open.

Using the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `c8e25108` and cod `d30904d1` reached EOF on
137 sources including 24 pcl, 2,208,486 and 2,208,468 bytes.
Both stopped at preparation with status 1.

### Keep the handle extent and placement

At [be917a67](https://github.com/e-wrks/cod/tree/be917a67e79255210e8392dbe66f25dba2cd7f7c),
[construction](Parser.cod#L940) uses a local Reader to test for
brackets and then saves the answer to `r.at("(")`. For
`make own handle Pool ( ) next`, the handle expression ends just
after the close. The token already holds next. For
`make exception in H following`, the label spans exception,
the placement spans H and the token holds following.

[Sequence](checking/Sequence.cod) uses the ordinary view binding
step for this local. An installation or supplied group keeps its
own receipt. The same selected Boolean method can supply a test or
a saved local. Only the latter keeps its answer through an advance.
[Initialization](checking/Initialization.cod) checks the destination
owner, target and access of a link separately from the offset of the
record being assigned. A nullable local can start empty in the
document, receive an earlier make and supply its current target to
the expression. A read of args.first keeps the base of args even
though the document grant came from draft. See CoD v0.13.1
[receiver access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#member-selection-and-receiver-access),
[view reception](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#reception-under-a-view-binder)
and [reference assignment](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#reference-assignment-and-swap).

The private 128-unit comparison extended [the make head](#keep-the-document-target-through-make)
through the returned node. It kept the earlier dispatch cuts,
omitted the manager and used assertions at the bracket list,
non-handle positional arguments and initializer. With the same
additional advance just before or after saving positional on
`make Text ()`, both reached the closing token. Only the first
returned a bare construction. The second reached the positional
assertion. Switching the placement operand to the head changed
the link. Assigning the owner name after the head switched it back.

At packaged `-O0` and `-O2`, 3,976 checks each covered both equal
widths, shared and separate source storage, forced moves and every
allocation stop. Restoring the manager body withheld emission.
The full parser and execution of parsed handle acquisition remain
open. With the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `7c0f8c50` and cod `d55c0e70` reached EOF on
137 sources including 24 pcl, 2,205,557 and 2,205,539 bytes. Both
stopped at preparation with status 1.

### Keep the document target through make

At [ec50c910](https://github.com/e-wrks/cod/tree/ec50c910b449c8724527fd56c4bf291d259d644a),
[primary](Parser.cod#L1344) distinguishes `make exception Fault` from
`make exception in pool`. The former enters the exception branch.
The latter reads a type named exception. For `make ( ⊗× ) next`,
[construction](Parser.cod#L923) saves the byte range of ⊗× in the
document after consuming the closing parenthesis.

[GroupCalls](GroupCalls.cod) checks which captured parameters the
call after Reader reception can use. The bounded document path
requires the same link width for the document and parse session.
[Values](Values.cod) saves that width during supplier preparation
and restores the previous one on either exit. The controller
still comes from the actual argument selected for the result role.
The two nullable links into new_draft may both be absent. Its
result still belongs to the document. That draft then supplies
input three of primary. [Sequence](checking/Sequence.cod) retains
the declaring computation of each fixed loan. Reading the result
uses the slot there even after later growth. See CoD v0.13.1
[owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#owner-qualified-construction)
and [relocation](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#relocation-and-publication).

A private 128-unit client prepared collect through during and
delivered. It dropped note_syntax, returned an absent chain after
during and replaced the declarations loop with its module_statement
call. After new_draft that procedure called primary directly. The
comparison kept the make dispatch and ordinary head, marked the
exception and other paths with distinct leaves, and returned a
shortened Expression just before or just after allocating Arguments.
Two more versions compared first and past on that returned loan in
opposite orders. The failing assertion kept the earlier writes,
drained the saved cuts and released the lexical token.

At packaged `-O0` and `-O2`, 3,112 checks per setting covered both
equal widths, source bytes inside or outside the document, movement
on every growth and failure at each allocation. Crossed widths
with a document use withheld this path before emission. The
[earlier reader loop](#run-the-declaration-loop-on-the-delivered-reader) still worked at all four widths.
The unedited client emitted nothing. The argument lists, full
exception branch and enclosing statement dispatch remain open.

With the [verified seed](../translator/README.md#share-launch-state-on-each-thread)
and packaged `-O2`, cfe `13c12b59` and cod `1c0f1fa3` each read
137 sources including 24 pcl through EOF, 2,201,799 and 2,201,781
bytes respectively. Both stopped at preparation with status 1.

### Select a family at the requested spelling

At [e54d8ecb](https://github.com/e-wrks/cod/tree/e54d8ecb302583c90ed7716fa5b37bdaed412601),
a tariff can publish the typed symbol `@quote` alone. A client
using `symbol from` can supply its own handler. A request for
`proc @quote` requires the public lexical family. This matters
even when that family is empty. Only an explicit named import
can authorize its first method in the receiving interpretation.
See CoD v0.13.1 [publication](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Modules.md#publishing-a-symbol-and-its-family)
and [cap members](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Modules.md#selecting-cap-members).

[Formation](Formation.cod) retains the contract and defining key
when the family stays private. It records family access, publication
and default selection separately at each spelling. A local procedure
with a body can introduce the contract after selections are known.
An existing binding requires extension permission there. A
[cap member](grammar/Caps.cod) can use the type-led procedure form.
An incoming requirement survives even when the cap publishes no
family. Including a free symbol selected by `symbol from` cannot
recover family access from the original contract or a second alias.
The [default prefix](grammar/heads/publication/Publication.cod) now
also recognizes both here forms and a direct region symbol.

The [command checks](../workloads/launch/commands.py) use two caps
containing the same symbol. Contract offers the symbol alone. Both
also offers the family. An omitted selection of both defaults permits
`export proc @quote` but refuses a contribution. Deduplicating by
symbol before combining permissions previously lost that second
grant. Each successful selection now joins its permissions on
admission. Conflicting identities still give one finding per request.

Each command passed 576 private comparisons across spellings, fresh
methods, empty families, defaults, wildcards, caps and re-exports.
Changing the order of both cap requests and default marks retained
the family and the extension restriction. Price, Replay and Policy
reached preparation as project entries. The [verified TLS seed](../translator/README.md#share-launch-state-on-each-thread)
built cfe `3d329ad1` and cod `d560fe10` at `-O2`. They read 137
sources including 24 pcl through EOF, 2,200,202 and 2,200,184 bytes
respectively. Both stopped at preparation with status 1.

This establishes formation permissions. Checking and executing
symbolic procedure methods, their installed handlers and startup
defaults remain open. So do grouped free declarations and including
a renamed short name inside a cap. The [façade example](https://github.com/e-wrks/cod-lang/blob/v0.13.1/design/ModuleWorlds.md#selecting-a-symbolic-procedure-family)
can re-export `@price` but `using @price` in a cap still reports
the original-spelling limit. That member needs its own spelling
alongside the defining key.

### Read free symbols by kind or type

At [eab4ad1c](https://github.com/e-wrks/cod/tree/eab4ad1c6daa646d97817044ae90b22dc8c16192),
the two readers take the kind directly before the name in
`ref @sout` and `proc @reuse`. [Source](https://github.com/e-wrks/cod-lang/blob/v0.13.0/spec/Source.md#reading-a-symbol-declaration)
and [Calls](https://github.com/e-wrks/cod-lang/blob/v0.13.0/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type)
also retain `symbol @name:T`. [Heads](grammar/heads/Heads.cod)
distinguishes a region symbol from a region type and a callable
signature from a bare publication. [Declarations](Parser.cod)
keep the signature when no body follows. A following body takes the
method path. [Selections](grammar/Selections.cod) keeps standalone
`export symbol @quote` distinct from `export proc @quote`.

The [command comparison](../workloads/launch/commands.py) uses two
providers for a client that selects `symbol from "./Fees.cod" @quote`
and supplies its own handler. One publishes the type-led contract
directly. The other declares a procedure signature and publishes
only the symbol on the next line. Both reach preparation with a
following procedure and no semicolons. A separate damaged declaration
after each of eight direct kinds, including `here` and `region`,
still reported its missing initializer. The [project examples](../workloads/projects/README.md)
keep Pricing and Replay families public.

[Publication](https://github.com/e-wrks/cod-lang/blob/v0.13.0/spec/Modules.md#publishing-a-symbol-and-its-family)
at this revision preceded the [formation change](#select-a-family-at-the-requested-spelling). Replacing the client's request
with `using "./Fees.cod" proc @quote` still reaches preparation
even when only the symbol was published. A fresh procedure with
a body still asks for a prior contract. Grouped declarations,
default exports of here and region symbols, family permissions
across aliases, defaults and caps, and execution of that handler
remain open. This comparison establishes intake.

The [two new seed builds](../translator/README.md#read-the-output-stream-symbol)
produced identical command trees and binaries. Each command read
137 sources including 24 pcl files through EOF. The cfe total was
2,194,065 bytes and the cod total 2,194,047. Both stopped at
preparation with status 1 and no successor. The bounded declaration
loop, activated loan layouts and [saved command checks](../workloads/launch/commands.py)
still passed, including protected read failures and earlier exit 37.

### Keep the selected family spelling

At [fe90ce66](https://github.com/e-wrks/cod/tree/fe90ce667d5dcecc1ec3bc8c647d11ae518fa968),
[family_name](Families.cod#L113) saves a ByteSpan from one of two
calls and then checks the closing parenthesis. In `( ⊗× )` the
answer covers [2,7), even after the reader has advanced past
the close. In `( + x)` the operator call succeeds but the check
rejects at x. No span reaches the caller.

[Checking](checking/Scalars.cod#L900) requires two calls returning
the same nominal bits product in the supported word layout.
[Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L590) checks both result forms. The
[existing branch](ValueEmission.cod#L253) runs only the selected
call and joins the complete immediate result after normal delivery.
This keeps both bounds through the later call to expect. See CoD
v0.12.2 [Bits payloads](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Storage.md#bits-payloads)
and [Scalar result reception](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/ResultsAndCleanup.md#scalar-result-reception).

A private 128-unit observer prepared collect through the installed
reject. The comparison replaced the declarations body with a call
saving the spelling, omitted note_syntax after item and returned
an absent chain after during. It observed the receiving store,
token, diagnostic, outcome, cut restoration and release. Packaged
LLVM 23.1.7 ran 14,080 comparisons across `-O0` and `-O2`, including
crossed document and session link widths, movement and failed
reservations.

| Name site | Comparisons per level | Distinguishing result |
| --- | ---: | --- |
| OrdinaryName | 1,504 | Rejects `([])` at the opening bracket |
| FreeFamily | 1,376 | Accepts `([])` and `(<-)` |
| MemberFamily | 1,408 | Accepts `([])` and rejects `(<-)` |
| ExplicitCall | 1,344 | Also accepts `(!)` |
| OrdinaryName with only the site test inverted | 1,408 | Accepts `([])` and rejects `(<-)` |

Using the [verified seed](../translator/README.md#store-target-access-in-a-method-result)
at `-O2`, both commands read 137 sources including 24 pcl files
through EOF, 2,195,764 bytes for `cfe` and 2,195,746 for `cod`.
Both stopped at preparation with status 1. The complete declaration
loop and independent successor remain open.

### Return the retired suffix expression

At [47c671fb](https://github.com/e-wrks/cod/tree/47c671fb2128842946afd6299af52192f636571b)
the complete [retired_number](Parser.cod#L1163) runs in the
bounded terminal operand. For `42u8  界` starting at byte 3 the
reader has advanced to [9,12) when the helper returns. The new
expression covers [3,7). Its child is the numeral at [3,5) and
its label is the saved suffix at [5,7).

The [direct return](checking/Sequence.cod#L1155) keeps the checked
writes and the input that supplies N. The loan of the numeral
allows allocation in N while keeping the numeral read-only.
[Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L1442) uses the same [record construction](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2535)
as a local binding. A caller supplying an explicit destination
continues to pass that destination. See CoD v0.12.2
[Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Storage.md#owner-qualified-construction)
and [Relocation and publication](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Storage.md#relocation-and-publication).

A private 128-unit observer prepared the selected operand with
the earlier compound forms of primary removed and its unrelated
terminal rejection replaced by an assertion. The intact operand
still withheld preparation. Packaged LLVM 23.1.7 executed the
original helper, a renamed owner, reversed label and child writes
and each link separately set to null. Each version passed 15,232
comparisons at each of `-O0` and `-O2` across both link widths,
including movement with source in the document or separate.
When the last reserve failed, [registration](#register-the-immutable-message)
had already published history and count. The earlier numeral and
saved span remained allocated, the chain received no operand,
and both temporary text buffers were released.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands at `-O2`. Each read 137 sources including 24
pcl files through EOF, 2,193,706 bytes for `cfe` and 2,193,688 for
`cod`. Both stopped at preparation with status 1. The other forms
of primary and an independent successor remain open.

### Register the immutable message

At [96cc63ae](https://github.com/e-wrks/cod/tree/96cc63ae23ba24ff7385ce15faa3d4b0a01cfc5d),
[retired_number](Parser.cod#L1173) copies the
[completed builder](#append-the-unsigned-numeral-to-the-message)
before calling [custom_failure](../bundled/pcl/WorkingDiagnostics.cod#L291),
[unexpected_at](../bundled/pcl/WorkingDiagnostics.cod#L267) and
[register_diagnostic](../bundled/pcl/Session.cod#L59). For `42u8`
starting at byte 3 the message recommends `42:UInt8` and the
registered unexpected bytes cover [3,7).

The [copy](ValueEmission.cod#L564) uses a separate empty destination
and the existing counted append, including for zero bytes. This
allows later writes without changing the borrowed immutable input.
Both buffers stay live until the call drains. The current bound is
one outer builder and one outer copy. The [member call](checking/Sequence.cod#L187)
selects the receiver before explicit arguments. The component’s
type determines the [effective methods](Formation.cod#L1124)
visible here. The selected loan keeps its own access and allocation
authority. Movement while recording a message can also move the
session used by the next call.
See CoD v0.12.2 [Immutable text](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/libraries/String.md#immutable-text),
[Building and rendering](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/libraries/String.md#building-and-rendering)
and [Member selection and receiver access](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Calls.md#member-selection-and-receiver-access).

The private 128-unit operand observer kept the terminal forms and
substitute leaf. Packaged LLVM 23.1.7 ran the following comparisons
at each of `-O0` and `-O2`, including movement, each allocation
failure and release before delivery.

| Last operation before the leaf | Comparisons per level |
| --- | ---: |
| Copy the message | 12,928 |
| Record the custom message | 14,080 |
| Set the unexpected span | 14,080 |
| Register the diagnostic | 15,232 |
| Register with a competing UInt64 overload of custom_failure in each declaration order | 30,464 |
| Append 界 after copying, then register the original text | 15,808 |
| Copy and register an empty message | 12,352 |

Failure while creating a history entry left the snapshot allocated
and the previous history and count unchanged. Failure on the later
leaf kept the new history and count. Both the intact operand and
the terminal comparison with the original result construction
withheld preparation.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands at `-O2`. Each read 137 sources including 24
pcl files through EOF, 2,192,399 bytes for `cfe` and 2,192,381 for
`cod`. Both stopped at preparation with status 1. The complete
expression return and independent successor remain open.

### Append the unsigned numeral to the message

At [79757a0b](https://github.com/e-wrks/cod/tree/79757a0b7cec48a2fc1b0f02351cc7bb3a879a90)
[retired_number](Parser.cod#L1163) builds five pieces. For `42u8`
they give `Numeric type suffixes are retired. Write 42:UInt8.`
The second piece comes from the original numeral even after
[saving the suffix](#save-the-suffix-after-the-reader-advances)
has advanced the reader. The fourth comes from the selected guard.
See CoD v0.12.2 [Building and rendering](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/libraries/String.md#building-and-rendering)
and [Immutable text](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/libraries/String.md#immutable-text).

The [range check](checking/Runes.cod#L71) uses the byte array’s axis
for both endpoints. The [selected primitive](RuneEmission.cod#L51)
resolves the current source backing after evaluating them. It
validates every scalar up to the specified end before the first
write. Bad bounds or encoding give false. A valid empty span
succeeds without growth. A nonempty valid span uses the same
[counted append](InputEmission.cod#L63) as a string or a filename
piece. Failed growth leaves the earlier contents available for
cleanup and takes the failure edge. The [activation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L1767)
supports one builder initialized at the outer level, with no
simultaneous regional scratch. It saves the answer before releasing
the current buffer.

The private 128-unit operand observer kept the previous terminal
forms and six guards, ending the helper after the period with the
same substitute leaf as before. Packaged LLVM 23.1.7 ran 12,352
comparisons at each of `-O0` and `-O2`, then as many with the
primitive selected under an alias. The allocator moved the buffer
at each growth, inspected its bytes at release and failed each
reservation in turn. Both document widths, shared and separate
source storage, the original number and the advanced cursor
were checked. Two further versions used an empty span and a
reversed span with opposite assertions, 11,776 comparisons each
per level. Both omitted only the numeral when reached normally.

At each level 1,924 separate calls into the emitted span operation
checked the answer, earlier bytes and allocation count. Inputs
included NUL, UTF-8 cut through a scalar, malformed bytes after
a valid prefix, empty input and bounds up to the UInt64 maximum.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands at `-O2`. Each read 137 sources including 24
pcl files through EOF, 2,187,875 bytes for `cfe` and 2,187,857 for
`cod`. Both stopped at preparation with status 1. The intact operand
and the terminal comparison with the full helper still withheld
emission. Copying the message, recording this diagnostic, returning
the full expression and building a runnable successor remain open.

### Save the suffix after the reader advances

At [302b1e6d](https://github.com/e-wrks/cod/tree/302b1e6daa14530f6c4acc01f31cc9d5b3242cbf)
[retired_number](Parser.cod#L1163) passes the result of
[Reader.take](grammar/reader/Reader.cod#L112) to
[saved](grammar/reader/Reader.cod#L41). For `42u8  界` at byte zero
the saved span is [2,4) even though the reader now sees [6,9).
The unsigned numeral remains a separate expression at [0,2).
The grouping rule still owns any sign.

The [selected member](checking/Sequence.cod#L84) has its own
activation. Using it as the previous free call would lose the
enclosing demand for `saved`. Check the returned product key against
the parameter without an owner binder. Its inline words cross the
[successful call edge](Values.cod#L432) together. The document
grant applies to the subsequent allocation of a stored copy.
See CoD v0.12.2 [Bits payloads](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Storage.md#bits-payloads)
and [Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Calls.md#argument-binding-and-defaults).

The private 128-unit operand observer kept the [terminal forms and
six guards](#select-the-methods-of-an-inferred-reader), then returned
a `RetiredSuffix` leaf from the number’s start to the saved word’s
end. Packaged LLVM 23.1.7 ran 9,472 comparisons at each of `-O0`
and `-O2` with both widths separately, moving document storage
and each allocation failed in turn. A failed span allocation
preserved the unlinked number and the advanced cursor. Failure
on the next reservation kept the span too.

The same counts passed with the two field declarations reversed,
the two writes reversed, and two successive `r.take()` arguments
saving either the earlier or the later pair. A failing assertion
after advancing but before returning the pair prevented entry to
`saved` in the reached cases of 8,320 further comparisons per level.
The intact input and the terminal forms with the full message
builder still withheld preparation.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands at `-O2`. Each read all 137 sources including
24 pcl files through EOF, 2,180,603 bytes for `cfe` and 2,180,585
for `cod`. Both stopped at preparation with status 1. The message,
diagnostic registration on this path and a runnable successor
remain open.

### Select the methods of an inferred reader

At [d4fe2c50](https://github.com/e-wrks/cod/tree/d4fe2c5065084af642695bfc99e35f0c450a2556)
[primary](Parser.cod#L1378) recognizes an adjacent word after a
number. [number_end](Parser.cod#L1147) checks whether the word can
end the number in this context. Only then does the caller receive
a lexical record and [test the word](grammar/reader/Reader.cod#L36)
against six spellings. With a space between the tokens the word
remains separate and the reader never enters that branch.

There is no receiver type spelling at `view r := current_reader(...)`.
[Formation](Formation.cod#L1113) retains the effective methods for
visible views once in the body’s name information. The [checked
receipt](checking/Sequence.cod#L1149) supplies the nominal key for
[selection](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/checking/Entries.cod#L419) within that set. Checking
the producer before following member bodies also makes the four
returned loans available for component selection. Each binding
has private delivery storage. Leaving the arm restores the earlier
visible binding. See CoD v0.12.2 [Member selection and receiver
access](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Calls.md#member-selection-and-receiver-access)
and [Reception under a view binder](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/ResultsAndCleanup.md#reception-under-a-view-binder).

A private 128-unit observer kept the terminal forms of `primary`
and replaced its unrelated final rejection with a failing assertion.
It shortened [retired_number](Parser.cod#L1163) to return a
`RetiredSuffix` leaf at the original number’s bounds. Packaged
LLVM 23.1.7 ran 8,896 comparisons at each of `-O0` and `-O2`.
They used integer and decimal tokens, adjacent and separated
words, shared and separate source storage, both link widths
individually, moving growth and each failed reservation. In a
call item `42u8` reached the replacement. In a module item the
same input followed by `+` did not. A failed lookahead preserved
the earlier number allocation without linking it to the chain.

The same comparisons passed with a second receipt for the last
five tests, and separately with `Reader` renamed to `Reading`
beside an unrelated local `Reader`. Two assertion probes at the
receipt and at the first matching spelling passed 8,320 cases
each per level. Restoring `saved(r.take())`, the complete suffix
body or the intact parser withheld preparation.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands at `-O2`. Each reached EOF on 137 sources
including 24 pcl files, 2,176,826 bytes for `cfe` and 2,176,808
for `cod`. Both stopped at preparation with status 1. Saving the
advanced word’s original span, building its message and running
a successor remain open.

### Read a scalar escape through a writable slot

At [c02c9ede](https://github.com/e-wrks/cod/tree/c02c9ede2876ecbfff15c78cbbb124d54772a1ae)
[scalar_end](Lexer.cod#L212) returns the byte position after a valid
escape and writes the decoded scalar into its caller’s local.
A valid U+0000 writes zero and returns a positive position. A
malformed escape returns position zero and leaves the local alone.
[invalid_escape](Lexer.cod#L233) reports the first bad backslash
even after multibyte text and an earlier valid escape.

[Argument checking](checking/Calls.cod#L1178) keeps the writable
slot separate from the incoming value. The [prepared input](Values.cod#L218)
passes the selected local’s address for the call. This covers a
direct UInt64 local without deriving allocation authority from
the address. Forwarding arbitrary references and passing fields
through this operation remain open. [Digit checking](checking/Scalars.cod#L302)
uses the known UInt8 operand for bare numerals when no declared
candidate can compete. In [hex_value](Lexer.cod#L204) subtraction
precedes widening. The unsigned underflow test on extended bytes
is equivalent here because a successful difference fits in one
byte. See CoD v0.12.2 [Payload transfer and place selection](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Storage.md#payload-transfer-and-place-selection)
and [Numeric inference and text literals](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Source.md#numeric-inference-and-text-literals).

A private 128-unit observer followed the checked operand call.
Packaged LLVM 23.1.7 ran 24,685 comparisons at each of `-O0` and
`-O2`. The direct probes covered all 256 candidate bytes, prefix
limits, leading zeroes through U+10FFFF, surrogates and excessive
values. Selecting a second local changed which value survived.
Changing only the digit subtraction to subtract 49 made the zero
digit fail before either caller store. A UInt64 sibling left the
byte call unchanged.

Of those comparisons, 17,280 per level used [primary](Parser.cod#L1356)
with the earlier compound forms and numeric suffix removed and
the unrelated final rejection replaced by a failing assertion.
With either 32-bit or 64-bit links throughout, both owners moved
on growth and each reservation failed in turn. Failure to place
the atom preserved the registered diagnostic and the advanced
token. The intact input still withheld preparation.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands at `-O2`. Each read 137 sources including 24
pcl through EOF, 2,172,690 bytes for `cfe` and 2,172,672 for
`cod`. Both stopped at preparation with status 1. Crossed widths
on this path, the adjacent suffix and a runnable successor remain
open.

### Register a missing operand

At [92183215](https://github.com/e-wrks/cod/tree/9218321556188f4afb1344096ebe184c9c97d4b5)
the [operand reader](Parser.cod#L1391) can leave a delimiter in
place and [report the gap](Parser.cod#L250). The nearer guard
records an expectation for `operand` and saves the failure in the
parse session. Only then does it place the missing expression in
the document. The [later list guard](Parser.cod#L1417) leaves
reporting to its caller and saves the same node in two links.

[register_diagnostic](../bundled/pcl/Session.cod#L59) computes
the new count before calling
[snapshot_failure](../bundled/pcl/DiagnosticStorage.cod#L31).
The read-only diagnostic and the writable session carry the same
allocation grant through different inputs. Checking the link by
input identity would reject the snapshot. [Compare the owner
roles](checking/Initialization.cod#L37) in this activation and
store the actual returned offset. The [selected method](checking/Bodies.cod#L183)
uses ordinary body checking with its receiver first and keeps its
own defining names. Free function lookup and native providers
still require a free use. See CoD v0.12.2
[Member selection and receiver access](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Calls.md#member-selection-and-receiver-access)
and [Transactional parsing state](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/libraries/Parser.md#transactional-parsing-state).

A private 128-unit client emitted the selected `operand` with
only the final `primary` and its assignment removed. Packaged
LLVM 23.1.7 ran 18,984 comparisons at each of `-O0` and `-O2`.
The session and document each moved on successful growth.
The source used the document or a separate backing. Each
reservation failed in turn. If history allocation failed, the
snapshot remained allocated and the old head and count survived.
If document allocation failed, both the new head and count
remained visible. In each case earlier prefix steps survived.

The same comparisons passed with reversed history fields and
separately with renamed owner roles, reversed initializer order,
an increment of three and a snapshot starting at the unexpected
span’s end. Another 13,368 runs per level started the count at
the maximum UInt64. Overflow stopped registration before the
snapshot, preserving the expectation already recorded.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands at `-O2`. Each read 137 sources including 24
pcl through EOF, 2,167,621 bytes for `cfe` and 2,167,603 for
`cod`. Both stopped at preparation with status 1. The bounded
run used one link width per graph, first 32 bits and then 64.
Crossed widths here, the complete `primary` call and a runnable
successor remain open.

### Keep the document owner through nested calls

At [acb12e6c](https://github.com/e-wrks/cod/tree/acb12e6c44c367e2935b98f5ffbca9ed62a727c2)
[operand](Parser.cod#L1391) can append prefix operators and then
place a missing start at the first byte of `..` or `..=`. The earlier
chain argument keeps its controller and offset while the nested
[leaf](Grouping.cod#L36) grows the document. The dots remain for
grouping. [initial_atom](Parser.cod#L1659) returns the placed offset
directly. Returning absence succeeds with zero. Failure to reserve
delivers neither answer. See CoD v0.12.2 [Range and slice values](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Iteration.md#range-and-slice-values)
and [Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Storage.md#owner-qualified-construction).

[missing_node](Parser.cod#L244) has no ordinary input in its result
owner. It passes that destination to `leaf` and returns the received
target. The [list arm](Parser.cod#L1417) stores the same offset as
the operand and as the pending child of the chain result. After a
prefix, the operand belongs to the last step. Without a step it
belongs to the chain itself.

There is a separate use of the controller when passing a nested
result onward. At [1649409a](https://github.com/e-wrks/cod/tree/1649409a924bb80796b92a9e4fd37dfa1d0e6a5d)
adding `require_gap(leaf(kind, at, at) where [N -> N])` before
the fixed loan in `missing_node` produced an undefined `%data0`
at the call to the helper. The helper checked that the two bounds
were equal. [Emission](ValueEmission.cod#L118) now selects the same
controller for the producer, an immediate argument and a local loan.
If the second reservation fails, the first node remains in the
document and the outer links are unchanged.

Two private 128-unit observers emitted the selected procedures.
One ended `operand` after the open range arm, then retained the
list arm too while omitting the earlier diagnostic arm and final
`primary`. The other replaced the final `primary` in `initial_atom`
with absence. Both intact paths remained pending. The comparisons
changed the saved past to the end of the token, renamed the placing
role, forwarded the open range through `missing_node` and added the
nested check above. Packaged LLVM 23.1.7 at `-O0` and `-O2` ran
26,064 comparisons across both document widths, shared and separate
source storage, forced moves and each reached reservation failure.
That includes 9,600 executions of the two-reservation case.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands at `-O2`. Each read all 137 sources including
24 pcl through EOF, 2,161,214 bytes for `cfe` and 2,161,196 for
`cod`. Both stopped at preparation with status 1 before a successor.
Crossing session and document widths in the diagnostic arm and
reaching `primary` remain open.

### Deliver rejection to the invoking parser

At [d1b03eea](https://github.com/e-wrks/cod/tree/d1b03eead8b07cfa663ff56ea65526d49edacfbd)
a failed spelling check inside [operator_span](Families.cod#L76)
can return from [delivered](../bundled/pcl/Parsing.cod#L72).
It bypasses the rest of the caller, including the normal delivery of
the spelling. A failed allocation while reporting that same spelling
must bypass both Boolean answers in `delivered`.

[Body checking](checking/Bodies.cod) follows the direct exits and
ordinary calls to their selected handler. Each full group invocation
has its own destination. For the single destination supported here,
[emission](ValueEmission.cod) initializes one flag on each invocation
and passes it to helpers that need it. Only the reached `behave` sets
the flag. The ordinary result stays undelivered on either exit.
The group's cleanup preserves the difference so the installer can
supply the checked answer only for its own exit. Multiple simultaneous
destinations and general exception delivery remain open. See CoD
v0.12.2 [Bottom-returning here symbols](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Calls.md#bottom-returning-here-symbols)
and [Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/ResultsAndCleanup.md#deferred-registration-and-execution).

A private 128-unit observer selected [collect](Parser.cod#L4876)
and kept its `during`, `item`, `child`, `delivered` and `reader` calls.
The comparison replaced the body of `declarations` with a call to
`operator_span` or [reject](TokenReader.cod#L52), omitted
`note_syntax` and returned `null in N` after `during` instead of
walking the list. Intact input emitted no module in this probe.

* With an assertion after the spelling call, `+` and `⊗×` advanced
  and reached the assertion. Rejections skipped it, including
  malformed UTF-8 and an unterminated quote. With two spaces before
  the next token the returned spelling ended before that token.
* Leaving the diagnostic outcome at success and then switching just
  the installed answer changed rejection from failure to success.
  Leading trivia distinguished consumed from empty outcomes.
* Failed diagnostic reservations delivered no result. Changing the
  cut count to 781 in `succeed` still left 4,294,967,301 at lexical
  token release after the registered restoration, including on failure.

The seven variants passed 14,016 comparisons at packaged LLVM 23.1.7
`-O0` and `-O2` with independently varied document and session widths,
source inside or outside the document, moving growth and each reached
allocation failure. The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands at `-O2`. Each read 137 sources including 24 pcl
through EOF, 2,154,382 bytes for `cfe` and 2,154,364 for `cod`.
Both stopped at preparation with status 1 before producing a successor.

### Check the operator rejections

At [87e19ac7](https://github.com/e-wrks/cod/tree/87e19ac7367f27cc089dd5f7cca57bcc1455fccb)
both [operator_span](Families.cod#L76) guards select a call returning
`⊥`. The checker keeps that result on the selected header, including
after copying it. There is no normal successor to the call in its
arm. See CoD v0.12.2 [Establishing a callable result](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/ResultsAndCleanup.md#establishing-a-callable-result)
and [Bottom-returning here symbols](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Calls.md#bottom-returning-here-symbols).

A private 128-unit observer followed both [reject](TokenReader.cod#L52)
bodies to the two calls of [fail_at](TokenReader.cod#L16), the early
token diagnostic and the final token diagnostic. The two direct
`behave` expressions have separate sites and the same handler as
the exits in `fail_at`. Renaming the selected capability retained
that result. Removing the early exit left only the final site.
This checks the destinations. Execution of the intervening
calls and transfer remains open.

Two other 128-unit clients emitted the selected updates separately.
[custom_failure](../bundled/pcl/WorkingDiagnostics.cod#L291) now
forwards its receiver, offset and message to a private routine,
as the expectation path already does. This lets the ordinary call
checks track both reservations under the receiver’s grant.
The stored byte link uses the checked local declaration, so even
an empty message has a nonzero count location.

* In 1,152 runs of `record_custom`, either failed reservation left the
  old diagnostic intact. If only the second failed, the copied bytes
  remained in the current backing. Success published the message
  and cleared expectations.
* In 1,296 runs of [reject_token](../bundled/pcl/ByteInput.cod#L38),
  either failure preserved the earlier reset. The session error
  offset and outcome changed only after a successful update.

Both comparisons used packaged LLVM 23.1.7 at `-O0` and `-O2`,
both session widths and moving growth. The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands at `-O2`. Each read all 137 sources including
24 pcl through EOF, 2,149,669 bytes for `cfe` and 2,149,651 for
`cod`. Both stopped at preparation with status 1 before a successor.
A separate comparison checked all 32 [routine names](../workloads/projects/README.md#read-working-diagnostics)
in the production syntax tree. Selecting the historical project
reader in the seed still stopped at `types/Issued.cod` line 8.

### Keep the bound and operator sites

At [93a12c29](https://github.com/e-wrks/cod/tree/93a12c29b1e8f1836afc0daba653f68d920245c2)
a private 128-unit client selected [continuation](Parser.cod#L1540)
from the checked compiler input. For an omitted stop, the call to
`leaf` places an expression in the document. [set_operand](Grouping.cod#L108)
stores its offset using the selected formal’s access and owner.
Its emitted body ran directly in 192 comparisons. With no steps
it updated the initial value. Otherwise it updated the last step’s
operand. Both paths copied the expression end to the chain result.

The first cut removed the symbolic alternative and the final
operand call. In `.. #界` followed by LF and ` /+ 1`, the empty
span starts at the slash. Before a closing bracket in a slice
or the words `not in`, it stays at the end of the dots. The
second cut kept both branches and removed the final operand call.
It still withheld output at [operator_span](Families.cod#L76).
Replacing just its two rejection calls with failing assertions
exercised the guards. For `⊗×` before a comment and another word,
the forwarded result of [take](TokenReader.cod#L43) retained the
five original bytes while the token advanced to the word.
A failure inserted after advance delivered no pair or step.

With packaged LLVM 23.1.7 at `-O0` and `-O2`, the two cuts and
a changed marker position gave 5,328 range observations. The
symbolic branch, substituting the advanced end, and the forced
failure gave 2,736 more. The comparisons used both edge widths
in turn, shared and separate source storage, moving growth and
refused reservations. See CoD v0.12.2
[Range and slice values](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Iteration.md#range-and-slice-values)
and [Scalar result reception](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/ResultsAndCleanup.md#scalar-result-reception).
Actual rejection, its diagnostic and the final operand remain open.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands at `-O2`. Each read all 137 sources including
24 pcl through EOF, 2,147,879 bytes for `cfe` and 2,147,861 for
`cod`. Both stopped at preparation with status 1 before a successor.

### Preserve the negation span

At [2f3a51ef](https://github.com/e-wrks/cod/tree/2f3a51ef86105aeb822d0afb0ce8f157f0ef7e7a)
the checker followed both [continuation](Parser.cod#L1540) calls
to [append_operator](Grouping.cod#L99) on intact compiler sources.
The first passes the current nullable local. The other passes
`null in N` explicitly. Both carry the document controller.
[append](Grouping.cod#L87) receives a step placed by `new_step`
under its explicit grant. Its caller gets that same offset through
the role of the chain argument. A fixed binding still permits writes
to the step. See [CoD v0.12.2, Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Storage.md#binding-access-and-placement)
and [Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Source.md#standard-operator-vocabulary).

Private 128-unit clients separated checking from two executions.
The selected `append_operator` ran directly in 768 comparisons at
packaged `-O0` and `-O2`. A second client ended the word branch
immediately after that call and omitted the other branch and the
remaining operand work. In `not in x`, the operator selects `in`
and its negation selects the earlier `not`. In `is not x` the
operator stays on `is` and the negation selects the later word.
In `is x` the negation link is absent.

The word comparison covered 15,744 cases including four variations
that passed explicit absence, changed either saved span or rebound
the local twice. It used both document widths with the source in
that document or separate. Each successful growth moved the backing.
Refusing the step after allocating the span retained the span,
the updated cursor and all prior chain links. Successful insertion
updated the previous last step or the empty chain’s first link,
the last link and the result end. These runs used one edge width
at a time for the participating product layouts.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands at `-O2`. Each read 137 files including 24 pcl
through EOF, 2,145,757 bytes for `cfe` and 2,145,739 for `cod`.
The intact continuation still withheld emission. Both commands
stopped at preparation with status 1 before a successor.

### Choose the final expression role

At [0fc74380](https://github.com/e-wrks/cod/tree/0fc74380c88d4b6e0775238c2a126a7175429cc5)
[finish_chain](Parser.cod#L1697) calls [last_operand](Grouping.cod#L116)
once when selecting the final role. On success the nonzero offset
binds the present target under the controller of the selected input.
Only that arm can read its kind. With a deferred call, an initial
missing operand and no steps, the parser selects `Free`. Adding
a final step with a null operand selects `DeferredCall`. The
unselected read would have used offset zero.
See [CoD v0.12.2, Matching and control](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Source.md#matching-and-control).

A private 128-unit observer took the selected body through preparation
and LLVM emission. With just [suffixes](Parser.cod#L1641) returning
immediately, the caller received the chain’s expression and the
destination split retained the supplied statement on `<-`.
Four variations changed the absent answer, chose the first step,
wrote a different edge in the shortened callee or changed the
ordinary present answer. The caller still classified from its saved
edge where required. Across both edge widths and packaged `-O0` and
`-O2`, 102,960 comparisons included failed lookahead allocations.

A separate run kept the loop and replaced only the continuation
and postfix bodies with distinct writes and an advance. The loop
took both paths on `and ( + + end` and stopped on `end`. In a braced
item it left `(x) -> y` and `-2 -> y` at their opening tokens.
All 84 comparisons passed. The intact input still stopped before
emission. Both branch bodies remain to be prepared.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands at `-O2`. Each read 137 files including 24 pcl
through EOF, 2,136,308 bytes for `cfe` and 2,136,290 for `cod`.
Both stopped at preparation with status 1 before a successor.

### Select the last operand

At [b7e5a9e2](https://github.com/e-wrks/cod/tree/b7e5a9e2c47cb9f1f3528f565ee9cc7aac3dd202)
the checker followed [finish_chain](Parser.cod#L1697) on the intact
compiler input. It checked the saved fields before the suffix call,
the guarded assignment of the nullable statement to `chain.split`,
the case on [last_operand](Grouping.cod#L116) and the return of
`chain.result` in the document. Both arms keep their original sites.
Only the present arm binds `last`, with the expression type and
owner from the selected call. A 128-unit observer distinguished
replacing the first bound, clearing the split instead of supplying
the statement and changing each arm’s answer separately. Renaming
the present binder preserved its selection.

The selected `last_operand` ran in isolation. It starts with
`chain.value`. Without a last step the caller gets that value.
With a step, its `operand` replaces the local value even when the
offset is zero. The step uses the chain’s controller and its own
matched offset. The stored links remain unchanged. A missing
operand represented by an expression node is still a present target.

At packaged `-O0` and `-O2`, 2,160 comparisons covered both widths,
including wide offsets above 2³². Selecting the first step or
omitting the assignment changed results. Reordering fields and
renaming the binding retained the expected targets.
See [CoD v0.12.2, Matching and control](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Source.md#matching-and-control)
and [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Regions.md#graph-edges-and-backing-movement).

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands at `-O2`. Each read 137 files including 24 pcl
through EOF, 2,133,908 bytes for `cfe` and 2,133,890 for `cod`.
Preparation stopped with status 1 before a successor. Execution of
the surrounding value case and suffix loop remains open.

### Build and return the expression chain

At [9cf8f2a4](https://github.com/e-wrks/cod/tree/9cf8f2a407864642a071b4261199d17b56c18421)
the production checker followed the intact [expression](Parser.cod#L1671)
through both matches. Only the first present arm binds `atom`.
On fallthrough, [begin_chain](Parser.cod#L1628) receives the current
`initial` slot with the draft’s owner even on absence. The second
match calls `operand` on absence and guards `require` by the
invocation edge. Its wildcard binds nothing. The [finishing call](Parser.cod#L1694)
uses the chain loan to carry the document role back to the draft.
It still receives the saved `past`, original site, host and nullable
statement. A 128-unit observer distinguished replacing each of these
four arguments separately. Renaming the initial slot and arm binder
preserved their selections.

An isolated execution of the selected `begin_chain` body tested
both document widths. The first allocation initializes an ungrouped
expression with both bounds at `first`. The second links that result,
the initial expression and the previous chain into separate fields.
Only then does the draft publish the returned chain. Moving on each
reservation preserved all three links. Failure of either reservation
left the draft and result destination unchanged. On second failure
the initialized expression remained in the document. Changing the
value link to the fresh result, changing write order and changing
field layout separately gave the expected bytes across 2,304 checks
at packaged `-O0` and `-O2`. See [CoD v0.12.2, Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Storage.md#owner-qualified-construction)
and [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Regions.md#graph-edges-and-backing-movement).

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands at `-O2`. Each read 137 files including 24 pcl
through EOF, 2,125,283 bytes for `cfe` and 2,125,265 for `cod`.
Both stopped at preparation with status 1. Passing the nullable
slots in the surrounding expression still awaits preparation.
Neither command built a successor.

### Follow the first atom of a deferred call

At [62d88e37](https://github.com/e-wrks/cod/tree/62d88e37a1397a009b465eb7b0722ca879136d86)
the production checker followed [the deferred call](Parser.cod#L3084)
through [the seven-input expression](Parser.cod#L1622). Its first
statement can forward the scalar parameters immediately. The
[eight-input overload](Parser.cod#L1671) receives `DeferredCall` and
the enclosing position separately. Its last argument takes the
nullable statement type from the selected formal. The written
`null in N` retains the draft’s owner. The session keeps its own grant.

The first match takes a readonly target from `initial_atom`. The
mandatory result can come from that target only in the present
arm, at the return guarded by `!continues`. The selected input to
`initial_atom` traces back to the draft. Absence and a continuing
expression both reach the pending `begin_chain`. This checks the
calls and the conditional return. Preparation of this expression
and execution of its callees remain open.

A 128-unit observer on the intact input distinguished exchanging
the two positions, repeating the first and removing the negation.
Renaming the owner and the matched binding preserved the result.
A competing overload placing the statement in the session left
the original selection intact in both declaration orders.
See [CoD v0.12.2, Reference identity](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Source.md#reference-identity)
and [Overload resolution](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Calls.md#overload-resolution).

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands at `-O2`. Each read 137 files including 24 pcl
through EOF, 2,122,264 bytes for `cfe` and 2,122,246 for `cod`.
Both stopped at preparation with status 1 before a successor.

### Keep the statement through handler and call alternatives

At [f435ef1e](https://github.com/e-wrks/cod/tree/f435ef1e132b13016d4f7fe096090107e9545abb)
a 128-unit observer followed [read_statement](Parser.cod#L3080) on
the intact compiler input. All three `read_handlers` applications
take the same writable statement. The expression and group paths
each supply a link and a new end position. Both returns resolve
`nested` by its binding after those writes. The checker reaches the
[pointer declarations](Parser.cod#L3113). The handler and expression
bodies and execution of this whole reader remain open.

The statement uses the grant on `draft`. Its fields can change while
the binding stays fixed. When a parameter itself receives a constructed
record, as in [note_source](Discovery.cod#L68), its local role still
supplies the owner. Only a record created in this activation uses
its local construction to find the grant. See [CoD v0.12.2, Binding,
access and placement](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Storage.md#binding-access-and-placement)
and [Establishing a callable result](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/ResultsAndCleanup.md#establishing-a-callable-result).

A second statement in the same owner left the original choices intact.
Changing just the handler target, link destination or return selected
the other record at that use. The seventh input of `expression` refers
to the selected `payload_edge` call. Changing its second argument
from false to true changed the checked Boolean operand.

For execution, keep the [previous reductions](#keep-the-document-layout-through-a-conditional)
and add a second construction using the advanced token bounds. On
`defer # x` followed by a newline and `try`, with three preceding bytes,
changing only the returned name selected the record at offset 208
with bounds `[3,8)` or the next record with bounds `[15,18)`.
Each version passed 464 observations at packaged `-O0` and `-O2`
with independent document and session widths. Successful reservations
moved storage. Failure at either reservation withheld the result.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands at `-O2`. Each read 137 files including 24 pcl
through EOF, 2,119,140 bytes for `cfe` and 2,119,122 for `cod`.
Both stopped at preparation with status 1 before a successor.

### Keep the document layout through a conditional

At [3360afd8](https://github.com/e-wrks/cod/tree/3360afd81d17c55afc86fbcbffc29d0f8869f7ee)
a 128-unit observer on the unedited compiler input found all 24
initializers of [the nested statement](Parser.cod#L3071) under the
draft’s grant. Both bounds read the local initialized by `take`.
The checked creation remains attached to its expression after the
binding leaves scope. The next branch is pending. The intact
`read_statement` still produces no executable body.

For execution we returned `nested` immediately after that construction.
The [earlier option comparison](#classify-a-statement-after-the-option-guard)
supplied the marked option body and the fallback after the branch.
On `defer # x` followed by a newline and `try`, with three preceding
bytes, the statement retained `[3,8)` and the reader reached
`[15,18)`. A failed document reserve withheld the statement and kept
the cursor and token changes. Successful growth moved the document
and preserved the source in it. The 21 links were null.

The prepared function keeps the document width across branches and
matches. With different layouts the selected result role identifies
the document in this declaration. A forwarding call checks the
argument against the receiving declaration’s own binder. Moving
`draft` last and renaming its role in the option producer preserved
the result. An unsupported use of that document through an ordinary
helper or a direct field write still stops mixed preparation.

Two mistakes would use the wrong width.

- Reading `run.error.recovery` for the first bound must see zero
  after advance. The document width in that expression could select
  the neighboring word. Only placement needs the document layout.
- [62e415dd](https://github.com/e-wrks/cod/tree/62e415dd25457ab575bfef23f7304255d1566e6c)
  passed the session width into a match arm a second time. Constructing
  inside the `AtEnd` arm of a rune read at equal bounds, or the absent
  arm of `run.continuation`, must still reserve 112 bytes with four-byte
  document links and 192 with eight-byte links.

The six versions, including one reading the saved end for both
bounds, each passed 368 comparisons at packaged `-O0` and `-O2`
across all four document and session layouts with allocation failures.
See [CoD v0.12.2, Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Storage.md#owner-qualified-construction)
and [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Regions.md#graph-edges-and-backing-movement).

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands at `-O2`. Each read 137 files including 24 pcl
through EOF, 2,116,302 bytes for `cfe` and 2,116,284 for `cod`.
Both stopped at preparation with status 1 before a successor.

### Save the span before advancing

At [4858f792](https://github.com/e-wrks/cod/tree/4858f7922431c048fa11acc2401165b086ed972e)
a 128-unit observer followed [read_statement](Parser.cod#L3051) to
[take](TokenReader.cod#L43) in the unedited compiler input. It emitted
the selected `take` with its call to `advance`. On `"  defer # x\n  try"`
the result was `[2,7)`, the token became `[14,17)` and the cursor
moved to 14. A separate 34-unit seed client agreed.

The local initializer uses the same checked field writes as a direct
return. Each expression contributes its value when evaluated. The
field declaration selects its position in the two-word slot. A return
reads the selected local after the intervening call succeeds. See
[CoD v0.12.2, Bits payloads](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Storage.md#bits-payloads)
and [Scalar result reception](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/ResultsAndCleanup.md#scalar-result-reception).

At packaged `-O0` and `-O2`, 24 comparisons per level used both
session widths and shared or separate source, session and token
controllers. A past-end bound, including 4,294,967,301, left the
caller’s destination unchanged while retaining the cursor and token
bounds already written. Five more versions passed the same comparisons.
Reversing the writes preserved the pair. Reversing the declarations
exchanged its positions. Reading `token.past` for both fields repeated
the old end. With a second local constructed after advance, returning
the earlier or later local selected the corresponding token.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands at `-O2`. Each read 137 files including 24 pcl
through EOF, 2,108,004 bytes for `cfe` and 2,107,986 for `cod`.
Both stopped at preparation with status 1. The following conditional
construction of `Statement` and the independent successor remain open.

### Classify a statement after the option guard

At [13c90077](https://github.com/e-wrks/cod/tree/13c90077b90b7acf24de20f9852cbe75e3d1e5e3)
the production checker followed [read_statement](Parser.cod#L3051)
through its option guard and statement classification. In the unedited
input a 128-unit observer found the selected option return with the
original draft argument. The checker reached the call of `take` in
the deferred or try branch. Its body and the following conditional
construction remained open.

A separate extraction ran the complete [statement_kind](Parser.cod#L2796),
including [statement_head](grammar/heads/bindings/Bindings.cod#L304).
At packaged `-O0` and `-O2` it matched a 75-unit seed client exposing
only the classifier on 40 inputs. These included `case`, `if.then`,
`own handle h`, `M::action z =` and `for x in y`. At each token
layout and level, 126 comparisons including every reached allocation
failure preserved the source and token. Failure withheld the result.

The unedited `read_statement` still stops before emission. To check
its first return we kept both headers, the condition and its call of
[option_statement](Parser.cod#L2913). We shortened the callee to
construct and return a statement marked `UnlessOption`, and replaced
the suffix after the guard with a similar `ValueTransfer` result.
These markers identify the branch in the comparison only.

For `'unless`, `ModulePrefix` skipped [the lookahead](Parser.cod#L2875).
`GroupItem` and `DirectItem` took it and returned the option target.
`'unlessx` fell through. [Checking](checking/Sequence.cod#L578) tied
the returned key and access to the caller's result and the owner to
the forwarded draft. With a moving document each normal path delivered
the exact new offset and span. Failing lookahead allocation reached
neither construction. Failure at the selected construction also
withheld delivery. The 62 comparisons per width and level used one
document layout at a time and left the session unused. See
[CoD v0.12.2, Symbolic tokens and operations](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Source.md#symbolic-tokens-and-operations)
and [Scalar result reception](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/ResultsAndCleanup.md#scalar-result-reception).

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands at `-O2`. Each read 137 files including 24 pcl
through EOF, 2,104,196 bytes for `cfe` and 2,104,178 for `cod`.
Both stopped at preparation with status 1 before a successor.

### Carry nullable links into a new draft

At [d2b32a59](https://github.com/e-wrks/cod/tree/d2b32a59aa45683588b872fe68671df943eda505)
the production checker followed [module_statement](Parser.cod#L4803)
through the draft receipt and the call of `read_statement`. A
128-unit observer on the intact input identified the two projections,
the selected input of each write, the returned binding passed as the
second argument of `read_statement`, and the pending match on
`unit.last_selection`. Competing headers with a required first
target or a different second target left those selections unchanged
in both orders.

The first call can see two absent links. It still needs the grant
from `pending` to reserve a draft in N. [Argument checking](checking/Calls.cod#L713)
keeps the declaration and access of each field. The first link can
supply a writable Chain and the second a readonly Misplacement.
[The selected producer](Parser.cod#L4035) writes the second argument
first. [Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L2069) carries both offsets with
their controller, including zero. The return reads the binding that
the checker matched to the allocation. See [CoD v0.12.2, Binding,
access and placement](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Storage.md#binding-access-and-placement)
and [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Regions.md#graph-edges-and-backing-movement).

A second 128-unit observer stopped before emission on the intact
caller. Removing the suffix of `module_statement` after the first
binding let it emit both functions. The comparison called the
enclosing procedure and also called the emitted producer directly
to check the returned offset. All four presence combinations passed.
On movement the ten-link record occupied 40 or 80 bytes, with
`prior` in `misplaced`, `previous` in `latest` and eight zero links.
On failure the old storage remained owned and no result was delivered.
Reordering parameters with their arguments, changing only field
order, changing only write order and renaming parameters and owner
each preserved the result. Each version passed 96 observations at
each of packaged `-O0` and `-O2`. A statement inserted before the
return left preparation pending. The prepared path uses the first
input as owner witness. The combined document and session layouts
for the full statement call remain open.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands at `-O2`. Each read 137 files including 24 pcl
through EOF, 2,101,164 bytes for `cfe` and 2,101,146 for `cod`.
Both stopped at preparation with status 1 before a successor.

### Run the statement guard on quoted tokens

At [024a4485](https://github.com/e-wrks/cod/tree/024a44859979bcf580ba55c411beef30d8bed198)
a 128-unit observer selected [the statement guard](Parser.cod#L4854)
from the unedited compiler input. It prepared and emitted all of
[starts_statement](grammar/heads/publication/Publication.cod#L472).
In `unit T func "C"`, the [language test](grammar/heads/publication/Publication.cod#L271)
compares the three source bytes of `"C"`. Dropping the quote bytes
would make the guard take the statement path.

[CoD v0.12.2, Numeric inference and text literals](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Source.md#numeric-inference-and-text-literals)
gives each escape its value. [Checking](checking/Entries.cod#L150) and
[literal preparation](Message.cod#L18) share the supported escape set.
A quote or backslash starts the next copied span on the second byte
of the pair. Scanning resumes after it, so `\\n` preserves backslash
and `n`. Only `\n` produces LF here. Other escapes and multiline
literals remain outside this preparation path.

The emitted guard matched a separate 44-unit seed client across 65
inputs. That client exposed the guard and scanned at offset three.
With both token layouts at packaged `-O0` and `-O2`, forcing movement
and failing each allocation in turn gave 469 observations per setting.
Failure withheld the answer. The incoming token and source remained
unchanged. Changing only the comparison to the quoted token `"D"`
exchanged the decisions on C and D after both `func` and `proc`.

In a separate bounded `collect` comparison the guard ran at its
actual site. We replaced one arm with an assertion that fails and
the other with `r.advance()`, keeping the loop and its semicolon
test. With the assertion on the statement path, `unit T func "C"`
reached `T` before failing and `unit T func "D"` stopped on `unit`.
Exchanging the arms stopped the former on `unit` and the latter on
`func`. This passed at all four document and session width pairs.
We still omitted the post-item `note_syntax` and returned an absent
chain after `during`. Both branch bodies remain open, starting with
[the two links passed to new_draft](Parser.cod#L4806).

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands at `-O2`. A saved command with the compile tail
reduced to status 37 wrote six changed missing-root reports byte for
byte, including adjacent escapes and multibyte text. Closed stderr
gave 74. A tab escape withheld replacement. The two unedited commands
each read 137 sources including 24 pcl through EOF, 2,094,600 bytes
for `cfe` and 2,094,582 for `cod`. Both stopped at preparation with
status 1 before a successor.

### Reuse delimiter nodes in parameter lists

At [9e4e039a](https://github.com/e-wrks/cod/tree/9e4e039ab89af416a00836b8b0305fdfaff93ef0)
both `symbol_method_head` and `installation_or_transfer` reached the
same [parameter list probe](grammar/heads/callables/Callables.cod#L86).
A comma inside square brackets leaves `(a[b,c](d))x` unseparated.
The outer comma in `(a[b,c],d)x` makes it separated. Both scans leave
the caller’s token on `x`.

The [selected slot](checking/Links.cod#L83) carries the computation
that owns it, even for a null pointer. An unbound arm tests the
offset. A bound arm saves the selected offset. When the probe pops
`outer`, it still needs the old head to link it into `spare`.
[Assignment](checking/Initialization.cod#L235) preserves this
distinction. The [first placement](ValueEmission.cod#L108) opens
lexical storage with the default four-byte links. Each access uses
its current backing. See CoD v0.12.2
[Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Storage.md#binding-access-and-placement)
and [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Regions.md#graph-edges-and-backing-movement).

A private 128-unit observer emitted the selected functions at both
input widths. At packaged `-O0` and `-O2` the two sibling groups needed
one eight-byte node. Reading `outer` instead of `spare` for reuse
needed two. Twenty-four nested groups needed 24. With source and
token together or separate, each growth moved the backing. Failing
each allocation in turn left the token on the opening delimiter,
released any live storage and withheld the answer. Reversing both
pointer declarations, the fields and the written initializers
preserved the results. A separate 39-unit seed client with the probe
and enum exposed passed nine comparisons.

In [the bounded statement test](grammar/heads/publication/Publication.cod#L253)
we kept the first two guards, then returned false from the probe
and after the `unit` branch of `starts_statement`. The arrow after
`unit T proc @x(a[b,c](d))` ruled out a statement. Replacing the
arrow with `x` let it through. The enclosing comparison also passed
with each allocation failure. The uncut probe still needs the
escaped quotes at [the C language marker](grammar/heads/publication/Publication.cod#L271).
Capturing local pointer slots in another full scope remains open.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands at `-O2`. Each read 137 sources including 24 pcl
through EOF, 2,094,202 bytes for `cfe` and 2,094,184 for `cod`.
Both stopped at preparation with status 1 before a successor.

### Keep two tokens across recursive lookahead

At [6d80f3b5](https://github.com/e-wrks/cod/tree/6d80f3b526d2a927a85c924c9382a3de86913709)
a 128-unit observer prepared [the first guard of `following_item`](grammar/heads/publication/Publication.cod#L255)
inside the `unit` branch of `starts_statement`, returning false after
each bounded prefix. [The scanner](grammar/heads/Names.cod#L83)
receives the [current value](checking/Sequence.cod#L30) of the
boundary after `behave`. Both `unit T behave @x` and
`unit T behave Name::@x` ruled out a statement. Replacing `@x`
with `9` in either accepted the statement in this comparison.
The view cases and each scratch allocation failure also passed.

Separate selections of `symbol_definition`, `begins_binding` and
`declaration_start` reached [`name_run`](grammar/heads/Heads.cod#L115).
[Checking](checking/Bodies.cod#L283) compares each selected formal's
role, type and access on a direct self call. [Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L985)
allows that edge in a condition of the same computation. It uses the
current function's slots while preparing the steps and restores the
previous function even on failure. Only completed functions can enter
the shared list. Each call prepares its own arguments in order under
CoD v0.12.2 [Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Calls.md#argument-binding-and-defaults).
This covers the direct recursion here. Mutual recursion remains open.

On the selected functions `T[U[V]];` left `word` on `V` and `after`
on `;`. Only `CatchTypes` of the two forms `NestedTypes` and
`CatchTypes` accepted `T[U)`. Exchanging just the two recursive
token arguments changed `T[U];` from true with `U` and `;` to false
with `]` and `U`. The runs at packaged `-O0` and `-O2` covered both
edge widths with shared and separate token backings, twenty nested
calls and a failing scan. A separate 35-unit seed client with
`NameRun` and `name_run` exposed confirmed the nested and catch cases.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands at `-O2`. Each read 137 sources including 24 pcl
through EOF, 2,080,001 bytes for `cfe` and 2,079,983 for `cod`.
The intact guard sequence still needs [`inputs`](grammar/heads/callables/Callables.cod#L86).
Both commands stopped at preparation with status 1 before a successor.

### Share completed functions in one read

At [bad79116](https://github.com/e-wrks/cod/tree/bad791162bce602caf0ecf99b41f585efda35e90)
the [two lookahead comparisons](#keep-both-lookahead-tokens-live)
reuse completed bodies in [one preparation graph](Preparation.cod).
The first emitted 684,943 bytes of LLVM with 128 functions for the two
widths together. Previously it needed 80,407,106 bytes and 11,942
functions. Its 26 calls to [`scan`](Lexer.cod#L136) per width now
reach one prepared scanner per width. Both widths can call the same
[`reserved`](TokenReader.cod#L83) on a synchronous byte span.

[Preparation](https://github.com/e-wrks/cod/blob/a0adf1e88d4a417d9d9e62531c0ccf9e8f68b25f/compiler/Values.cod#L1649) requires the selected body to be
the one in the declaring revision. Package, logical filename and
body ordinal locate it within this read. A new read or a distinct
interpretation in a receiving world needs its own preparation.
The result form, scalar or statement path and edge width must agree.
These calls use one width for incoming and allocated products. Each
site still prepares its actuals in order and checks the parameter
slots. Every invocation has its own locals and lexical lifetime.
Only after completing the body can another site reuse it.
See CoD v0.12.2 [Method definition keys](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Modules.md#method-definition-keys)
and [Callable selection and storage](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Calls.md#callable-selection-and-storage).

The comparison excludes members, supplied groups, installed contexts,
captures and specialized inputs from reuse. In particular the selected
predicates of [`rune_end`](../bundled/pcl/RuneInput.cod#L10) have no
runtime slots here. Sharing just by declaration would lose them.
The second lookahead comparison recognized `a::@a9` and rejected
`a::@9a`. Exchanging the two predicates at the symbol-name call
accepted both. Passing `symbol` twice accepted `a::@+` and rejected
both names. The unmodified word scanner still distinguished `unit if;`
from `unit f9;`. Both comparisons and their allocation failures passed
at packaged `-O0` and `-O2` with 4 and 8 byte input edges.

The protected read also shares `note_source` between the two file
outcomes. Using the function number for both sets of local names
made LLVM reject the second definition of `%size215`. Each
[notification](https://github.com/e-wrks/cod/blob/bad791162bce602caf0ecf99b41f585efda35e90/compiler/FileResponse.cod#L90) now gets its own number.
[Emission](https://github.com/e-wrks/cod/blob/bad791162bce602caf0ecf99b41f585efda35e90/compiler/ReadEmission.cod#L110) names its length separately from
guard lengths indexed by source position. In the bounded
[command comparison](../workloads/launch/commands.py) the calls at
372 and 439 reached `@fn215` with 1 and 0 respectively. A present
file reached status 37. Absence reported with status 1 on open stderr.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands at `-O2`. They read 137 sources each including
24 pcl through EOF, 2,078,560 bytes for `cfe` and 2,078,542 for `cod`.
The complete statement test remains pending at `following_item`.
Both commands stopped at preparation with status 1 before a successor.

### Keep both lookahead tokens live

At [4b96e589](https://github.com/e-wrks/cod/tree/4b96e589e92a9654d12ae9d7b27181b90fc9f853)
[`declaration_head`](grammar/heads/publication/Publication.cod#L17)
can place `next` and then `after` in the same invocation. The second
placement can move the first token. With `unit export func f` the
reached `func` is insufficient to decide the result. The rule still
needs to read `export` from the first token.

[Checking](checking/Sequence.cod) keeps the declaration of each
reached loan. An arm's uses still resolve within that arm.
[Preparation](Values.cod) selects the placement by declaration and
checks its full activation. [Emission](ValueEmission.cod#L98)
opens one backing at first use. Each reservation supplies its own
offset. The caller saves the answer and releases the current backing
before delivery. A failed second growth releases the first backing
without returning an answer. See CoD v0.12.2
[Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Storage.md#binding-access-and-placement)
and [Scalar result reception](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/ResultsAndCleanup.md#scalar-result-reception).

A private 44-unit seed client exposed both predicates and checked
that the input token stayed unchanged. A 128-unit production observer
kept the [statement test](grammar/heads/publication/Publication.cod#L472)
through the name and routine checks, then compared two continuations.

- Returning `declaration_head(source, token, "unit")` there gave false
  for `unit export func f` and `unit T (`, true for `unit T func f`,
  `unit T proc 界` and `unit T;`. The two local reservations grew the
  lexical extent from 8 to 32 to 56 bytes.
- Keeping both local placement sites of `starts_statement` gave false
  for `unit T;` and `unit T`, true for `unit T func f`. This comparison
  used true at the `following_item` decision and bypassed
  `declaration_start` to test the next spelling against `(` directly.
  The intact predicate still stops at `following_item`.

Packaged LLVM at `-O0` and `-O2` with 4 and 8 byte input edges passed
96 and 60 checks respectively per configuration, including each
allocation failure, moving growth and the unchanged caller bytes.
Preparing the first comparison for both widths emitted 80,407,106
bytes of LLVM with repeated scans. Sharing those bodies must preserve
each call's selected inputs, including the predicates of `rune_end`.

Both `-O2` commands built with
[the verified seed](../translator/README.md#store-target-access-in-a-method-result)
read 137 sources including 24 pcl through EOF. The totals were
2,073,563 bytes for `cfe` and 2,073,545 for `cod`. Both stopped at
program preparation with status 1. No successor was produced.

### Restore cuts with a bare deferred write

At [34eb7058](https://github.com/e-wrks/cod/tree/34eb7058b765ebc4175847cb135a6c3a3bae6e6d)
[`during`](../bundled/pcl/Parsing.cod#L46) saves `run.cuts` on entry
and registers `defer { run.cuts <- previous }`. CoD v0.12.2 gives
[normal tails a void context](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context).
The transfer still writes the field. Only its result is discarded.
An explicit return keeps its own destination. See
[Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/ResultsAndCleanup.md#deferred-registration-and-execution).

[Entry](Entry.cod#L585) retains the destination, marker and right operand
from the bare transfer or the earlier explicit discard. Both use the
[same registration](#register-the-cut-restoration). The [cleanup](ValueEmission.cod#L1079)
reads the live slot and resolves the session against its current backing.
A delayed group with attached handlers stays pending. Ignoring a
`finally` that writes 12 would leave the restored count in place.

A private 128-unit observer prepared the selected `collect` with the
supplied parser reduced to a local return, rejection or a failing
assertion. It omitted the later syntax note and returned an absent
chain after `during`. The callback path set cuts to 781 in `succeed`.
Writing 31 to `previous` after registration made scratch release see
31 on all three departures. A failed scratch growth before entry left
4,294,967,301 intact. The bare write, its explicit discard and the
bare write in a delayed full scope agreed at packaged `-O0` and `-O2`,
crossing 32 and 64 bit document and session edges. Adding `finally`
to any form with a write of 12 or 31 withheld emission in all six cases.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
generated identical C++ trees for each command before and after removing
the three deferred discards. A separate seed-built client observed
`during` restore 7 after a cut to 8 and [`with_recovery`](../bundled/pcl/Choice.cod#L412)
restore 7 after the parser saw zero and wrote 19. The conditional in
[`returning_child`](../bundled/pcl/Parsing.cod#L127) is outside the
one-transfer production path. A direct seed demand on that helper
still stops at an unsupported deferred operand with either spelling.
Both `-O2` commands read 137 sources including 24 pcl to EOF,
2,071,375 bytes for `cfe` and 2,071,357 for `cod`. Both stopped at
program preparation with status 1. No successor was produced.

### Look ahead without consuming the current name

At [0f776aed](https://github.com/e-wrks/cod/tree/0f776aedef508ce321de2998a057a78a377c7eb4)
a private 128-unit observer followed the unedited entry through
[statement selection](grammar/heads/publication/Publication.cod#L472)
to the selected [name_form](grammar/heads/Names.cod#L45). It prepared
that invocation with `active_result` and emitted its functions. The
surrounding statement test still stops at the first local lookahead
in its `unit` branch.

Each reached `new_lexeme` here places a distinct token in its own
caller's lexical storage. The same [fixed loan](checking/Locals.cod)
supplies a field read or a procedure argument. A repeated scan saves
`next.past` before overwriting `next`. The operator check uses
[the selected getter](Lexer.cod#L17) on the effective receiver,
including its actual `byte_distance` call. See CoD v0.12.1
[Member selection and receiver access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#member-selection-and-receiver-access)
and [Scalar result reception](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#scalar-result-reception).
Each scalar return saves its answer before the common cleanup.
A failure skips delivery. The current preparation admits one such
local product per activation and restricts these direct lexical
operands to scalar fields, whose layout is independent of link width.

Packaged LLVM at `-O0` and `-O2`, each with 4 and 8 byte input
edges, gave these results. The observer placed the source and token
at different offsets in one backing, moved each scratch on growth
and checked release order before receiving the answer. It repeated
each case with failure at every reached allocation.

- `if.` returned Neither without allocation. `func .`, `界 #a` followed
  by LF and `[`, and `a <-:+` returned Dotted, Bracketed and
  WrittenDestination. The incoming token and source stayed unchanged.
- `M::@tag`, `M::action x =` and `M::(+)(` returned SymbolUse,
  LocalAction and CallHead. The latter two used two live scratch
  owners. A failed inner growth released both in reverse order.
- The original and a kind-last Lexeme each passed 89 observations
  per setting. Adding an assertion against a dot after the scan
  withheld the answer on that path and passed all 89. Changing only
  the getter's second endpoint to `self.first` let `M::(!)(x)` reach
  CallHead with an additional allocation and growth, 91 observations.

Both `-O2` commands built with
[the verified seed](../translator/README.md#store-target-access-in-a-method-result)
read 137 sources including 24 pcl to EOF, 2,070,629 bytes for `cfe`
and 2,070,611 for `cod`. Both stopped at preparation with status 1.
No successor was produced.

### Run the declaration loop on the delivered Reader

At [5a5d15af](https://github.com/e-wrks/cod/tree/5a5d15af5ac4a197622386058b4b7a7a2bf1b51e)
the [loop](Parser.cod#L4849) runs inside the full body invoked by
`delivered`. The first look delivers a Reader to that invocation.
The call to `declarations` passes that same record. Each test sees the
current token, including after [`advance`](TokenReader.cod) has replaced
its contents. [The supplier](GroupCalls.cod) also keeps the fixed
Pending loan beside the incoming loans and scratch token. All retain
their controllers and offsets. See CoD v0.12.1
[Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access)
and [Borrowing a lexical record](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#borrowing-a-lexical-record).

A private 128-unit observer exercised emitted [collect](#supply-the-reader-from-collect)
with three temporary edits in the compiler input.

- Replace the `starts_statement` branch and its alternative by
  `r.advance()`. Keep the initial flag, semicolon test, second advance
  and [end-of-input call](#merge-only-the-missing-expectations).
- Omit the `note_syntax` call immediately after `item`.
- Replace the walk after `during` with `return null in N`.

Empty input yielded EmptySuccess. Trivia or a word advanced the
cursor and yielded ConsumedSuccess. Adding `assert initial` before
the replacement advance let `a;` pass and failed on the second visit
for `a;;`. Selecting comma in place of semicolon exchanged the results
for `a;` and `a,`. Checking only the final cursor would miss a skipped
second advance. All three versions ran at packaged `-O0` and `-O2`
across 15 ranges, both widths of N and P independently, with source
in N or separate, movement on growth and each allocation failure.
On release the scratch still held the expected token and the wide
cut count was already restored. Failure withheld the returned link.

The committed group remains uninvoked. This bound checks the
callee’s local uses and excludes uses of the document inputs, nested
groups and additional placements that need another layout. Clearing
`unit.last` directly or through a helper and clearing `pending.latest`
each withheld emission. The actual declaration dispatch, notification
and remaining walk still need work.

Both `-O2` commands built with
[the verified seed](../translator/README.md#store-target-access-in-a-method-result)
read 137 sources including 24 pcl to EOF, 2,063,627 bytes for `cfe`
and 2,063,609 for `cod`. Both returned 1 at preparation without a successor.

### Merge only the missing expectations

At [176eb903](https://github.com/e-wrks/cod/tree/176eb903ea5d7367d5fd540a20c605d95c15fcc2)
a private 128-unit observer followed the unedited compiler input to
[`end_of_input`](../bundled/pcl/Choice.cod#L130) and emitted that entire
operation. [`merge_items`](../bundled/pcl/WorkingDiagnostics.cod#L111)
walks the incoming list. Each invocation starts with a fresh membership
flag. [`contains`](../bundled/pcl/WorkingDiagnostics.cod#L100) searches
the current list, comparing spellings only for equal kinds. The first
walk advances its second argument, the search advances its first.
Reusing the earlier arguments would repeat the same comparison.

[Body checking](checking/Bodies.cod) recognizes a direct call back to
the same selected body on the current path. The supported calls have
matching closed product parameters under one owner role and return
Boolean or void. Each edge keeps its own actuals, access and grants.
[Preparation](Values.cod) lays out the formals before preparing the
steps. A recursive statement or return can then target that function.
Only a completed body joins the prepared list. Other cycles and
unsupported dependencies stay pending. This adapts the order of
[earlier body demands](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/booter/cod/semantics/DeclarationDemand.cod#L100-L111)
without importing the historical tables or tools. See CoD v0.12.1
[Method definition keys](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Modules.md#method-definition-keys)
and [Matching and control](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#matching-and-control).

The terminal case in the search returns from either arm.
[`compare_bytes`](../bundled/pcl/DiagnosticByteOrder.cod#L10) uses
unsigned octets and returns the selected ByteOrder member. With packaged
`-O0` and `-O2`, both P widths and shared or separate source storage,
an eleven-item continuation included EndOfInput, repeated spellings at
different offsets, unequal kinds, prefixes, NUL, FF and UTF-8. The
emitted operation inserted each missing pair once. Every successful
reservation moved P. Failure at each reservation preserved earlier
writes and skipped the final clear. Reversing both functions' parameter
orders and corresponding arguments kept the results. Selecting Before
or After in place of Equal changed them according to byte order, and a
search limited to the head admitted duplicates. The [single-item ranges and hint states](#borrow-the-matched-continuation)
also passed with the full merge.

The [bounded collect](#supply-the-reader-from-collect) and three write
variants passed separately. Both `-O2` commands built with
[the verified seed](../translator/README.md#store-target-access-in-a-method-result)
read 137 sources including 24 pcl to EOF, 2,055,836 bytes for `cfe`
and 2,055,818 for `cod`. Both returned 1 at preparation. The full
declaration loop and successor build remain open.

### Borrow the matched continuation

At [25347e82](https://github.com/e-wrks/cod/tree/25347e82b03aeb24ee2d7f3b8638f75cbe755663)
[`include_continuation`](../bundled/pcl/Choice.cod#L119) can pass the
current item to [`add_missing`](../bundled/pcl/WorkingDiagnostics.cod#L126).
The two offset comparisons guard the match. The present arm borrows the
item readonly in P. The diagnostic grants allocation in the same P.
Clearing the continuation changes the session field. Rereading that
field for the argument would lose the target.

[Checking](checking/Sequence.cod) associates each arm with its own
subject. [Preparation](Values.cod) keeps the received offset in a local
slot and passes the original controller with it. A projected array going
to `prepend_item` also needs its offset, even for an empty spelling.
A synchronous byte comparison can use the current span. See CoD v0.12.1
[Matching and control](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#matching-and-control)
and [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#graph-edges-and-backing-movement).

A private 128-unit observer prepared `end_of_input` with only the body
of `merge_items` reduced to `prepend_item(diagnostic, item.kind, item.bytes)`.
With packaged `-O0` and `-O2`, both P widths and shared or separate
source storage, equality changed only the outcome to EmptySuccess.
On remaining input a missing hint or a different hint offset skipped
the third reservation and cleared the continuation. A matching hint
prepended its label ahead of EndOfInput. Every successful reservation
moved P. Failing the third left EndOfInput at the head and skipped the
final clear. Adding a clear before `add_missing` kept that earlier clear
on failure and still delivered the same label on success. The intact
recursive merge stopped preparation before emission.

The [bounded collect](#supply-the-reader-from-collect) and its three
write variants passed. Both `-O2` commands built with
[the verified seed](../translator/README.md#store-target-access-in-a-method-result)
read 137 sources including 24 pcl to EOF, 2,048,417 bytes for `cfe`
and 2,048,399 for `cod`. Both returned 1 at preparation without a
successor.

### Copy the spelling into the diagnostic owner

At [2de905dc](https://github.com/e-wrks/cod/tree/2de905dc9af918306874cda9ee953a0fd778ff4f)
production emits the whole [`expected_failure`](../bundled/pcl/WorkingDiagnostics.cod#L284)
method selected on the compiler input. The [reset](#reset-a-diagnostic-and-prepend-an-expectation)
clears the old lists before either allocation. `record_expectation`
allocates a present array even for the empty end-of-input spelling.
Its loop copies bytes from the incoming string. A second reservation
for the list item can move that array before the new head is stored.

[Preparation](Values.cod) keeps the granting diagnostic input for
this local buffer. The spelling arrives as a counted string.
[Byte allocation](InputEmission.cod) takes the selected fill, with
zero still required by the checked file operation. [Indexed stores](ValueEmission.cod)
share the receiver, bounds check and base reload with the line index.
The element determines the stride and store width. See CoD v0.12.1
[Bounds and indexed destinations](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Collections.md#bounds-and-indexed-destinations)
and [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#graph-edges-and-backing-movement).

Two private 128-unit observers exercised the emitted operations at
packaged `-O0` and `-O2` with both session widths, shared or separate
source storage, movement on every successful reservation and forced
failure at each reservation.

- The intact method copied a label containing UTF-8 and NUL and a
  66,001-byte label. EndOfInput kept zero bytes even for nonempty
  text. A copy starting at index 1 preserved fill 173 in the first
  cell of a nonempty array. Increasing the requested label size by one
  reached the source bounds failure before inserting an item.
- In a copy of [Choice](../bundled/pcl/Choice.cod#L119) with only the
  final clear left in `include_continuation`, equality changed only the
  outcome to EmptySuccess. On mismatch both allocations preceded the
  clear and EmptyFailure. Either failure preserved the continuation and
  the earlier reset. Changing the count to 7, kind to Label and spelling
  to `界` changed the span and item accordingly. The intact continuation
  match and merge still prevent preparation of the complete input check.

The [bounded collect](#supply-the-reader-from-collect) and its three
write variants passed. Both `-O2` commands built with
[the verified seed](../translator/README.md#store-target-access-in-a-method-result)
read 137 sources including 24 pcl to EOF, 2,040,966 bytes for `cfe`
and 2,040,948 for `cod`. Both returned 1 at preparation without a
successor.

### Reset a diagnostic and prepend an expectation

At [a4e539c7](https://github.com/e-wrks/cod/tree/a4e539c75478621f6fe69b96f89eb512166b7354),
the final [input check](../bundled/pcl/Choice.cod#L130) in
[`declarations`](Parser.cod) selects
[`expected_failure`](../bundled/pcl/WorkingDiagnostics.cod#L284)
when the offset differs from the source size. A bare return from
`set_unexpected` still lets `reset_failure` clear both old lists.
The enclosing equality case returns success before any of this work.

The [statement check](checking/Sequence.cod) follows the selected
`record_expectation` through allocation, `copy_spelling` and
`prepend_item`. The diagnostic parameter grants placement for the
local bytes in P. [Initialization](checking/Initialization.cod)
checks the array shape and the common owner role of the two parameters
in `prepend_item`. [Preparation](Values.cod) stores the offset of
the count header in `ExpectedItem.bytes`. A zero count there would
lose the target on an empty spelling. See CoD v0.12.1
[Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#binding-access-and-placement)
and [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#graph-edges-and-backing-movement).

A private 128-unit observer produced two separate LLVM comparisons
at packaged `-O0` and `-O2` for both session widths.

- With `expected_failure` shortened just after `reset_failure`, nine
  ranges and counts covered the early return at or beyond the end,
  zero count below the end, clipping and both clears.
- From the unedited input, `prepend_item` retained spelling offset 96
  for counts 0 and 5, and previous link 0 or 64 after movement.
  Failed reservation left that head intact. The combined operation
  still needs to execute the spelling allocation and copy after reset.

[Bounded collect](#supply-the-reader-from-collect) and its three write
variants passed. Both `-O2` commands built with
[the verified seed](../translator/README.md#store-target-access-in-a-method-result)
read 137 sources including 24 pcl through EOF, 2,038,372 bytes for
`cfe` and 2,038,354 for `cod`. Both stopped at preparation with status 1
and no successor. Checking the continuation match remains open.

### Test the same reader after advancing

At [eca5babd](https://github.com/e-wrks/cod/tree/eca5babd6584e061b7166b30df56ef638a5f3255)
production emits the two [selected methods](#check-the-reader-methods-at-a-semicolon)
on the delivered [Reader](grammar/reader/Reader.cod). A second test must
see any token change made by the first advance. [Preparation](Values.cod)
passes the record before the explicit arguments and uses the selected
component's declaration position for both delivery and access.
[Emission](ValueEmission.cod) reads the controller and offset from
that slot and resolves the current base for each access. Saving the
token contents at delivery would repeat the old test. See CoD v0.12.1
[Lexical records](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#lexical-records)
and [Member selection and receiver access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#member-selection-and-receiver-access).

A private 128-unit observer took the selected reader, test and advance
from the unedited `cfe` input. The emitted LLVM ran at packaged `-O0`
and `-O2` with both session widths. Seven texts including a damaged
comment exercised repeated calls with moved storage. Reversing the
labelled returns alone and then also exchanging the source and token
declarations preserved the observations.

A separate copy shortened [`declarations`](Parser.cod) to two guarded
advances after its initial local. Two semicolon tests reached the word
at bytes [3,7) in `;; word` and [2,6) in `; word`. Changing just the second
test to a comma advanced twice on `;,word`, stopped on the second
semicolon at [1,2) in `;;word` and advanced only once on `,word`.
The complete loop, its request handling and the final input check
remain outside this execution.

The [bounded collect](#supply-the-reader-from-collect) and its three
document write variants still passed. Both commands built at `-O2`
with [the verified seed](../translator/README.md#store-target-access-in-a-method-result)
read 137 sources including 24 pcl to EOF, 2,034,962 bytes for `cfe`
and 2,034,944 for `cod`. Both stopped at preparation with status 1
and no successor.

### Check the reader methods at a semicolon

At [625e2ea0](https://github.com/e-wrks/cod/tree/625e2ea08a383e5c4a7c29342e3b61ea0b292b7d),
the production checker follows `if (r.at(";")) { r.advance() }` in
[`declarations`](Parser.cod). Both [methods](grammar/reader/Reader.cod)
receive the same reader. The first reads the token through a readonly
receiver and passes the supplied text to `spells`. The second can
write the run and token, even though neither owner grants allocation
to that method. [`TokenReader.advance`](TokenReader.cod) supplies the
current `token.past` to `move_cursor` before `look` replaces the token.

[Formation](Formation.cod) joins receiver methods on the nominal
view and [records the owner roles](formation/Methods.cod) of `self`.
[Selection](checking/Calls.cod) uses the effective receiver and
explicit inputs. Only the winner is checked for a Boolean test or a
void call. The selected [method body](checking/Bodies.cod) has its own
activation for nested calls. The loop ends with a separate
`end_of_input` call outside the guard. See CoD v0.12.1
[Member selection and receiver access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#member-selection-and-receiver-access)
and [Lexical records](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#lexical-records).

A private 128-unit observer on the unedited `cfe` entry returned 82
through `spells` to `named` and through the cursor update to `scan`.
An alias for `Reader`, renamed parameters and a competing `at(UInt64)`
in either order kept 82. Replacing the inner `advance` by `look`
gave 111 and changing just the cursor operand to `first` gave 118.
A separate 74-unit seed client at packaged `-O2` returned 83 on
five texts. One conditional advance on `;;` retained the second
semicolon at byte 1. On `;  word` it reached the word at byte 3.

The [bounded collect comparison](#supply-the-reader-from-collect)
and three document write variants passed at packaged `-O0` and `-O2`.
They stop before the loop. Both commands rebuilt with
[the verified seed](../translator/README.md#store-target-access-in-a-method-result)
at `-O2` read 137 sources including 24 pcl to EOF, 2,030,536 bytes
for `cfe` and 2,030,518 for `cod`. Both stopped at preparation with
status 1 before publication. Production execution of the methods
and complete checking of the declaration bodies remain open.

### Read the token in the declarations loop

At [1fe9cc38](https://github.com/e-wrks/cod/tree/1fe9cc3899e7e21bb9a5dcac766dfd683172c6e5),
the production checker follows [`declarations`](Parser.cod) through
`while (r.token.kind != (End:TokenKind))`. It selects the token
component, follows the named return of [`current_reader`](grammar/reader/Reader.cod)
through the forwarding return of `reader` and retains the fourth
actual input. A role alone cannot identify a target. The same loop
passes both the run and the issue under P to `module_statement`.

[Component selection](checking/Views.cod) and [projection](checking/Scalars.cod)
use a common representation for loans through a formal or an installed symbol.
The former records the receiving formal and its role. The latter
records the qualified read and its installing scope. Each use retains
target access and the allocation grant separately. See CoD v0.12.1
[Lexical records](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#lexical-records)
and [Borrowing a lexical record](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#borrowing-a-lexical-record).

A private 128-unit observer checked the intact `cfe` entry. It returned
82 for the guard, both arguments to `starts_statement`, the four
components supplied to `module_statement` and the other branch passing
the original request handler, reader and local Boolean to `declaration`.
The handler and receipt both retain the particular full invocation
inside `collect`. Reversing the named return kept 82. Adding a second
token field supplied by the same input kept 82 until the guard used
the other field (205). Supplying the same token as arguments four
and five kept 82 until changing just the return or the forwarding
argument to select five (204).

[Checking the sequence](checking/Sequence.cod) reaches
`initial <- false` and leaves the nested branch on `r.at(";")`
pending. Its body, the later `end_of_input`, complete callee bodies
and execution of this loop remain open. The [bounded collect
comparison](#supply-the-reader-from-collect) still ends before
`declarations`. All four variants passed at packaged `-O0` and `-O2`.
Both commands rebuilt with [the verified seed](../translator/README.md#store-target-access-in-a-method-result)
at `-O2` read 137 files including 24 pcl through EOF, 2,026,383 bytes
for `cfe` and 2,026,365 for `cod`. Both returned 1 at preparation and
published no successor.

### Borrow the reader at declarations

At [486a8557](https://github.com/e-wrks/cod/tree/486a855760acdee74bc734238e4935fe6250fbc7),
the production checker follows the [call to declarations](Parser.cod)
in the full body supplied to `item`. Its second argument borrows
[the reader](grammar/reader/Reader.cod) received by that invocation.
The source witnesses I, the run witnesses P and the token witnesses L.
The writable run and issue share P. The token is writable even
though L supplies no allocation grant to `declarations`.

[Formation](formation/Methods.cod) keeps the nominal head and ordered
roles for a formal and a result. [Checking](checking/Calls.cod) pairs
those roles with the actual loans, compares every occurrence of a
shared owner and checks authority at the use. The first argument,
a request handler, captures the particular full invocation inside
`collect`. Its use of `committed` reaches an earlier formal whose
supplier is `parse_source`. See CoD v0.12.1 [Lexical records](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#lexical-records),
[Reception under a view binder](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#reception-under-a-view-binder)
and [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access).

A private 128-unit observer on the intact `cfe` entry returned 82.
It checked the supplied invocation, receipt, roles and the shared
document grant behind `unit` and `pending`. Renaming or reordering
the binders preserved selection, as did a sibling taking a different
view or a niladic callback. A competing `Reader[L,P,L]` must fail to
match because the source and token here have distinct owners.
Both declaration orders selected the original. The case exposed a
missing comparison between positions within one record.

The [bounded supplier](#supply-the-reader-from-collect) and all three
document write variants passed again at packaged `-O0` and `-O2`.
Both commands built from [the verified seed](../translator/README.md#store-target-access-in-a-method-result)
at `-O2` read 137 sources including 24 pcl through EOF, 2,015,034 bytes
for `cfe` and 2,015,016 for `cod`. Both returned 1 before publication.
The new check stops at the call. Component reads, the declaration loop
and execution of its request handler remain open. The seed accepts
the shared role comparison in a local Boolean initializer. Placing
that inline callback directly under a negated condition remains a
peripheral translation limit.

### Supply the reader from collect

At [19e77b6a](https://github.com/e-wrks/cod/tree/19e77b6a9ec46462ccdfae1f07e4af8df750ee81),
[collect](Parser.cod) prepares its own storage before entering
`during`. The checked `Unit` input grants allocation for the twelve
links of `Pending` in N. The session in P can have a different link
width. The [token](TokenReader.cod) belongs to the lexical activation
of `collect`, even while another full body is running.

[Preparation](Values.cod) uses the same [slot positions](GroupCalls.cod)
to supply and borrow the fixed targets. Each loan keeps its controller
and offset. In particular, reserving `Pending` can move the very source
the callback will read. [Emission](ValueEmission.cod) holds the result
through cleanup, releasing the current lexical backing after the
registered cut restoration and before returning to the caller.
See CoD v0.12.1 [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#graph-edges-and-backing-movement)
and [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access).

A private 128-unit observer used the [same bounded callbacks](#restore-the-cut-count-after-the-supplied-body)
and replaced the walk after `during` with `return null in N`.
The emitted call ran at packaged `-O0` and `-O2` with independent
32/64-bit N and P and default lexical width. The source and lines
were either in N or in separate storage. A private allocator moved
each successful growth and poisoned the old storage.

- The twelve nulls occupied 48 or 96 bytes according to N. From
  either 0 or 8 in `" #abc\n  foo"` the token was a word at [8,11).
  A damaged byte inside a comment was malformed at [2,4).
  Successful return delivered absence after releasing the token.
- A cursor beyond the end failed after updating the token bounds.
  The caller's result remained 777. Failure at each of the three
  allocations also preserved that slot and skipped the callback.
  Failed token growth left the original header to release.
- A helper clearing `unit.last` before or after `Pending` must
  use the document's width. At `1da21b21` it used the session's
  width. A 64-bit session could write past a 32-bit document.
  With the forwarded product role selected in the caller, the
  helper cleared only bytes [56,60) or [112,120) relative to the
  unit. Clearing `last_fixity` after growth also passed. A single
  helper needing both product widths stayed pending. The captured
  reader still admits only session products and the lexical token
  alongside its array input.

Both [seed-built commands](../translator/README.md#store-target-access-in-a-method-result)
at packaged `-O2` read 137 sources including 24 pcl through EOF,
2,008,687 bytes for `cfe` and 2,008,669 for `cod`. Both returned 1
before publication. The actual `declarations` call, `note_syntax`
and the walk over pending entries still prevent a complete `collect`.

### Restore the cut count after the supplied body

At [2ef708eb](https://github.com/e-wrks/cod/tree/2ef708eb02e7a9a5dcdbff6a589869297b74a32b),
[during](../bundled/pcl/Parsing.cod) reads `run.cuts` into
`previous`, registers a grouped write and receives the current
input. After successful receipt it installs that record for
the invocation. The outer body supplied by [collect](Parser.cod)
passes the installation to `item`. The inner body uses the same
lexical environment because [preparation](GroupCalls.cod)
establishes the same supplying activation and visible fixed loans.

[Emission](ValueEmission.cod) preserves the pending result at
the scope exit. If registration ran, the write reads the current
slot and resolves the target through its current controller.
The association remains available through this work. Returning
leaves the caller's own association intact. This covers one
nonfailing field write in the installing scope. Further registrations
and cleanup that can itself fail remain open. See CoD v0.12.1
[Effect installations in here callbacks](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#effect-installations-in-here-callbacks)
and [Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#deferred-registration-and-execution).

A private 128-unit observer prepared the selected call with
the outer body ending after `item` and the inner one after
`view r := reader(source, run, issue, token)`. The harness
provided the supplier's loans and ordinary inputs to `during`.
Both session link widths passed at packaged `-O0` and `-O2`.

- The real read preserved the previous token and session observations
  with distinct or shared runs. Starting beyond the end failed after
  the two token bounds changed. The read did not publish a view.
- In a private variant `succeed` wrote 91 to the installed session's
  cut count. The caller saw its original 4,294,967,367 after the read,
  a handled rejection or an assertion failure. Assigning 31 to
  `previous` just after registration gave 31 on all three paths.
  A directly annotated literal in the deferred write stayed pending.

Both commands built with the [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2`. Each read 137 sources including
24 pcl through EOF, 1,991,126 bytes for `cfe` and 1,991,108 for
`cod`. Each returned 1 before publication. Preparing the supplier's
own storage and the continuations through `declarations`,
`note_syntax` and the final walk in `collect` remains open.

### Carry the supplier’s fixed loans into the reader

At [ebd232da](https://github.com/e-wrks/cod/tree/ebd232dae643d121c8dfd4956b86f22abe6d5fcf),
the full body supplied by [collect](Parser.cod) can call
[reader](grammar/reader/Reader.cod) through
[item, child and delivered](../bundled/pcl/Parsing.cod). Its
source, session, issue and token come from the supplying activation.
The installing scope supplies the active record for `succeed` and
the progress check. These can refer to different sessions.

[Checking](checking/Sequence.cod) keeps the invoked input with
the body's computation. Each relay passes the environment of
the selected formal. [Preparation](GroupCalls.cod) selects each
fixed loan by the original input or the visible declaration. In
the private environment, supplier input positions precede the
visible fixed references, starting with the most recent.
[Emission](ValueEmission.cod) reads a controller and offset
at the argument site. The destination for the reader result
has one slot per [declared component](checking/Views.cod).
`look` runs before `current_reader` delivers the view.
See CoD v0.12.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access),
[Effect installations in here callbacks](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#effect-installations-in-here-callbacks)
and [Reception under a view binder](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#reception-under-a-view-binder).

A private 128-unit observer prepared the selected `item` with
its innermost supplied body ending immediately after the reader
binding. The harness supplied both records. At packaged `-O0`
and `-O2` with both session link widths, moving the backings and
exchanging the source and issue parameter positions preserved
these results.

- On `" #abc\n  foo"` the captured session advanced from 0 to 8
  and the lexical token held Word [8,11). A distinct active
  session recorded EmptySuccess. Sharing the captured session
  gave ConsumedSuccess. Starting at 8 gave EmptySuccess.
- Starting at 12 in the same eleven bytes failed after writing
  [12,12) and before changing the token kind. The active
  session retained the earlier effects of `succeed`. No reader
  result was delivered. Empty input, trailing trivia, a malformed
  comment and a multibyte word also matched the expected fields.
- With two lexical tokens in one owner, changing only the selected
  reference changed which token received the scan. The other
  token and its surrounding bytes stayed unchanged.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Each read 137
sources including 24 pcl files through EOF, 1,983,524 bytes for
`cfe` and 1,983,506 for `cod`. Both returned 1 before publication.
The outer call to `during`, its deferred restoration and the
continuations through `declarations` and `note_syntax` still need
lowering. Rebindable captures need live slots.

### Return to the installing call on rejection

At [8bf83742](https://github.com/e-wrks/cod/tree/8bf83742651c64b618caebb4a3ea39883a282766),
[delivered](../bundled/pcl/Parsing.cod) installs a single-brace
body for `Parsing::@reject`. Its return goes to this invocation
of `delivered`. A return in the double-brace body supplied by
[collect](Parser.cod) completes that body and resumes the statement
after `parse()`.

[Formation](Formation.cod) retains the admitted niladic bottom
symbol's declaring cap and member site. It has no product spelling
to resolve. The local resolution limit for typed value and view
contracts remains. [Checking](checking/Effects.cod) searches the
invocation path for the nearest matching completed installation,
as it does for active view reads. [Preparation](GroupCalls.cod)
matches the invoked formal at its statement and the live handler
at the selected departure.

Each prepared [full group](Values.cod) has its own function and
local slots. Its [exit](ValueEmission.cod) joins failure, normal
completion and outward return. The caller checks success first.
Only a successful zero destination resumes the normal continuation.
A matching nonzero destination selects the installed answer. This
uses a fresh identifier per prepared installation on the current
nonrecursive path. A recursive activation needs its own destination.
The group has no deferred work in this subset. See CoD v0.12.1
[Bottom-returning here symbols](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#bottom-returning-here-symbols),
[Effect installations in here callbacks](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#effect-installations-in-here-callbacks)
and [Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#deferred-registration-and-execution).

A private observer built with intact pcl kept `item`, `child` and
`delivered` intact in the compiler input. It replaced the innermost
supplied body in `collect`, selecting Parsing for the qualified use.
The harness supplied the active record. Both widths passed at
packaged `-O0` and `-O2`.

- Empty completion, a bare return and a conditional early return
  gave EmptySuccess. A terminal `behave Parsing::@reject()` gave
  EmptyFailure, also under a cap alias. Reversing the handler and
  continuation literals reversed the corresponding results.
  A failing assertion bypassed both answers in either version.
- Direct and nested local declarations both ran after a correction
  to keep group locals when excluding the supplier's parameters.
  A different cap's `@reject`, a conditional rejection and the
  unedited body with lexical captures remained pending.

With the [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2`, both commands read 137 sources
including 24 pcl through EOF, 1,973,719 bytes for `cfe` and
1,973,701 for `cod`. Both returned 1 before publication.
The next call needs the supplier's source, run, issue and token
for the [lexical reader](grammar/reader/Reader.cod).

### Pass the active session into item and child

At [cb6bdcd0](https://github.com/e-wrks/cod/tree/cb6bdcd04b4086d11b78287418d43d48a8d4d13c),
[item](../bundled/pcl/Parsing.cod) selects the run from its active
input. [succeed](../bundled/pcl/Checkpoint.cod) receives the chosen
controller and offset in an ordinary formal. Reading the installation
again inside a helper could substitute a different session after a
nested installation.

[Arguments](checking/Sequence.cod) and [projections](checking/Scalars.cod)
share the component slot. [Preparation](Values.cod) requires the
installing scope to agree at each direct use. It can pass that record
to another call that needs it. A caller with no direct use still
cannot relay a required installation. The callback supplier remains
separate. Passing a bound group does not execute it.
[Emission](ValueEmission.cod) keeps the call on its own control path.
See CoD v0.12.1 [Effect installations in here callbacks](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#effect-installations-in-here-callbacks)
and [Bottom-returning here symbols](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#bottom-returning-here-symbols).

A private 126-source observer built with intact pcl selected
`borrow_input` and `item` in variations of the compiler input.
The harness supplied the installed record explicitly. At packaged
`-O0` and `-O2`, both edge widths, it alternated two sessions
in one backing and moved it before every call.

- Ending `item` before `child` cleared retry and recovery and set
  EmptySuccess. The continuation and other bytes stayed unchanged.
  A separate run with the writes forwarded to another helper
  through the session formal kept the ordinary argument throughout.
- Keeping `item` and `child` intact and reducing `delivered` to
  true or false, with or without first moving from 4,294,967,301
  to 4,294,967,307, gave the four corresponding parse outcomes.
  An assertion inserted in `failed` stopped the true path.
  False with progress skipped both calls. False without progress
  reached the later assertion.

The original `delivered` still stops preparation at the handler
and supplied invocation. These comparisons do not execute the
rejection transfer. With the [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` each intact command read 135 sources
including 24 pcl through EOF, 1,959,575 bytes for `cfe` and
1,959,557 for `cod`. Both returned 1 without a successor.

### Read the installed parsing session

At [d0d50784](https://github.com/e-wrks/cod/tree/d0d5078456390bd9280669f2929bd43a071d85cf),
[child](../bundled/pcl/Parsing.cod) needs the current session
offset before and after delivery. The second read can give a different
answer even though the same record remains installed. The same applies
to the failure test on the current outcome.

[Checking](checking/Scalars.cod) gives each projected component
an implicit slot at its expression in the executing routine. The
[loan](checking/Views.cod) identifies the selected installation,
the delivered record and the exact component. A formal borrowing
the same target remains an ordinary parameter.
[Preparation](Values.cod) requires the supplying scope's installation
and receipt to agree with the loan. [Emission](ValueEmission.cod)
takes the installed record explicitly and reads the controller and
offset at the component's declaration index. Ordinary field access
then uses the current backing. See CoD v0.12.1
[Effect installations in here callbacks](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#effect-installations-in-here-callbacks)
and [Borrowing a lexical record](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#borrowing-a-lexical-record).

A private 126-source observer selected `borrow_input`, `offset`
and `failed` on the actual `cfe` path. Preparation with the
child's own scope in place of the installer declined the offset
read. A harness ran the emitted functions with both edge widths
at packaged `-O0` and `-O2`.

- Two contexts borrowed sessions at offsets 64 and 208 in one P.
  Passing the first, second and first again gave 8, 3 and 8.
  After moving P and editing both sessions the reads gave
  4,294,967,301 and 2. Only the two failure outcomes tested true.
- Reversing the run and issue declarations or the written labels
  independently preserved the answers. A conditional reading
  outcome before choosing between two offset reads also passed.
  The harness supplied each record explicitly. This leaves the
  surrounding installation, callback and restoration to execute.

Both commands built at `-O2` with the [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++. Each read 135 sources including 24 pcl
through EOF, 1,956,681 bytes for `cfe` and 1,956,663 for `cod`.
Both returned 1 before publishing a successor.

### Deliver the borrowed reader fields

At [9a541a8e](https://github.com/e-wrks/cod/tree/9a541a8eba10ebee4e8229cb317a63f63e06917b),
[reader](grammar/reader/Reader.cod) calls [look](TokenReader.cod)
before forwarding the result of `current_reader`. Its `run` and
`issue` share P. Choosing by owner alone could give both fields
the session offset. [Preparation](Values.cod) takes each checked
operand in written order and [locates](ResultSlots.cod) its field
by identity in the selected declaration. [Emission](ValueEmission.cod)
passes a private result destination and writes a controller and
offset for each field. [borrow_input](../bundled/pcl/Parsing.cod)
uses the same operation to deliver the four fields of `Context`.

See CoD v0.12.1 [Lexical record results](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#lexical-record-results),
[Borrowing a lexical record](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#borrowing-a-lexical-record)
and [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#graph-edges-and-backing-movement).

Private 126-source observers extracted the selected operations on
the real `cfe` input. Separate harnesses ran the emitted LLVM with
both edge widths at packaged `-O0` and `-O2`.

- The reader advanced to `Word` [8,11) after trivia. Starting
  past the end failed and left the result bytes untouched.
  The session at 64 and diagnostic at 336 remained distinct after
  movement. A write of 4,294,967,301 through the returned issue
  reached the moved diagnostic. The context also retained source
  and lines at 16 and 48 in one owner. At `-O1`, reversing the
  run and issue initializers preserved their slots in each record.
  Reversing their declarations exchanged the slots.
- Separately, [collect](Parser.cod) supplies its lexical owner to
  `new_lexeme`. The direct initializer used that placement and
  returned offset 16 from 13 used bytes. The token retained
  `End` [0,0) through movement. Changing the written order and
  values gave `Word` [4294967301,4294967307). Insufficient room
  failed without moving the backing.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ built both commands at `-O2`. Each read
135 sources including 24 pcl through EOF, 1,951,749 bytes for
`cfe` and 1,951,731 for `cod`. Both returned 1 before publication.
Running the active input reads under the installation, invoking
the supplied body and draining the enclosing scope remain open.
Neither command built a successor.

### Move the cursor after scanning trivia

At [2530c80b](https://github.com/e-wrks/cod/tree/2530c80b592a6aae5743e59b1246473c5f5478ae),
[`look`](TokenReader.cod) reads the offset in the session and
the size of the borrowed source before calling [scan](Lexer.cod).
If the new token starts elsewhere it calls the selected
[`move_cursor`](../bundled/pcl/Session.cod) with that first byte.
Its `set_offset` clears the continuation only on a change. It always
clears retry and error recovery and stores the supplied offset.

[Preparation](Values.cod) uses the same argument loop for the
procedure, the selected member and its helper. The receiver keeps
its controller and offset. The following scalar is a value read
at its argument site. [Layout](ProductStorage.cod) uses the
selected declaration's size and alignment for direct inline fields
of a borrowed product. In `run.state.offset` it adds the position
of `state` to the session offset before accessing `offset`.
A stored link instead occupies one edge of the actual owner.
Deeper inline layouts without checked initializers remain pending.
See CoD v0.12.1 [Stored fields](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#stored-fields),
[Payload transfer and place selection](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#payload-transfer-and-place-selection)
and [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#graph-edges-and-backing-movement).

A private 126-source observer took the checked application from
the real reader and emitted its callees. Test entries called
`look` and the selected member independently at packaged `-O0`
and `-O2` with both edge widths. The comparison inspected the
entire session and token including the surrounding bytes.

- With `x  #abc`, LF and `x5`, offset zero kept both links and
  recovery 17. A direct move to zero cleared retry and recovery
  alone. From byte one the token covered [8,10), the cursor moved
  to 8 and both links and recovery cleared. Cuts, registered count,
  error offset, hint offset and outcome survived. A direct move
  to 4,294,967,301 kept all offset bits.
- The scanner reached a bad byte inside a comment and an empty
  final token after spaces. Starting past the end failed without
  moving the cursor. Reversing each guard independently, passing
  the token end, adding one inside the selected method and moving
  the error declaration before state each gave the expected
  field effects at both widths.

Both commands built with the [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2`. Each read 135 sources including
24 pcl through EOF, 1,943,497 bytes for `cfe` and 1,943,479 for
`cod`. Both returned 1 before publication. The isolated lookahead
still needs its [reader](grammar/reader/Reader.cod) to deliver
the borrowed components. Neither command built a successor.

### Scan a token into the caller's lexeme

At [30c04441](https://github.com/e-wrks/cod/tree/30c044416db302b36630880432ebbbdce5be5200),
[scan](Lexer.cod) receives the two words returned by `skip` and
updates the caller's `Lexeme`. [Preparation](Values.cod) uses the
selected parameter to pass an array's controller and offset through
a call. A synchronous byte operation can read a counted span at the
access. This distinction applies whether the callee returns a span,
an endpoint or no value. The grouped assignment inside `rune_end`
uses the same destination and transfer as an ordinary assignment.

The closed `func(Rune) -> bool` inputs to
[`rune_end`](../bundled/pcl/RuneInput.cod) are names with checked
selections. Each invocation already has its selected computation.
[Emission](ValueEmission.cod) needs no runtime argument for these
names. This does not cover an expression with effects producing a
function value. See CoD v0.12.1 [Callable selection and storage](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#callable-selection-and-storage)
and [Bounded input](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Parser.md#bounded-input).

A private 126-source observer followed the real `cfe` entry through
checking and emitted the selected scanner and its callees. A test
entry supplied independent owners for the source and the token.
A separate 116-source client built by the [verified seed](../translator/README.md#store-target-access-in-a-method-result)
called the public scanner directly. For each file in each command's
inventory, the isolated LLVM at packaged `-O0` and `-O2` matched
that client on every kind, first byte and exclusive end, including
one EOF per file. The totals were 357,110 tokens for `cfe` and
357,105 for `cod`.

- With both edge widths, `23 78 FF 79 0A` from zero gave
  `Malformed` [2,4) and from two gave [2,3). On a space followed
  by `"界"x`, limits 4, 5 and 6 gave `Malformed` [2,4),
  `Unclosed` [1,5) and `Quoted` [1,6). On `9.0e+1!` the limits
  2, 5 and 7 gave ends 1, 3 and 6.
- Moving `past` first and `kind` last in the declaration kept
  all 23 focused results by field. Swapping the initial and
  following predicates after `@` made `@a9` end at 2 and
  `@9a` end at 3.
- A private helper `opening(token, value)` replaced the quote test.
  At `e76e027f` the caller passed a controller and offset while the
  scalar helper expected a single word. The offset reached the Rune
  parameter, so `"A"` gave `Unexpected` [0,1). At the corrected pin
  the product parameter keeps its controller and offset. Both
  argument orders gave `Quoted` [0,3), also with a writable token
  and a helper checking the token against the source size.
- During that correction, `3fe37d86` stopped preparing the
  [protected project read](../design/Building.md#run-the-protected-project-read).
  Both `skipped` and the item found in [Discovery](Discovery.cod)
  are locals with a product type. Only the former receives copied
  bits. The [checked slot](checking/Scalars.cod) now retains that
  value initializer. A [matched target](checking/Links.cod) keeps
  the offset selected by its arm. The bounded read again returned
  37 on a present file.

The seed and packaged Clang++ at `-O2` built both commands. Each
read 135 files including 24 pcl through EOF, 1,938,625 bytes for
`cfe` and 1,938,607 for `cod`. Both returned 1 before publication.
The isolated scanner still needs [look](TokenReader.cod) to move
the parse cursor past trivia. Neither command built a successor.

### Return and match the decoded scalar

At [5d7df994](https://github.com/e-wrks/cod/tree/5d7df994aab0fab91f485a253ca32c07de8ffd76)
the [trivia loop](Lexer.cod) consumes the selected
[`read_rune`](../bundled/pcl/RuneDecode.cod) once per entered
iteration. [Preparation](Values.cod) keeps the argument loans,
the checked sum and each arm's own field bindings. The
[declaration](ResultSlots.cod) determines the alternative index and
the two field positions. The caller's selection order and the order
of the initializer expressions cannot assign those positions.
[Emission](ValueEmission.cod) evaluates the written expressions in
order. The immediate result carries success separately from the
tag and up to two scalar words. This also carries the returned
`ByteSpan`. Larger payloads remain outside this path.

Only the selected arm receives fields. Normal completion rejoins
the loop body and reaches its next test. An explicit return leaves
`skip`. See CoD v0.12.1 [Matching and control](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#matching-and-control)
and [Bounded input](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Parser.md#bounded-input).

Two private 126-source observers followed the actual command entry
through checking. Each emitted the selected function and its callees.
A test entry called the resulting LLVM with an array in a controller.
Packaged `-O0` and `-O2` gave these results.

- `read_rune` distinguished equality within bounds, malformed or
  cut scalars, and complete scalars from NUL to U+10FFFF. Reversed
  bounds and equality past the end failed. Moving `Decoded` first
  changed its tag to zero. Reversing the two field declarations
  exchanged the words. Reversing just the writes exchanged their
  order in the generated body. With sparse storage a scalar starting
  at 4,294,967,297 returned 4,294,967,301. A separate run put the
  array header itself at 4,294,967,336 and returned 5 from 1.
- `skip` on `23 78 FF 79 0A` returned [2,4) from zero but [2,2)
  from two. On `20 09 23 E7 95 8C 78 0A 20 41` from one, the
  limits 5, 6 and 10 gave [3,5), [6,6) and [9,9). The loop
  also crossed 16,384 spaces. Changing the tag and payload order,
  the `ByteSpan` declaration, and the field receipt and write order
  preserved the answers by field.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Each read 135
sources including 24 pcl through EOF, 1,930,861 bytes for `cfe` and
1,930,843 for `cod`. Both returned 1 before publication. The
isolated loop still needs its caller to receive the span and update
a token. Neither command built a successor.

### Decode one bounded scalar

At [59948552](https://github.com/e-wrks/cod/tree/599485528de3cecaf84372a6458db5a10625d00d)
[preparation](Values.cod) keeps the writable Rune slot apart from
the three value operands of the selected `try_decode_utf8`.
[Invocation](ValueEmission.cod) evaluates the two offsets and the
counted source in order. The [decoder](RuneEmission.cod) uses the
current bytes for this call only. It checks the range before reading
a lead byte and the width before any continuation byte. It stores a
scalar only on success. A zero width leaves the slot alone. A failed
bounds check takes the existing uncaught failure path.

[The pcl caller](../bundled/pcl/RuneDecode.cod) checks the range
itself and returns `AtEnd` at equality before reaching this operation.
Its aggregate result and the scanner's match still need lowering.
See CoD v0.12.1 [Bounded input](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Parser.md#bounded-input).

A private [bounded command](../design/Building.md#run-the-protected-project-read)
returned 37 after the entry guard. In `logical_file` the guard
called the primitive as `decode` with a Rune initialized to A.
Starting at byte one after a question mark, the full and one-byte
short ranges gave 37 for x, é, 界, U+1F680 and U+10FFFF. The full
range had to give the scalar and its byte width. The shorter range
had to keep A and give zero. An empty interior range also kept A.
On three bytes, [2,1) and [0,4) aborted without delivery. A true
left operand of `||` skipped the second call and returned 37.

Separately, a private relink captured the LLVM input at verification.
The emitted decoder with a test entry agreed with strict UTF-8
decoding on the first scalar, its width and the retained destination
on misses. The 65,607 cases per level at packaged `-O0`, `-O1`
and `-O2` included every lead and second byte pair followed by
two continuation bytes, U+0000, surrogates, overlongs, truncation
and bounds failures. This isolated comparison bypassed command
argument encoding.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. They read
134 sources each including 24 pcl through EOF, 1,914,582 bytes
for `cfe` and 1,914,564 for `cod`. Both returned 1 at preparation
without publishing a successor.

### Follow the selected Rune predicates

At [3510dc5f](https://github.com/e-wrks/cod/tree/3510dc5f3ab7031f86e704d12ab0561a983c4e02)
the [scanner](Lexer.cod) passes `following` twice to
[`rune_end`](../bundled/pcl/RuneInput.cod) after the first letter.
After `@` it passes `initial` and `following`. Each argument keeps the
function chosen in the supplying world. The call through `head` or
`tail` uses that formal's slot and the selected declaration. Even
identical selections have separate argument sites. These are ordinary
function values with a closed `func(Rune) -> bool` signature.
See CoD v0.12.1 [Callable selection and storage](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#callable-selection-and-storage)
and [Rune predicates and lexemes](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Parser.md#rune-predicates-and-lexemes).

The [family search](checking/Calls.cod) compares inputs before
checking the result. The [scalar checker](checking/Scalars.cod)
checks the two predicate calls in the selected `Decoded` arm.
For `digit`, the nonliteral operand supplies the `UInt64` context
in `48 <= n && n <= 57`. A leading numeral consumes no names.
The operands retain written order. This path leaves a competing
declaration pending and gives no brand to a bare numeral.
See [Numeric inference and text literals](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#numeric-inference-and-text-literals).

A private 124-source observer followed the actual entry to `scan`.
Its match reached the end with 19 field projections. The separate
`quoted` and `numeral` bodies also had no pending statement. The
observer checked the two formal calls in each of the three scanner
and three numeral uses of `rune_end`. It returned 82 with an alias,
a renamed formal or a `UInt64` sibling in either declaration order.
Changing only the head or tail at `@` gave 188 or 187. Exchanging
the invocation sites gave 187 even with the same function supplied
twice. The fraction and exponent branches passed different `first`
slots at argument four. The exponent branch used its slot seven
times including the sign update. Reading `mark` instead of `first`
on that update reduced the count to six (226).

Separately, a saved [bounded command guard](../design/Building.md#run-the-protected-project-read)
used the original `digit` body with its declaration exported in a
private copy. It returned 37 for 0 and 9 and rejected slash, colon
and U+10030 with 1. Comparing a `UInt64` length at 47, 48, 57 and
58 gave 1, 37, 37 and 1. This exercises the comparisons directly.
[Preparation](Values.cod) still withholds function-valued slots.
Execution of the scanner requires the selected UTF-8 decoder,
aggregate returns and matches.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Each read 133
sources including 24 pcl files through EOF, 1,909,987 bytes for
`cfe` and 1,909,969 for `cod`. Both returned 1 at preparation
without publishing a successor.

### Evaluate the character table

At [6e4fa31b](https://github.com/e-wrks/cod/tree/6e4fa31b7ca1fd81308db2a7538b9eda932d857c)
the [scanner](Lexer.cod) reaches `initial` through the selected
[pcl predicate](../bundled/pcl/Characters.cod). The
[character table](../bundled/pcl/CharacterData.cod) supplies the
page and character bytes from its own literals. After method
selection [scalar checking](checking/Scalars.cod) can use unsigned
multiplication, division, remainder and the inclusive lower bound.
It keeps the byte read and its conversion to `UInt64` separate.

In the preceding trivia comparison, adding 18446744073708437505
to U+10FFFF converted through `UInt32` to `UInt64` produced zero
in a saved guard. Subtracting that converted scalar from 1114110
also wrapped. Both wrongly delivered ordinary answers.
[Emission](ValueEmission.cod) now checks addition, subtraction
and multiplication for overflow and tests the divisor before
division or remainder. In a bounded `logical_file` guard the two
failures and a reached zero divisor took the existing cleanup
path to termination. Adding one less reached the exact maximum.
A short-circuited operation left the normal answer intact.
This closed failure path does not implement exception matching.

For a separate saved `cfe` comparison, a private `logical_file`
returned `character_class(past:UInt64) == 2:UInt64` and `compile`
returned 37 after the entry guard. Using the entry byte count as
the point agreed with a direct seed-built call at 23 positions.
Changing the pair byte at index 32 from C to A changed the rebuilt
answer for 65 from 37 to 1. The earlier image still gave 37.
This exercises the table independently of executing the lexer.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built the unedited commands. Each read
133 sources including 24 pcl files through EOF, 1,901,634 bytes for
`cfe` and 1,901,616 for `cod`. Both returned 1 at preparation
without publishing a successor.

### Check the trivia loop

At [5b74ee82](https://github.com/e-wrks/cod/tree/5b74ee82df1d1f13eee024b0b5966f9fd3a889cd)
the [checker](checking/Sequence.cod) follows both arms of the
match in [skip](Lexer.cod). Each enters with the enclosing names.
The `Decoded` arm receives its own Rune and next byte position.
Its six calls of `same` compare the Rune values after the written
conversions through `UInt32` to `UInt64`. A nontrivia character
outside a comment returns immediately. Continuing updates the
outer cursor before the next loop test.

On a damaged byte inside a comment the other arm scans to LF
or the supplied limit. Its span uses the damaged position for
`first` and the scan result for `past`. The other three return
sites take both from the cursor. [Field checking](checking/Initialization.cod)
uses the same ordered writes as record initialization. The bits
result needs no placement. See CoD v0.12.1 [Matching and control](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#matching-and-control)
and [Rune scalar values](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#rune-scalar-values).

A private 124-source observer retained the selected field with
`val limit <- past` shadowing the outer parameter. Changing only
the update to use the outer limit lost that selection. Substituting
U+10023 for `#`, exchanging the two writes or replacing the comment
end with the cursor each changed the corresponding facts.

The match in `scan` remains pending. Its call of `quoted` retains
the source and token loans and takes `limit` from the scanner’s
third parameter. Substituting `first` selected the second.
The next call needs [character classification](#evaluate-the-character-table).
The function arguments of `rune_end` and execution of these
matches remain open.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Each read 133
sources including 24 pcl files through EOF, 1,899,198 bytes for
`cfe` and 1,899,180 for `cod`. Both returned 1 at preparation
without publishing a successor.

### Check the rune decoder

At [fc79e2ce](https://github.com/e-wrks/cod/tree/fc79e2ce1f37d33f47e8b0742ef7563b93a10b42)
the [scanner and its trivia loop](Lexer.cod) each reach the body
of [read_rune](../bundled/pcl/RuneDecode.cod). The bounds assertion
precedes the equal-bound return of `AtEnd`. The selected
`try_decode_utf8` takes a writable Rune slot, the two endpoints
in order and the borrowed octets. Its `UInt64` width converts to
`ByteLength`. Zero width selects `InvalidUtf8`. U+0000 has width
one and selects `Decoded` with the updated Rune and `first + width`.

[Return checking](checking/Patterns.cod) uses the same visible
alternatives as pattern checking, this time in the producer’s
scope and the declared result domain. It pairs each payload write
with its field in written order. [Rune checking](checking/Runes.cod)
shares the lexer's scalar escape reader. The positive end of a
complete escape can accompany a scalar value of zero. See CoD
v0.12.1 [Numeric inference and text literals](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#numeric-inference-and-text-literals)
and [Rune scalar values](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#rune-scalar-values).

A private 124-source observer followed both applications through
a renamed primitive. Changing just the destination to another
local, swapping endpoints or exchanging payload writes changed
the corresponding facts. Direct `界`, `\0` and `\u{00010FFFF}`
gave 30028, 0 and 1114111. A second scalar withheld the body.
Preparation still stops before the decode and sum operations.
The caller's arm bodies remain open.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Each read 133
sources including 24 pcl files through EOF, 1,892,539 bytes for
`cfe` and 1,892,521 for `cod`. Both returned 1 at preparation
without publishing a successor.

### Select the scanner patterns

At [654b70a0](https://github.com/e-wrks/cod/tree/654b70a0bca06906b7b1426ae1c5c951ae43f00a)
[scan and skip](Lexer.cod) each retain one checked call at their own
match subject. The [pending statement](checking/Sequence.cod) in
`skip` is inside `while (at < limit)`. An empty range bypasses that
match. Each entered iteration needs a new result. The pending match
keeps the enclosing body incomplete.

[Formation](Formation.cod) exposes locally declared alternatives
and records selected names on admission in a receiving world.
[Pattern checking](checking/Patterns.cod) uses the subject’s sum
key to choose among visible candidates. It keeps `AtEnd`,
`InvalidUtf8`, `Decoded` in scanner order and `Decoded`, `_` in the
loop. Each receipt pairs the written binder with its selected
field. No binder enters the enclosing scope. Checking the arm
bodies, the decoder and execution remain open. See CoD v0.12.1
[Matching and control](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#matching-and-control)
and [Structural results and receiving lists](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#structural-results-and-receiving-lists).

A private 123-source observer saw the same choices after renaming
the parent and reversing the selection list. Exchanging the empty
arms or the field receipts changed their respective orders.
`val next <- past` in production input still selected `past`.
Removing `Decoded` from the selection withheld the pattern list.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Each read 132
sources including 24 pcl files through EOF, 1,880,986 bytes for
`cfe` and 1,880,968 for `cod`. Both returned 1 at preparation
without publishing a successor.

### Check the rune read subject

At [06d64a3c](https://github.com/e-wrks/cod/tree/06d64a3c7309e7dda0020dc2daf0fefc3c667a2d)
[scan](Lexer.cod) reaches `case read_rune(source, at, limit)`.
[Call checking](checking/Scalars.cod) retains one call at the
subject with the matched source array, the local cursor and the
third parameter of `scan`. The selected [header](formation/Methods.cod)
borrows the array readonly and returns a value of the nominal sum.

[Formation](Formation.cod) visits the defining unit's type declarations
once for products, lexical records and sums. The [revision](Revision.cod)
keeps the complete declaration order of [RuneRead](../bundled/pcl/RuneDecode.cod).
`AtEnd` and `InvalidUtf8` are empty. `Decoded` carries `value:Rune`
then `past:ByteOffset`. The current sum descriptions cover
non-generic declarations with empty or named inline Rune and
`UInt64` brand fields. A missing field description withholds the
whole sum. Selection of visible case names and binding each arm
remain open, as do checking the decoder body and execution.
See CoD v0.12.1 [Matching and control](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#matching-and-control)
and [A type in the receiving module world](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Modules.md#a-type-in-the-receiving-module-world).

A private 122-source comparison kept the defining key through
a renamed call and a renamed type beside a local homonym.
Changing either bound changed its slot. Reordering the empty
alternatives or the two fields changed their observed order.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Each read 131
sources including 24 pcl files through EOF, 1,870,964 bytes for
`cfe` and 1,870,946 for `cod`. Both returned 1 at preparation
without a successor.

The separate syntax-only `read_revision` now passes empty type
lists to the common retention operation. The earlier call lacked
an argument. The historical [syntax client](../workloads/syntax/__main__.cod)
still stops in the seed at `behave @print`. A private 83-source
client using `PathBytes` for the unsupported anonymous input array
in the caller, `read_revision` and `copy_source` retained a revision
with no sums and no findings for one LF (exit 73).

### Check the scanner span

At [8b1a674f](https://github.com/e-wrks/cod/tree/8b1a674f6783ebec8cbb432522971da5cd29a773)
[scan](Lexer.cod) passes its matched source array and both bounds to
`skip`. An ordinary gap gives equal bounds. A malformed byte in a
comment can give two different bounds. The scanner uses the first
for its cursor, stores both in the token and tests the second against
the cursor before the next rune read.

[Header checking](formation/Methods.cod) retains the nominal result
of `-> val ByteSpan`. The array takes the [same forwarding path](checking/Locals.cod)
as other loans. [Scalar checking](checking/Scalars.cod) associates
each result field read with its own declaration and the local slot
of `skipped`. Repeating the producer or taking the first slot of the
same type would lose that association. The supported value receipt
requires a product of plain integer words. See CoD v0.12.1
[Bits payloads](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#bits-payloads)
and [Scalar result reception](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#scalar-result-reception).

A private 122-source observer distinguished exchanged bounds, all
three field uses and a redirected token store. A second receipt
of the same type left the observations intact until its `past` was
selected. A local rename and an alias with an unrelated local
`ByteSpan` preserved the selected result. The match on `read_rune`
remains pending. This checks the caller through receipt. Checking
the producer body and preparing its result are separate work.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Each read 131
sources including 24 pcl files through EOF, 1,865,182 bytes for
`cfe` and 1,865,164 for `cod`. Both returned 1 at preparation
without a successor.

### Check the child outcome

At [91e2036e](https://github.com/e-wrks/cod/tree/91e2036e02f17db3f51aa6f4b5552debc454273f)
[child](../bundled/pcl/Parsing.cod) keeps its entry offset across
`delivered(parse)`. Rejection skips the first `failed()`. On progress,
`accepted` chooses consumed success or failure. Without progress and
without acceptance, a second `failed()` protects any existing failure
from being overwritten by empty failure. See CoD v0.12.1
[Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#standard-operator-vocabulary)
and [Numeric brands](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#numeric-brands).

The [statement checker](checking/Sequence.cod) follows the branch
using ordinary [scalar operations](checking/Scalars.cod). A private
122-source observer found distinct call sites for both offset reads
and both failure tests. Each store selected the same installed
session component as `succeed` through its own occurrence. Changing
each of the three answers separately changed the corresponding enum
code. Removing the second test removed its call. The body still has
pending calls and cannot be prepared for execution.

Separately, [unsigned comparison](ValueEmission.cod) ran in a saved
[bounded reader](../design/Building.md#run-the-protected-project-read).
In a private copy, an extra guard in [logical_file](Discovery.cod)
rejected the 12-byte `__main__.cod` if the maximum `ByteOffset` was
greater than the end. It returned 1 with the invalid-entry diagnostic.
Reversing the operands returned 37. Comparing the end against 12
and 11 gave 37 and 1 respectively.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Each read 131
sources including 24 pcl files through EOF, 1,863,194 bytes for
`cfe` and 1,863,176 for `cod`. Both returned 1 at preparation
without a successor.

### Check session writes

At [b0aa9049](https://github.com/e-wrks/cod/tree/b0aa904979e5a5b0a232756778867d2b065bb454)
[look](TokenReader.cod) guards the call to `move_cursor`.
Inside [set_offset](../bundled/pcl/Session.cod) only clearing
`continuation` depends on the comparison. An equal offset supplied
directly still clears `retry`, resets `error.recovery` and stores
`past` in `state.offset`. [succeed](../bundled/pcl/Checkpoint.cod)
also clears `retry` and resets recovery, then sets `outcome` to
`EmptySuccess`.

[Projection checking](checking/Scalars.cod) uses the containing
place and field declaration to decide whether the link can be
replaced. The old target can be readonly. Clearing the link keeps
the selected session as its owner. [Name resolution](Entry.cod)
recognizes the grouped write under `:void` for both ordinary effects
and [deferred restoration](../bundled/pcl/Parsing.cod). Only the
latter registers a group for later execution. See CoD v0.12.1
[Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#binding-access-and-placement),
[Normal tails in a void context](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context)
and [Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#deferred-registration-and-execution).

A private 122-source checker comparison distinguished each redirected
clear, `error.offset` in place of `state.offset`, recovery 37 in either
body and `ConsumedSuccess` (0) in place of `EmptySuccess` (2).
The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Each read 131
sources including 24 pcl files through EOF, 1,863,789 bytes for
`cfe` and 1,863,771 for `cod`. Both returned 1 at preparation.
[Value preparation](Values.cod) still withholds link clears.
Neither command executed these checked writes in a successor.

### Select the cursor receiver

At [660fa0f7](https://github.com/e-wrks/cod/tree/660fa0f7122ada0798b744d00b4d58da7ec2002e)
[look](TokenReader.cod) calls `run.move_cursor(token.first)` only if
the token starts at a different offset. [Formation](Formation.cod)
retains the effective member rows on the session parameter. A plain
product can supply methods without a builder storage field.
[Call checking](checking/Entries.cod) uses those rows and checks the
written arguments with the same loop as a free call.

Inside [move_cursor](../bundled/pcl/Session.cod), [the checker](checking/Scalars.cod)
follows `self` to the writable session loan and `past` to the selected
`ByteOffset` parameter. The method can finish normally after the void
call. The writes inside `set_offset` and execution of this branch remain
pending. See CoD v0.12.1 [Named dotted calls](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#named-dotted-calls)
and [Normal tails in a void context](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context).

A private 122-source comparison kept the same selection through a second
alias of `ParseSession` and with a `ByteLength` overload in either order.
Passing `token.past` changed the argument projection. With both token
bounds passed, changing just the operand in `set_offset(self, other)`
selected the second parameter. A literal zero instead gave a conversion.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Each read 131 sources
including 24 pcl files through EOF, 1,861,064 bytes for `cfe` and
1,861,046 for `cod`. Both returned 1 at preparation without a successor.

### Check the initial scan inputs

At [bfe40ba6](https://github.com/e-wrks/cod/tree/bfe40ba61a8aa02a27b4443e88436b5ddc41ebc3)
the full group supplied by [collect](Parser.cod) reaches
[reader](grammar/reader/Reader.cod). The checker follows
[look](TokenReader.cod) before the return of `current_reader`.
[View forwarding](checking/Views.cod) checks the selected record and
relates each owner to the caller through the actual input. The four
returned components retain their individual targets. The lexical
token remains writable without granting allocation in its owner.

Both middle operands of [scan](Lexer.cod) are `ByteOffset` values.
The [positional loop](checking/Entries.cod) visits each argument in
order. [Scalar checking](checking/Scalars.cod) follows the inline
`run.state` to `offset` and gets the element count from `source`.
The source and token themselves are loans. See CoD v0.12.1
[Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#argument-binding-and-defaults)
and [Lexical record results](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#lexical-record-results).

A private 122-source comparison retained all four targets after
independent owner renames and reordered binders. Changing the written
return order changed the first selected component. Removing `look`
made `current_reader` the first call. Putting `source.size` second
made that operand a count instead of a projection. The branch after
`scan`, the scanner body and execution of this path remain open.
Preparing a field load still requires its layout, including any
inline products.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Each read 131 sources
including 24 pcl files through EOF, 1,859,563 bytes for `cfe` and
1,859,545 for `cod`. Both returned 1 at preparation without a successor.

### Follow the forwarded parser group

At [65b992b2](https://github.com/e-wrks/cod/tree/65b992b2285bf659e7331d1aaea7f78036fa7baf)
the checker reaches [delivered](../bundled/pcl/Parsing.cod) through
`item` and `child`. The group that calls [reader](grammar/reader/Reader.cod)
still belongs to [collect](Parser.cod). It sees the original token loan
and pending record, including through the enclosing group passed to
`during`. [Each invocation](checking/Bodies.cod) uses the bound formal
and a fresh full scope under the current installations. The same
operation serves `during` and `with_progress`. The installed view supplies
one [lookup operation](checking/Views.cod) for actual arguments and
field reads.

The parser group returns void. Normal completion reaches `return true`.
The [installed handler](checking/Installations.cod) has its own
`return false` targeting this invocation of `delivered`. Only a transfer
through that binding selects this answer. See CoD v0.12.1
[Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access),
[Bottom-returning here symbols](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#bottom-returning-here-symbols)
and [Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#deferred-registration-and-execution).

A private 122-source observer followed the two answers independently.
Changing either Boolean changed only its checked value. Renaming the
formal or putting a Boolean before it preserved the selected group.
Two calls to the same formal kept separate scopes and the same token.
Inserting `succeed` after the invocation left that statement pending.
Checking reaches the `Reader` receipt. Its producer body, the following
`declarations` call and execution of the callbacks and cleanup remain open.

In the first draft, [45c8dbfd](https://github.com/e-wrks/cod/tree/45c8dbfd3a3824e2dff681d9942577707d9ec33f),
a second seven-input `collect` taking `here committed() -> void`
exposed a selection error. The explicit `() => {{}}` picked the
one-parameter overload. [Selection](checking/Calls.cod) now compares
the written parameter list with the formal signature. In either
declaration order, both `() => {}` and `() => {{}}` selected the new
overload and the original `(request) => { … }` selected the original.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Each read 131 files
including 24 pcl through EOF, 1,854,649 bytes for `cfe` and 1,854,631
for `cod`. Both returned 1 at preparation without producing a successor.

### Check the child acceptance test

At [25649c11](https://github.com/e-wrks/cod/tree/25649c117ca6ea9429bb1e29e1b73979989b0e72)
the checker follows [child](../bundled/pcl/Parsing.cod) through
`val entry <- offset()` and `val accepted <- delivered(parse) && !failed()`.
[Checking](checking/Scalars.cod) links each selected procedure once at its
expression. All three require body checks. Only a true result from
`delivered` reaches the test of `failed()` at execution. The original
group remains supplied by `collect` through `item` and `child`.
See CoD v0.12.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access) and [Symbolic tokens and operations](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#symbolic-tokens-and-operations).

A private 122-source observer found the three calls in that order
and the short-circuit conjunction. The word spelling `and` and a
renamed callback preserved those facts. Changing `&&` to `||`
changed the checked operation. The active session loan led through
the inline `ParseState` to its `offset`. Reading `error.recovery`
instead changed the selected field. Returning `0:ByteOffset`
removed the projection.

[Preparation](Values.cod) still withholds `PendingCall` and has no
load for this inline path. This comparison checks the two local
bindings. The following branch, the rejection handler in `delivered`
and actual execution remain open. Both commands built with the
[verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` read 131 files including 24 pcl through
EOF. The totals were 1,844,018 bytes for `cfe` and 1,844,000 for `cod`.
Both returned 1 at preparation without producing a successor.

### Select the active session

At [a8823fd1](https://github.com/e-wrks/cod/tree/a8823fd10c4ec66a2b3d6e712f2a67a1221543c9)
the checker follows [item](../bundled/pcl/Parsing.cod) through
`succeed(Parsing::@active.run)` and `child(parse)`.
[The invocation path](checking/Bodies.cod) carries the installed view
while checking the supplied group. Preparing the installation still
sees the preceding bindings. [The read](checking/Views.cod) selects
the nearest matching declaring cap and member, then the live component
by name. The selected session is writable and has the grant of P.
The formal of `succeed` borrows that target under a const owner.

[Forwarding](checking/Locals.cod) keeps `item` as the relay and
`collect` as the supplier. [Selection](checking/Calls.cod) compares
both niladic void signatures. As in the [historical relay algorithm](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/booter/cod/object/HereObjectPlan.cod#L536-L568),
the relay must preserve the original binding. See CoD v0.12.1
[Borrowing a lexical record](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#borrowing-a-lexical-record)
and [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access).

A private 122-source observer over the checked `cfe` input saw the
third input of `borrow_input` through the selected `run` field,
including after reversing all four return operands. Renaming the
callback preserved its identity. Selecting another helper changed
the callee. Supplying a fresh group removed the forwarding link.
A same-spelled member of an uninstalled cap left the check pending.
These results cover the two call sites. Checking the bodies of
`succeed` and `child`, executing the group and restoring the previous
association remain open.

Both [seed-built commands](../translator/README.md#store-target-access-in-a-method-result)
at packaged `-O2` read 131 sources including 24 pcl files through EOF,
1,838,946 bytes for `cfe` and 1,838,928 for `cod`. Both returned 1
at preparation without producing a successor.

### Borrow the live parser view

At [3cfc70b9](https://github.com/e-wrks/cod/tree/3cfc70b98c7be4388d1df0177a2dfc2c12ad02f1)
the checker follows [during](../bundled/pcl/Parsing.cod) through
`effect Parsing::@active = current` and the call to `parse()`.
[Formation](Formation.cod) retains the selected cap, member and
owner mapping for the local view contract. [Checking](checking/Views.cod)
connects the operand to the existing receipt. Its fixed writable run and
issue targets can qualify P for allocation with the installer's grant.
The separate S role stays nonallocating. This covers one use of each
owner binder. Repeated roles still need an owner comparison.

The [supplied body](Parser.cod) names `item` and supplies another group.
Both groups have `collect` as their lexical supplier. Looking up the
nested group in the outer routine lost this call. The
[checking environment](checking/Locals.cod) now carries the names of
the body being checked alongside that supplier. The following
`note_syntax` remains the continuation.

A private 122-source observer saw the selected symbol, invocation and
nested call after renaming the local and formal. Reversing the symbol
binders exchanged the two role indices and restrictions. Changing the
member alone and selecting the same spelling on another cap changed
the corresponding identities. Calling an ordinary procedure in place
of the supplied body left this path pending.

The [historical lowering](https://github.com/e-wrks/cod-seed/blob/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/booter/cod/object/ModuleLowering.cod#L15242-L15248)
also evaluates the operand before installation. The production check
retains a single selection of live slots. Execution must keep the old
association during preparation, borrow these slots on success and
restore the previous association after deferred work. See CoD v0.12.1
[Borrowing a lexical record](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#borrowing-a-lexical-record).
This comparison covers checking only. Dynamic reads, invocation and
restoration in the successor remain open.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Each read 131 sources
including 24 pcl files through EOF, 1,830,400 bytes for `cfe` and
1,830,382 for `cod`. Both returned 1 at preparation without producing
a successor.

### Select the borrowed components

At [c0e153f2](https://github.com/e-wrks/cod/tree/c0e153f23358869e936272637dabf34e912a33ca)
[borrow_input](../bundled/pcl/Parsing.cod) returns the four references
of `Context` by label. [Formation](Formation.cod) resolves their types
and access in the declaring world and [the revision](Revision.cod)
retains them in declaration order. [Checking](checking/Views.cod)
follows the selected result key to those declarations and records
the operands in written order. Each component retains the input selected
by its operand as well as the corresponding result owner. Source and
lines are readonly. The fixed references to the session and diagnostic
permit writes through them. See CoD v0.12.1
[Lexical record results](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#lexical-record-results).

A private 122-source observer over the checked `cfe` input distinguished
all four combinations of exchanging the first two component declarations
and the first two written operands. Adding a fifth formal of the same
array type in S left those selections intact. Both source formals
received the same array. Changing just `source -> source` to
`second -> source` selected input five instead of one in all four
orders. Renaming the view and exchanging its owner parameters with
the corresponding applications preserved the component selections.
These observations cover direct references to formals. Installation,
delivery through cleanup and execution of the parser body remain open.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Their self-reads
matched 131 sources including 24 pcl files through EOF, 1,821,227
bytes for `cfe` and 1,821,209 for `cod`. Each returned 1 at preparation
without producing a successor.

### Receive the parser input view

At [f0926ec3](https://github.com/e-wrks/cod/tree/f0926ec3442c2592735ce3823f81147bd9d37dac)
the checker follows [during](../bundled/pcl/Parsing.cod) through
`view current := borrow_input(source, lines, run, issue)`.
The [copied header](formation/Methods.cod) keeps the defining key of
`Context` and the routine's owner binders in result order.
[Checking](checking/Sequence.cod) connects each role to a selected input.
Source witnesses S, shared with lines. The run witnesses P, shared with
issue. Each input retains its access. Receiving the view adds no
allocation grant. The new name becomes available after successful
delivery under CoD v0.12.1 [Reception under a view binder](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#reception-under-a-view-binder).

A private 121-source observer followed all four inputs to their
respective slots in `during` and the result to `pcl/Parsing.cod`.
Renaming the receipt or the producer's owner binders preserved the
mapping. Reversing the view parameters and corresponding applications
put the run before the source in the result without changing call order.
This checks an unannotated receipt of a view with owner parameters.
Checking the producer's named return, installing `Parsing::@active`
and executing the supplied body remain open.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Traced self-reads
matched all 130 sources including 24 pcl files through EOF, 1,808,386
bytes for `cfe` and 1,808,368 for `cod`. Both intact commands returned
1 at preparation without producing a successor.

### Register the cut restoration

At [f7fabe4f](https://github.com/e-wrks/cod/tree/f7fabe4f86e3d7d496edb1f0f11cfb1d5d5dc3fd)
the checker follows [during](../bundled/pcl/Parsing.cod) through
`val previous <- run.cuts` and `defer { (run.cuts <- previous):void }`.
The first statement reads the session through input four and saves a
`UInt64`. [Name resolution](Entry.cod) associates the second statement
with the transfer in its group. [Checking](checking/Sequence.cod)
retains a separate destination projection and a read of the local
slot. Both operands must be evaluated when the enclosing `during`
invocation drains, after the parser body has left. See CoD v0.12.1
[Deferred registration and execution](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/ResultsAndCleanup.md#deferred-registration-and-execution).

A private 121-source observer followed the registration in the checked
`cfe` input. Renaming the local preserved the binding. A second
`UInt64` field in the session let the observer distinguish redirecting
just the initial read from redirecting just the final write. Replacing
`previous` with a literal removed the slot read. A second transfer in
the group left the body unsupported. This covers one discarded grouped
transfer. The next view binding and actual cleanup execution remain open.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Traced self-reads
matched all 130 sources including 24 pcl files through EOF, 1,801,689
bytes for `cfe` and 1,801,671 for `cod`. Both intact commands returned
1 at preparation without producing a successor.

### Keep the token in collect

At [3d06e270](https://github.com/e-wrks/cod/tree/3d06e270dc0888980f4205535eb807437db3e87d)
[collect](Parser.cod) constructs `Pending` under the N grant on
`unit`. It supplies its own lexical owner as L to
[new_lexeme](TokenReader.cod). That function returns a direct
`make` by init. [Checking](checking/Sequence.cod) keeps the result
fields and the selected activation. No input parameter supplies L.
The full body passed to [during](../bundled/pcl/Parsing.cod) belongs
to this same `collect` invocation. It receives a separate scope for
its return and cleanup. See CoD v0.12.1 [Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction)
and [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access).

A private 121-source observer found twelve null writes under N,
then the lexical token. Changing only the clause to `[N -> L]`
selected the unit input while preserving the checked result fields.
Moving `kind` in the declaration or the initializer changed the two
orders independently. Markers 4294967301, 4294967307 and `Word`
reached the checked fields. The observer followed the full body
and all four forwarded inputs to `during`. Prepending a call to
`note_syntax` displaced `item` as the first selected call.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Traces covered
130 sources each including 24 pcl through EOF, 1,797,636 bytes for
`cfe` and 1,797,618 for `cod`. Both intact entries returned 1 at
preparation and produced no successor. The cut restoration, active
input installation and execution of the supplied body remain open.
Checking stops before the following read of `pending.misplaced`.

### Follow the call to collect

At [075973a6](https://github.com/e-wrks/cod/tree/075973a60e12ac249260f0da2a389745183bf083)
[parse_source](Revision.cod) passes its eleventh input to `text_bytes`
and places the result in W through input thirteen. The checker keeps
the declared `failed` pointer, initially null in N, available to both
groups supplied to [collect](Parser.cod). The `cursor` binding only
enters scope after that call. [The result](checking/Links.cod) is a
writable nullable `Chain` through the third input, `unit`. Both
`bodies` and `unit` witness N in the caller.

[The first group](checking/Entries.cod) receives a writable `Request`
and names `discover`. The second receives a readonly `Statement`.
Each has its own parameter binding under the same supplier. The
capture identifies the earlier live slot, so a later invocation can
observe its updated target. See CoD v0.12.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access)
and [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#binding-access-and-placement).

A private 121-source observer followed the selected inputs and both
slots. Renaming locals or owner binders kept the result. A literal
path displaced the forwarded argument. Passing `scratch` instead of
`issue` changed the last input. Exchanging both groups and their
corresponding formals moved the `discover` use. This checks the call
through its receipt. The following `form` binding and callback effects
remain pending. [Preparation](Values.cod) still limits a field walk
to a single slot initialized from a field.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Each read 130 files
through EOF including 24 pcl sources. Totals were 1,793,938 bytes for
`cfe` and 1,793,920 for `cod`. Both intact entries returned 1 at
preparation without producing a successor.

### Check the reader initializers

At [7ae03bb7](https://github.com/e-wrks/cod/tree/7ae03bb7c6886fae50f67dc467bc0addebe5bc9f)
[read_module](Revision.cod) selects two different ways to allocate
a result. [new_unit](Parser.cod) takes no ordinary input. Its result
placement leads back to the document owner through the explicit clause.
[diagnostic_scratch](../bundled/pcl/WorkingDiagnostics.cod) borrows
`issue` readonly. The declared owner P supplies its allocation grant.

[Initialization](checking/Initialization.cod) checks both uses of `make` by init. It keeps the selected fields
in written order. [The return check](checking/Sequence.cod) follows the
local binding and compares the product key and owner to the selected
result. It covers an immediate return. Unlike the unit binding, the
scratch binding allows rebinding. Returning the original allocation
after a rebind could deliver a different target. See CoD v0.12.1
[Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#binding-access-and-placement)
and [Reference assignment and swap](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#reference-assignment-and-swap).

A private 121-source observer matched all 17 null writes to the
[Unit](Syntax.cod) declaration. Exchanging the two selection fields in
the declaration changed the layout order. Exchanging just their writes
changed the final write. The scratch held two null writes and three
scalar initializers. Changing those scalars retained 4294967301,
`UnexpectedEnd` (2) and 4294967307. Renaming the locals kept both
returns. A new scratch assignment before return left its body pending.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Traced reads through
EOF covered 130 files each including 24 pcl sources, 1,791,601 bytes
for `cfe` and 1,791,583 for `cod`. This checks the producer bodies.
Execution through the reader remains open. Both intact commands stopped
at preparation with status 1 and no successor.

### Follow the supplied reader

At [04957243](https://github.com/e-wrks/cod/tree/04957243e458ae4f4c8dfb9f4a94d24e9ccee111)
the [checker](checking/Bodies.cod) follows `read()` to the full body
supplied by [read_module](Revision.cod). That body has its own locals,
return and cleanup. It sees the enclosing module world and arguments.
The first argument of `parse_source` forwards the callback supplied by
`analyze`. The receiver and supplier can name the request owner differently.
[Call selection](checking/Calls.cod) compares the formal target and
permissions and follows the actual loans for the two owner roles.
See CoD v0.12.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access).

The [fixed references](checking/Sequence.cod) retain separate result
loans. The explicit result placement for `new_unit` uses the document
owner N, also used for `bodies`. The explicit `ref` input to
`diagnostic_scratch` borrows `issue` in P. Its result is a distinct
writable loan in P. The pending requests use D. The `Bindings` result
borrows W through `world.operators`. See [Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction).

A private 121-source observer checked all thirteen input positions on
the production `cfe` entry. Renaming locals or owner binders and adding
a sibling taking a niladic callback preserved the selection. Swapping
the two diagnostic arguments displaced the scratch loan at position
eight despite their shared type and owner. The next statement,
`val usable`, remains pending. This checks the call and its receipt.
The producers, parser and callback still need execution.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Each read 130 sources
including 24 pcl files through EOF. Totals were 1,789,546 bytes for
`cfe` and 1,789,528 for `cod`. Both intact entries returned 1 at
preparation without producing a successor.

### Check the diagnostic progress installation

At [11834bc3](https://github.com/e-wrks/cod/tree/11834bc31c21fa05e887ddf215a96718578dd202)
[with_progress](grammar/Progress.cod) selects the value member
`Grammar::@diag_progress_state`. [Formation](Formation.cod) retains
the original cap, member and local product for that qualified use.
The constructor belongs to `DiagnosticProgress`. The limited check
covers one grouped constructor with ordinary Boolean parameters and
positional literals. It matches the public labels to the arm’s local
bindings by position. [The checker](checking/Installations.cod) keeps
the two prepared arguments separate from the order of the field writes.

The immediately following `return read()` calls the first niladic
formal. Its input carries the full body supplied in `read_module`.
The checked call still needs execution. The preceding state must remain
visible through initialization and its cleanup. The fresh installation
then covers the invocation and its cleanup, with the prior state restored
on exit. See CoD v0.12.1 [Initializing a bits symbol](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#initializing-a-bits-symbol)
and [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access).

A private 121-source observer followed the checked `cfe` entry.
With arguments `true, false`, reversing the writes changed their order
while leaving `dependency_failed` true and `reported_here` false.
Exchanging the right sides instead exchanged the flags. Reordering
the declarations or renaming the labels and arm parameters preserved
the assignments. Renaming `read` preserved the invocation. Inserting
`note_local()` before it left that statement pending.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Both read their
130 files through EOF, including 24 pcl sources. Totals were 1,779,457
bytes for `cfe` and 1,779,439 for `cod`. The intact entries stopped at
preparation with status 1. Neither produced a successor.

### Bind the progress result

At [28df7a06](https://github.com/e-wrks/cod/tree/28df7a06111e2de4f92bb70caa5ed149973b2e0c)
the checker follows [read_module](Revision.cod) through `new_world(32)`
and the call to [with_progress](grammar/Progress.cod). The new world
owns the operator table. The returned diagnostic bundle stays in the
parser owner. Confusing those owners would leave the bundle pointing
into a world that ends when `read_module` returns.

[Method formation](formation/Methods.cod) retains the type and owner
binders for the required readonly result. The niladic body must return
that same reference. [Substitution](checking/Substitution.cod) matches
both labels against the selected declaration. It takes the product key
from the caller’s world and borrows the actual owner without granting
allocation to the callee. The supplied full scope belongs to this
`read_module` invocation and has its own return. The request callback
still belongs to `analyze`. See CoD v0.12.1
[Declaration and call clauses](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#declaration-and-call-clauses)
and [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access).

A private 120-source observer of the checked `cfe` entry found the
operators root, 32-bit width, supplying call and parser owner. Reversing
either the labelled arguments or the binder declaration, renaming both
binders or aliasing the result type or procedure preserved the selection.
Changing the width to 64 changed the observed width.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Each read all 129 files
through EOF, including 24 pcl sources, 1,761,805 bytes for `cfe` and
1,761,787 for `cod`. Both stopped at preparation with status 1.
The checked call still needs the scoped diagnostic state and the
invocation of the supplied reader. Neither entry built a successor.

### Receive the module diagnostics

At [12b6de68](https://github.com/e-wrks/cod/tree/12b6de68724be13aca9999d64b8e43058d8e386e)
the production checker follows [analyze](Project.cod) through the call to
[read_module](Revision.cod). The first input supplies the one-parameter
group that calls `request`. [Entry](Entry.cod) resolves its names separately
with the surrounding locals in scope. [Checking](checking/Entries.cod)
retains the supplying invocation. The [selected signature](formation/Methods.cod)
gives the group a readonly `FileRequest` in the document owner and a void
result. Selecting by arity is independent of the body’s results. See
CoD v0.12.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access).

The source and line table share the document owner through the checked
allocation. [Each root loan](checking/Locals.cod) selects a field of the
same parse run. Reusing the first field would pass the session twice.
[The fixed binding](checking/Sequence.cod) gets a required readonly
`DiagnosticBundle` in the parser owner. Its owner comes from the matching
formal role, independently of the document and of any allocation grant.
See [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#binding-access-and-placement).

A private 119-source observer followed the checked `cfe` entry through
`load` to this receipt. It found the selected group, both targets and
the bundle owner with the parser roots declared in either order, with
renamed binders and with a niladic sibling in either order. Adding a
second Diagnostic root and passing it in place of `run.issue` changed
the selected field even though the owner and product type stayed the same.
The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` rebuilt both commands. Each read all 128
files through EOF including 24 pcl sources, 1,749,782 bytes for `cfe`
and 1,749,764 for `cod`. Both returned 1 at preparation. Executing
`read_module`, forwarding the group and propagating an I/O departure
back to its supplier remain open. Neither command built a successor.

### Run line indexing under the acquired parser

At [a21b5c0e](https://github.com/e-wrks/cod/tree/a21b5c0eea89a5980231c4a42c98910418fcc5ab)
the [saved project comparison](../design/Building.md#run-the-protected-project-read)
keeps [load](Project.cod) intact. Its present branch enters `analyze`,
acquires [the parse run](../bundled/pcl/Run.cod) and produces the line
table in the document. The two owners are independent.
[Placement](RegionStorage.cod) follows root and field declarations,
including inline products. Their [alignment](ProductStorage.cod)
comes from the strongest member. A stored link takes one edge.
[The emitter](TreeEmission.cod) writes the header and checked
initializers in their evaluation order, including the actual
`EmptySuccess` code 2. The existing document layout still requires a
single root of nullable links. See CoD v0.12.1
[Required base alignment](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#required-base-alignment)
and [Region construction options](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#region-construction-options).

In private comparisons a true tail reached 37. A false tail gave 1
with the empty report. A separate relink of the verified bitcode used
moving, initially poisoned allocations. The 32- and 64-bit parse runs
used 144 and 160 bytes, both aligned to eight. Their outcome bytes at
104 and 112 held 2. The final document retained the 65,535 starts
through EOF from the preceding line test. Failed acquisition released
the source list and document. Failed line growth released the parse
run first, then those two owners, before termination. Neither failure
became an ordinary false result.

Another private input set `registered` to 4,294,967,301 and
`issue.offset` to 29. With session first, the emitted stores went to
40 and 112 or 120 for the respective widths. Declaring issue first
moved them to 72 or 80 and 8. Reversing just the written initializers
reversed the stores at those same positions. All eight saved cases
returned 37.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both complete commands. Self reads
matched all 128 files each through EOF, including 24 pcl sources and
1,738,774 bytes for `cfe` and 1,738,756 for `cod`. Both returned 1 at
preparation. The intact `analyze` still needs `read_module` with both
root loans. No successor was produced.

### Execute the selected line producer

At [925bc586](https://github.com/e-wrks/cod/tree/925bc58636ce9eb116affb8c79eece3422fdc8f3)
a private 119-source client followed the checked `cfe` project to
[source_lines](SourcePosition.cod). It used [array_producer](Values.cod)
to prepare the invocation with its own result destination. The
[emitted code](ValueEmission.cod) runs both loops, including the
selected `index_lines` call, and returns the count offset on success.

The [allocation](InputEmission.cod) checks the element count before
multiplying by eight. The existing reservation accounts for padding,
the count and payload. Stores use the whole element for the fill.
The nested procedure receives controllers and offsets. It reads the
source through its current base even when line allocation moved that
same owner. A write selects its array and index once, checks the index
against the element count before evaluating the right side, and reloads
the base at the store. This path covers a direct writable parameter
and an eight-byte word or brand. See CoD v0.12.1
[Bounds and indexed destinations](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Collections.md#bounds-and-indexed-destinations)
and [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#graph-edges-and-backing-movement).

A separate driver called the emitted LLVM at `-O0` and `-O2`, both
widths, with the same and distinct owners. The allocator moved on
every successful growth. Forced failure left the old base and extent
in place. Empty input gave one zero. For 界, NUL, CR and LF followed
by 65,533 more LFs, all 65,535 starts matched including 6, 261 at
index 256 and 65,539 at EOF. Selecting CR in both loops gave 0 and 5.
Omitting the later store exposed fill 4,294,967,301. Starting at
index 1 failed on the one-element table. Separate reservation checks
with 17 bytes in use reached requests for 2³² and 2⁶³−8 bytes under
the two limits. One more element and an extent that would wrap
stopped before allocation.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Each matched 127
sources through EOF including 24 pcl files. Their self reads covered
1,721,702 bytes for `cfe` and 1,721,684 for `cod`. Both returned 1
at preparation. The isolated driver supplied the caller at that pin.

### Check both line index loops

At [199ad55f](https://github.com/e-wrks/cod/tree/199ad55f78cd920f286872c9280791cad5fd50aa)
[the checked sequence](checking/Sequence.cod) follows [source_lines](SourcePosition.cod)
through the count, allocation, call to `index_lines` and return of the
same array. The second loop borrows that writable array without an
allocation grant. It starts with `lines[0] <- 0:ByteOffset` even for
empty input. The index takes its type from the `UInt64` axis. The
element is a `ByteOffset`. The stored value after each LF comes
from the selected addition of a byte offset and a byte length.
The final assertion compares the cursor with the number of elements.
See CoD v0.12.1 [Bounds and indexed destinations](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Collections.md#bounds-and-indexed-destinations).

For `count <-:+ 1`, [resolve the operator](Entry.cod) in the current
world. [The scalar check](checking/Scalars.cod) admits the intrinsic
only when the selected family supplies addition and no declared
method applies. Its right parameter supplies the numeral's type.
[Preparation](Values.cod) reads that same writable slot, adds the
operand and stores the sum. This case covers local `UInt64` counters
and a numeral. See CoD v0.12.1 [Declared place aliases](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#declared-place-aliases).

A private 119-source observer of the real `cfe` input returned 82
for both loops, also with a renamed cursor. It distinguished a
literal extent (221), fill 257 (225), initial index 1 (234), storing
`i` alone (229), a missing store (227) and spelling the count update
as ordinary addition and assignment (226). The [file operation](InputOperation.cod)
still requires an octet buffer with a literal zero fill.

A separate saved comparison ran the counter. A temporary
[logical_file](Discovery.cod) counted slashes from start to past,
requiring two before continuing. [compile](Command.cod) returned 37
after the path guard. For zero through three directory segments
before `__main__.cod`, the saved command gave 1, 1, 37, 1. Changing
only the increment to two gave 1, 37, 1, 1. That guard did not exercise
indexed storage or the actual line producer.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both complete commands. Their own
reads matched all 127 sources each through EOF including 24 pcl files,
1,711,203 bytes for `cfe` and 1,711,185 for `cod`. Both returned 1 at
preparation without producing a successor.

### Distinguish line starts from path bytes

At [35d3efad](https://github.com/e-wrks/cod/tree/35d3efad4affc6a6c57366e228ded9112544cc2b)
[analyze](Project.cod) borrows the matched source for
[source_lines](SourcePosition.cod). Its document input supplies the
allocation grant for the result in the same owner. The selected
[method signature](formation/Methods.cod) carries the array's defining
key, index type and element type through a copy into another world.
[Call checking](checking/Calls.cod) needs all three. Both `PathBytes`
and `SourceLines` use a `UInt64` index. Only the first holds octets.
The second stores the same `ByteOffset` brand that indexes the input.
See CoD v0.12.1 [Array indices in a range](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Iteration.md#array-indices-in-a-range).

A private 119-source observer followed both signatures, the forwarded
source and the actual placement through the checked `cfe` entry. It
returned 82 for the original, renamed helper and arrays, a local
same-spelled octet array and reordered owner binders. The next statement
is the call to `read_module`. Checking the two loops,
executing `analyze` and building a successor were still open at that pin.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Each read exactly
127 sources through EOF including 24 pcl files, 1,704,526 bytes for
`cfe` and 1,704,508 for `cod`. Both returned 1 at preparation.

### Check the acquired parse run

At [34aa54b6](https://github.com/e-wrks/cod/tree/34aa54b686c9219773c547373b95a23c77b975fc)
[analyze](Project.cod) now has a checked acquisition tied to its actual
[fresh_run](../bundled/pcl/Run.cod) call. [The region check](checking/RegionResults.cod)
records the supplied width once. Both root writes share that start.
Each selects its own declared field by label and retains its position
in the evaluation order. The [record check](checking/Construction.cod)
applies recursively to inline products. The scalar facts for the
literals and conversions live with this construction. See CoD v0.12.1
[Region construction options](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#region-construction-options)
and [Stored fields](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#stored-fields).

A private 119-source observer read the actual acquisition in the
`cfe` input through the selected call and both checked roots.
The four declaration and initializer orders gave 82–85, the renamed
session 82, `ConsumedSuccess` in place of `EmptySuccess` 86 and
width 32 instead of 64 gave 114. In a separate copy the observer
found cuts 27, registered 4,294,967,301, hints and error codes 11
and 13, recovery 17 and the issue offset 29. These gave 106 and
109 after reversing both orders. The check followed conversion
children to the actual numeric inputs.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Their self reads
matched 127 sources each through EOF including 24 pcl files,
1,702,683 bytes for `cfe` and 1,702,665 for `cod`. Both returned 1 at
preparation. [The checked sequence](checking/Sequence.cod) at that pin
left `source_lines` pending. The document loan and tree emitter still
require a single root. Executing the new acquisition, lending the
two targets together and producing a successor remain open.

### Resolve the roots of a parse run

At [5611d6b3](https://github.com/e-wrks/cod/tree/5611d6b33adba647e1b8af0075e37f3b075c3710),
[analyze](Project.cod) resolves its acquisition of [ParseRun](../bundled/pcl/Run.cod).
The earlier single-root rule lost the entire schema on reaching
`issue`. [Formation](Formation.cod) now publishes a plain schema once
all its required product references resolve. [Method copies](formation/Methods.cod)
retain declaration order, target access and the original keys.
[Body resolution](Entry.cod) records the constructor heads in the
initializer expressions. [Definition lookup](checking/Definitions.cod)
gets the fields from each declaring revision, including inline
products and unsigned cells. Inline products cannot be read as links.
See CoD v0.12.1 [Root access and owner roles](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#root-access-and-owner-roles)
and [Stored fields](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#stored-fields).

A private 118-source observer followed the real `cfe` input through
`read_project`, `check_calls`, the present file arm and the names of
`analyze`. It read the sole header in that family and the declaring body
of `fresh_run`. The writable targets were `pcl/Session.cod`'s
`ParseSession` and `pcl/DiagnosticStorage.cod`'s `Diagnostic`.
All five constructor heads led to product declarations. The observer
returned 82, adding one for a reversed schema and two for reversed
initializer order. All four combinations agreed. Renaming the session
through the re-export kept 82. Replacing `EmptySuccess` with
`ConsumedSuccess` changed the resolved code from 2 to 0 and gave 86.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. The self-input traces
matched 126 sources each through EOF including 24 pcl, 1,695,582 bytes
for `cfe` and 1,695,564 for `cod`. Both returned 1 at preparation.
The [document construction](checking/Construction.cod) still requires
one root with null links. The [later acquisition check](#check-the-acquired-parse-run) follows these initializers.

### Notify the selected source after a file read

At [ec4611ee](https://github.com/e-wrks/cod/tree/ec4611ee97323dd53c64ea7b528222533e3e4f6c)
the [protected read](../design/Building.md#run-the-protected-project-read)
executes the two original [load](Project.cod) arms up to their respective
returns. [Preparation](FileResponse.cod) associates each statement with
its checked application. It follows the table back to the lexical
allocation, the text back to its launch input and the demand back to
the binding that chose the root. Each arm supplies its own Boolean.
[Emission](ReadEmission.cod) passes the original relative path to
[the notification](#execute-publication-updates-and-insertion). Only
the file provider needs the joined host filename.

For these inputs `read_project` has no lexical width override. Its
`Sources` starts at offset 8 in a 12-byte backing with 32-bit links
under CoD v0.12.1 [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#graph-edges-and-backing-movement).
The caller can independently use either document width. Both the
successful return and the failure exit load the current lexical base
after the last successful growth.

In a private comparison I relinked the emitted module at `-O1` with
the packaged driver and allocation wrappers. Each growth moved the
storage. For both document widths, at release the project entry
`界/__main__.cod` had state Absent on a miss and Reading on a hit.
Selecting the installed root and role recorded Bundled. Exchanging
the Boolean inputs exchanged the states. Passing the bundled root
only to the notifications changed the stored bytes without changing
which file opened. A directory with closed stderr returned 74 with
no publication. Failing each of the three lexical growths separately
on either normal path kept the head null and released the live
allocations before the terminal failure.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both intact commands. Their self-input
traces matched all 126 sources through EOF, including 24 pcl files,
1,694,726 bytes for `cfe` and 1,694,708 for `cod`. Both returned 1 at
preparation without publishing a successor. The saved comparison still
bounds `analyze`, the continuation after `load` and the one after the
protected read.

### Execute publication updates and insertion

At [7c014f63](https://github.com/e-wrks/cod/tree/7c014f63741c4cc552a92bad3e77c7daebbe5d85),
[preparation](Values.cod) follows the checked [note_source](Discovery.cod)
body. It copies the incoming spelling into D, chooses package and state
and calls the [lookup](#execute-the-checked-publication-walk). On a hit,
the result's owner input belongs to the nested call. Following its
forwarding edge identifies the controller in this activation. An update
returns immediately. A failed assertion also skips insertion but carries
failure instead of successful void completion.

The [allocator](InputEmission.cod) reserves aligned storage with an extra
count word only for arrays. It checks the remaining space before adding
the extent. Only successful growth changes the base, used length and
maximum alignment. The [emitter](ValueEmission.cod) holds the parent
offset while constructing the origin, then reloads the current base to
store the nested result. The previous head remains visible until the
completed record is linked. See CoD v0.12.1
[Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction)
and [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#graph-edges-and-backing-movement).

A private 118-unit observer took the selected notification from the cfe
input and emitted both widths with `Values.update`. A separate test entry
and moving `realloc` wrapper linked with packaged `tools/llvm cc` at
`-O0`, `-O1` and `-O2` returned 87 on these comparisons.

- Probe `p界` in the project and then the bundle. Losing the project file
  on read changed the earlier item to Absent. Both identities and the
  head survived. A bundled read changed the head to Reading. Repeating
  that read reached the assertion.
- Fail each reservation in turn for `p畍`. Neither old link changed.
  A subsequent insertion succeeded. New storage was filled with nonzero
  bytes before each initialization.
- The same controls passed after exchanging declarations with corresponding
  layout changes, reordering just the writes and changing the depth to
  4,294,967,301. A separate comparison exchanged the two state choices
  and checked only the first probe, which now stored Reading instead of
  Present. Replacing the copy’s source index with zero withheld preparation.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Both self-input traces
matched 125 files, including 24 pcl, through EOF, with 1,687,426 bytes
for `cfe` and 1,687,408 for `cod`. Both returned 1 at preparation.
That observer drove the notification independently. The [saved reader](#notify-the-selected-source-after-a-file-read) now uses both call sites.

### Execute the checked publication walk

At [efe40018](https://github.com/e-wrks/cod/tree/efe40018bf595e24d8309864fc4f8c4759a4a53c),
[find](Discovery.cod) returns the offset of a matching publication in
the sources owner, or zero in that same owner. Its caller can supply a
query from another owner. [Checking](checking/Links.cod) gives the
cursor and the present binding distinct slots. [Preparation](Values.cod)
uses the checked while test, the two arms and the existing short circuit.
[Field offsets](ProductStorage.cod) follow declaration order and the
actual edge width. This layout covers links, implicit byte enums and
branded unsigned words. The [LLVM emitter](ValueEmission.cod) resolves
the current base for each projection. Only the matching package needs
the counted byte spans passed synchronously to `same`.

See CoD v0.12.1 [Matching and control](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#matching-and-control)
and [Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#graph-edges-and-backing-movement).
A private 117-unit observer followed the actual cfe input to the selected
`find` call in `note_source`. It used `Values.walk` at both widths and
`ValueEmission.functions` to emit the definitions. An independent test
entry supplied the two controllers, root and query offsets and package.
With packaged `tools/llvm cc` at `-O0`, `-O1` and `-O2`, it returned 73
after checking all of the following.

- Three moves of both allocations preserved a later hit for `p界` past
  the same path in another package and `p畍` in the requested package.
  Equal-owner queries included an empty spelling and an embedded zero.
  Unlinking the earlier hit and moving again produced absence.
- Reordering the next link and both origin fields worked with the
  corresponding test layout. Advancing the cursor just before returning
  the selected item still returned the original item.
- Returning zero from the byte-length accessor changed the nonempty
  match to absence. An assertion in `same` on a different package's
  spelling was skipped. Reversing the two tests reached that assertion
  and produced failure, distinct from absence. The comparison used an
  inferred octet literal. Explicit `120:UInt8` still stops at scalar
  annotation resolution.

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both production commands. Each read
its 125 files through EOF, including 24 pcl, with 1,669,047 bytes for
`cfe` and 1,669,029 for `cod`. Both intact inputs stopped at preparation,
status 1. This observer supplied the list. The [next comparison](#execute-publication-updates-and-insertion)
includes the caller's allocations and writes.

### Check insertion after a publication miss

At [cc293cd7](https://github.com/e-wrks/cod/tree/cc293cd7347235c80928607d1a9b3c6bb180033e),
the checker follows [note_source](Discovery.cod) past the match on
`prior`. A hit still updates the existing publication and returns. Only
absence reaches the new record and the assignment to `sources.first`.

[Entry](Entry.cod) resolves both construction heads in the routine's
scope. [Construction](checking/Construction.cod) pairs each written
label with its declaration and keeps the writes in source order.
[Initialization](checking/Initialization.cod) follows the state and
package values, the required `FileOrigin`, its readonly filename and
the original nullable head in D. The depth conversion retains its
nominal type. The final assignment selects the writable field and the
completed record separately. CoD v0.12.1 specifies
[stored fields](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#stored-fields),
[owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction)
and [reference assignment](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#reference-assignment-and-swap).

A private 110-unit observer followed both notifications from the cfe
input through the previous head, owner and result identities (96).
Renaming the owner or reversing the declaration order of `FileOrigin`
kept 96. Reordering only the outer or nested writes changed the observed
order (201 or 211). Changing depth to 42 changed the numeric operand
inside the conversion (204). Replacing the prior head with null lost that read
(205). Omitting the final assignment lost the record use (193).
Removing the earlier return withheld this checked sequence (84).

The [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2` built both commands. Each read its 124 files
through EOF, including 24 pcl files, with 1,654,933 bytes for `cfe` and
1,654,915 for `cod`. Both returned 1 at preparation without a successor.
[Tree storage](Tree.cod) still accepts only null initializers for nullable
product links. At this pin the publication walk and mixed-field insertion still
needed preparation and execution.

### Compare publication paths

[Discovery.find](Discovery.cod) calls [same](Spelling.cod) only after
the package matches. Its two paths have independent byte counts.
`matches(a, b, 0:ByteOffset, b.size)` takes the upper endpoint from
`b`. It compares the length of `a` with the distance between the
endpoints and reads the arrays only when those lengths agree.

At [cb3ba957](https://github.com/e-wrks/cod/tree/cb3ba957cf48b69b2121d0cb7ec61ccfb97fd701),
[formation](Formation.cod) carries the selected receiver methods through
the array alias. [Checking](checking/Scalars.cod) follows both uses of
`a.byte_length` to [Bytes.@byte_length](../bundled/bytes/Storage.cod)
and its call to `byte_distance`. The readonly receiver's `self.size` is
a `ByteOffset`. The accessor returns a `ByteLength`. See CoD v0.12.1
[Member selection and receiver access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#member-selection-and-receiver-access)
and [Moving between endpoints](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Bytes.md#moving-between-endpoints).
A private 109-unit observer followed the two notifications on the cfe
input through both calls (96). Adding a sibling accessor kept 96.
Exchanging the forwarded arrays gave 52. Substituting a constant zero
for `self.size` removed the count read (174).

At [9f745b4d](https://github.com/e-wrks/cod/tree/9f745b4d2304e58456365651e7bd43f67eabe13a),
[preparation](Values.cod) uses the same function builder for the selected
accessor and the free calls. The invocation takes the receiver's data and
count together. The size operation yields only its count. A private
115-unit observer took the checked `same` and `matches` calls from this
walk, ran `function` on each and emitted their [LLVM definitions](ValueEmission.cod).
A separate test entry linked with packaged `tools/llvm cc -O1` saw true
for `a界` against `?a界!` at [1,5) and false at [0,4) and [1,4).
Equal empty paths matched. The equal-length paths `a界` and `a畍` differed.
Comparing `aaa` with `aaa` at [1,4) reached a failed bounds check.
An earlier mismatch skipped that read.

In a private [saved command](../design/Building.md#run-the-protected-project-read)
comparison, replace the suffix of `compile` starting at `const ref messages`
with `return 37`. Insert `if (!same(source, source)) return false` before
`val segment` in `logical_file`. Both `__main__.cod` and `界/__main__.cod`
reached 37. Changing just the accessor's upper endpoint to zero made
both fail the entry check with status 1 or 74 with closed standard error.

Using the [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2`, both intact commands read their own 123 files,
including 24 pcl, through EOF. The traces accounted for 1,643,530 bytes
for `cfe` and 1,643,512 for `cod`. Each returned 1 at preparation without
a successor. The saved comparison exercises the byte operation separately.
Executing the publication walk and inserting a new publication remain open.

### Follow the publication cursor

At [b36c9d99](https://github.com/e-wrks/cod/tree/b36c9d999856ddd531d52991f50f993e4e79d07f),
[find](Discovery.cod) initializes the cursor from `sources.first`.
The checker retains the loop test and both match arms. Only a matching
package calls `same` on the stored path and the query. A hit returns the
current publication. Otherwise the cursor receives `item.next`. An absent
cursor ends the walk with null in the same owner. See CoD v0.12.1
[Reference assignment and swap](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#reference-assignment-and-swap)
and [Matching and control](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#matching-and-control).

[Links](checking/Links.cod) checks the role and access at each transfer.
The two projections through `origin` inherit its readonly access.
A private 109-unit observer on the cfe input followed both calls from
`note_source` to the loop, the conditional comparison and the cursor
links (96), also with renamed locals or owner. Substituting `||` changed
the guard observation (161), resetting to `sources.first` lost the next
edge (163), and `same(path, path)` lost the projected argument (156).
At that pin the call retained `PendingCall`. The [next comparison](#compare-publication-paths)
follows the selected body.

The same change admitted a scalar `while` that the emitter did not
handle. Inserting `val again <- entry` and
`while (again) { again <- false }` after the segment declaration in
`logical_file` aborted the compiler at `b36c9d99`. At
[9dae4aad](https://github.com/e-wrks/cod/tree/9dae4aadb165e8f32995315ea71e261fb710a5cb)
[the emitter](ValueEmission.cod) puts the test before the first trip and
repeats it on fallthrough. In the bounded compile with a final 37, both
that program and a three-trip countdown saved and returned 37. A return
of false in the loop reached the invalid-entry diagnostic (1). The
[launch comparison](../workloads/launch/commands.py) distinguishes zero,
three and excess trips. This covers scalar control through an ordinary
body. Explicit loop transfers and new cleanup scopes remain separate.
See CoD v0.12.1 [Conditional loops](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Iteration.md#conditional-loops).

With the [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2`, both corrected self-input traces matched
the 123 source files, including 24 pcl, with one EOF per file and
1,635,815 bytes for `cfe`, 1,635,797 for `cod`. Both returned 1 at
preparation without a successor.

### Check the matched publication update

At [287ea429](https://github.com/e-wrks/cod/tree/287ea4297dda7525e0b8ea68caccb913bb1fb8c8),
the checker follows [note_source](Discovery.cod) through its match on
`prior`. Only the typed arm binds `earlier`. The assertion reads the
matched publication's state. The assignment selects that same field
through the writable loan. The return ends this arm before insertion.
Absence leaves the construction of a new publication as the next demand.
See CoD v0.12.1 [Matching and control](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#matching-and-control)
and [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#binding-access-and-placement).

[Formation](Formation.cod) retains declaration order, access and selected
types in `ProductField`. A product can mix enum and branded cells with
required and nullable links. [Tree layout](Tree.cod) and the earlier
[null initializer](checking/Construction.cod) still require nullable
fields throughout. [Value preparation](Values.cod) stops on a projected
field until its storage and control are available.

A private 108-unit observer saw both projections through the same
matched loan, the code for `Present`, seven fields in declaration order,
readonly `origin` and `via`, writable `next` and the branded depth.
It reached the fixed reference after the match (96), also after a local
rename. Moving state last changed the order observation (110). Changing
the asserted value or enum order changed the observed literal (112).
Removing the assignment left one projection (102). Removing the return
withheld the checked sequence (84). These are checks of the selected
body. Execution still needs the lookup walk, update and insertion.

The [same verified seed](../translator/README.md#store-target-access-in-a-method-result)
built both commands with packaged Clang++ at `-O2`. Each read all 122
files including 24 pcl with matching byte counts and EOFs, 1,623,230
bytes for `cfe` and 1,623,212 for `cod`. Both returned 1 on their own
sources at preparation without a successor.

### Bind the publication lookup

At [27b73b82](https://github.com/e-wrks/cod/tree/27b73b82c6560d57d2271654ccb568a269781d98),
both arms of [load](Project.cod) reach the call to `find` inside
[note_source](Discovery.cod) during checking. The grant on the sources
parameter places the filename in D. The selected result role of `find`
retains D even on absence. The writable target permits a later state
change under a borrowing role. Allocation still needs its own grant.
See CoD v0.12.1 [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#binding-access-and-placement)
and [Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction).

A private 108-unit observer followed the checked calls from the cfe
entry. It found both placements and both writable receipts (96), also
with renamed locals and owner binders. A readonly receipt gave 97.
A forwarding helper took the path first and the sources second. With
the filename in D and again in the short-lived lexical owner, the result
still selected the second input (96). With both formals under a single
owner and the allocated array first, checking stops explicitly. The
current receipt follows a forwarded product as its owner witness.
The body of `find`, the match on
`prior` and execution of the update or insertion remain open.

Using the [verified seed](../translator/README.md#store-target-access-in-a-method-result)
and packaged Clang++ at `-O2`, the [per-file comparison](../translator/README.md#independent-reads-and-their-limit)
matched all 122 files and EOFs per command, including 24 pcl files.
`cfe` read 1,616,606 bytes and `cod` read 1,616,588. Both returned 1 on
their own sources with the preparation diagnostic and no successor.

### Emit the checked file read

At [13f59274](https://github.com/e-wrks/cod/tree/13f59274587e0a422a3f1d159c525e968fe9496e)
a private 110-unit client followed the actual `cfe` call to
[read_bytes](Project.cod) and required [file_input](InputOperation.cod)
before adding the [file operation](InputEmission.cod) to a small LLVM
observer. It used the production verifier, linker and [image adapter](../tools/README.md).
The observer supplied the path and storage and inspected the answer.
The [later saved caller](../design/Building.md#run-the-protected-project-read)
connects that operation to the compiler's control flow.

The isolated seed client accepted `from` as a formal name in two
private helpers. Those helpers were outside the 117-source closure.
Selecting `file_input` through the production reader exposed the first
use at `InputOperation.cod:40:70`. The helpers now use `origin` in
accord with CoD v0.12.1 [Reserved words](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#reserved-words).

The preparation checks the selected [provider](../bundled/os/file/Input.cod)
and the order and reachability of its calls. Making finish conditional
kept the same static calls but withheld the operation. So did reversing
the open test, using a different finish procedure or replacing the file
size with zero. Renaming locals or spelling `!` as `not` kept the read.

At both widths a missing file returned offset zero. An empty file
returned an aligned nonzero offset with count zero. After another 4 MiB
reserve, the last byte of a 129024-byte file ending in 界 was 140, and
`A NUL B` ended in 66. Directory, dangling final link and non-directory
parent produced I/O departures and left the result slot untouched.
An acquired handle is disposed on each exit. Only a completed exact
read reaches explicit finish. See CoD v0.12.1
[Native handles](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/NativeInterop.md#native-handles).

For [graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#graph-edges-and-backing-movement),
the payload must fit after padding and the eight-byte count.
A private `realloc` wrapper on emitted bitcode saw a request for exactly
2³² bytes from used extents 17, 24 and 25. One more byte failed before
the request. Forcing allocation failure preserved the old bytes and
allowed a subsequent empty array at 24, 24 and 32 respectively.
The wide path uses a practical host object limit of 2⁶³−1 bytes.

Both unmodified commands read 117 files each including 24 pcl files.
The traced totals were 1,551,041 bytes for `cfe` and 1,551,023 for `cod`.
Both stopped at preparation on their own inputs with no successor.

### Follow the file result into analyze

At [939c7061](https://github.com/e-wrks/cod/tree/939c70617646d1d8386de324c337562aadbbd0e2)
[load](Project.cod#L105-L124) matches the pointer received from
[read_bytes](#keep-the-path-and-file-bytes-in-their-own-owners).
[Checking](checking/Sequence.cod) binds each call to its expression
in the corresponding arm. The call list contains two `note_source`
sites. Only absence selects the false input. A present array, including
an empty one, selects true and supplies the first input to `analyze`.
An I/O departure never reaches the match. See CoD v0.12.1
[Matching and control](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#matching-and-control).

[Owner matching](checking/Calls.cod) follows the array's result
placement and the anchor of the reached list back to the document
input. All three satisfy N. The source stays readonly. The allocation
grant comes from the caller. See
[Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction).

A private 104-unit observer followed the actual `cfe` entry to both
arms (96), including a renamed owner and reference binding. Reversing
one notification gave 167 or 170. Duplicating the present notification
gave 172, changing the forwarded role gave 176 and omitting `analyze`
gave 171. This checks the calls up to the two callee bodies.

A separate 87-unit seed client exposed `load`, `Reached`, `Publication`
and `Availability` without changing their implementations. At both
document widths it returned 97 after 262,144 further bytes of growth.
The same name selected an empty project file or six bundled bytes.
Both gave clean revisions. Malformed UTF-8 left a revision and a
finding. Absence recorded an absent source with no revision. An
intermediate path component that was a file raised an I/O error and
left the list empty.

The [verified seed](../design/Building.md#run-the-output-guard) and
packaged `-O2` build read 116 sources each including 24 pcl.
Traced lengths and EOF matched every file, totaling 1,550,783 bytes
for `cfe` and 1,550,765 for `cod`. Both stopped at preparation with
status 1. No successor executed the file read.

### Check the input handle

At [180c11aa](https://github.com/e-wrks/cod/tree/180c11aa4206f7206c616b7228377ce322a8aeaf)
[read_if_present](../bundled/os/file/Input.cod) receives the
[lexical path](#keep-the-path-and-file-bytes-in-their-own-owners).
The [acquisition check](checking/NativeCalls.cod) shared with the
stderr installation selects the constructor and its nominal result.
The local owns the successful acquisition. Every handle argument
borrows that same instance. See CoD v0.12.1
[Native handles](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/NativeInterop.md#native-handles).

The [checked sequence](checking/Sequence.cod) retains the branch on
`!present`. An ordinary false from open returns absence in B. A checked
I/O departure skips the return. A present file, even an empty one,
reaches size, exact read and finish. The size slot converted to
`ByteOffset` gives the extent of the zero-filled array in B. The read
borrows writable bytes under a nonallocating owner. Only after finish
does the function lend those bytes readonly. Scope exit still owes
disposal on every acquired path.

A private 104-unit observer at `-O2` found all four loans and the
selected buffer through the actual `cfe` entry (94). Renaming the
handle local and both array types or inserting a prior routine kept
94. Removing the negation gave 155. Dropping read or finish gave
144 or 151, and doubling finish gave 154. Changing the native finish
declaration and its call together gave 152. A nonzero fill left the
body outside this subset (130).

A separate saved `cod` with [the bounded compile tail](../design/Building.md#run-the-entry-name-check)
exercised [Boolean negation](ValueEmission.cod) on the final comparison
in [logical_file](Discovery.cod). For `界/__main__.cod`, `界/start.cod`
and `a/`, the original gave 37, 1, 1. Both `!` and `not` gave 1, 37, 1
with the expected diagnostic on each failure. Two spaced negations
restored the first results. The trailing slash failed before the comparison.

The [same seed](../design/Building.md#run-the-output-guard) and packaged
`-O2` build read 116 files each, 24 pcl, with 1,544,777 bytes for
`cfe` and 1,544,759 for `cod`. Each file matched the inventory through
EOF. Both commands returned 1 at preparation. Emitting the checked
file operations and producing a successor remain open.

### Keep the path and file bytes in their own owners

At [1ed836b7](https://github.com/e-wrks/cod/tree/1ed836b7292b6b02ea19b98daa01fb66b2da8152)
[load](Project.cod) passes the [filename snapshot](#follow-the-filename)
to [read_bytes](Files.cod). Its call to `host_path` allocates a required
`PathBytes` array in the current activation. Its call to
[read_if_present](../bundled/os/file/Input.cod) forwards the document
owner for a nullable result. Returning that pointer preserves absence
and the selected owner. An I/O departure bypasses receipt.

The [selected array contracts](formation/Methods.cod) keep the axis as
a scalar type. The path loop uses a plain `UInt64` index. Both
`SourceBytes` and `FileBytes` denote `Bytes` indexed by `ByteOffset`.
[Checking the receipt](checking/Sequence.cod) compares the array,
axis and owner before following the local to the return. See CoD v0.12.1
[Array size and index type](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Collections.md#array-size-and-index-type)
and [Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction).

A private 104-unit observer followed these calls from the actual
`cfe` entry (91). Aliases for the path type and both primitives, or a
renamed owner in either helper, kept that result. Replacing either
index with `0:UInt64` withheld the [copy evidence](ByteCopy.cod) (112).
The checked prefix ends before the match on the returned bytes.

A separate 86-unit seed client ran `read_bytes` at both document widths.
After another 524,288 bytes of growth it read `α界`, a present empty
array and absence for a missing file (91). Using the first file as a
directory raised a caught I/O failure (92). Checking the provider body
and executing this read in a saved compiler remain open.

Using the [verified seed](../design/Building.md#run-the-output-guard)
and packaged `-O2` build, both commands read the full 116-file
inventories, including 24 pcl files. Per-file byte totals and EOF
matched, with 1,533,675 bytes for `cfe` and 1,533,657 for `cod`.
Both self-inputs stopped at preparation with status 1 and no successor.

### Follow the filename

At [2738f3b5](https://github.com/e-wrks/cod/tree/2738f3b5b40a1caf8a51b9977790ffb6c22b8434)
the [selected load](#check-the-call-to-load) carries a checked
[statement sequence](checking/Sequence.cod) up to the pointer binding
for `read_bytes`. The grouped syntax supplies the order and branches.
[Scalar checking](checking/Scalars.cod) pairs each comparison with its
enum domain and records both arms of the demand expression. Input five
to [host_file](Project.cod) reads that local slot.

The test calls [project_request](Discovery.cod). There are four static
append sites. The selected arm appends the project or bundled root.
The separator and path follow. All three executed calls use the same
builder. Its actual target travels with the loan. The formal's type
spelling supplies the member family admitted at the use. Each site
retains its selected method and the [checked append](checking/Append.cod)
when available. See CoD v0.12.1 [Member selection and receiver access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#member-selection-and-receiver-access).
On normal return `load` takes the filename snapshot.

A private 104-unit observer built at `-O2` followed the checked calls
from the real `cfe` entry and returned 89. Changing only the first arm
to `ReadBundled` gave 80. Passing bundled instead of root or root instead
of path to append gave 67. Doubling the selected primitive call in
[StringBuilder](../bundled/string/Builder.cod) withheld its evidence (62).

A separate 87-unit seed client exposed `host_file` and repeated the
demand and snapshot expressions. After another append the two snapshots
still contained `根/界.cod` and `packages/界.cod` (93). Changing only
the second test in `project_request` from `ReadProject` to `ReadBundled`
failed the first comparison (45). This runs the helper directly. Running
the checked sequence in a saved compiler remains open.

The [same verified seed](../design/Building.md#run-the-output-guard)
and packaged `-O2` build gave two complete reads of 116 files each,
including 24 pcl, with 1,524,677 bytes for `cfe` and 1,524,659 for
`cod`. Both self-inputs still stopped at preparation.

### Check the call to load

After the [entry guard](../design/Building.md#run-the-entry-name-check),
[compile](Command.cod) protects its call to [read_project](Project.cod).
At [94c9d6bd](https://github.com/e-wrks/cod/tree/94c9d6bd600f04b315cd8eecbfc8c1ac9063da6b)
the checked application has a [prefix](checking/Records.cod) ending at
the binding of `clean`. The call to `load` can propagate an `IOException`
to the protected caller. A normal false result still leaves the
`dest.revision` decision to the continuation.

[Formation](Formation.cod) resolves product fields in the declaring
revision. A selected `Sources` keeps the key for the private target
`Publication` of its first link without making that spelling available
in Project. The [same initializer check](checking/Construction.cod)
matches null writes to fields for a region root and for ordinary products.
`sources` belongs to this invocation. The explicit placement of `reached`
uses the owner granted through `dest`. The second allocation can move
the backing of `dest`. Keep both targets by owner and offset.
See CoD v0.12.1 [Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction).

A private 103-unit observer at `-O2` followed `check_calls` on the actual
`cfe` entry through the protected predicate. It found the selected
definition and all eight inputs in order. The three texts came from
root, bundled and entry. The fourth was `ProjectFile:SourceRole` with
code zero. Then came the original destination, both fresh targets and
the original message builder. It returned 88 even with the four
`Reached` writes reversed. Exchanging bundled and entry gave 52.
Moving `ProjectFile` to second in the declaring enum or requesting
`BundledFile` gave 56. The supported literal uses the admitted domain
and implicit byte code in declaration order. Explicit codes and aliases
remain outside this check. See [Expected enum members](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#expected-enum-members)
and [Typed enum domains](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#typed-enum-domains).

With the [verified seed](../design/Building.md#run-the-output-guard)
and packaged `-O2` build, both processes read 115 files including 24 pcl
to EOF, 1,509,501 bytes for `cfe` and 1,509,483 for `cod`. Neither
produced a successor. Checking the body of `load`, continuing the read
and running it in a saved program remain open.

### Check the path arithmetic

The two argument types decide what `+` means in [logical_file](Discovery.cod)
and [named](Spelling.cod). The [selected definition](../bundled/bytes/Storage.cod)
takes an offset and a length. It asserts that the count fits, then adds
two converted words. In `byte_distance` the subtraction of two offsets
produces an offset before conversion to `UInt64` and then `ByteLength`.
See CoD v0.12.1 [Numeric brands](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#numeric-brands)
and [Moving between endpoints](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Bytes.md#moving-between-endpoints).

[Checking](checking/Scalars.cod) keeps a computation on each application
whose body it can check completely. The grouped tree still determines
order and short circuiting. Each checked expression identifies its type
and operation, including its local slot or selected call where needed.
[Selection](checking/Calls.cod) tests computed arguments by type, including
the declaring key of a brand. A selected body outside this subset leaves
the computation unavailable. Only an unsuccessful search with no
applicable declaration can fall through to intrinsic arithmetic.

At [8214efaf](https://github.com/e-wrks/cod/tree/8214efafae214d2bdca81ba17bbf803fd6856d35)
a private 102-unit observer at `-O2` followed the returned application in
the [checked predicate](#select-the-entry-predicate). It saw eight
declared calls in `logical_file`, two more in `named`, both negated
comparisons and the intermediate types above. A competing
`(ByteLength, ByteOffset)` method in either order preserved status 85.
Changing the final addition to subtraction gave 63. Removing its
assertion gave 38. Replacing the distance assertion with `assert true`
gave 36. A recursive mixed addition withheld the computation (39).
These statuses inspect checked operations. No assertion or loop in
the inspected body ran as part of that check.

Both [seed-built readers](../design/Building.md#run-the-seed-built-readers)
read 111 sources each including 24 pcl. Traced self-inputs matched the
archive through EOF at 1,459,293 bytes for `cfe` and 1,459,275 for `cod`.
They stopped at preparation with status 1 and no successor image.

### Locate the byte operators

In [logical_file](Discovery.cod), advancing past a slash adds a
`ByteLength` to a `ByteOffset`. The catalogue declares the family and
its fixity. The overload lives in [byte storage](../bundled/bytes/Storage.cod).
Looking up its body ordinal in the catalogue would miss the definition.

[Formation](Formation.cod) combines the contributions for an arithmetic
family in selection order before committing a successful request. Local
aliases share the result and keep their own grants. A publication-only
selection leaves the local vocabulary alone. Within this read a
[free method](formation/Methods.cod) carries the contributor's package,
path and revision-local ordinal, so repeated selections of the same
definition contribute once. [Body lookup](checking/Definitions.cod) uses
that contributor for the ordinal and [body checks](checking/Bodies.cod)
use its source for the recorded spans. This locator only covers the
defining interpretation here. It cannot identify arbitrary adaptations.
See CoD v0.12.1 [Visibility and family identity](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Modules.md#visibility-and-family-identity)
and [Moving between endpoints](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Bytes.md#moving-between-endpoints).

At [b250d647](https://github.com/e-wrks/cod/tree/b250d647be9301336b9922f511fbea7c138b953b)
a private 101-unit `-O2` observer followed the [checked predicate](#select-the-entry-predicate)
from the real `cfe` entry. It found the catalogue family and one available
definition from byte storage at all three additions and at `first + i`
in [named](Spelling.cod). It followed four uses of `byte_distance` and
found the comparison and subtraction in that body. Reversing the two
selections, repeating one, or using `⊕` through a façade preserved 85.
Changing just the final addition in the contributed body to subtraction
gave 63. These observations establish resolved uses and available
definitions. Typed selection and execution of the loop remain open.

The [reader recipe](../design/Building.md#run-the-seed-built-readers)
with the [verified seed](../design/Building.md#run-the-output-guard)
gave 110 files including 24 pcl per command. Traced self-inputs matched
each archived file through EOF, totaling 1,432,021 bytes for `cfe` and
1,432,003 for `cod`. Both stopped at preparation with status 1 and no image.

### Select the entry predicate

After the [root check](../design/Building.md#return-through-tree-release),
`compile` tests [command_entry](Discovery.cod). Its `text_bytes` call
places a copy in that invocation's lexical owner. It then calls
`logical_file(source, 0:ByteOffset, source.size, true)`.

[Formation](Formation.cod) records a plain brand of the builtin
`UInt64` with its own declaring key. [Header copies](formation/Methods.cod)
keep that key and [resolution](Entry.cod) records the annotation on the
actual expression. A length and an offset can both be zero. Only the
offset matches the selected first bound here. The other bound uses the
array's declared index type. See CoD v0.12.1 [Numeric brands](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#numeric-brands)
and [Array size and index type](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Collections.md#array-size-and-index-type).

At [4114aadd](https://github.com/e-wrks/cod/tree/4114aadd3caeb567df09deece90ff430ae9a7622),
adding a valid overload taking a second array in place of the upper
bound lost the selected predicate in either declaration order. Both a
loan and its size record the measured array. [Applicability](checking/Calls.cod)
now requires an actual array input before using that record as a loan
or as evidence of its owner.

At [4a6106ab](https://github.com/e-wrks/cod/tree/4a6106abeaf31d3cc087b576a75d6076cb4110a6),
a private 101-unit observer built at `-O2` read the real `cfe` entry.
After `check_calls` it followed the region return, then the second early
condition through negation to the selected application. Its
[checked predicate](checking/Regions.cod) retained the placement in that
activation, the indexed byte copy and the returned call with a linked
definition. The size referred to the first input’s array. Zero had the
copy's axis key. Changing the final Boolean alone changed the observer's
status from 81 to 82. Both orders of the competing array overload
again gave 81. Renaming both brands and competing on a `ByteLength`
first bound also preserved selection. Fixing the copy's source index at zero left the call linked
without copy evidence.

Using the [same verified seed](../design/Building.md#run-the-output-guard)
and [reader recipe](../design/Building.md#run-the-seed-built-readers),
both full reads matched their seed inventories through EOF. Each had
110 sources including 24 pcl. Per-file byte counts matched the archive,
1,424,911 for `cfe` and 1,424,893 for `cod`. Both returned 1 at
preparation without output. Linking the call establishes neither the
meaning of the path loop nor its execution.

### Return through the owned tree

In the [current call](Command.cod), `tree.root` is fourth. The last
argument is the forwarded output from `save` or the literal `""` from
`run`. [Argument preparation](Launch.cod) requires the root loan to
select the very acquisition held by the [checked return](checking/Regions.cod).
The two entries share the [same tree layout](Tree.cod). The constructor
sets the edge width. Declared order sets the field offsets and the
written initializers determine the order of the stores.

For the [bounded run](../design/Building.md#return-through-tree-release)
the eight-byte prefix holds `CoD`, version 1, width in bits, edge size
in bytes and two zero bytes. The four-link root begins at offset 8.
The compiler passes the backing and offset separately. Growth during
the call remains outside this implementation. See CoD v0.12.1
[Graph edges and backing movement](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Regions.md#graph-edges-and-backing-movement)
and [Region construction options](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#region-construction-options).

A draft helper supplying a two-input Boolean callback to a function
with a nullable placed result stopped at the inline body. The two
argument walks share list construction directly. Revisit that callback
combination if a caller needs it.

### Follow each early return

[save](Command.cod) can return through `report` before acquiring the tree.
[Checking](checking/Bodies.cod) follows each selected early application
with the same enclosing call path. This catches recursion without making
one use of `report` block another. When the [comparison](../workloads/launch/commands.py)
replaces the standard exception with a local product, `cfe` reaches the
uncovered delivery in `report` first. Restoring just its handler exposes
the same uncovered project read as `cod`.

The [launch operation](Launch.cod) keeps each argument's site and proven
position. Each checked measurement identifies its input through the
forwarded parameter. [Preparation](Preparation.cod) takes the message
literal from the calling revision and checks [the same provider](StandardError.cod)
as for a builder snapshot. The remaining body must consist of the exact
checked literal return. [LLVM emission](Build.cod) reads the arguments in
order after the count test and compares CString lengths in bytes. See
CoD v0.12.1 [Host modules](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/BuiltinModules.md#host-modules)
and [Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#argument-binding-and-defaults).
The [saved comparison](../design/Building.md#run-the-output-guard)
stops short of the real tree acquisition.

### Check the operations behind the usage text

The [shared command](Command.cod) appends three pieces, snapshots the
builder and passes the immutable text to `report`. For CoD v0.12.1
[Builtin facilities](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/BuiltinModules.md#builtin-facilities),
resolve the storage primitives in the body that calls them. The
[builder](../bundled/string/Builder.cod) calls `append_utf8` as
`append_piece`. A matching header could describe a method that writes
twice or does nothing.

[Member selection](checking/Calls.cod) establishes the receiver and
String input. [The body check](checking/Append.cod) follows the selected
ordinal. One direct primitive call must use the receiver and the piece
in order, by their original bindings. Only then can a consumer use
`MemberCall.primitive` for a single append.

[Spelling.text_bytes](Spelling.cod) places its result in the owner's
storage supplied at the call. The [body resolver](ByteCopy.cod) follows
one allocation, a traversal from zero up to the exclusive array size,
and the return of that array. The length comes from the input's UTF-8
size. The loop writes each slot from that same index of the same input.
While the defining scope is live, [formation](Formation.cod) retains
the array and axis keys and the resolved primitives. [Checking](checking/Bodies.cod)
matches those keys and the placement to the selected result. A consumer
needs `Application.byte_copy` to assume a copy. A placed array loan
alone leaves its contents unknown.

At [b698669c](https://github.com/e-wrks/cod/tree/b698669c7e34787eca5d6f2e2cf1857821bf9cff)
a private observer after `check_calls` on `exit(usage("SAMPLE"))` found
three appends and a copy. Renaming the primitives, array, axis, locals
or the result owner and its call label preserved the operations.
Doubling the unused builder overload also preserved them. Doubling or
removing the selected String overload's write withheld its operation.
Replacing either index by zero, starting at one or taking a stride
of two withheld the copy. In particular, repeating the first source
byte would corrupt multibyte text. These checks establish effects
available to preparation. They do not execute a generated usage branch.

The [verified seed](../translator/README.md#carry-a-checked-status-into-preparation)
matched the unchanged build inputs and SHA-256 beginning `9f0ffbea`.
Both commands rebuilt at `-O2` and read the exact 105-file inventories
including 24 pcl files. Per-file reads through EOF totaled 1,363,884
bytes for `cfe` and 1,363,866 for `cod`. Both returned 1 on their own
entries with the preparation diagnostic and no successor.

### Check the native delivery

[StandardError.cod](../bundled/os/file/StandardError.cod) uses one
installation for two calls. In `send`, [argument checking](checking/Entries.cod)
matches the symbol's defining key to that installation. The handle loan
keeps both the use and the live instance. The other input forwards
the byte loan from `report`. Requiring these two inputs to share an
owner makes the write inapplicable. [Selection](checking/Calls.cod)
checks the nominal handle, array and axis keys before the
[native call check](checking/NativeCalls.cod) links the selected definition.

Under CoD v0.12.1 [Incoming bindings and checked departures](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#incoming-bindings-and-checked-departures),
the write must be covered by `send` itself. Its departure through the
supplied group reaches the handler in `report` and skips the flush.
Only normal return reaches the provider's flush. Either departure and
normal completion leave the installation, restore the prior binding and
dispose of the acquired handle once. Acquisition failure creates no
such obligation. See [Installing a declared symbol](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#installing-a-declared-symbol)
and [Native handles](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/NativeInterop.md#native-handles).

At [fc756106](https://github.com/e-wrks/cod/tree/fc75610603d2cc575afaf64cf20b817d90a619f0)
both command reads retained the write and flush declarations at bytes
230 and 378. Their symbol reads at 707 and 1116 pointed to the same
installation as the [normal release](checking/Resources.cod). The
argument at 721 forwarded the actual bytes. Moving `send` to another
file with `@destination as @writer` preserved the instance. Declaring
a second symbol with the same handle type withheld the write. Changing
just the flush symbol retained the write without a completion.
The [command checks](../workloads/launch/commands.py) also remove
`throws IOException` from `send` and require the finding at the write.
These checks cover the caller and native declarations. The later
[generated usage branch](../design/Building.md#run-the-protected-usage-branch)
executes the selected operations and cleanup on a separate program.

### Follow the supplied body

In [with_stderr](../bundled/os/file/StandardError.cod), `deliver()`
denotes the local `here` parameter. The [invocation check](checking/Resources.cod)
matches the occurrence to its binder and slot one of the selected
call. An unrelated free procedure with the same shape cannot invoke
that supplied body.

The [invocation](checking/Calls.cod) keeps the current installation
and the paired input. The input designates the activation of `report`
that supplied the grouping body. That body borrows `bytes` from
`report` and retains its checked destination. The active invocation
supplies the writer. No writer is captured from the supplier.
See CoD v0.12.1 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access)
and [Installing a declared symbol](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#installing-a-declared-symbol).

At [7c57c114](https://github.com/e-wrks/cod/tree/7c57c114564b748e332a725773e56fa19f54995e)
both command reads retained the invocation at bytes 1090–1099
and its parameter at 979. The first pending statement belongs to
`send` at 695 in the same provider. The [launch checks](../workloads/launch/commands.py)
rename the parameter and call together, substitute a free call,
and redirect the supplied call to a definition in `Command.cod`.
The last case locates the pending operation in that definition.
The [native delivery check](#check-the-native-delivery) continues from there.

### Check the installed handle

The supplier's completed [report](#check-the-protected-diagnostic-delivery)
leads to a separate demand on [with_stderr](../bundled/os/file/StandardError.cod).
[Resource checking](checking/Resources.cod) selects the private constructor
on its empty input list. It checks the result against the handle declared
by the actual symbol and the departure against the provider's own
declaration. The catch in `report` cannot widen the provider's contract.
[Definition lookup](checking/Definitions.cod) links the selected native
declaration in the same read as the provider.

Under CoD v0.12.1 [Native handles](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/NativeInterop.md#native-handles)
and [Installing a declared symbol](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#installing-a-declared-symbol),
only a successful acquisition installs the resource and incurs a disposal
obligation. Acquisition failure leaves the prior binding in place. The
checked installation records the statement, symbol and constructor call
on the success path. The [invocation](#follow-the-supplied-body) uses that binding.

At [e8bc8379](https://github.com/e-wrks/cod/tree/e8bc8379332b7b6d118fab94ef27ceef7f6b346a)
the provider records for both commands kept the statement, symbol and
acquisition at bytes 1031, 1038 and 1054, the native declaration at
185 and the pending invocation at 1090. Renaming the handle and symbol
kept their correspondence. Changing either the target or the constructor
alone withheld the installation. Changing both to a second handle found
its own constructor. Removing `throws IOException` from the provider
alone left the acquisition uncovered. Removing it from both declarations
kept the installation. The [command checks](../workloads/launch/commands.py)
cover the real project, mismatched symbol and uncovered departure.

### Resolve the standard error provider

The [file provider](../bundled/os/file/StandardError.cod) declares
`StandardError`, a private constructor and an owning `@destination`.
[Formation](Formation.cod) keeps the nominal handle distinct from
the local right to construct it. A use of the resource has two keys,
one for the declared symbol and one for the handle it holds. A type
alias carries no constructor into the receiving scope.

The [method header](formation/Methods.cod) retains the constructor's
handle result and each native procedure's written result. A `handle`
formal borrows a live selection with an owner witness. In these
signatures `const owner S` grants no allocation. `error_write` also
borrows a readonly array under `const owner T`, with distinct array
and axis keys. The private constructor, write and flush each declare
`IOException`. Each retains its actual native declaration through the
ordinary read-local method link. See CoD v0.12.1
[Native handles](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/NativeInterop.md#native-handles)
and [Declarations and scalar results](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/NativeInterop.md#declarations-and-scalar-results).

At [1f25a8a8](https://github.com/e-wrks/cod/tree/1f25a8a8671090d301c915777ab5ba6ee5a4f3ae),
after each command read returned, the saved `with_stderr` uses identified
the installation at byte 1038, acquisition at 1070, flush at 1104 and
resource at 1116. The supplied `deliver` is a local formal. In `send`
the write and resource start at 695 and 707. Renaming the type or
reordering the owner binders kept the corresponding references.
Moving the handle and constructor into a separate file and selecting
`Channel as StandardError` preserved the borrowed type. Acquisition
stopped at byte 1045 of the edited file. Removing the handle mode or
requesting writable bytes withheld the affected header. In both reads
`make own handle StandardError(missing)` stopped at 25:58 in the edited
provider. The [parser](Parser.cod) requires empty parentheses here.

These facts supply the [installation check](#check-the-installed-handle). The [native implementation](../bundled/os/file/StandardErrorPosix.c)
runs in the seed-built command. Production still needs its own preparation.

### Check the protected diagnostic delivery

In [report](Command.cod), `with_stderr() { send(bytes) }` supplies
one grouping body. The [header](formation/Methods.cod) requires a
synchronous `here deliver() -> void`. [Selection](checking/Calls.cod)
matches that input before checking the supplied statement. The call
list links definitions. It does not schedule `send` after `with_stderr`.

The [checked delivery](checking/Delivery.cod) retains the supplying
activation and the actual byte loan. The lexical binding comes from
`report`. A call to `deliver` uses the writer installed at invocation
by [with_stderr](../bundled/os/file/StandardError.cod). Neither the
literal nor its supplier saves a writer. Both checked departures lead
to the same `IOException` handler. The handler returns 74. Only normal
completion reaches the final return of 1. See CoD v0.12.1
[Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#direct-lexical-access)
and [Installing a declared symbol](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#installing-a-declared-symbol).

A trailing body binds slot one under CoD v0.12.1
[Inline here arguments](https://github.com/e-wrks/cod-lang/blob/v0.12.1/design/SymbolicDynamicScope.md#inline-here-arguments).
At 756f23cd the checker appended the supplier. This reversed applicability
for `with_stderr(7) { send(bytes) }` with an extra `count:UInt64` formal.
The [argument reader](checking/Entries.cod) now pairs the supplier first
and keeps ordinary operands in written order. The call matches only
with `here deliver() -> void` before `count`.

At [48490daf](https://github.com/e-wrks/cod/tree/48490dafebab4b9246e9da39e70e21e38371a565)
a retained observer on both commands found the provider declarations
at bytes 962 and 611 and the two status literals at 1050 and 1066.
Renaming the calls or the file array kept the same relationships.
An independently declared byte array stopped at `send`. A foreign
catch target stopped at `with_stderr`, or at `send` when only that
declaration still had the checked departure. The
[launch checks](../workloads/launch/commands.py) also change the
argument to text and overflow the handler's status.

This checks the caller with one supplied statement and two constant
returns. On this pin both commands reached the global preparation refusal.
The [provider declarations](#resolve-the-standard-error-provider) are available.
The [current command stop](../design/Building.md) follows the provider body.

A separate seed limit on the verified `9bc960d9` pair concerns
`counted(7 -> count) { ... }`. It rejects the label, while positional
`counted(7) { ... }` and inline `counted(() => { ... }, 7)` inside a
procedure work. The seed still needs an enclosing routine for a
supplier. Revisit when a bootstrap caller needs either form.

### Bind the diagnostic byte array

[Command.report](Command.cod) borrows the message from `usage` and calls
[text_bytes](Spelling.cod) with `where [here -> W]`. The input supplies
a readonly `String` in `T`. The result is a required reference to a
readonly array in `W`. The ordinary owner parameter gives the callee
allocation authority in the current full lexical scope of `report`.
The two parameters are independent. Their names impose no inequality
on actual owners. The header alone does not establish allocation.

[Formation](Formation.cod) keeps the two nominal keys for the named
array and its axis. The [parser input](../bundled/pcl/SourceStorage.cod)
and [file payload](../bundled/os/file/Storage.cod) name the same
[Bytes with axis ByteOffset](../bundled/bytes/Storage.cod). This cut
covers plain `UInt8` elements and a named axis. Numeric backing, size,
construction, indexing and the selected body still need checking.
See CoD v0.12.1 [Indexed storage and traversal](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/Collections.md#indexed-storage-and-traversal),
[Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#owner-qualified-construction)
and [Declaration and call clauses](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#declaration-and-call-clauses).

At [2d305d05](https://github.com/e-wrks/cod/tree/2d305d0581d113441870083d4beec0ed24af8fb3)
a retained observer matched the result owner after reversing the binder
order and renaming `W` together with the call label. Switching to `FileBytes`
kept the keys. A separate array or `ByteLength` axis changed the
corresponding key. A missing, wrong or extra owner argument stopped at
the call. The [launch checks](../workloads/launch/commands.py) contrast
`here -> T` with the actual `here -> W`. Both commands then reached the
`try` around `with_stderr`.

A shared role requires one actual owner under **Matching** in the same
call clause rules. At 2d305d05, `from_doc(project) where [here -> W]`
wrongly completed in `compile` with `project:Document in W` and result
`ref const SourceBytes in W`. The document belongs to the acquired
tree. The explicit `here` designates the lexical scope of `compile`.
At [58fdd60d](https://github.com/e-wrks/cod/tree/58fdd60dc0580e3b2e39b7c54d3511ad8b8ae5d6)
both entries stop at the call, 110:23, before granting the loan.
Declaring `project:Document in P` with independent `owner P` and `owner W`
allows the call. A builder local to `compile` can also supply a shared
`W`. Both controls reached the [delivery](#check-the-protected-diagnostic-delivery) at 22:5 on that pin.

### Check the usage message

[Command.usage](Command.cod) writes the prefix, the launch form and
the final newline to one lexical builder. For each [named instance call](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Calls.md#named-instance-calls)
the [input list](checking/Calls.cod) starts with that builder loan.
The second input retains its own source. The middle write forwards the
form supplied to `usage`. The others take literal text.
Both kinds of call use the same applicability and owner checks.

[Selection](checking/Entries.cod) examines all same-named methods in
the [completed view](#retain-the-builders-methods). An unsupported
competitor blocks selection and multiple applicable headers need
ranking. Only after selecting a method do we check its result and
departure. The [body link](checking/Bodies.cod) identifies the
contributing definition. Checking the selected body is still pending.

Under CoD v0.12.1 [Building and rendering](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/libraries/String.md#building-and-rendering),
`make String(message)` takes an immutable copy. The [status walk](checking/Regions.cod)
gives `report` a loan of that copy and follows its selected definition.
The [next check](#bind-the-diagnostic-byte-array) binds `bytes`.

At [b468b035](https://github.com/e-wrks/cod/tree/b468b035cef4bbd57dc1d711d77bb78871eca57b),
both commands selected the `String` overload three times. Replacing the
middle argument with `message` selected the `StringBuilder` overload
only there. The two inputs then had the same owner and different access.
A missing member stopped at the second call. In a separate adapter
comparison, a second applicable signature needed ranking, an unsupported
sibling prevented selection and a different product with the same
storage offered no method. The [project observer](../workloads/projects/Read.cod)
reads the same shared list for a free call from
[f758348d](https://github.com/e-wrks/cod/tree/f758348dc286e72906feed93ee7ea24294b3e964).

### Retain the builder's methods

[Command.usage](Command.cod) needs the effective methods of the builder
it actually constructs. A single field of type `Utf8BuilderStorage` can
establish the shape of the workspace. Another product with the same
storage has a different head and can have no `append` at all.

Following CoD v0.12.1 [Visibility and family identity](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Modules.md#visibility-and-family-identity),
[formation](Formation.cod) checks extension permission on the written
receiver and joins contributions to the same nominal head before
publication or capture of the builder. An adapter selected under a
second spelling already contributed its extra method in the first
draft. Selecting it under the existing spelling lost that method.
Prepare the additional view with the other changes to an existing
binding. A rejected group cannot commit it. Only public contributions
travel with a published view.

The product and member spelling identify the family here. Each
[contribution](formation/Methods.cod) retains its own file, package and
ordinal to find the [body](checking/Bodies.cod) in this read. Reaching
it twice adds one candidate. These references expire with the read.
[Method definition keys](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Modules.md#method-definition-keys)
for separate builds and general conflict checking remain open.
An unsupported header keeps its definition site.

At [f0fa80da](https://github.com/e-wrks/cod/tree/f0fa80da419f4869f8a39e025e984ebea33f5479),
a post-read observer at both owner widths followed both commands to
the two `append` and two `writeUtf8` declarations in
[Builder.cod](../bundled/string/Builder.cod). The first input is the
writable receiver with allocation authority in `D`. The second borrows
a readonly `String` or `StringBuilder` in `S`. The two `append` bodies
bind `self` at their own receiver sites. Further controls covered
aliases in both orders, repeated selections, public and private
extensions, denied permission, a rejected selector group and a
lookalike product. [The next caller](#check-the-usage-message) selects the writes.

### Check a direct status body

In [the two entries](../design/Building.md#run-the-seed-built-readers),
one `exit` consumes the result of `save` or `run` and another uses
`usage`. Requiring a region declaration before checking the selected
body missed the second call. [Body demand](checking/Bodies.cod) now
starts at each selected direct status call. The region path follows
the returned call with the tree still live. A repeated definition on
that path stays pending. Separate calls retain their own actual inputs.

The [local walk](checking/Regions.cod) checks the lexical builder in
`usage` and reaches `message.append("usage: ")`. Its receiver is a
separate demand from calling a free family. The earlier `compile`
return still keeps its release. Calls within these bodies, including
`report`, still need their own checking. [Procedure symbol calls](checking/Entries.cod)
also have a separate preparation path.

The [launch client](../workloads/launch/commands.py) selects `price`
as `quote`. For `return 0` the list of nested calls is empty and
successful. Only a checked return completes that body. Starting the
list in a failed state lost the [stored result](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#store-the-checked-status-beside-its-expression)
even after the operand passed. In a separate post-read observer at
[6bd6bab6](https://github.com/e-wrks/cod/tree/6bd6bab632d8337f3cf45f8ff770b5404e1af936),
both 32- and 64-bit syntax owners kept `0` and `2147483647` with
their written operand, including after an earlier declaration moved
the method. `2147483648` left a located failure at the operand.
The two `usage` calls each kept their own builder activation and
stopped at `[1180,1205)` in `compiler/Command.cod`.

### Reserved words and body openings

Use [CoD v0.12.1 Source](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#reserved-words).
Both [readers](../design/Parsing.md#read-words-in-their-grammatical-role)
test the whole identifier after scanning it, including Unicode continuations.
All 41 words are unavailable as ordinary names, including fields, binders,
aliases and the name defined by an accessor. Symbols such as `@return`
remain available. The seed uses its own [Unicode data](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/Seed/CharacterData.lean)
generated alongside pcl. No declaration pass needs to revisit type
spellings on account of a later binder.

The [monad composition family](../bundled/monad/__modu__.cod) exercises
`(func | proc) K` and both narrower heads. A callable kind is a grammatical
argument in the first slot of the symbolic family. In `(·)[func, Box[proc]]`
the second opening belongs to `Box`. Its contents do not inherit the
outer permission. Support for other callable-kind families is separate.
See [Type family specializations and callable kind](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Storage.md#type-family-specializations-and-callable-kind).

The [syntax observer](../workloads/syntax/__main__.cod) keeps the comparison
to an open slice under `and` and the whole in-place constructor under
`return`. The [retry example](../workloads/delivery/Retry.cod) distinguishes
the two possible supplying activations by the actual departure.
[Adjacent opening braces](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#adjacent-opening-braces)
commit where both kinds of body fit. Fixed receiving and result lists
continue to own their delimiters.

**Reader comparison.** At [26367085](https://github.com/e-wrks/cod/tree/2636708567fab0aac725c5ccdd46344946e8a870)
and again after [grammar comment edits](https://github.com/e-wrks/cod/tree/2469c7e914daac0e19f42b497b3ba4d6da04ef81),
the [seed-built entries](../design/Building.md#run-the-seed-built-readers)
each opened the same set of 97 CoD files as their respective seed
translations. We compared successful source opens under `strace -f -e trace=openat`.
Each set contained 63 compiler and 34 bundled files including 24 pcl.
Only `compiler/grammar/signatures/names/{Names.cod,__modu__.cod}`
left each [previous set of 99](https://github.com/e-wrks/cod/pull/979#pullrequestreview-6558538930).
Both commands returned 1 at program preparation. The [command checks](../workloads/launch/commands.py)
also exercised dependency damage, diagnostic failure and output protection.

Two clean Lean 4.37.1 builds for seed key
`b4d4df8eca0c576e34b121bb149c66f0abc5d5403575c412235be5e6ae74d9da`
gave the same executable SHA-256
`815f9748ecd709398a8503a441f4861a61f1ed609c49bc36a623b670f1bd5b11`.
For each word we compared both readers on a routine name, a field,
a selection alias, a symbol and three ordinary names extended with
`界`, a combining acute accent or an underscore. Production also
rejected each word as a view annotation, a function type's result
and a view binder. All 697 checks passed at both revisions.

The broader survey at `26367085` had 73 compiler, 68 bundled and
158 workload inputs. All 299 outlines were clean and every project
read reached EOF. 295 project reads were clean. The same four
bundled copies still produced findings as project files, in
`cod/operators/__modu__.cod`, `containers/interfaces/__modu__.cod`,
`string/Output.cod` and `string/__modu__.cod`.

**Recovery to revisit after self-hosting.** A reserved field or alias,
`f(x:T {{ missing }})`, `return key in(seen,)`, a missing outer `of`
or a second `where` can stop before an independent bad initializer.
The first finding does not establish recovery through the next declaration.
`f(x is not)` keeps the missing operand at the close.

Earlier revision comparisons below record the vocabulary of their own
inputs. Use the [pre-migration inventory](https://github.com/e-wrks/cod/blob/9e7368136bca567dfa04097fd8f48c3afca79028/compiler/Inventory.md)
for the retired contextual-name choices. The same examples using a reserved
word as a name are no longer positive controls.

### A nullable result in the tree

At [ac4545c9](https://github.com/e-wrks/cod/tree/ac4545c972f5522fc0c464d58a5a50a9ac4c1b87)
the [two entries](../design/Building.md#run-the-seed-built-readers)
reach both final returns in `compile`. The actual `check_calls` header
takes `entry:const ReachedText in N` and returns `ptr const EntryChecks in N`.
The readonly loan supplies no write access. Its declared owner role
requires authority to allocate the result. See CoD v0.11.1
[Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Storage.md#owner-qualified-construction).

The [header](formation/Methods.cod) keeps target access and the owner
grant separately. Compare the input and result binder sites within that
method. The [application](checking/Regions.cod) then identifies the
actual owner through the corresponding input and the role of the
enclosing `Document` formal. If `compile` and `read_project` both
take the tree through `const owner`, the protected call still fits but
`check_calls` cannot allocate. Following the original acquisition alone
would incorrectly restore that permission.

The null arm returns a report. Only the typed arm can supply the
checked result to `prepare_calls` alongside the entry revision. Both
arguments retain their distinct product keys and share the original
tree release. Eight observations after the read checked the body links,
both binder sites, the two loans and their owner, including aliases and
reordered launch arguments. The [command check](../workloads/launch/commands.py)
also reversed the final arguments and changed the annotation's owner.
Both entries and their translations selected the same 99 sources per
entry.

The caller records how to obtain a status. The selected bodies still
need checking. The shared driver reaches the explicit preparation
refusal without executing the project or publishing a successor.

### The status of the present entry

At [93ff236f](https://github.com/e-wrks/cod/tree/93ff236f7d83dab50838f3f41be921317741d24d)
the presence arm supplies `check_entry` with the readonly `ReachedText`
in the caller’s tree. The [input check](checking/Calls.cod) uses the
field’s actual target and access. A writable formal cannot take that
loan. The result must be `Int32` after selection. See CoD v0.11.1
[Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Calls.md#argument-binding-and-defaults).

The [status test](checking/Regions.cod) keeps the selected application
and its binding. Both the left operand of `!=` and the early return
must resolve to that binding. Calling `check_entry` again on the
nonzero edge could repeat a diagnostic. The [name resolver](Formation.cod)
retains the written `!=` site and the corresponding `==` family under
[Symbolic tokens and operations](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Source.md#symbolic-tokens-and-operations).
The launch and length checks still require positive equality. For
example, `argv.size != 2` cannot establish a count of two in its true
arm. These checks identify the standard family. Overload selection
with extensions, evaluating each operand once, propagating departures
and executing the release remain ahead.

Both seed translations and both commands selected the same 99 sources
per entry. Eight retained observations checked the loan, owner, formal,
binding, comparison, return and next statement across the original and
renamed inputs. The [command checks](../workloads/launch/commands.py)
also changed the formal access, result type and returned name. The
zero edge reaches the unchecked `check_calls(entry_text)` at line 122,
column 18 of [Command.cod](Command.cod).

### The document field after a read

At [8f7728bf](https://github.com/e-wrks/cod/tree/8f7728bf5a621a8e457e6e5a7386f1ba5e17eb59),
the successful read reaches `case project.texts`. The field starts
empty, then [read_project](Project.cod) can rebind it to the first
reached text. A read based on the earlier null write would lose the
entry revision.

The [member lookup](checking/Construction.cod) uses the declared
[Document](Revision.cod) fields for both initialization and reading.
The field name travels with its declaration and resolved target.
[Checking](checking/Locals.cod) follows the receiver to the actual
tree loan. The annotation must identify the same product and the owner
role of the corresponding formal in `compile`. See CoD v0.11.1
[Stored fields](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Storage.md#stored-fields)
and [Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Source.md#case-heads-and-control).

The null arm returns a report through the tree release. The other
arm binds a readonly target in that tree. Eight post-read observations
checked the receiver, owner, declaration, both type keys, report and
binding sites, including renamed roles and aliases. The
[command checks](../workloads/launch/commands.py) move the field and
its writers together and reject a changed member, owner or product.
Both commands and their seed translations selected the same 99
sources per entry. The next unchecked operation is `check_entry(entry_text)`
at line 120, column 27. Other patterns, the actual branch at execution
and its cleanup remain ahead.

### Diagnostic text after a failed read

At [53d323d5](https://github.com/e-wrks/cod/tree/53d323d56461d22adc0cd0e3a2373f6fe0245525),
the [protected test](checking/Regions.cod) keeps the text construction
and its returned report on the taken branch of `!read_project(...)`.
A successful read skips both operations. An I/O departure has a separate
handler. Both reports return through the caller's one tree release.

The [copy](checking/Calls.cod) takes the current contents of the resolved
workspace, including empty text. Allocation in the same lexical owner
may move backing storage. Execution must resolve the source across that
movement, leave the workspace usable and publish an independent immutable
result only on success. See CoD v0.11.1
[Building and rendering](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/libraries/String.md#building-and-rendering).
The report borrows this `String`. Its owner is the invocation of `compile`.
A parameter requiring a `CString` cannot accept it.

After eight reads a disposable observer followed the actual declaration,
source, destination owner and report input through aliases and reordered
launch arguments. Twenty edited reads covered a repeated owner versus
a launch or image loan, a checked report, a clause after the call and
unsupported construction shapes. Both [command builds](../workloads/launch/commands.py)
kept the same 99 sources per entry through translation and project read.
The next gap is the field read at line 117, column 10. The copy and
report still require execution preparation and lowering.

### The protected project read

At [ddd8f6a8](https://github.com/e-wrks/cod/tree/ddd8f6a8cae149e67de5e378b0c5c5f7f527959a), both commands check the [call in compile](Command.cod)
against the [selected definition](Project.cod). The
[header](formation/Methods.cod) preserves the defining key of
`IOException` from `std:exceptions` across publication. The [input check](checking/Calls.cod)
selects before consulting the result or the handler. The chosen method
must deliver `bool` for the negation. This subset covers the exact I/O
departure in one typed handler. Other ceilings, subtyping and
propagation remain open. See CoD v0.11.1
[Incoming bindings and checked departures](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Calls.md#incoming-bindings-and-checked-departures)
and [Exception ownership](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/ResultsAndCleanup.md#exception-ownership).

The three readonly inputs still lead to their launch positions. The
fourth [forwards](checking/Locals.cod) the writable `Document` in the
caller's acquired tree. The fifth borrows `messages` in the current
invocation. Their independent formal roles permit distinct owners.
Requiring the same owner makes this call inapplicable.

The [condition](checking/Regions.cod) and its branch retain the two
normal continuations. On success the following statement inspects
`project.texts`. On false the first unchecked operation is
`make String(messages)` at line 113, column 30. A checked departure
skips both and returns the handler's `report` status through the
caller's release. The handler has its own binding and cannot catch its
own departure. Checking the called bodies and executing these paths
remain ahead.

After eight reads, a post-session observer checked the condition, selected
definition, exact handler link, loans and continuation sites across
renaming and reordered inputs. Eight edited command reads refused a
non-Boolean result, a checked call in the handler, a shadowed `report`
or reversed writable inputs. The [command checks](../workloads/launch/commands.py)
also cover a lookalike product, a foreign exception and an uncovered
call through an alias. Each production read and seed translation
selected the same 65 compiler and 34 bundled sources, including 24 pcl.

### The entry test and diagnostic builder

On the continuing path of [compile](Command.cod), [c5c99e93](https://github.com/e-wrks/cod/tree/c5c99e9316207ad456ef939c7fa28fd643418df0)
selects the call to `command_entry` using the actual loan for `entry`.
Only a selected `bool` result can supply [negation](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Source.md#naming-unary-negation).
The [ordered guards](checking/Regions.cod) keep both early reports.
A failed path check returns its status through the same tree release as
a missing source root. A successful check reaches `make StringBuilder()`
at line 109, column 26.

At [cfb0ffbd](https://github.com/e-wrks/cod/tree/cfb0ffbd60fc8cb23ac6f03a924bd7d0e11de0c1), [formation](Formation.cod) retains the product key and
the key of its selected `Utf8BuilderStorage` field separately. The fixed
binding `messages` has a writable target in this invocation of `compile`.
It can outlive the protected read within that invocation. The caller's
`Document` stays in the tree. See CoD v0.11.1
[Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Storage.md#binding-access-and-placement)
and [Building and rendering](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/libraries/String.md#building-and-rendering).
Another product with the same storage keeps a different key. The field
alone cannot establish conformance or satisfy a formal requiring the
original product.

After read retirement, eight predicate checks across the two commands
followed the actual launch positions through aliases, reordered inputs,
`!`, `not` and a direct test. Sixteen builder checks covered both aliases,
a changed field or provider, arguments, placement and a different product.
The [command checks](../workloads/launch/commands.py) reject a selected
`Int32` predicate result and stop at the initializer for a lookalike with
a `UInt64` field. Each seed translation and corresponding production read
selected the same 65 compiler and 34 bundled files, including 24 pcl files.
Both [commands](../design/Building.md#run-the-seed-built-readers) now
report the unchecked `try` at line 110, column 5. The protected call,
the predicate's own `text_bytes` loan, rendering and execution remain open.

### The first guard in compile

At [38a96a82](https://github.com/e-wrks/cod/tree/38a96a82f048c32e39a4b7b543f228a48f78d4fd),
the [selected body](checking/Bodies.cod) of `compile` checks both
`utf8_size` calls in the first guard. Each [length comparison](checking/Regions.cod)
retains the measure, equality family, site and expected `ByteLength`.
[Disjunction](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#stored-conditions) keeps both
conditions. Only a false left operand reaches the right at execution.
The order of the collected call sites cannot establish that control flow.
See CoD v0.11.1 [Symbolic tokens and operations](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Source.md#symbolic-tokens-and-operations).

`save` checks for an empty output path before acquiring the tree.
`compile` checks the source roots afterwards. Either missing root
returns the status of `report` through the existing caller's release.
The continuing path reaches `!command_entry(entry)` in the private
definition. Both [production entries](../design/Building.md#run-the-seed-built-readers)
report the remaining check there at line 108, column 9. The actual
reporting body, choice of equality method, execution and release still
need checking or lowering.

After the read, a disposable observer followed both entries to launch
positions 1 and 3 through the selected parameters. At each graph width,
ten reads checked the original, a changed right operand, a changed call
order, reversed tests and `or` comparing against 4294967319 and 47.
The [command checks](../workloads/launch/commands.py) replace the
right text with `project`. A valid left test cannot hide that invalid
operand. Each seed and production read reached the same 65 compiler
and 34 bundled files, including 24 pcl sources.

### Constructing the selected syntax tree

At [478dab31](https://github.com/e-wrks/cod/tree/478dab3103911bde3b20f82cbf26b6d8adc81522),
both commands demand [new_tree](Revision.cod) through the selected
initializer. [Formation](Formation.cod) retains the nominal target and
declared fields in the provider's interpretation. The
[construction check](checking/Construction.cod) connects the parameter
use at `width -> ptr_bits` to the already supplied `UInt64`. It keeps the
option and the root assignment in the body that produced them.

An unsupported width must fail at the option before acquisition. After
acquisition the provider owes release on every failure before successful
delivery. Only a completed result transfers that obligation to the caller.
See CoD v0.11.1 [Region construction options](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Storage.md#region-construction-options)
and [Stored fields](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Storage.md#stored-fields).
The writable `Document` has four nullable references to readonly targets.
Each write keeps its actual field declaration, nominal target, input and
the same private owner. This check covers a single width option, one
required root and one explicit null assignment per pointer field on a
local product. An omitted or repeated assignment stops this check. Other
initialization rules and runtime cleanup still need implementation.

After the read returned, a disposable observer followed each command's
checked calls to the constructor. Widths 32 and 64 picked the corresponding
graph format. Zero, 48, 4294967360 and the largest `UInt64` kept their full
values and the width failure. Reordering the assignments changed their
recorded order. Renaming a field and changing its target in separate
reads preserved the actual declared sites and keys. A different product
with the same fields failed the nominal check. The
[command comparison](../workloads/launch/commands.py) repeats `findings`
in place of `conflicts` and checks the diagnostic at the initializer.

Seed translation and the two seed-built commands each opened the same
65 compiler and 34 bundled sources per entry, including 24 pcl files.
The commands still stop before execution. The next operation is the
early return in `compile` when either source root is empty.

### The document loan in both commands

At [957f9993](https://github.com/e-wrks/cod/tree/957f9993e6db749c4465a664d0989c9d48f6cff3),
[checking](checking/Regions.cod) follows a selected method with one
local owned region and a final status call. An optional leading guard
can return another status before the region comes into scope. The
[local uses](checking/Locals.cod) identify parameters by their binding
sites. Forwarding through a `String` parameter keeps the original
launch owner and the parameter's `String` access.

In `save` the true edge of `utf8_size(output) == 0` calls `report`.
That message contains a written `\n`. The text check admits this
NUL-free escape and leaves other escapes for decoding. The guard
retains the catalog operation, equality family and early status call
at bytes 5793, 5811 and 5824. The false edge reaches the region
declaration at 5871. `run` starts with its declaration at 6129.

The annotation constrains the selected result of `new_tree(64)`.
Only normal receipt gives the local its actual owner. At that pin the last
input of `compile` selected the required writable `root` in that owner.
Its formal requires `Document` and grants allocation through `owner N`.
The [call](checking/Calls.cod) borrows the target. The caller keeps
the region. On normal return the status must survive release before
delivery. A failure after acquisition still owes release. An acquisition
failure supplies no input to `compile`. See CoD v0.11.1
[Root access and owner roles](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Regions.md#root-access-and-owner-roles)
and [Establishing a callable result](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/ResultsAndCleanup.md#establishing-a-callable-result).

After read retirement, both status calls retained the acquisition
attached to their last input. Changing the declared schema stopped
at the initializer. A readonly root or a foreign `Document` stopped
at the call in [both commands](../workloads/launch/commands.py).
Renaming imports kept the check. Each command and its seed translation
read the same 98 sources, 64 compiler and 34 bundled including 24 pcl.

This is a checked path with outstanding body checks. `usage` still
stops at a local reference. The inner `report`, `new_tree` and `compile`
retain their definitions and need their own checks. Selecting the
standard equality family still leaves possible extensions to check.
Both commands stop before execution. The cleanup and status relationships
above still need lowering and an execution comparison.

### Owned result and document input

At [f359a47f](https://github.com/e-wrks/cod/tree/f359a47f56ccb5e9a8a999379710d5e6af4592ec),
[formation](Formation.cod) resolves the required field of an
unparameterized region with one ordinary `ref` to a plain product.
The [method header](formation/Methods.cod) retains the defining keys
for the region and target, the field name and target access. Each
publication copies these into the receiving owner. See CoD v0.11.1
[Stored fields](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Storage.md#stored-fields)
and [Root access and owner roles](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Regions.md#root-access-and-owner-roles).

In the two command bodies, `new_tree` takes a `UInt64` value and
returns an owned `SyntaxTree`. Its required `root` refers to writable
`Document`. Both keys name `compiler/Revision.cod`. The fourth input
to `Command.compile` names the same product and requires `owner N` at
byte 4564. The three text loans retain separate readonly owner sites
at 4525, 4540 and 4555. After the read, renamed imports kept the same
keys. Making `root` readonly changed its access. Declaring another
`Document` in Command changed the formal's key alone.

The [command comparison](../workloads/launch/commands.py) now selects
both `rate()` and `rate(n:UInt64)` through `amount`. The value input
accepts 64 and the maximum `UInt64`. Text fails to match. Adding a
third method with an unsupported `UInt32` header still blocks selection
even on the nullary call. The revised billing source uses `UInt32` for
its earlier unsupported definition too.

These facts describe contracts. The checker still needs to establish
the local tree on successful acquisition, check the loan at the
private call and keep its status through cleanup. Both commands stop
at program preparation.

### Grouped bodies of selected methods

At [42454e77](https://github.com/e-wrks/cod/tree/42454e77b07c7e3cb3e206a3a54a588a670a6850),
[formation](Formation.cod) retains each ordinary local free definition
once in its declaring revision, even when its header needs more work.
Its ordinal travels with the copied method. The ordinal can change on
the next read. It has no role in CoD v0.11.1
[method definition keys](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Modules.md#method-definition-keys).

After grouping and the final publication checks, [resolution](Entry.cod)
records free uses for supported headers while the declaring scope is
live. A local use points to the site of its parameter or local region.
A region enters scope after its initializer. An unsupported statement
stops that body's list at a recorded gap. After selection the
[checker](checking/Bodies.cod) follows the defining file and ordinal
to the grouped routine. A missing definition stops linking. A retained
routine can still need name resolution or checking.

On both commands, renaming the public call to `execute` and declaring
another `compile` in the entry keeps the private `Command.compile`
at `[4389,4396)`. `save` and `run` see `Revision.new_tree` and
the local `tree` in `tree.root`. The entry gains no permission to
call the private helper. `save` also keeps `utf8_size`, `==` and
`report` on the path for an empty output name. `usage` reaches a gap
at its first local reference binding. The [billing comparison](../workloads/projects/README.md#read-a-command-entry-as-source)
checks the link after a second read changes the definition's position.

The seed and both production readers opened the same 96 files per
command, 62 compiler and 34 bundled including 24 pcl. Checking the
owned result of `new_tree(64)` and the writable `Document` loan
through `compile` remains open. Both commands stop before execution.

### Calls in the command entries

At [9fbf01c0](https://github.com/e-wrks/cod/tree/9fbf01c071cb7ac7e6c51c10223fb2fccbc20586),
the [entry checker](checking/Entries.cod) consumes each resolved use
alongside its expression. [Call selection](checking/Calls.cod) checks
every supported fixed header against the written inputs. A missing
header blocks selection. Zero matches stop at the call. Several matches
still require ranking. Neither source order nor the result demanded by
`exit` can settle them.

For `cfe`, `save` at `[126,166)` receives `argv[1]` through `argv[4]`.
Each input refers to the original indexed read and the selected
formal. Three widen to readonly `String`. The output path stays a
readonly `CString`. All four retain the launch owner. `cod` selects
`run` with the first three positions. Each `usage` receives a literal
from the static image. Two launch arguments satisfy a repeated owner
requirement. A launch argument and a literal do not. See CoD v0.11.1
[Immutable text](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/libraries/String.md#immutable-text)
and [Specificity of input owner equalities](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Calls.md#specificity-of-input-owner-equalities).

Only the outer `exit` application records termination on normal receipt
of its `Int32` status. The nested call can still fail before delivery.
A `UInt64` result stops at `exit`. In the billing entry, `rate()` selects
its nullary method and `@print` still needs its installation. See
[Host modules](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/BuiltinModules.md#host-modules).

This covers positional calls with contextual status literals, launch
elements and simple NUL-free text. An escape in a literal or a labelled
input needs more checking. The selected method reference belongs to
this read. Following it to the grouped body, checking its private calls
and preparing the program remain open. Both commands still stop before
execution. For each command the production read and the seed translation
opened the same 95 distinct CoD files, 61 compiler and 34 bundled
including 24 pcl.

### Launch operands in the command entries

At [8f0cf7f4](https://github.com/e-wrks/cod/tree/8f0cf7f44ed4e6d9c0b3f41d0138fc45dd239aaf),
[formation](Formation.cod) preserves the facilities supplied by the host
and operator catalogs through selection and renaming. The
[checker](checking/Entries.cod) receives one revision. It consumes its
resolved uses alongside the grouped expressions. Replacing standard
`==` with a project family of the same spelling stops the supported check.
A call to a procedure named `argv` cannot establish a launch vector.

The production entries use the unextended operator family. Importing
`(==)` and adding `func (==)(a:UInt64,b:UInt64) -> bool { return true }`
still retains the test under `if (words.size == 3)`. Its link records
the family and branch. Before omitting any bounds check, selection
must establish the builtin operation or refuse an unsupported family
with extra contributions.

[Host modules](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/BuiltinModules.md#host-modules)
in CoD v0.11.1 defines `argv` as a readonly sequence of `CString`. A `LaunchRead`
borrows the element in the launch owner. Its position and the compared
count use distinct internal brands so the count cannot pass as an
element position. Their `UInt64` representation fits the command
literals. The specification leaves the public axis of this sequence
open. Revisit an explicit type at [`check_launch()`](../workloads/launch/Read.cod)
returning `argv.size` as `UInt64` if needed by the build.

The `cfe` test at `[103,117)` compares the size to five. Its true branch
reads positions one through four. In `cod` the test at `[102,116)`
compares to four and covers one through three. Each read retains its
expression and the test proving its bound. A read without proof requires a runtime
bounds check. A test in a nested branch cannot escape it.
The [project workload](../workloads/projects/README.md#read-a-command-entry-as-source)
checks equality at the bound and the false branch.

A separate observer checked 72 direct and forwarded count and position
pairs, including zero and the `UInt64` maximum, and nested branches.
A text index and a magnitude one above the maximum stop at the index.
A decimal fraction stops during entry name resolution. Only contextual
integer literals are checked here.

Both commands reached missing preparation after opening the same 93
distinct sources as their seed translations, 59 compiler and 34 bundled
including 24 pcl. Free call selection, receiving the loans and checking
the status passed to `exit` remain open. No successor has been produced.

### Free method headers for command entries

At [f54a57e4](https://github.com/e-wrks/cod/tree/f54a57e4d9aeff66dbe2980b5d4878effb5016f6)
[formation](Formation.cod) visits the ordinary local free definitions
after selections and synonyms have established the declaring scope.
Collecting only newly inserted names would lose the second overload.
Joining on spelling would also add the unrelated `save` procedure
from [pcl](../bundled/pcl/Expressions.cod) to the command.

[Methods](formation/Methods.cod) keeps the declaration site and the
supported header for each contribution. The current subset covers
ordinary functions and procedures returning `Int32` or `UInt64` with
zero or more named readonly text loans and explicit constant owner
binders inferred from those loans. Each use of a binder points to its
declaration in that method. The file check here covers local definitions
only. Extensions can contribute from a different file. Declaration spans
locate diagnostics and cannot serve as stable
[method definition keys](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Modules.md#method-definition-keys).

The `cfe` entry sees just `Command.cod`'s `save` at `[4274,4278)`.
After the read, its inputs in order are `root`, `entry`, `bundled`
and `output`. The first three accept `String` and the last accepts
`CString`. The four binders `R`, `E`, `B` and `O` permit four reads
from one argument vector under CoD v0.11.1
[Specificity of input owner equalities](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Calls.md#specificity-of-input-owner-equalities).
`cod` uses `run` with the first three roles. Both entries call `usage`
with one `String`. All three procedures return `Int32`.

A direct alias and another through two re-exports each retained both
definitions of the same family once. An unsupported sibling keeps its
site and an absent header. Even with the supported declaration first,
[the command](Command.cod) stops at the unsupported declaration. No
method has been selected yet. The next operation needs the types and
access of the entry operands, including `argv.size` and `argv[i]`.

For each command the seed and production opened the same 91 distinct
CoD sources, 57 compiler and 34 bundled including 24 pcl. Both production commands stopped
at missing preparation on clean inputs. Neither can build a successor yet.

### Free names in a command entry

At [cac100f3](https://github.com/e-wrks/cod/tree/cac100f39eae0f7b6076ffeb5e1aad87c4c329bb)
[Revision](Revision.cod) resolves a project entry's free names in its
receiving scope after grouping, default checks and dependency reporting.
A failed read supplies no entry result. An ordinary module can still
have a clean revision with no entry. See CoD v0.11.1
[Entry and lifetime](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Modules.md#entry-and-lifetime),
[Declaration identities](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Modules.md#declaration-identities)
and [Host modules](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/BuiltinModules.md#host-modules).

[Entry](Entry.cod) visits the grouped entry expressions in source order.
[Formation](Formation.cod) looks up each free head and copies its defining
key. The resulting `Revision.entry` outlives the private module world.
The list preserves occurrences. For example, `cfe` uses `exit` at
`[121,125)` and `[170,174)`. The first call receives `save(...)`,
the second receives `usage(...)`. A visitor after the read matched all
ten `cfe` sites and nine `cod` sites. They include every `argv` read
and the `==` family from the bundled operator catalog. Renaming `save` to
`persist` retained the original `compiler/Command.cod` family at the
new `[137,144)` site. The [billing check](../workloads/projects/README.md#read-a-command-entry-as-source)
also exercises a procedure symbol.

A missing name or unsupported statement leaves a located gap. For
`val rate <- 8` before `behave @print(rate())` the walk stops at the
binding. The [command](Command.cod) reports the gap before preparation.
The reader still returns the clean syntax. Receiver checking must
establish `.size` and the meaning of `argv[1]`. A free family alone
cannot tell whether `persist()` accepts zero arguments. The next
operation needs all contributing method headers. Stable method keys,
overload resolution, checking bodies and emission remain open.

The [command check](../workloads/launch/commands.py) and independent
closure comparison now reach 56 compiler and 34 bundled files per entry,
including 24 pcl files. Each retained 447 file links. All bytes matched,
1,154,895 for `cfe` and 1,154,877 for `cod`. The survey found 292 clean
outlines and 292 project reads at EOF across 66 compiler, 158 workload
and 68 bundled files. The same four project copies of bundled files
failed.

### The command entries read themselves

At [f76fcf41](https://github.com/e-wrks/cod/tree/f76fcf413cc69d78f9a2535502cf3393b41f3676)
the [two commands](../design/Building.md#run-the-seed-built-readers)
built with the verified Lean 4.37.1 seed from `f670317b` read their
own entries. The seed and the production reader reached the same distinct
file paths per entry. Count successful opens separately from revisions.
Production also probed `compiler/Command.cod` and `compiler/__modu__.cod`
for presence before reading them.

| Entry | Project files | Bundled files | Of which pcl | Source bytes | File links |
| --- | ---: | ---: | ---: | ---: | ---: |
| [cfe](cfe/__main__.cod) | 55 | 34 | 24 | 1,146,047 | 439 |
| [cod](cod/__main__.cod) | 55 | 34 | 24 | 1,146,029 | 439 |

A separate CoD observer traversed `Document.texts` after `read_project`
returned. For each reached text it checked a clean revision at EOF and
reported the role, path, bytes and file requests with their provider
paths and sites. Compared to the source tree, every byte and every
resolved file spelling matched. Walking the links from the entry reached
all 89 texts. The two sets share 88. Changing the billing provider from
42 to 43 changed just that byte in the retained sources. The [command
check](../workloads/launch/commands.py) also breaks the dependency,
checks both findings and the requesting path, then repairs it.

[Frontend verification](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/README.md#verify-a-committed-frontend-change)
passed all seven groups, including 223 direct reads. The survey below
on this revision gave clean outlines and EOF for 65 compiler, 158 workload
and 68 bundled files. The same four bundled files failed in the project role.

The next consumer needs the actual family at `save(argv[1], …)`.
[Revision](Revision.cod) currently retires each private world after
grouping and publication. A request path alone cannot identify a
method. Neither command checks or emits its successor yet. Keep
[other syntax gaps](#returning-an-initialized-destination) for after
self-hosting unless they affect these inputs.

### Baseline before the checked callback

At [c0251270](https://github.com/e-wrks/cod/tree/c02512701aa83587d3c5965da9db9e0c430baec3)
a disposable CoD caller built with Lean 4.37.1 seed `aa86d1ce` read the
following inputs. Use the [frontend roots](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/verify.py#L35-L43)
for the first two rows and add every `.cod` under `bundled/` as a
**project** entry for the third.

| Input set | Files | Source bytes | Clean outlines | Project cursor at EOF | Clean projects |
| --- | ---: | ---: | ---: | ---: | ---: |
| Compiler | 62 | 962,019 | 62 | 62 | 62 |
| Selected workload files | 156 | 1,526,120 | 156 | 156 | 156 |
| Bundled files in the project role | 68 | 299,805 | 68 | 68 | 64 |

For each path, use [read_bytes](Files.cod), the CoD line index and a
fresh 32-bit pcl run. Require [read_outline](Parser.cod) to succeed at
the source size with an empty finished bundle. Separately call
[read_project](Project.cod) on a fresh 32-bit tree with roots `.`
and `bundled`. Check the entry cursor against the file size. A clean
project requires a true return, [parsed_cleanly](Revision.cod) and
an empty message buffer. All 286 entries reached EOF. The four failures
were the [same project copies](#separate-source-reads-from-publication)
of cod/operators, containers/interfaces, string/Output.cod and string.
An outline reads one file without resolving its dependencies. A copy
read as project code has no installed privileges.

### Checked callback results

At [73cdd6de](https://github.com/e-wrks/cod/tree/73cdd6de72ec406f7d911125bb52a1f3348f37be)
the same survey reached EOF with 286 clean outlines and 282 clean
project reads. The same four bundled copies failed in the project
role. The compiler inputs now contain 962,507 bytes and the selected
workload files 1,529,235. The bundled inputs are unchanged. The
verified seed `aa86d1ce` built all seven frontend groups, including
218 direct reads. The [project observer](../workloads/projects/README.md#whose-throws-clause-is-it)
also reads two writer fixtures outside that root list.

The [callback rule](grammar/signatures/Parameters.cod#L79-L118)
keeps the keyword and type on [HereInput](Syntax.cod#L306-L311).
The routine still has its own clause. The complete `retry_once` and
`send_order` example reached byte 404 in a separate read with final LF.
This closes the first production grammar gap in the baseline below.
Building the parser itself needed no new seed feature for this change.

### What still fails on that reader

Use [read_revision](Revision.cod) on fresh byte arrays with a 32-bit
pcl run as in the [syntax caller](../workloads/syntax/Check.cod).
Offsets below are zero-based UTF-8 byte positions. The inputs use LF
between lines and no final LF.

* **Checked callback, since [resolved](#checked-callback-results).** In [retry_once](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/CallableStorageAndHereAccess.md#single-brace-bodies-for-a-here-callable)
  the inner `throws` starts at 39 with the parameter named `attempt`.
  Collection stopped there. Removing only that clause let it finish.
  [HereInput](https://github.com/e-wrks/cod/blob/c02512701aa83587d3c5965da9db9e0c430baec3/compiler/Syntax.cod#L306-L309)
  had no slot for the clause. Keep its keyword and exception type
  distinct from the outer routine's, even if both types have the same
  spelling. Damage the inner type alone and check the outer clause and
  later declarations after the run retires.
* **Slices, since [covered in brackets](#open-and-stepped-selectors).** `func f()->UInt64 { return m[1 ..= 6, 3] }` read cleanly.
  Using `m[1 ..= 6 by 2, 3]` stopped at `by` at 36. Using `m[.. 6, 3]`
  stopped at 28. With `m[1 .., 3]` the cursor reached EOF but the
  comma at 32 received a finding. A [slice](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Iteration.md#range-and-slice-values)
  must retain omitted bounds, inclusion and a written step without
  inventing an operand or consuming the next selector.
* **Recovery, since [resolved for this arrow](#an-open-list-before-the-result).** In the two lines below, the reader stopped at the
  arrow at 16 and missed the second error at 48. Restoring only `)`
  exposed the bad initializer at 49. Keep the missing close on the
  parameter list, resume at the result arrow and report both errors
  on the damaged input. The project must still fail.

```cod
func f(x:UInt64 -> UInt64 { return x }
val n <- ;
```

The reader already recovers in a related case. In
`func f()->UInt64 { return m[1,,2 }` followed by LF and `val j <- ;`, the reader reported offsets
30, 33 and 44, reaching 45. Inspect [which role owns each gap](../design/Parsing.md#recover-in-the-expected-role)
as well as the cursor. Use the [larger inventory](#released-syntax-and-current-limits)
to extend these checks across the release. The examples and file counts
give no percentage of grammar coverage.

### Symbolic slice steps

[CoD v0.11.1](https://github.com/e-wrks/cod-lang/releases/tag/v0.11.1)
introduced the [step decision](https://github.com/e-wrks/cod-lang/issues/32#issuecomment-8211941953).
In that release `lo .. by(k)` silently became a call for the stop.
[CoD v0.12.1](#reserved-words-and-body-openings) reserves `by`. Rename
the routine and write `lo .. stride(k)` for a stop or `lo .. /+ stride(k)`
for a step. Placement such as `in O by manager` still selects a reuse policy.

[Spelling](Spelling.cod) tests the complete token under
[Symbolic tokens and operations](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Source.md#symbolic-tokens-and-operations).
[Families](Families.cod) excludes `/+` and `/-` from dispatch and fixity.
[Grouping](Grouping.cod) only attaches a marker to an unfinished range
on the ordinary stack. Reducing tighter operators first keeps
`k * 2` together in `lo .. hi /- k * 2`. A weaker operator already
closed that range. No search through earlier statements or completed
groups is needed. The prior call candidates, step preferences and
rewriting of statement links have been removed. The ordinary
right-associative transfer still needs its own destination and source.

At [4b7da66f](https://github.com/e-wrks/cod/tree/4b7da66f01593c03a79e8a8ce0a53a0cb1ae905e)
all seven frontend groups passed with the verified Lean 4.37.1
`f670317b` seed pair, including 220 direct project reads. The survey
found 288 clean outlines and 288 project reads at EOF. The four known
bundled copies still failed. This uses the existing [pcl](../bundled/pcl/Inventory.md)
token and list operations. The release changes no library chapter.
The seed builds and runs these readers. Its own source subset need
not execute stepped iteration to do so.

### Open and stepped selectors

The [selector comparisons](../workloads/syntax/README.md#choose-the-step-in-a-selector)
exercise [Choosing the step marker](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Iteration.md#choosing-the-step-marker).
On the same compiler a disposable visitor checked 336 saved trees
after reader release. These varied both separators and markers, blank
and written endpoints, a stop call, seven input shapes and trivia
including a UTF-8 comment and CRLF. It checked both marker bytes,
the omitted stop at the marker and the written operand. Another
72 rank and closure comparisons covered 1399, 1400 and 1401.
All 96 missing inputs at six boundaries kept their operand finding
and a later independent error through EOF. The [project client](../workloads/projects/README.md#keep-the-next-axis-after-a-step)
checks the following axis, [next argument](../workloads/projects/README.md#keep-the-next-argument-after-a-step)
and later routine.

A second marker, a closed group or an infix without a pending range
gets a local finding. A leading `pass(/+ d, j)` or `pass(/- 3, j)`
still stops at the first marker, and `pass(lo .. by 2, j)` stops at
`2`. Misuse as a declared family still stops at the spelling.
These are recovery gaps. Construction must evaluate each input once
in order, leave the bounds unchanged, negate the entire input only
for `/-` and raise `InvalidSliceStepError` for zero. These obligations
remain with execution and checking. The parser retains `/+ 0`.

### Mirrored slice patterns

CoD v0.11.1 [Matching a stored step](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Iteration.md#matching-a-stored-step)
requires an explicit step for either marker. Bind the stored value
unchanged. Only the guard tests direction. [Case patterns](Parser.cod)
retain a written `/+` or `/-` and its field independently of the dots.
In 16 pattern reads both dot spellings and markers admitted `_`, `val d`
and `val by:Int64`. A missing field and a later bad initializer both
reported through EOF. The [routine parameter example](https://github.com/e-wrks/cod-lang/blob/v0.11.1/design/SymbolicDynamicScope.md#L680)
`func stride((.. /+ val d:Int64)) -> Int64 { d }` still stops at the
inner opener expecting an identifier, also with `/-`.

The [retained pattern](../workloads/syntax/README.md#read-the-fields-of-a-mirrored-pattern)
now distinguishes absent fields, wildcards and typed bindings. A
[damaged step](../workloads/projects/README.md#keep-the-guard-after-a-slice-pattern)
keeps its insertion site and later arms. Matching and branch-local
type checking remain open.

At [5493d006](https://github.com/e-wrks/cod/tree/5493d0065c0ec24b9a6a50c6a283cdeacdfa5151)
the [survey](#baseline-before-the-checked-callback) with seed `2248594a`
gave 286 clean outlines, 286 project reads at EOF and 282 clean
projects. The four bundled copies still failed. The [source observer](../workloads/sources/README.md)
checked the revised declarations in all 32,612 bytes of `Syntax.cod`.

With a missing binder name or annotation the [field reader](Parser.cod)
leaves a colon or range separator to its caller. A type named `by`
remains a name. The [project comparison](../workloads/projects/README.md#keep-the-guard-after-a-slice-pattern)
distinguishes both omissions from a missing step field.

The early field probes below used this wrapper.

```cod
func f()->T { return case x of { HEAD -> 1; _ -> 0 } } func later()->T { val bad <- ; return 1 }
```

### Quantity type sites

The [row quantity](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/RangedForAndGenerators.md#L37)
exposed a shared type gap. At `5493d006`, using the wrapper above,
`(val t:UInt32(Row))` stops on the unit opener at byte 46.
`(val lo:UInt32(Row) .. by _)`, `(.. val hi:UInt32(Row))` and
`(.. by val d:UInt32(Row))` stop at 47, 50 and 52. Plain `UInt32`
and applied `Cell[Row]` reach the later initializer in all four slots.
At `5493d006` a typed local value also stopped at the bracket in
`Cell[Row]`. See the [later local change](#local-applications-and-construction-heads).

At `d704bf67`, substitute each of the [three parameter forms](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#units-and-nominal-scalar-domains)
in `func length(amount:Float64(m)) -> void {}`. The reader stops at
26 on `(` for `m`, `m*` and `m* <- cm <- mm`. The [Rates array](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/CollectionsAndBuiltinContainers.md#L371)
stops at 18 in the axis. The corresponding plain types read cleanly.
A [unit declaration](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ScalarUnitsAndIndexTypes.md#L28)
is another production grammar obligation. `unit m;` stops at byte 5.
These are source inputs to the running parser. They establish no
seed requirement for executing quantity arithmetic.

At [7e2bd551](https://github.com/e-wrks/cod/tree/7e2bd5515067c332480a7bfd3ea589534c34d4f9)
the [quantity reader](grammar/types/Applications.cod) keeps the unit
name and parentheses separately from the representation name.
`TypeUse.past` includes the suffix, so a quantity cannot pass the
bare-name test. Only a formal can supply the star and a route.
[The same revision](../workloads/projects/README.md#keep-the-representation-and-unit-together)
exercises the axis, field, parameter, result, local value and case
slots. In `Float64(m* <- )` the missing name has an empty site at
the inner close. The outer list and a later initializer error survive.
The [source observer](../workloads/sources/README.md) checked all
33,054 bytes of `Syntax.cod`. With seed `2248594a`, the seven frontend
groups passed. The [survey](#baseline-before-the-checked-callback)
reached EOF on all 286 inputs. All outlines and 282 project reads
were clean, with the same four bundled copies failing.

At [44587454](https://github.com/e-wrks/cod/tree/44587454b7da2849c8a770d7502ea473b515069c)
the [array element, brand backing and synonym target](../workloads/projects/README.md#where-does-the-element-type-end)
retain a quantity beside the base name. Previously
`array Rates[UInt32]:Float32(Value)` followed by a newline and
the later function above stopped at byte 35 on `func`. Treating
every parenthesized name as a unit would lose a following
`(p)()`, `(p).next()`, `(p):void` or `(p) <- 2`.

In 1,863 reads with a later missing initializer, 1,080 bare-type
controls agreed with `835d17a8`, 405 took a quantity and 378
reported the module boundary limitation. All reached the later
finding. A separate visitor checked 60 returned trees, including
the parentheses, unit name and statement endpoints with UTF-8 and
CRLF. A further 126 paired observations against
[1a3d6371](https://github.com/e-wrks/cod/tree/1a3d6371d1f25a09555d61c66d9085499f0b7956)
distinguished indexing from an array literal. The first version
silently chose indexing when both readings fit.

Across 36 reads, plain aliases resolved directly, through a chain
and through renamed and forwarded selections. Quantity synonyms
reported the unsupported resolution at their own right-hand side.
Two providers spelling `Rep(m)` each reported their own site.
The other provider's plain synonym still worked when only one
used a quantity. These observations establish no unit identity.
Resolving units inside quantities and resolving quantity aliases
remain open. Brand backing eligibility belongs to checking.

The first frontend run on the bracket correction caught a stale
expected signature. The [grouping visitor](../workloads/projects/__main__.cod)
reads every leading `here` input, including the new check for the
close after one argument. At
[e19a3ab9](https://github.com/e-wrks/cod/tree/e19a3ab969d77101fd567cdc5755c6292b9be5a7)
the visitor expects that full signature. With the matched Lean 4.37.1
seed `2248594a`, the seven frontend groups passed, including 218
direct project reads. The [survey](#baseline-before-the-checked-callback)
reached EOF on all 286 project reads. All outlines and 282 projects
were clean. The same four bundled copies failed.

### Quantities in type arguments

At [ba47f236](https://github.com/e-wrks/cod/tree/ba47f23658272498594b808d0c551f05094198e1)
the reader stops at byte 23 on the inner opener in
`func read(x:Rows[UInt32(Row)]) -> T { return x }`. Replacing the
parameter type with `Rows[Cell[UInt32(Row)]]` moves the stop to
28. At [eefa80e3](https://github.com/e-wrks/cod/tree/eefa80e3d937fc5623f5fededcf58e24227d0b32)
both reach EOF cleanly, as does the plain `Rows[UInt32]` control.

The [application reader](grammar/types/Applications.cod) now shares the
[exact unit](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#units-and-nominal-scalar-domains)
rule with direct annotations. The argument owns the suffix link.
A value call in `rows[UInt32(Row)]` still goes through expression
grammar. The [project observer](../workloads/projects/README.md#which-argument-names-the-unit)
checks the retained distinction. [Formation](Formation.cod) refuses
unsupported quantity resolution before looking up a plain argument.

In 16 reads with a following bad initializer, four spellings each
in a formal, result, field and expression annotation reached that
error alone. Six missing unit names also reported the inner close.
Six attempts to give an argument conversion permission stopped at
the star. In 12 direct and renamed reads with both declaration
orders, only plain arguments supplied the target of a chained alias.
With verified seed `f31393c1` the seven frontend groups passed and
the [survey](#baseline-before-the-checked-callback) reached EOF on
all 286 inputs. All outlines and 282 projects were clean. The
same four bundled copies failed.

At that pin two earlier decisions could prevent entry to the argument rule.
In `func f()->T {val x:Rows[UInt32] <- m return x}` the local type
stops at the bracket at byte 23 even without a quantity. In
`func f()->T {return pass(make Rows[UInt32(Row)]())}` the
[head check](grammar/heads/Heads.cod) misses the construction.
The read stops at `Rows` at byte 30. The plain argument reaches EOF.

### Nested arguments in declarations

At [44906ef0](https://github.com/e-wrks/cod/tree/44906ef08537065b164d76e5ee9092e4b38e2274)
`type One = Box[Cell[Rep]]` and `type Child <: Parent[Cell[Rep]];`
stop at the second opening bracket. In a view method receiver the
same reader can already read `V[Cell[Rep]]` but silently accepts it
when the sole slot requires an owner.

At [f0063325](https://github.com/e-wrks/cod/tree/f00633251a40716f791d7c0e5f27ca0e49de16c3)
[synonyms and parents](Parser.cod) share the [nested argument rule](grammar/types/Applications.cod)
with brands. Each application owns its argument list. A written
`ptr` before a name can supply a mode here. A quantity still belongs
to its own argument. [Formation](Formation.cod) requires a name
in a known view owner slot, including when the slots mix types and
owners. See v0.11.0 Storage §§ [Values and member types](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#values-and-member-types)
and [Lexical records, Owner roles](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#lexical-records).

The [project controls](../workloads/projects/README.md#which-argument-needs-an-owner-name)
separate retaining an application from resolving a synonym to a
concrete member. A unary product synonym still requires a plain
named product argument. Resolving nested applications, general
specialization and checking which live owner a name denotes remain
open. Binder bounds and implementation patterns still use their
existing flat argument reader.

With seed `be5ab45d` the two revisions reached the later initializer
in 26 and 39 of 40 disposable cases respectively. The remaining
`Box[Cell[UInt32(Row*)]]` stops on the star. Permission belongs on a
formal. Recovery to the next item is still missing for this misplaced
permission, also in a parent. The [survey](#baseline-before-the-checked-callback)
at `f0063325` reached EOF on all 286 files with 286 clean outlines,
282 clean project reads and the same four bundled project-copy failures.

### Local applications and construction heads

The two earlier stops above reach EOF at
[2805ddf2](https://github.com/e-wrks/cod/tree/2805ddf28c3de1d90f1d633b11546b8eea0a2af9).
The [local annotation](grammar/targets/Targets.cod) on `val` and
`const val` now uses the nested type reader. The [head probe](grammar/heads/Heads.cod)
can pass an exact unit inside a type list. A name list for a
callback or a call clause keeps its own grammar.

EOF alone missed a wrong return. In
`func f()->T {return make Rows[UInt32(Row)]()}` the earlier read
returned the name `make` at [20,24) and began another statement
at 25. The [current visitor](../workloads/projects/README.md#does-make-start-the-returned-value)
sees one construction. In a separate check after reading, 47
returned trees distinguished direct construction, a separator,
indexed destinations and index calls. Another 42 distinguished
plain, applied, callable and quantity annotations. Twelve case
items preserved the difference between an arm and a misplaced
binding and reached the independent initializer error.

In a disposable project using `"pcl" take_byte_run`, put
`val test:func(UInt8)->bool <- following` before the loop in
[byte_run_end](../bundled/pcl/ByteInput.cod) and use `test` in the
condition. At `eefa80e3` the project reports the result arrow at
115:25, or 115:31 with `const val`. The new reader accepts both
and the restored file. The edited library is an input to
`read_project`. The Lean seed built the reader on the original
library. It did not execute either edit.

The local probe stops at `in` in
`val n:func(UInt8)->bool in O <- f`. Between case arms,
`val n:func(UInt8)->bool <- f` stops at the transfer marker,
while `val n:func(m) <- f` records a misplaced binding and
continues. These are reader boundaries. They establish no
choice of holder for a functor value.

Under [Type names](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#type-names),
`func` can itself name a type. The local `func(m) <- n` takes
a quantity. At `2805ddf2` other sites still failed. A formal `a:func(m)`
stops at the enclosing close and `a:func(m*)` at the star.
The direct result stops at the body opener. In a short arm
`val v:func(m) -> apply(v)` the reader consumes the arm arrow
as a result arrow and stops at the call opener. The two arrows
in `val v:func(m) -> T -> apply(v)` already read correctly.
An empty `UInt32()` in `pass(make Rows[UInt32()]())` still stops at
`Rows`. At a statement boundary `table[f()]()` can be an ordinary
call following a name.

The seven frontend groups passed with seed `f31393c1`.
The [survey](#baseline-before-the-checked-callback) reached EOF
on 286 inputs, with 286 clean outlines, 282 clean project reads
and the same four bundled copies failing.

### Which arrow belongs to the arm?

[The next reader](https://github.com/e-wrks/cod/tree/0516e34db7ac8df6a5f2e42553e6c3908242d0f3)
preserves `func` as a [type name](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#type-names)
before an exact unit on a formal, direct result, field or case
binding. A formal also accepts the conversion permission and route.
A [short arm](grammar/types/Applications.cod) can supply the first
arrow itself. In `val v:func(m) -> apply(v)` the call is the arm
body. In `val v:func(m)->T in O | ok(v) -> apply(v)` the guard
follows the signature and its owner. With `val n:func(m) -> T in -> x`,
`in` instead starts the next arm, just as it does after an explicit
semicolon following `T`. In `(val n:func(m)->T in ) -> x` the close
makes the missing owner observable and the next routine still reads.

The [project visitor](../workloads/projects/README.md#when-can-func-name-the-representation)
checks the saved sites. With a later broken initializer, nine
positions each received bare `func`, `UInt32(m)`, two spellings of
a quantity on `func` and four callable signatures. All 72 reached
the later error alone, as did three permission and route cases.
The previous reader failed the 18 quantities on `func` and all
three permissions. The seven frontend groups passed on the
[matched seed](#pass-the-selected-span-by-value). All 286 survey
entries reached EOF with clean outlines, 282 clean project reads
and the same four bundled copies failing.

### The type of each result field

At `0516e34d` braced result fields used a separate reader. In
`func f()->{a:UInt32(m), b:T} {return {x -> a,y -> b}}` the
read stops at byte 19 on `(`. With `Rows[T]` or
`Rows[UInt32(Row)]` it stops on `[` at 17. With `func(m)` it
stops on the comma at 20. A plain type or `func(m)->T`
preserves the second field and reaches the next routine.

At [bcf81ef2](https://github.com/e-wrks/cod/tree/bcf81ef2ab65c68251f061e40534e004c336dc8d)
each [field](Syntax.cod) retains one required `TypeUse`. The
[shared rule](grammar/targets/Targets.cod) consumes the type and
leaves the outer comma or close to the result list. The
output check at that revision waited for binders. Today a reserved
word fails at the name. See the [project examples](../workloads/projects/README.md#which-type-belongs-to-the-result-field)
and the [lookup comparison](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/booter/README.md#assumptions-and-refusals)
that needs to distinguish a scalar from a quantity.

A separate comparison tried 14 field and binder variants with and
without a comment ending in CRLF before the comma. Each had a later
broken initializer. The previous reader met 16 of the 28 expectations.
All 28 now reach the initializer with the expected findings. The
[matched seed](#pass-the-selected-span-by-value) passed the seven
frontend groups. All 286 survey entries reached EOF with clean
outlines, 282 clean project reads and the same four failed bundled
copies. Checking the declared types and returned values remains open.

### Selecting a measurement unit

CoD v0.11.0 [H-260](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ScalarUnitsAndIndexTypes.md#L28)
introduces `unit m;`. The [reader](Parser.cod) keeps a source-ordered
`Unit.measures` list of [declarations](Syntax.cod). The measurement
head is distinct from a nominal type. A local `unit unit;` can precede
`unit(x)` and `unit <- value`. Publication can appear on the declaration
or separately.

[H-134](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ScalarUnitsAndIndexTypes.md#uom-definitions-one-shot-using-and-conversion-bundles)
gives [formation](Formation.cod) two questions for each receiving world.

1. Has this unit already been selected? Compare the original head
   against admitted names and the current group, including renames.
2. Has this provider supplied units before? [Discovery](Discovery.cod)
   passes the resolved origin alongside the exports. [Revision](Revision.cod)
   supplies its package and path. Only a successful group containing
   units records that source in the receiver. The four catalog resources
   need no file origin.

The [project examples](../workloads/projects/README.md#select-units-once-in-each-world)
exercise both decisions. A separate 170 project reads included
`Catalog` and `Catalog/__modu__.cod` reaching the same provider, a
repeated unit in one list, separate defaults and aliased re-exports.
Publication alone leaves local selections untouched. Conversion bundles,
quantity resolution and extension permissions still need work. This
reader diagnoses a unit selected with `import` as unsupported.

At [12172d30](https://github.com/e-wrks/cod/tree/12172d30232c4c413f2e1de9a8e8ab63d387bec0)
the [item boundary](grammar/heads/publication/Publication.cod)
uses the following item to locate a missing semicolon after a
measurement name. Before `unit`, `data`, `val` and `export unit` this
now reaches the later bad initializer. A fresh `unit ;` retains an
empty name. Formation requires both a name and a written terminator.
The [two-file control](../workloads/projects/README.md#where-can-a-unit-declaration-recover)
checks the separate publication and selection boundaries. Recovery
there remains limited to a narrower set of continuations including
EOF and a named routine.

In 142 project comparisons with spaces or a comment ending in CRLF,
`bcf81ef2` met 116 expectations. All 142 now reached EOF with the
expected findings, including the later initializer where present.
All seven frontend groups passed with the [matched seed](#pass-the-selected-span-by-value).
The survey reached EOF with 286 clean outlines, 282 clean project
reads and the same four failed bundled copies.

A following call also exposed the
[omitted selector boundary](#a-call-after-a-module-path).

At [347ae8d8](https://github.com/e-wrks/cod/tree/347ae8d8a4d0e14b45970793d45db4d84a36610a)
the verified Lean 4.37.1 seed `2248594a` passed all seven frontend
groups, including 218 direct project reads. The separate
[survey](#baseline-before-the-checked-callback) reached EOF on all 286
project reads. All outlines and 282 projects were clean. The same four
bundled files failed as project copies.

### A call after a module path

CoD v0.11.0 [Selecting a module](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#selecting-a-module)
gives an omitted selector the provider's default entries. A following
`foo(x)` or `unit.next()` can start a module statement. Previously the
reader could consume the name as a singleton selector and lose a
later declaration.

The [module statement head](grammar/heads/publication/Publication.cod)
now serves both item entry and the possible omission. The first fix
used a broader declaration test that still lost `default(x)` and
`type.next()`. For a possible second reading, the
[statement reader](Parser.cod) inspects the same first
[chain](Grouping.cod) used at a quantity boundary. It reads no list
twice. A trailing comma in `foo(k,)()` rules out grouping `k`.
A call clause or a supplied body also belongs to the call.

For `using "./P.cod" foo(k)()`, both `…; foo(k)()` and
`… foo; (k)()` can work. [Delimiters and literals](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#delimiters-and-literals)
addresses statement inference in executable blocks. Here the reader
reports its own module boundary limit. Neither lookup nor spacing
settles it. The [unresolved selector](Syntax.cod) retains the word.
[Discovery](Discovery.cod) still visits the provider, and
[delivery](Revision.cod) consumes its answer exactly once. An
available provider grants neither defaults nor the named selection.
[Catalog lookup](Formation.cod) also withholds selections and still
reports an unsupported resource.

At [ba47f236](https://github.com/e-wrks/cod/tree/ba47f23658272498594b808d0c551f05094198e1)
the [project examples](../workloads/projects/README.md#which-name-starts-the-next-statement)
distinguish the two outcomes by reopening a provider. Separate runs
compared 336 combinations of separators, trivia, `using`, `import` and
call suffixes, plus 224 reads with 14 spellings at statement entry
and after a path. A missing file or failed provider kept its finding.
An unresolved `IOException(k)()` after `"std:exceptions"` could not
supply the type to a later alias.

All seven frontend groups passed with the matching `f31393c1` seed
from [f4fea344](#pass-the-selected-span-by-value), including 218
direct project reads. In the separate [survey](#baseline-before-the-checked-callback)
all 286 entries reached EOF, with 286 clean outlines and 282 clean
project reads. The same four bundled files failed as project copies.

### Single-brace operands

At [add2db12](https://github.com/e-wrks/cod/tree/add2db127d5be7a0554595effa7f835d4e053415)
a [standalone group](../workloads/projects/README.md#which-body-does-the-discard-follow)
can start a statement and take postfixes. The [statement head](grammar/heads/bindings/Bindings.cod)
recognizes the flat destinations and `:=` first. A single group and an
immediate invocation keep different expression and block forms.
An attached body stays on the call. The [parser](Parser.cod) lets
both arms of an `if` in these bodies supply a normal tail. It leaves
the result and control checks to later work.

The 360-byte project case retained the three distinct operands after
the parse session ended. In 24 further reads with a later bad
initializer, all reached EOF and reported that error. The clean
counterparts kept the individual arm spans across LF, multibyte
comments and CRLF. This included an explicit `() =>` callback.

Two boundaries still fail at this pin.

- `pass({ work() })` and `pass({ x <- y })` stop at the single opening.
  [Inline here arguments](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/SymbolicDynamicScope.md#inline-here-arguments)
  write a niladic callback as `() => { work() }`. A group in the list
  must remain an ordinary operand, including before `-> slot`.
- Inside `act(); { BODY }:void`, direct arms in
  `case flag of { true -> true; _ -> 17:UInt64 }` work. Bracing the
  two results loses the later error. So do
  `try { true } catch (e:const E) { missing() }` and a catch ending
  in a bare name. With `try { work() } catch (e:const E) { 17:UInt64 }`
  the reader reports an extra “call or explicit discard” at 1:64 and
  still reaches the later initializer. The same gaps
  occur in an immediate invocation and supplied bodies. Carry the
  normal result sites through arms, protected bodies and handlers.
  Keep arm control, finalizers and deferred work distinct.

With the verified seed from `ef06e4a4` all seven frontend groups passed,
including 220 direct project reads. The 288-file survey reached EOF
throughout, with 288 clean outlines and 284 clean projects. The same
four bundled files have findings as project copies.

### Groups in round lists

At [9abcd3b7](https://github.com/e-wrks/cod/tree/9abcd3b7a4ee29aecb3a8dd06989064f6d820001)
the [round-list comparisons](../workloads/syntax/README.md#which-braces-supply-a-callback)
cover the first gap above. With a bad initializer after each caller,
126 argument variants reached that error alone, up from 42 at
`add2db12`. The inputs varied the body, surrounding list and trivia.
In 24 returned trees the two outer result labels and all the nested
argument labels kept their own arrows. A missing label before a comma
or close and an empty position between commas each reported both errors.

The same group start now works in `pass(lo .. /+ { k })` and
after a connective. See [bracket operands](#groups-inside-brackets)
and the [current marker rule](#symbolic-slice-steps).

All seven frontend groups passed using the clean builds from
`ef06e4a4`, including 220 direct project reads. The survey reached
EOF on all 288 files with 288 clean outlines, 284 clean project
reads and the same four bundled project-copy findings.

### Normal tails through control flow

At [d590ede0](https://github.com/e-wrks/cod/tree/d590ede00cf32aa69124f7a5aa79313447565999)
the [project reader](../workloads/projects/README.md#which-path-can-end-in-a-value)
accepts the braced `case` and `try` examples [above](#single-brace-operands).
Nine bodies in nine positions reached the later bad initializer alone.
The clean versions retained each written result after the parse session.
Positions included a named function, both standalone brace forms, four
supplied or argument forms and two nested arm contexts.

The [parser](Parser.cod) can recognize a possible normal tail before
knowing whether the entire control statement will be the last item.
Checking which paths yield, join or discard values remains separate.
The protected body and catch can supply that tail. A finalizer and a
deferred handler keep their cleanup roles.

The verified seed from `ef06e4a4` ran seven frontend groups including
220 direct project reads. All 288 outlines were clean, all 288 project
reads reached EOF and the same four bundled project copies had findings.

### Groups inside brackets

At [6f2989bd](https://github.com/e-wrks/cod/tree/6f2989bddb8ffdc45f624cf920b13e893d7c1cf3)
the production reader uses the same operand start for single braces
in round and bracket expression lists. A second statement cannot
start inside either list. The [saved selectors](../workloads/syntax/README.md#which-group-advances-the-index)
distinguish an open stop from a stop named `by`.

In 168 disposable reads, 14 items in an array or selector varied
trivia and the last comma or later axis. All reached only the later
initializer error, up from 48 on `d590ede0`. After the parse session
ended, 64 independent comparisons checked the actual spans for
`..` and `..=`, one and two `by` words, group and full scope, array
and selector, direct and nested in a call, with spaces or a comment
and CRLF. The following `j` stayed in the list. With `{ x <- ; k }`
as an index on a destination or in either list inside a call, the
missing transfer source and later initializer both failed the read.

All 288 outlines were clean. All 288 project reads reached EOF and
the same four bundled project copies had findings.

### Where can a group start an operand?

A group in `lo .. /+ { k }` supplies the operand. A group after
`lo .. /+ by` can start a separate statement. The [statement caller](../workloads/syntax/README.md#which-statement-owns-the-group)
keeps the ordinary distinction between a final field value, a call,
a transfer and a standalone scope. The grouping pass no longer needs
an enclosing block, a single-return guard or a provisional statement
to decide a step. A destination already committed to a transfer
keeps its source diagnostic. In `return out <- ;` the gap belongs to
the operation under the return.

### Groups in statement conditions

At `f7b64a26`, `if ({ k }) { work() }` and the corresponding `while`
and `for (i in { k })` statements stop at the first opening brace in
the parentheses. An extra pair of parentheses or a full scope lets
the reader reach a later error. Keep the test and its following body
distinct.

At [8409484c](https://github.com/e-wrks/cod/tree/8409484c96d7d90e294260321b520759aea284a7)
the [reader](Parser.cod) admits a group at the existing `ControlTest`
edge. The closing parenthesis belongs to the control. Only then
does the reader take its body. The [saved statements](../workloads/syntax/README.md#which-group-supplies-the-test)
include a field, an infix and a comment with CRLF.

In 108 disposable comparisons the returned expressions, bodies and
next calls kept their byte positions. All 108 inputs reached just the
later bad initializer, up from 54 on `f7b64a26`. A further 12 with
`{ x <- }` kept the missing source and that later finding. These
are grammar checks. They supply no Boolean or iteration type evidence.

The survey again found 288 clean outlines and 288 project reads
through EOF. The same four bundled copies had findings.

### Groups before an arrow

At `8409484c`, `return case s of { (_) | { k } -> x; _ -> y }` and
`return { a -> one, { k } -> two }` stop at the single opening brace
in the guard and second return item. The same operand boundary
also serves the capacity in a fresh exception region. The opening
of a named return list with a braced first item and the start of a
case subject are separate choices.

At [0f40cb73](https://github.com/e-wrks/cod/tree/0f40cb732699980064bb8725fe0358fc9e580acd)
the [reader](Parser.cod) admits a group at `BeforeArrow`. The
[guard](../workloads/syntax/README.md#which-arrow-follows-the-group)
ends before the arm arrow. In a [named return](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#establishing-a-callable-result)
the next label belongs to the same item. In
[exception construction](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#exception-construction-and-propagation)
`in region ({ k } -> capacity) { job_id <- id; }` keeps the capacity
separate from the field initializer in both `make exception` and `throw`.

A disposable project client checked 112 saved trees after the run
ended, including both brace widths, two successive `by` words and
a comment with CRLF before the arrow. It checked the bar and next
arm, the next return item or the field transfer as applicable.
All 112 reached just the later bad initializer, up from 56 on
`8409484c`. In 112 further reads with `{ x <- ; k }` or its full
scope counterpart, both errors survived. These observations concern
syntax only. The project survey again reached EOF on 288 inputs
with all outlines clean and findings on the same four bundled copies.

### Groups within a case subject

On `0f40cb73`, `return case a and { k } of { _ -> x }` stops at
`and`, expecting `of`. With `lo .. by { k }` or `lo .. by by { k }`
as the subject it stops at `{`. All three lose a later error.
A full scope or a group supplied to a call after `and` already works.

At [e9410ace](https://github.com/e-wrks/cod/tree/e9410aced3d582111efd72ec83adf87e947ea8af)
the [reader](Parser.cod) admits a group within an established
`CaseSubject`. The [symbol and nested subjects](../workloads/syntax/README.md#which-case-owns-the-arms)
use the same continuation. A subject beginning with braces or
parentheses still needs a separate choice at the word `case`.

A disposable client inspected 224 returned trees in statements,
returns, initializers and call arguments. The group, operator or
range marker, next arm and following call kept their byte positions.
All 224 reached the independent bad initializer, up from 112 on
`0f40cb73`. Damaging the transfer inside the group or full scope
kept both findings in another 224 reads. Sixteen nested subjects
retained both lists with the name and again after its deletion.
In 48 pairs the client distinguished a supplied body on `test()`
from a group or immediate scope in the same operand position.

### Groups before a closing brace

On `e9410ace` the inner opening in
`return if (a) { { k } } else { u }` stops the reader. Either
branch and the default in `func f(x:T { a and { k } }) -> T`
also stop at `and`. The [caller default](../workloads/projects/README.md#locate-a-return-in-a-caller-default)
in `x:T {{ return k; }}` already reads, as does the definition-context
default in `x:T { ({ k }) }`.

At [f76571fa](https://github.com/e-wrks/cod/tree/f76571fa11dc2b595dafa0952218ee297ab8371b)
the [reader](Parser.cod) admits a group at `BeforeBrace`. In the
[conditional](../workloads/syntax/README.md#which-braces-enclose-the-branch)
each branch retains its own pair of braces around the expression.
A formal still checks for a second opening before reading a
[definition-context default](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults).

A disposable client checked 88 saved trees after parsing. Those
inputs all reached the later initializer, up from 44 on `e9410ace`.
Another 88 kept both the damaged transfer and the later error.
Nine comparisons with adjacent braces, spaces or a comment and CRLF
kept the two default forms distinct and the next parameter intact.
All 288 outlines were clean and all project reads reached EOF.
The same four bundled copies had findings.

### Groups in caller defaults

On `f76571fa` the explicit return in `x:T {{ return { k }; }}`
stops at the group opening. `return ;` and `return a and ;`
already record different gaps at the semicolon. The caller form can end
its one expression at a semicolon or closing brace. In a direct
case arm the same word and brace can instead start the next
[constructor pattern](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control),
as in `A -> a and { val x <- field } | active -> y`.

At [737503c0](https://github.com/e-wrks/cod/tree/737503c0a1e02d2b86aea4b88aa81cea8f8e846a)
the [reader](Parser.cod) uses `CallerReturn` for this single
expression. It can take a group while leaving the optional semicolon
and both closes to the [caller default](../workloads/projects/README.md#locate-a-return-in-a-caller-default).
See CoD v0.11.0 [Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults).

The saved keyword, expression, optional terminator, inner and outer
spans and next formal matched in 66 disposable reads. All 66 reached
the later initializer, up from 30 at `f76571fa`. In 18 damaged reads
the client distinguished a missing default, an operand missing after
`and` and a missing transfer source inside the group. All kept the
later error. Six attempts to add `extra()` after the return stopped
at that second statement. These checks cover syntax. They do not
exercise default evaluation. The survey retained 288 clean outlines
and 288 project reads through EOF, with the same four bundled copies
reporting findings.

### Groups before a short pattern

On `737503c0`, `A -> a and { val x <- field } | active -> y` retains
a second arm named `and`. Replacing `a and` with `lo .. hi by` loses
the second arm and a later error unless a semicolon precedes `by`.
In `A -> a and { k }; Q -> y` the braces instead supply an operand
and the reader stops at `k`.

At [2f352d5a](https://github.com/e-wrks/cod/tree/2f352d5aab28007e494bf48c6100f47ddf4fa068)
the [direct arm](../workloads/syntax/README.md#where-does-the-next-arm-start)
can leave a name and its fields before `|` or `->`. The reader reuses
the lexical walk over balanced braces from the nested case rule.
The name alone cannot settle whether the braces enclose fields or
an operand. Only the arm reader builds the receipt.

A disposable client compared 800 pairs with and without a semicolon
before the next name. It checked the preceding range, arm arrow,
receipt, optional guard and next value. All 800 unseparated reads
reached the later initializer, up from 288 on `737503c0`. All
separated controls kept it. Another 128 pairs distinguished a
supplied callback from a group or immediate scope, including quoted
and commented braces and an inner transfer with a missing source.
All 288 project reads reached EOF with clean outlines. The same
four bundled copies reported findings.

A following arm named `by` now works like any other constructor.
In `A -> lo .. by by { val x <- field } | active -> y` the first
name supplies the stop. The second takes the field receipt.

### Short receivers after a range

Under [Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Source.md#case-heads-and-control),
`lo .. val n | ready(n) -> n ..` leaves the stop open and keeps
the receiver for the guard. The [saved controls](../workloads/syntax/README.md#which-word-belongs-to-the-receiver)
use a semicolon after `val` to put the name in the stop. A typed
receiver and a negative integer pattern also retain their own sites.

### An enclosed head after a direct result

On `f670317b` the call reader could consume `(null)` in
`A -> 0 (null) -> 1` and then stop at its arrow. At [70511cac](https://github.com/e-wrks/cod/tree/70511cac23584da5895ca21e21918b12804a59c9)
a direct result leaves the pair for the [next case arm](../workloads/syntax/README.md#which-parentheses-start-the-next-arm)
when its head can start there and a single `|` or `->` follows.
An explicit [arm separator](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/DomainLanguageDesign.md#L725) also fixes the boundary.
The same boundary matters before taking a range stop.
See CoD v0.11.1 [Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Source.md#case-heads-and-control).

The [reader](Parser.cod) checks the initial tokens and uses the lexical
delimiter walk for a longer candidate. Quoted and commented parentheses
cannot close it. `read_arm` still reads the pattern and reports errors.
An ordinary argument list can contain its own delivery arrow. Neither
`||` nor `|>` is a guard bar and `=>` keeps its callback role.
The previously unsupported `a(x) |> b` still stops at the operator.

A disposable observer compared 1,440 saved pairs with and without
a separator. The first terminator changed as written. The preceding
result, pattern spans and guards agreed, including CRLF comments,
nested calls, a nested case and both readings of `by`. Another 144
pairs kept a missing type or a complaint about two written slice
endpoints, followed by an independent bad initializer. Both
`(_ .. val stop)` and `(_ ..= _ /+ val step:Int64)` supply two
endpoints. Omitting one removes that finding.

For `E` starting at `x` and repeatedly wrapped in
`case s of { A -> g(E) (val n) -> y }`, an instrumented translation
counted zero full delimiter walks at depths 8, 16 and 32. The same
held with `g((E))`. With `g(1:UInt8 and E)` an annotation still leaves
a possible pattern prefix. The walk ran 608, 2,496 and 10,112 loop
iterations respectively. Such nested arms can still require quadratic
lookahead. Revisit if this pattern matters in real sources.

With the two verified builds from `f670317b`, all seven frontend groups
passed including 220 direct project reads. The 288 outlines were clean.
Every project read reached EOF and the same four bundled copies had findings.

### Positional initializers

On `2f352d5a`, `make One { k }` reads. The group in
`make One { { k }, }` stops at its opening, and `make One { lo .. }`
stops at the close. A second positional value also stops the reader.
Separately, `data Choice = One { UInt64 } | Both { UInt64, UInt64 }`
stops at the first close expecting a colon. See CoD v0.11.0
[Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#comma-separated-lists)
and [Nominal declarations and construction](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#nominal-declarations-and-construction).

At [67ba39ba](https://github.com/e-wrks/cod/tree/67ba39ba7e9c3d0d00d648857a6b4ba77c740c00)
the [single positional input](../workloads/syntax/README.md#how-does-a-positional-initializer-end)
can start with a group. The comma and close both end the expression.
The project reader retained 52 intact constructions with and without
the comma, up from 24 that reached the later error on `2f352d5a`.
Sixteen damaged inputs kept both errors. The project survey again
reached EOF with 288 clean outlines and findings in the same four
bundled copies.

### Positional sum payloads

At `67ba39ba` the [released examples](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/DomainLanguageDesign.md#positional-and-labeled-sum-payloads)
expose two independent gaps. In `Just { E }` and
`Both { Int64, Int64 }` the declaration reader expects a colon at
the close or comma. Replacing the payloads with labeled fields lets
the reader reach a later error. On its own `make Both in r { 3, 9 }`
stops at `9`. The labeled `make Bounds in r { high <- 9; low <- 3 }`
already reads.

At [d931faf5](https://github.com/e-wrks/cod/tree/d931faf54b80d754344911bd5b929f50545b3ef5)
both declarations read. The [outline client](../workloads/declarations/README.md#which-payload-has-a-name)
walks the positional types after the parse run ends. A separate
project reader checked 48 combinations of documentation, quantity,
application, function signature, trailing comma and trivia in the saved
tree. All 288 outlines were clean. All project reads reached EOF, with
the same four bundled copies reporting findings.

A missing middle type in `One { UInt64,,T }` leaves an empty type site
at the second comma and retains `T`. An empty unit, a missing function
output and a forbidden output name each also keep the later broken
initializer. In `func(T) -> val`, the reader checks the output name at
the payload site. A routine result can still refer to a later binder.
See CoD v0.11.0 [Type names](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#type-names).

Mixed declarations still stop early. `One { UInt64, name:T }` fails
at the colon and `One { name:T, UInt64 }` at the close. Neither
publishes a shortened alternative or reaches the later initializer.
The [callback local](#keep-a-doclet-through-one-list-item) is a separate
seed requirement.

### Multiple positional inputs

At `d931faf5` the declaration of `Both` reads, but construction still
stops at the second value in `make Both in r { 3, 9 }`. A comma at
the outer level belongs to a positional list. A comma inside a call
in a field write belongs to the call. A single `{ x <- y }` needs the
selected alternative to determine how to use that syntax.

At [92039988](https://github.com/e-wrks/cod/tree/920399888929e5d4d519a4e86cb5a5ed6bf12e25)
the [construction client](../workloads/syntax/README.md#how-does-a-positional-initializer-end)
reads both values. The first outer comma can turn a leading write
into an expression. The reader puts its name and operator back on
the source chain before [grouping](Grouping.cod), without reading
the source again. In a later input an operator can also be followed
by an open range. Adjacent ranges still require parentheses.

A separate observer checked the saved kinds and spans across 216
rank and grouping cases, 120 write and separator cases, ten destinations
and nine damaged inputs. A further 288 transfers varied order, trivia,
destination, marker and range. The comma in `{ 3,,9 }` preserves the
empty middle site and the final input. A retired numeric suffix before
a comma and a range tie each keep the later independent error. All
288 outlines were clean and all project reads reached EOF. The four
bundled copies still had findings.

Selection remains open for a lone write without a separator. If its
source cannot group the same way as the right operand of a transfer,
the reader reports a local limitation and keeps the following error.
This can reject a viable field write before selection. A comma after
a semicolon or after successive writes still stops the read early.
On `92039988` ordinary arguments in `f(x = y)` and `f(x <-:+ y)`
still stopped at the transfer marker.

### Transfer operands in argument lists

At [651e0008](https://github.com/e-wrks/cod/tree/651e0008dd5acfd1e97fa7b6f6350f7f620ab360)
the [reader](Parser.cod) lets an expression list continue over `=`
and `<-:+`. Previously `f((x = y))` reached the next item while
`f(x = y)` stopped at `=`. The [argument](../workloads/syntax/README.md#what-does-the-argument-label-receive)
can end at its label arrow, comma or closing delimiter. A destination
at statement level still ends before its own marker. See CoD v0.11.0
[Symbolic tokens and operations](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#symbolic-tokens-and-operations)
and [Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#standard-operator-vocabulary).

A disposable observer checked 216 saved lists with `=`, `<-` and
`<-:+`, including mixed right-associated operands, a final comma,
labels and CRLF comments. An absent right operand retained its empty
site at the comma or arrow and both errors survived with a later
damaged initializer. Another 72 statements kept the outer destination,
its marker, the source call and its labeled input. Across 297 placements
in calls, construction, groups and brackets, every read reached the
later initializer with just that finding. For the remaining forms see [augmented transfers](#augmented-transfer-spellings)
and [swap expressions](#swap-expressions).

The expression test in `return if (x = y) { ok } else { err }`
also uses a round list. Statement `if` and `while` tests, a `for` input,
a branch value, a case subject, guard or direct result, a named return
input and both forms of parameter default still stop at `=` or `<-:+`
on this pin. The same ten positions accept `<-`. These are syntax
observations only.

The verified `f670317b` seed pair ran all seven frontend groups,
including 220 direct project reads. The survey again reached EOF
on all 288 files, with clean outlines and the same four bundled
copy findings in project reads.

### Augmented transfer spellings

On `651e0008` the [family reader](Families.cod) already reserved all
five augmented forms. Only `<-:+` could continue an argument and
receive its fixed rank. At [e9db43d6](https://github.com/e-wrks/cod/tree/e9db43d684e5d70b8e90e6d35913af18184799ad)
[Spelling](Spelling.cod) compares the whole span of a value transfer.
The grammar uses it at the [destination](grammar/heads/Names.cod) and
when [distinguishing an explicit selector](grammar/heads/publication/Publication.cod)
from a following definition. That latter check still excludes `=`.
[Grouping](Grouping.cod) uses the same comparison for a separate
statement after a range. [Formation](Formation.cod) enters all five
[fixed operations](../workloads/syntax/README.md#how-do-augmented-transfers-group)
at right-associative rank 100 in the receiving world.

A disposable observer checked 1,176 saved argument lists and 392
outer destinations across `=`, `<-` and all five augmented spellings.
The lists include a missing operand at the comma or label arrow.
Another 280 pairs retained the same field or index destination, marker
and source with or without an explicit separator after `lo .. by by`.
Across 13 selector names with and without a separator, 104 new
placements reached only the later initializer error. The 78 controls
with the earlier markers kept their original outcomes. Extending each
augmented token by its last character left five ordinary spellings.
All five needed a visible operator and grouped with a supplied fixity.

CoD v0.11.0 [Symbolic tokens and operations](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#symbolic-tokens-and-operations)
requires selecting the destination once and applying the arithmetic
family. These syntax checks establish neither operation. At `e9db43d6` the
additional single-value contexts above and both swaps were still open.

A [selector boundary](#a-selector-before-a-named-destination) remained on that pin. Give `Defs.cod` a default `T`
and an exported product named `type`. With `using "./Defs.cod" type`,
a following `x <- y` leaves `type` as the selector. Replacing `x` with
`slot[i]`, `obj.n` or `f()[i]` instead starts a declaration and loses
the later error. All six value transfers showed this difference on
`e9db43d6`. It also occurred for `data` and `func`. A semicolon
after the selector, or an exported name `unit` or `U` instead, let
the reader finish. Ordinary `<-` already failed here on `651e0008`.

All seven frontend groups passed on `e9db43d6` with the verified
`f670317b` seed pair, including 220 direct project reads. All 288
outlines were clean. All project reads reached EOF with the same
four bundled copy findings.

### One value before a delimiter

At [92b58372](https://github.com/e-wrks/cod/tree/92b5837245f17d4ad48d2cb84a6226f97deeca36)
[continues](Parser.cod) applies the same test to the reference assignment
and six value transfer markers. A statement destination stops before its marker. A required
value can contain the operation. This covers the [earlier ten gaps](#transfer-operands-in-argument-lists)
without changing delivery arrows or the [rank checks](../workloads/syntax/README.md#how-do-augmented-transfers-group)
on either side of a statement marker.

For example, in `case x = y of { _ | p <-:+ q -> v <-:% w }` the
[three operations](../workloads/syntax/README.md#which-transfer-belongs-to-the-test)
belong to the subject, guard and result. A separate observer checked
588 saved values at 14 sites. Besides those ten gaps it compared
the round conditional test, the source of `for exception`, and a
`from` cause before fields on both `throw` and `throw make exception`.
Each marker was followed by a name, a nested right transfer or an
absent operand, with spaces or a UTF-8 comment and CRLF. All reads
reached the independent damaged initializer. The 196 missing operands
retained their own empty spans and both findings. These observations
cover syntax only.

With the `f670317b` seed pair, `92b58372` passed all seven frontend
groups including 220 direct project reads. All 288 outlines were clean
and all project reads reached EOF. The four bundled copies still had
findings.

### Swap expressions

At [87ac00c5](https://github.com/e-wrks/cod/tree/87ac00c5fb468a14c1b59221204d327c053558dc)
[Formation](Formation.cod) gives `<=>` and `<->` fixed nonassociative
rank 100. [Grouping](Grouping.cod) keeps each written binary operation.
Only a [swap at the root](../workloads/syntax/README.md#which-operation-can-stand-alone)
can make a chain stand alone on that basis. See CoD v0.11.0
[Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#standard-operator-vocabulary)
and [User-defined infix fixity](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#user-defined-infix-fixity).

A disposable client paired each swap with all nine rank-100 spellings
in both orders, as a return value and as a statement, with spaces
or a UTF-8 comment and CRLF. All 144 ungrouped ties gave the local
finding and reached a later broken initializer. Grouping one neighboring
operation explicitly gave 288 retained controls. Another 72 cases
varied the side, associativity and rank of `⊗` across 99, 100 and 101.

A [separate swap](../workloads/syntax/README.md#which-operation-can-stand-alone)
can start with a call named `by`. Whether the grouped root admits
a standalone statement remains independent of the step spelling.

`h() where[i] <-> b` still stops at `where`. `h(); where[i] <-> b`
keeps a separate indexed swap and `(h() where[i]) <-> b` keeps
the clause on the call. Both spellings show this limit. A standalone
`(a <-> b)` also stops, while `(a <-> b):void` reads. A swap cannot
supply a deferred call. The parenthesized operator calls discussed
in [D-14](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/RegionalOwnership.md#reference-and-bits-swap-operators)
remain outside this infix coverage. The
[storage contract](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#reference-assignment-and-swap)
also requires eligible pointer bindings or writable bits, left-to-right
selection once per destination and a void result. Reading syntax
does not establish those properties.

The verified `f670317b` seed pair ran all seven frontend groups on
`87ac00c5`, including 220 direct project reads. All 288 outlines were
clean. All 288 project reads reached EOF, with only the four known
bundled copy findings.

### A call destination after a range

In `val r <- lo .. by(k) by(m)[i] <- v <- w; done()` the call
`by(k)` supplies the stop. [The next statement](../workloads/syntax/README.md#when-does-a-call-start-the-next-transfer)
has a destination, a marker and the source `v <- w`. The normal
statement reader builds those links. The earlier range cannot
take the second call as a step.

### A selector before a named destination

At [7c242de1](https://github.com/e-wrks/cod/tree/7c242de11bc6471572e2c1192ad60652debe597a)
[Publication](grammar/heads/publication/Publication.cod) checks the
first token after the destination's fields, calls and indices. In
`using "./Defs.cod" type slot[i] <- y`, treating `type` as a declaration
keyword loses both the [selection](../workloads/declarations/README.md#where-does-the-selector-end)
and the write. The six value transfer spellings end this lookahead.
Reference assignment keeps its separate treatment because `type Row = T`
is a synonym. The shared [token reader](TokenReader.cod) skips a
balanced pair on a scratch lexeme. This can visit a long argument
list before the ordinary rule reads it. It leaves quoted delimiters
and comments to the lexer and stops before a following routine body.

Under CoD v0.11.0 [Selecting a module](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#selecting-a-module)
an omitted selection supplies the provider's defaults. A disposable
observer compared 1,152 pairs through `using` and `import` after
the parse run ended. Replacing a space by a semicolon after the
selector preserved its original and local name sites, the statement,
destination, marker and source. Each unseparated form also reached a
later broken initializer. Across 144 nominal choices only the selected
name or its rename succeeded. All 336 earlier [call comparisons](#a-call-after-a-module-path)
kept their outcomes.

In 20 declaration controls a product, a routine with a write in a
parameter default and a plain synonym retained an omitted selection.
A method on `Pair[Cell[T]]` needed `import` for receiver authority.
`type Row[X] = Cell[X]` still stops at `=` with or without a
separator before `type`. This observation leaves the coverage of
parameterized synonyms open.

On the same pin, `using "./Defs.cod" type obj.n = v` still stops
at the dot. Both swaps in place of `=` also stop there. A semicolon
after `type` lets each reach the independent error. A further change
needs to preserve the complete declaration in `using "./Defs.cod" type Row = T`.

With the verified `f670317b` seed pair, `7c242de1` passed all seven
frontend groups including 220 direct project reads. All 288 outlines
were clean. All 288 project reads reached EOF, with findings on the
four known bundled copies.

### The first braced return item

At [73ba8ccb](https://github.com/e-wrks/cod/tree/73ba8ccbb3927292c293b1a3ccd8a01c5617c6fe),
[Parser](Parser.cod) collects the inner block of `return { { k } -> x }`
and `return {{ k }}` once. Both interiors use `TailStatement`. A second
closing token completes a full invocation. The block keeps its original
identity for pending statement links and gains the outer extent before
the literal is made. Otherwise the group keeps its own close. Its
postfixes end before the first delivery arrow. The same pcl list
reader then reads the label and any later items. See the
[returned trees](../workloads/projects/README.md#which-braces-enclose-the-first-delivery).

A third opening can start an immediate invocation within the first
item. The probe for this case checks the outer arrow while skipping
nested calls, indices and braces. It leaves callback attachment and
receipt recognition to their own rules.

A disposable client inspected 96 saved first items and 72 immediate
invocations with nested labels, receivers and postfixes after the run
ended. In 96 damaged bodies and 24 missing first labels it saw both
the local error and a later damaged initializer. The missing labels
kept their empty spans, second item and following statement.

In a separate instrumented translation, an initial lookahead through
every second opener took 10,272 iterations of `past_pair` at depth 64
for repeated `return {{ E }}` around `return k`. Repeated
`return { { E } -> x }` took 14,304. The shared read needed zero
such iterations in both cases. There is still repeated work at three
openings. Nesting `return { {{ E }} -> x }` at depths 8, 16, 32 and
64 took 292, 1,160, 4,624 and 18,464 iterations. These counts cover
only that token walk.

A missing arrow still differs from a missing label. With
`return { { k } x, other -> y }` or `return { k x, other -> y }`
the reader stops at `x`, losing the later initializer. With
`{{ k }}` as that first operand the deeper probe finds no delivery
arrow before the comma and the reader stops at the third opener.

All seven frontend groups passed on `73ba8ccb` with the verified
`f670317b` seed pair, including 220 direct project reads. All 288
outlines were clean. The project survey reached EOF on all inputs,
with only the four known bundled copies reporting findings.

### The tail after a transfer source

In `func f()->T { x <- n .. p by(d) ⊗ z }` the transfer ends at
`p`. The [final expression](../workloads/syntax/README.md#when-does-the-transfer-end)
can begin with the call. A swap can also stand before a following
statement. At rank 99 an exposed `⊗` in `x <- n .. p /+ d ⊗ z`
would instead bind outside the transfer. [Grouping.fits](Grouping.cod)
checks that boundary after the source has grouped.

### A selector before an assignment or swap

At [a003194f](https://github.com/e-wrks/cod/tree/a003194fdc12b3424233b9ae829ccfa3c72c8cf8)
[Publication](grammar/heads/publication/Publication.cod) extends the
[named destination check](#a-selector-before-a-named-destination).
After the name it skips one possible binder list. An immediate `=`
still leaves room for a [synonym](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#nominal-and-opaque-brands),
sum or [function holder](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#owned-callables).
After a field, call or second index the same sign can only start
the source of a reference assignment here. Either exact swap can
follow a bare name as well. The [outline client](../workloads/declarations/README.md#a-field-assignment-or-swap-after-the-path)
distinguishes a selected `type` from a declaration introducer.

The lookahead stops at the outer operator. The ordinary reader keeps
the assigned place and source, or the two operands of a
[swap](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#reference-assignment-and-swap).
After parse session release, 3,120 disposable comparisons with
an explicit separator agreed on the selection sites, statement kind,
operator and operands. They covered 240 reference assignments, 720 swaps
and 2,160 value transfers, including nested calls, quoted delimiters
and CRLF comments. All reached a later independent initializer error.

In 432 project reads, 144 references to the selected name or rename
succeeded and the other 288 failed as expected. Another 336 earlier
call controls kept their outcomes. Of 44 declaration controls, 32
reached only the later error, including `func test = isEmpty` and
the [bundled Maybe](../bundled/containers/maybe/__modu__.cod)
with and without `export`. Four method declarations through `using`
lacked extension authority. Eight inputs still stopped at `=` in
`type Row[X] = Cell[X]` or `data Row[X] = L { X } | R`, with or
without a separator before the declaration.

One bracket before `=` remains open on this pin. For example
`using "./Defs.cod" type slot[1] = v` and `slot[g(x)]` in the same
position stop in the declaration. A separator after `type` lets
each reach the later error. A single name in `[X]` can itself be a
declaration binder.

All seven frontend groups passed on `a003194f` with the verified
`f670317b` pair, including 220 direct project reads. All 288 outlines
were clean. All 288 project reads reached EOF, with findings on the
four known bundled copies.

### One bracket before reference assignment

At [03460131](https://github.com/e-wrks/cod/tree/0346013138a8cfc22a784cf4317c7fdeef2c5e39)
[Publication](grammar/heads/publication/Publication.cod) checks
the first item when exactly one bracket comes before the outer `=`.
An index like `slot[g(y -> arg)]` can follow an explicit selector.
The call and its label belong to the [index](../workloads/declarations/README.md#when-does-one-bracket-contain-an-index).

The first trial at `696f9632` missed `not flag`, `make Row()` and
other expression starts. The corrected test asks how a
[binder](grammar/binders/Binders.cod) can continue. For example,
`owner and` could name an owner, but `owner and c` cannot finish
that binder. A pair starting with a word and a bar leaves room for
the [mode choices](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#type-family-specializations-and-callable-kind)
in [Maybe](../bundled/containers/maybe/__modu__.cod). The prefix test
examines at most three tokens inside the bracket. The existing
delimiter walk still covers the complete bracket. The ordinary reader
keeps responsibility for the declaration or expression.

A disposable observer compared 1,224 pairs after session release.
A space or a semicolon after the selector gave the same selected
name, reference assignment, index, outer marker and source. The 51
forms included `(+)(a,b)` and `i + 1` with `(+)` selected, labelled
calls, ranges, `case s of`, `perform` and `behave`. Both verbs,
six contextual names and a comment with CRLF were covered. All
unseparated inputs also reached a later broken initializer.

The 3,120 [previous comparisons](#a-selector-before-an-assignment-or-swap)
and 336 call controls still matched. Across 64 declaration controls
the 48 previously supported inputs retained their outcomes, including
an owner named `and`, a default and a pack. The other 16 still
stopped at `=` after binders on a generic sum.

This prefix leaves `[i]`, `[i,j]` and `[T = Default]` with their
earlier declaration choices. A later axis in `[i,g(t)]` cannot yet
settle the boundary. On this pin `[case (s) of { _ -> x }]` also
stops with an explicit separator before the indexed statement.
That is a separate question at the [case subject](#groups-within-a-case-subject).

With the verified `f670317b` seed pair, `03460131` passed all
seven frontend groups including 220 direct project reads. All 288
outlines were clean. The 288 project reads reached EOF with findings
on the four known bundled copies.

### Parenthesized case subjects

At [50afb4e5](https://github.com/e-wrks/cod/tree/50afb4e518e30bdc617b38fa6f18f9735dd1d5c3)
the [reader](Parser.cod) can start a [case subject](#groups-within-a-case-subject)
with parentheses. At `03460131` even `slot[case (s) of { _ -> x }] = v`
with a separator after the selector stopped inside the index.

The word `case` can also name a callee. The [one-list and two-list
examples](https://github.com/e-wrks/cod/blob/9e7368136bca567dfa04097fd8f48c3afca79028/workloads/syntax/README.md#is-the-subject-grouped-or-called)
need the arm opener after the pair and its ordinary suffix. They
also need a list for each enclosing case at this expression level.
The suffix probe owns no lists at this level and leaves the opener
for its caller. Nested arguments have their own expression boundary.
The actual reader retains the group or the call and reads each
arm under CoD v0.11.0 [Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control).

A disposable observer compared 144 saved subjects with one list
and 144 with two. These included a projection, an index, a call,
a connective and a statement following `next() where [T]`.
All reached an independent bad initializer. Another 18 retained a
nested argument label and 21 kept `case` as the callee, including
both widths of trailing body. The earlier 224 [group controls](#groups-within-a-case-subject)
and 224 damaged counterparts retained their outcomes.

The balanced walk can repeat work. Starting with `x`, wrap it in
`case (…) of { _ -> x }` at depths 8, 16, 32 and 64. A counter in
a disposable translation recorded 268, 1,112, 4,528 and 18,272
iterations of `past_pair`. With `.x` after each pair, the last
count rose to 22,304 with 64 calls to `after_result`. The repeated
delimiter work in these shapes is quadratic. A single outer case
over 64 nested calls named `g` took 194 iterations. Changing only
the callee to `case` raised that to 6,370. Neither of the last two
needed a suffix probe.

Numeric, quoted, array and braced subject starts remain distinct
limits on this pin. A trailing comma in `case(s,)` belongs to an
ordinary call. Before `of {` it cannot supply a grouped subject
and can still lose a later finding.

With the verified `f670317b` pair, `50afb4e5` passed all seven
frontend groups including 220 direct reads. All 288 outlines were
clean. All project reads reached EOF with findings on the same four
bundled copies.

### Literal case subjects

At [e38f10bb](https://github.com/e-wrks/cod/tree/e38f10bb126c20839f6a0b37bfbd627ea1692a02)
the [reader](Parser.cod) follows a numeric or quoted token through
the same continuation as a symbol when looking for `of {`. On
`50afb4e5` even `case 1 of { _ -> x }` and `case "t" of { _ -> x }`
stopped early. The [client](https://github.com/e-wrks/cod/blob/9e7368136bca567dfa04097fd8f48c3afca79028/workloads/syntax/README.md#where-does-a-literal-subject-end)
checks the token boundary and the complete subject under CoD v0.11.0
[Delimiters and literals](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#delimiters-and-literals)
and [Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control).

The opener probe can pass an adjacent word after a numeral. Only
`primary` recognizes a [retired suffix](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/NumericLiterals.md#L28)
and supplies the replacement. A disposable observer checked 156
saved subjects across six positions with spaces or a comment and
CRLF. Another 84 reads covered all six retired suffixes and an
invalid escape. Each kept the damaged span and reached the later
bad initializer. The earlier 288 grouped and call readings,
18 nested labels and 21 uses of `case` as a callee still matched.

Reaching EOF alone missed a change in `func f()->T { return case 0 and case(s) of { _ -> y } }`.
On `50afb4e5` the return ended at byte 25 after the name `case`.
It now ends at byte 53 with one case expression whose subject
includes the call `case(s)`. A written semicolon after the first
`case` preserves the separate tail on both readers.

With the verified `f670317b` pair, `e38f10bb` passed all seven
frontend groups including 220 direct project reads. All 288
outlines were clean. All projects reached EOF with findings on the
same four bundled copies.

Leading signs, brackets and braces remain separate. In
`func f()->T { return case 1: of { _ -> y } }` the missing
annotation still stops the read at 1:37. Substituting `1unknown`
for `1:` stops at 1:28. Neither reaches a later initializer.

A call-only list in `case case(s,) and case(t) of { _ -> u } of { _ -> v }`
still loses the later error. The comma excludes a grouped `s`,
leaving the inner case with grouped `t`. Empty, multiple and
labelled arguments have the same problem.

### Competing case lists

At [2e5428a7](https://github.com/e-wrks/cod/tree/2e5428a7214fc7388edecca1251cbab30f6b4a9b)
the [reader](Parser.cod) checks which pairs can group a subject
before counting the [required lists](#parenthesized-case-subjects).
On `e38f10bb` there were enough lists in the [two-list
example](https://github.com/e-wrks/cod/blob/9e7368136bca567dfa04097fd8f48c3afca79028/workloads/syntax/README.md#which-pair-has-to-be-a-call),
but grouping `(s,)` lost the first call and a later error.

CoD v0.11.0 [Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#comma-separated-lists)
requires one expression in a group. At this depth an empty pair,
a comma, a [forwarded pack](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#formal-parameter-packs)
or an [argument arrow](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults)
excludes that reading. The existing delimiter walk now steps
over nested pairs as in [first named deliveries](#the-first-braced-return-item).
The actual call reader still consumes the arguments. Deep nesting
can still repeat delimiter work.

A disposable observer checked 648 retained results and the
independent later error. It varied pair order, one or two lists,
nine call forms, six placements and three layouts. Another 66
grouped subjects kept nested punctuation inside calls, indices,
braces and strings. The first delivery checks included 96 saved
items and 96 damaged variants. A callback header such as
`case (a,b) => { work() } of { _ -> y }` is a separate early stop.

On the verified `f670317b` seed, `2e5428a7` passed all seven
frontend groups and 220 direct reads. All 288 outlines were clean.
All 288 projects reached EOF, with 284 clean and the four known
bundled copies reporting findings.

### Signed case subjects

At [9d10d65a](https://github.com/e-wrks/cod/tree/9d10d65a6468faafa6d512afc8851a2a90e16461)
the [reader](Parser.cod) follows `+` or `-` through the operand
and its continuation. Both the prefix and the infix reading
require that extent. The existing probe can therefore check for
a spare arm list before the actual reader commits to either
[use of `case`](https://github.com/e-wrks/cod/blob/9e7368136bca567dfa04097fd8f48c3afca79028/workloads/syntax/README.md#is-the-minus-part-of-the-subject).
`!` has only a prefix reading. At `2e5428a7` even `case -1 of { _ -> x }`
lost the independent later error.

Under CoD v0.11.0 [Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#standard-operator-vocabulary)
and [Numeric inference and text literals](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#numeric-inference-and-text-literals),
[grouping](Grouping.cod) determines whether an adjacent minus
belongs to the numeral. In `-1u64` the retained integer starts
at `-`. The replacement still covers the unsigned spelling and
suggests `1:UInt64`.

A disposable observer checked 1,440 saved subjects, including
288 retired suffixes. Another 324 prefix chains kept both
operators and 36 uses without a visible binary family reported
that omission and the later initializer. The earlier 648 competing
calls, 66 nested groups and 240 literal checks still matched.

For nested `case -f(E) of { _ -> y }` at depths 8, 16, 32 and
64 a counter at `after_result` recorded 8, 16, 32 and 64 calls.
These counts omit the work inside each call and the search for
a saved end. They give no general time bound.

The working contextual choice for competing complete case heads
is separate from v0.11.0. In `case case -1 and case(s) of { _ -> u } of { _ -> v }`
with subtraction visible, `2e5428a7` kept `case -1` as subtraction
and used `(s)` as the inner subject. This reader takes the first
complete head where the readings differ. Its inner subject is
`-1 and case(s)`. Writing `(case -1)` forces subtraction.
Writing `(case(s))` or `case(s,)` forces the call. A sole complete
reading wins first. All 432 before and after comparisons with
both signs, three connectives and these four layouts matched.

With the verified `f670317b` pair, `9d10d65a` passed all seven
frontend groups including 220 direct reads. All 288 outlines were
clean. All 288 projects reached EOF with the same four bundled
copies reporting findings.

Brackets and braces still stop early at the start of a subject.
In `case case[i] of { _ -> x }` the single list leaves `case[i]`
as an index. With a second list the reader still misses the array
literal `[i]`.

### Bracketed case subjects

At [9189b5ca](https://github.com/e-wrks/cod/tree/9189b5cad083ae16a42d9264bcc632db74095b44) the
[reader](Parser.cod) can start a case subject with an array
literal. On `9d10d65a`, `case [i] of { _ -> x }` lost the later
error. The delimiter walk leaves the actual arguments to
`value_brackets`. The [one-list client](https://github.com/e-wrks/cod/blob/9e7368136bca567dfa04097fd8f48c3afca79028/workloads/syntax/README.md#is-the-bracket-group-a-subject)
keeps the name and its bracket contents available for the later
choice under CoD v0.11.0 [Type literals](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#type-literals).

The [working rule for choosing the subject](https://github.com/e-wrks/cod-lang/blob/58ff49409c8a6d534fc3bd62fd0116bc281a97c5/spec/Source.md#choosing-the-subject)
from [the contextual decision](https://github.com/e-wrks/cod-lang/issues/32#issuecomment-8208776400)
also applies to [signed subjects](#signed-case-subjects).
It is separate from the release. In
`case case[i] and case(s) of { _ -> u } of { _ -> v }` both
readings reach EOF. At `9d10d65a` the reader took `case[i]`
as the left operand and matched `(s)`. It now starts the inner
case at the first complete head and matches `[i] and case(s)`.
Grouping `case[i]` still gives the earlier reading. A comma in
`case(s,)` forces a call in either order.

A disposable reader compared 1,458 intact and 324 damaged
subjects after parsing. The double comma and missing transfer
source kept their own sites and a later initializer error.
Across 432 assignments, transfers and swaps, the saved
destinations or operands and markers were unchanged. Another
216 competing examples checked both explicit groups and the
unforced reading against `9d10d65a`, and 216 checked call-only
inputs in both orders.

On the verified `f670317b` seed, `9189b5ca` passed all seven
frontend groups including 220 direct reads. All 288 outlines
were clean and all projects reached EOF. The same four bundled
copies reported findings. A braced group or full scope still
needs enclosing parentheses to start the subject on this pin.

### More case subjects

At [c982b383](https://github.com/e-wrks/cod/tree/c982b383c4eb3383fdb8dff291293ea530de8bd2)
the [reader](Parser.cod) follows a braced operand or a leading
range to the arm list. A callback header needs its own `=>`.
The [examples](https://github.com/e-wrks/cod/blob/9e7368136bca567dfa04097fd8f48c3afca79028/workloads/syntax/README.md#which-word-opens-the-arm-list)
use CoD v0.11.0 [Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control),
[Range and slice values](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Iteration.md#range-and-slice-values)
and the [inline argument distinction](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/SymbolicDynamicScope.md#inline-here-arguments).
The [working choice of subject](#bracketed-case-subjects) applies
where both readings complete.

In `return case { k } and case(s) of { _ -> y }` the earlier
`9189b5ca` reader returned the name `case` and saved a second
statement. It now returns one match with `case(s)` in the
subject. A semicolon after the name still forces the split.
With `.. end` in place of `{ k }` the old reader used `case` as
the lower bound. The range now has an omitted start. Writing
`(case)` restores the lower bound. Both brace widths and both
range markers matched in 48 comparisons and 48 explicit controls.

In `case lo .. by of { _ -> y }` the stop is named `by`.
In `case lo .. hi /+ of { _ -> y }` the written marker requires
an operand. The gap stays at `of` and the independent later
initializer still fails.

Disposable observers checked 1,728 braced subjects, 54 scope,
receipt and supplied body controls and 36 following short heads
with and without guards. They also checked 1,056 ranges including
96 missing steps, and 900 callback headers with their parameter,
arrow, label and body sites. This leaves the [three-opening
choice](#a-group-starting-with-a-full-scope) separate.

At `c982b383` an omitted stop before a weak infix was still a gap. Both
`case .. and q of { _ -> y }` and `pass(lo .. and q)` stop early.
In `return case .. and case(s) of { _ -> y }` the reader instead
keeps `and` as a stop and splits off a second match. A name can
also be a legitimate stop, as in `return lo .. and; q`.
Across subjects, returns, arguments and initializers, `&&`,
`||`, `!=`, a visible rank-1100 `⊗`, `<-` and `=` all stopped
after an open range in 96 reads. Grouping just the range before
the operator preserved the later error in all 96.

Processor composition remains open here. In a return,
`p1 |> p2 |> p3` and `p3 <| p2 <| p1` stop at the first
operator, including a forward pipe after `g(t)` in a case arm.
Membership, `isa` and the paired pipeline endpoints need their
own grammar and grouping checks.

The verified `f670317b` seed built the seven frontend groups
at `c982b383`. All passed including 220 direct reads. All 288
outlines were clean and all projects reached EOF. The same four
bundled copies reported findings.

### Processor composition

At [6de6c758](https://github.com/e-wrks/cod/tree/6de6c7580813aa310917ab3d44e687862308381f)
the [continuation](Parser.cod) accepts exactly `|>` and `<|`
for processor composition. The [family reader](Families.cod)
still reserves those spellings. Each [receiving scope](Formation.cod)
supplies the two fixed rank-300 entries. The [ordinary grouping
rule](Grouping.cod) then determines direction and requires
parentheses at a conflict.

On `c982b383` the [forward and reverse examples](../workloads/syntax/README.md#which-way-does-a-processor-chain-group)
stopped at the first operator. CoD v0.11.0
[Standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#standard-operator-vocabulary)
distinguishes composition from [endpoint attachment](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ProducersAndTransformers.md#processor-composition-and-source-attachment).
Attaching a source and consumer at rank 200 remains open. Their
shared middle requires a separate grouping decision. Execution and
processor eligibility are outside these reads.

A disposable reader checked 210 grouped trees and 42 conflicting
pairs. Other operators at 299, 300 and 301 in both orders gave
336 saved trees and 96 conflicts. The 336 comparisons with
longer spellings included the bundled `monad` selection of `<|>`.
Removing the selection or declaration gave 336 visibility
findings. In 24 damaged operands the gap at the delimiter and
the later initializer both survived.

At `6de6c758`, `pass(lo .. |> p)` still stops at the pipe, while
`pass((lo ..) |> p)` reads. The mirror already needs attention.
With a visible rank-1401 `⊗`, `a ⊗ .. q` incorrectly gives the
omitted start to `⊗`. In `- .. q` it becomes the child of
negation. A missing endpoint belongs to the range alone.

With the verified `f670317b` seed, `6de6c758` passed all seven
frontend groups including 220 direct reads. All 288 outlines
were clean. All projects reached EOF and the same four bundled
copies reported findings.

### Omitted range operands

At [5cdc9198](https://github.com/e-wrks/cod/tree/5cdc91988534fac97cdc3760b4bc39b708ae726f)
the [reader](Parser.cod) leaves an omitted stop before a symbolic
infix with no prefix reading. A colon still needs a written operand.
Only [grouping](Grouping.cod) knows the receiving world's ranks.
Before popping an operator or installing its left operand, `push`
checks that a missing bound belongs to `..` or `..=` at the matching
edge. Checking just the byte position would let `⊗` consume the
absent start in `a⊗..q`. The [client](../workloads/syntax/README.md#which-operator-takes-the-omitted-bound)
exercises both edges. See CoD v0.11.0 [Range and slice values](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Iteration.md#range-and-slice-values)
and [User-defined infix fixity](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#user-defined-infix-fixity).

In 1,152 disposable reads at 1399, 1400, 1401 and without a
visible family, 576 returned the expected trees, 288 required
parentheses and 288 reported the unavailable spelling. All reached
the later bad initializer. Checks after the session ended covered
both markers, both neighbors, explicit groups and UTF-8 comments
with CRLF. Another 48 prefix cases, 144 cases with a blank range
or written step and 160 weaker infix cases kept the expected
roles. In 18 damaged continuations, a missing operand before
a comma, arrow or semicolon stayed distinct from an omitted stop.

At `5cdc9198`, `pass(lo .. and q)` and `case .. and q of { _ -> y }` still stop
early. There is a real stop name in `pass(lo .. and(k,))`.
The reader also stops at the colon in `lo .. :T`, losing the later
issue. The word choice has since been settled by reservation.

With the verified `f670317b` seed, `5cdc9198` passed all seven
frontend groups including 220 direct reads. All 288 outlines
were clean. All projects reached EOF, with findings on the
same four bundled copies.

### Connectives after an open range

`lo .. and q()` ends the range before the connective. A word cannot
take the stop as a name. The [retained tree](../workloads/syntax/README.md#where-does-a-connective-force-an-open-range)
for `x == lo .. and q()` places `q()` on the conditional path.
The same boundary lets `or` take an array or group operand.
`by` has no ordinary role. Use `stride(k)` as a stop or
`/+ stride(k)` as an explicit step.

### Explicit negation calls

`(not)(x)` and `(!)(x)` retain the explicit operator and the call.
The standalone name `not` is unavailable. `x is not other` preserves
both words of the operator. `k not in xs` puts the negation before
membership. Neither form can supply a missing operand from its operator.

### Returning an initialized destination

The [construction](https://github.com/e-wrks/cod-lang/blob/v0.12.1/spec/Source.md#recognizing-an-in-place-construction)
in `return init candi(n, raw)` is one operand. The `Initialization`
node stores the keyword in `placement`, destination in `child`,
parentheses in `label` and ordered actuals with their own labels.
Use the same node for a construction at the root of an expression
statement. A following field alone cannot supply the statement role.
Keep `effect init` on the installation path. Constructor selection,
readiness and access require checking.

### A group starting with a full scope

`retry_once() {{{ send() } } }` supplies a full callback containing
a group. `retry_once() { {{ send() }} }` supplies a group containing
an immediate full scope. A comment or newline can separate the first
two openings. No space is required between closes. The fixed outer
list in `return {{ k } -> x }` still encloses a grouped first item.

### An open list before the result

At [8f4be6b9](https://github.com/e-wrks/cod/tree/8f4be6b9c0efbeac6c75ee932fe2b690c9b81c0b)
the two-line example above reached byte 49. The failed project
reported the missing close at 16 and the initializer at 48. The
[retained tree](../workloads/projects/README.md#resume-an-open-list-at-the-result-arrow)
also distinguishes a wholly absent list, a written close and a
zero-width insertion after an opener. This boundary applies to
ordinary free routines. Damage before the opener or inside a type
can still prevent the reader from reaching the result.

The seven frontend groups passed on the verified seed `aa86d1ce`.
In a comparison against 73cdd6de, all 78 variants with a written
close kept their cursor, findings and last routine site. All 78
missing the close previously stopped and now reach the later
routine and EOF. They cover a trailing comma, an empty opened list,
trivia with multibyte text and CRLF, a function type, nested callbacks,
an owner named `throws` and a missing inner type.

### What still fails when building the reader

At `c0251270` with seed `aa86d1ce`, each row changed one file in a clean
tree. Each original translated. Each edit stopped before any C output.
Restoring the source restored the original C bytes. The
[two labelled calls](#build-the-reader-with-labelled-inputs) now build.
The [checked callback in the third row](#catch-a-checked-delivery) also builds.

| Author's edit | First refusal and the required check |
| --- | --- |
| In [SourceStorage.cod](https://github.com/e-wrks/cod/blob/c02512701aa83587d3c5965da9db9e0c430baec3/bundled/pcl/SourceStorage.cod#L37) write `source_position(low, offset -> offset, lines[low] -> line_start)`. Translate a fresh entry containing only `using "compiler" read_project`. | 37:72, also with just `using "compiler/Syntax.cod" Unit`. Labelling only the final in-position offset stops at 37:84. Labelling all three in order stops at 37:64. Preserve written evaluation order and supply the saved operands to the selected parameters. Check [line start 7 and offset 9](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/CorePilot.md#why-does-the-reader-need-this-call) give line 2, byte column 3 and that a damaged dependency is still reported. |
| In [Parameters.cod](https://github.com/e-wrks/cod/blob/c02512701aa83587d3c5965da9db9e0c430baec3/compiler/grammar/signatures/Parameters.cod#L53) write `parameter_list(r -> r, inputs -> inputs)`. Use the same `read_project` entry. | 53:36. An [in-position label](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults) needs no permutation. Check the retained inputs and closing delimiter. |
| Give [with_stderr](https://github.com/e-wrks/cod/blob/c02512701aa83587d3c5965da9db9e0c430baec3/bundled/os/file/StandardError.cod#L24) an inner `here deliver() -> void throws IOException` as well as the existing outer clause. Build [delivery](../workloads/delivery/__main__.cod). | 24:48. The [seed parameter reader](https://github.com/e-wrks/cod/blob/c02512701aa83587d3c5965da9db9e0c430baec3/Seed/Read.lean#L415-L431) stops after the result. Its [callback contract](https://github.com/e-wrks/cod/blob/c02512701aa83587d3c5965da9db9e0c430baec3/Seed/Code.lean#L304-L307) lacks the departure. Check propagation through both brace forms, successful flush and [failed delivery](../workloads/delivery/README.md#failure-controls). |

In a disposable routine, the mixed call already reads cleanly as input. The seed must translate
a changed dependency to rebuild the reader with it. Conversely, adding
a field to retain a checked callback in the syntax tree does not itself
require the parser implementation to invoke such a callback.

In a disposable change to the production syntax and grammar alone,
the same seed built a reader that consumed both clauses in `retry_once`.
For `proc with_stderr(here deliver() -> void throws IOException) -> void throws IOException { deliver() }`,
deleting just the inner `IOException` and adding LF and `val n <- ;`
gave findings at 47 and 99 and reached EOF at 100. This experiment
checks recovery. The delivery edit also exercises the callback at run time.

Track the [five public library checks](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/Bootstrap.md#open-caller-checks)
against actual uses. An unused library operation can need grammar
coverage without occurring in the parser build.

#### Local annotations and callable holders

The [project input](#local-applications-and-construction-heads)
experiment changes when Lean must translate the same source.
At `0516e34d` build [bytes](../workloads/bytes/__main__.cod) with
verified seed `f31393c1`. Insert each line separately before the
loop in [byte_run_end](../bundled/pcl/ByteInput.cod), calling
`test` instead of `following` when a test binding is present.

| Inserted line | Seed stop at line 115 |
| --- | --- |
| `val counter:UInt64 <- 0:UInt64` | Column 16 on the colon |
| `val test:func(UInt8)->bool <- following` | Column 13 on the colon |
| `const val test:func(UInt8)->bool <- following` | Column 19 on the colon |
| `val test <- following` | Column 17 expecting a scalar |
| `func test = following` | Column 10 on the holder name |

The first three reach the local annotation limit, including a
scalar control. The last two probe use of the selected callable
and a lexical function holder. All five stopped with zero C.
The original and restored input produced identical 534,535-byte
translations. These edits probe the seed. The shipped byte loop
already invokes its parameter directly.

### Keep a doclet through one list item

At `d931faf5` [positions](Parser.cod) called `payload_position` once for
each [positional field](#positional-sum-payloads). In a disposable copy,
put the procedure's three operations directly inside the full body
supplied to `comma_list`, replacing the call with

```cod
ptr doc:const ByteSpan in N = leading_doclet(r.source, r.run, r.token) where [N -> N]
const ref target = named_type(r, PayloadType:TypeSite) where [N -> N]
const ref entry = make PositionalField in N { doclet = doc; target = target; next = null }
```

The verified `7affb7fa` seed stopped at `ptr` at 3919:9 with zero C,
including with `null in N` as the initializer. The [reader](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/Seed/Read.lean)
filters the commands admitted in an explicit full scope. This refusal
precedes selection of the initializer. Restoring the call produced
3,222,607 bytes of C for the same project observer. The local pointer
slot belongs to one invocation. Only its selected span in the syntax
owner can survive in the field.

At [f670317b](https://github.com/e-wrks/cod/tree/f670317b49cc11a355e77c4976b4b3919cbcc15d)
the [seed](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#keep-a-pointer-local-to-one-callback)
accepts that body directly. The previous seed stopped at 4046:9 on
this source. Each invocation of the supplier gets a new slot.
The [outline client](../workloads/declarations/README.md#which-payload-has-a-name)
reads the selected doclets after both the callback and parse run end.

Two clean builds agreed at SHA-256 prefix `8cde75c0`. All seven
frontend groups passed, including 220 direct project reads.
All 288 outlines read cleanly and all 288 project reads reached EOF.
284 project reads were clean. The same four bundled copies failed.

### Catch a checked delivery

At [ef06e4a4](https://github.com/e-wrks/cod/tree/ef06e4a4d0a47f10a81d3345807d195c70842ba2)
the Lean seed builds and runs [delivery](../workloads/delivery/README.md#which-invocation-retries)
both as published and with just the inner `throws IOException` added to
`with_stderr` in a disposable tree. Seed `be5ab45d` stopped at 24:48
on that edit. The published callback still takes an unchecked input.
A group can escape to its supplier there. A full body that must
propagate an I/O failure to that unchecked input is refused before C.

With a checked input the [receiver](../workloads/delivery/Retry.cod)
can catch and retry a full invocation. A grouped failure passes through
that receiver to the supplier. On persistent refusal the full case
prints 2 then 74 and the group prints only 74. See the
[selection and cleanup boundary](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#catch-a-checked-callback-at-its-destination).
The [three-opening choice](#a-group-starting-with-a-full-scope) remains open.

The new entry and its helper bring the source survey to 288 files.
All 288 outlines read cleanly. All 288 project reads reached EOF,
284 cleanly. The same four bundled files still fail as project copies.
The frontend run separately checked all 220 direct project inputs.

### Build the reader with labelled inputs

At [44906ef0](https://github.com/e-wrks/cod/tree/44906ef08537065b164d76e5ee9092e4b38e2274)
the Lean 4.37.1 seed `be5ab45d` translated both edits above, separately
and together. The [binder](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#bind-written-operands-to-a-selected-signature)
keeps the written evaluation order. The checked-in calls remain positional
for the earlier [bootstrap comparisons](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/CorePilot.md#why-does-the-reader-need-this-call).

In fresh reader builds vary the call on line 37 of
[SourceStorage](../bundled/pcl/SourceStorage.cod) from the mixed order
to fully reversed, a three-cycle, an in-position first or last label
and all labels in order. A final comma on the mixed call preserves the
answers. In [Parameters](grammar/signatures/Parameters.cod) edit only
`method_inputs` on line 53. Compare both written orders and leave the
second `parameter_list` call in `here_signature` intact.

With both edits the linked `read_project` client reported the comma
at byte 9 on a line starting at 7 as 2:3 under LF and CRLF. A constructor
arm `(x:UInt64, y:UInt64)` retained the input extent and both names
after parsing. For LF the extent was [82,102) and the names started at
83 and 93. Deleting just the first `UInt64` gave [82,96), names at 83
and 87 and an error at 2:46. CRLF shifted each absolute site by one.
Another damaged file reached both 2:10 and 3:29 and retained the later
routine. The unedited, mixed and three-cycle builds agreed at `-O0`
and `-O2`. Restoring the inputs restored all 3,172,650 generated C bytes.

For the [projects workload](../workloads/projects/prepare.sh) prepare
the original runtime fixtures first. Rebuild the host with the mixed
call and the two in-position labels. It printed 10 and exited zero.
Preparing `Interrupted.cod` from the edited supplier instead misses the
positional call used to create that damage. The independent survey
used the committed inputs. All 286 outlines were clean. All 286
project reads reached EOF, with 282 clean and the same four bundled
files failing as project copies.

### Pass the selected span by value

The [unit selection](#selecting-a-measurement-unit) needs the first
selected span. With `here bundle(site:ByteSpan) -> void` in
[receive_names](Formation.cod), seed `2248594a` refused the pair of
byte offsets at the formal. At [f4fea344](https://github.com/e-wrks/cod/tree/f4fea344791f309b0221a4a2efb8f51a77b20149)
the [callback](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#pass-a-span-to-a-callback-by-value)
receives the same snapshot as an ordinary value input. Two clean
Lean 4.37.1 builds agreed at `f31393c1`. All seven frontend groups
passed, including the [unit requests](../workloads/projects/README.md#select-units-once-in-each-world)
and 218 direct project reads. All 286 survey entries reached EOF,
with 286 clean outlines and 282 clean projects. The four failures
were the same bundled project copies.

### Keep the outline run in its full scope

One further implementation edit on 73cdd6de isolates a different
seed limit. In [the source observer](https://github.com/e-wrks/cod/blob/73cdd6de72ec406f7d911125bb52a1f3348f37be/workloads/sources/Read.cod#L56-L70)
select `Outline` and `read_outline` from `compiler/Parser.cod`. In
`outline` initialize `val size <- 0:ByteLength` before the case,
return `size` after it and use this present-source arm. The semicolon
keeps the full scope separate from the preceding call.

```cod
ref source:const SourceBytes in here -> {
    const ref lines = source_lines(source) where [here -> B];
    {{
        own region run:ParseRun <- fresh_run(64)
        const ref result = read_outline(source, lines, run.session, run.issue)
        const ref reports = run.session.finish_diagnostics(run.issue)
        assert reports.size == 0 && run.session.state.offset == source.size
        check_outline(result, expected)
    }}
    size <- source.byte_length
}
```

Both production reads reached byte 5,932 with no finding. Translating
`workloads/sources/__main__.cod` stopped at `own`, 65:17, with zero C
at the [seed's scope restriction](https://github.com/e-wrks/cod/blob/73cdd6de72ec406f7d911125bb52a1f3348f37be/Seed/Read.lean#L940-L941).
Moving only the run before the case gave 478 and 31630. That control
acquires the run even before learning whether the source is present.

At [53af51d7](https://github.com/e-wrks/cod/tree/53af51d7cca1a87a8cebeb227beedd82e384fe5b)
[the caller](https://github.com/e-wrks/cod/blob/53af51d7cca1a87a8cebeb227beedd82e384fe5b/workloads/sources/Read.cod#L57-L86) keeps the outline
in the source owner and checks it **after** the
[run has been released](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#release-the-run-in-its-declaring-full-scope).
The old seed stopped at 66:17. The updated seed ran 478 and 31750.
Repeating the [survey](#baseline-before-the-checked-callback) gave
286 clean outlines and 286 project reads through EOF. The same four
bundled files had project findings. All 62 compiler and 156 workload
entries read cleanly.

On that seed, replacing the size checks with `outline.source is source`
or `outline.lines is lines` stopped at 75:36 with zero C. At
[dd758f6b](https://github.com/e-wrks/cod/tree/dd758f6b977575d243fa411050eecffd686d02c1)
the [two comparisons](../workloads/sources/Read.cod#L75-L77)
verify the original arrays after cleanup. Giving `read_outline` a
fresh copy of the bytes or a separately built line index passed the
size, start and declaration checks but failed the corresponding
[identity check](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#compare-the-arrays-kept-by-an-outline).
Repair restored 478 and 31750. The [static image and lexical slot checks](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#distinguish-two-images-and-recognize-one-borrowed-slot)
separate target identity from a coincident offset or temporary access controller.
See CoD v0.11.0
[Reference identity](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#reference-identity).

## What a successful read means

Select the [project interface](__modu__.cod) by name.

```cod
using "compiler" { SyntaxTree, new_tree, Document, Revision, Unit, read_project, parsed_cleanly }
```

The empty default group makes each dependency explicit. The entry
publishes the original declarations from Project, Revision, Discovery and Syntax.
The [outside reader](../workloads/projects/Read.cod) uses the subset it
needs. Internal modules continue to select their own dependencies
directly. See [CoD v0.8.6 Modules § Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#public-selectors).

[read_project](Project.cod) reads a normalized entry under caller-supplied project and bundled roots. The entry and its dependencies use the same [lexer](Lexer.cod), [grammar](Parser.cod) and [located syntax](Syntax.cod). A successful read reached the end of the entry without errors and obtained the required publications for the supported selections. The [two-root reader](../workloads/projects/README.md) checks each committed path for competing providers and reserves individual builtin files. Complete inventories, boundaries between ordinary packages within one root and whole-package replacement remain open. [CoD v0.11.0 Modules § Package replacement](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#package-replacement) requires rejecting competing eligible providers. Ordinary names, calls, types, lifetimes and effects still need checking. Reading a program does not establish that it compiles or runs.

Both planned commands need this result. The [billing client](../workloads/projects/README.md#read-a-command-entry-as-source) reads the entry with rates of 42 and 43. The [Rules entry](../workloads/rules/__main__.cod) exercises an ordinary call, five initializers and five procedure symbol invocations. These are source observations. The repository has no production `cod` or `cfe` entry wired to this operation yet. [Checking](../design/Checking.md), [diagnostic delivery](../design/Diagnostics.md#delivery), [immediate execution and saved executables](../design/Building.md#one-compiler-two-entries) are separate milestones. In particular, a failed read must stop either command before launch or publication.

The [project outcome examples](../workloads/projects/README.md#distinguish-read-failures)
separate permission to proceed to checking, a failed read and a checked
I/O exception. Diagnostic delivery to a command's caller remains
[separate](../design/Diagnostics.md#delivery).

## Who owns the result

* The grammar is compiled CoD routines using [pcl](../bundled/pcl/__modu__.cod). There is no runtime grammar graph to build between reads. Each file has its own selection and operator tables. Reusing the grammar never reuses another file's bindings.
* The [file reader](Files.cod) acquires bytes via [os/file](../bundled/os/file/Input.cod). [SourcePosition](SourcePosition.cod) indexes the original bytes, including CRLF. Offsets are zero-based and ranges exclude their upper bound. [read_revision](Revision.cod) copies borrowed arrays for independent retention. The lower-level reader can borrow input separately from syntax storage.
* Each [revision](Revision.cod) keeps the bytes, line starts, unit, error count, retained `cursor:ByteOffset` and completion flag in the caller's result owner. Give each request a fresh document. The caller can retain or release the entry independently of the parse session. A recovered revision can be complete and have errors. A terminal rejection can leave a partial unit with earlier closed items. Neither is a clean read.
* [Revision](Revision.cod) calls [Discovery](Discovery.cod) as each file request commits during collection. Each module forms its own bindings in a separate region. The acquisition set keeps copied publication facts, including defining keys and selected contracts, and the file routes observed during collection. Failed sources contribute no usable bindings. A diamond reuses a completed record. The set retires before return. The [project document](Project.cod) retains one full revision per reached file. Follow a [file request](../workloads/projects/README.md#follow-a-file-request-after-the-read) to its provider’s `revision` to inspect its own grouped expressions, private declarations and any denials. A saved revision gives no permission to select a declaration or resume collection. [read_outline](Parser.cod) serves a separate request and supplies no publications.
* [Project](Project.cod) visits each file's ordered bundle while its parse run is live. It appends reports to the caller's builder in dependency completion order. The builder has its own lifetime. The retained entry error count covers that entry alone. The read owns each [selected diagnostic](../workloads/projects/README.md#replay-a-completed-read) with its client text and optional declaration note. The completed document can render these and the declaration conflicts again. Tool presentation and delivery through a command logger remain open.
* A command can start at `__main__.cod`. Discovery refuses that final path component in a dependency before opening either candidate. See CoD v0.8.8 [Project roots and entry files](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#project-roots-and-entry-files).
* An absent entry produces a missing-entry message, false and no revision. A logical path with two candidates fails locally before either competing body is needed. A confirmed hit that disappears supplies no target. An installed sibling requested through `./` stays in its package. [Leading parent segments](../workloads/projects/README.md) after `./` can reach the package root. Bare `../`, ascent above the root and embedded dot segments are refused. A relative request in the distribution cannot cross the builtin boundary. A checked I/O error propagates, including probe or finish failure. A caller must not treat a partially filled output or earlier messages as success. See [acquisition and cleanup](../workloads/files/README.md#delivery-and-cleanup).

## Trace a byte position

[CoD v0.8.8](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Bytes.md)
distinguishes a `ByteOffset` within a revision from a `ByteLength`.
[SourcePosition](SourcePosition.cod) converts at the raw array boundary.
The [file path](Files.cod) lends the same named array through the
`FileBytes` and `SourceBytes` synonyms. The line index uses ordinary
line numbers to find branded starts. The [lexer](Lexer.cod) keeps both
endpoints and computes `token.byte_length` when a finding needs a width.
[Parser](Parser.cod) uses [TokenReader](TokenReader.cod) to allocate
a fresh scratch lexeme in the requested owner at each lookahead site. A recovered node can have zero length
while its unexpected token occupies several bytes.

[Reader.cod](grammar/reader/Reader.cod) also defines `reject_span`.
A rule that already read beyond a bad callback binding can still reject
its written extent. The operation reports an expected label at the
saved start with the full byte width and leaves the cursor where the
rule stopped. [TokenReader.fail_at](TokenReader.cod) reports a custom
failure at a single position.

[TokenReader](TokenReader.cod) checks ordinary names at their written
site, including type names. A binder cannot turn `ref` into a type or
a view contract. The former delayed signature walk is gone. Formation
still determines the meaning of an admitted name in its world.

For example, [Spelling.matches](Spelling.cod) uses a displacement from
two separate origins. Passing the span's first offset as a length fails.
Supplying the wrong offset as an origin still type checks. Exercise a
nonzero start with different bytes at zero to distinguish them.
The [syntax observers](../workloads/syntax/Written.cod) keep the conversion
to a String's native word index at the point of byte access.

## Change a list rule

[Parser.cod](Parser.cod) uses [Reader.commas](grammar/reader/Reader.cod)
for a whole-token close or a caller-supplied observation. Four brace
lists still pass a closing Rune to
`comma_list`. Both refresh the lexeme once after each comma
consumed by [pcl](../bundled/pcl/README.md#read-a-separated-list). The
production owns both delimiters, its draft and any missing node.

* [`Reader.round`](../workloads/projects/README.md#keep-a-lists-close-before-trivia) allows an empty list and returns the span from `(` through
  `)`, excluding following trivia. It reads callback parameters,
  positional exception arguments and positional or labeled
  constructor inputs. The [signatures entry](grammar/signatures/__modu__.cod)
  assembles the list draft and four readers from [Parameters.cod](grammar/signatures/Parameters.cod).
  Ordinary named routines read `parameter` and any
  [definition-context](../workloads/projects/README.md#group-a-default-in-the-declaring-world)
  or [caller-context](../workloads/projects/README.md#locate-a-return-in-a-caller-default)
  default in one element callback. `default_target` admits a bare type or
  [a readonly name with a written owner](../workloads/projects/README.md#keep-the-owner-on-a-readonly-default).
  An application and a function can both end at that owner, so check
  their own sites before accepting a default. [An empty default](../workloads/projects/README.md#keep-an-empty-default-in-the-signature)
  leaves a `MissingDefault` at the closing brace or a caller's return
  separator. A written operator takes `MissingOperand` there.
  Knowhow operations and nested `here` inputs use `parameter_list`
  without defaults. Constructor arms, installed methods and callable
  cap members use `method_inputs` to check that same list at the close.
  A grouped constructor passes its current reader from `of` through
  the outer `}`. The body keeps its own close. In a type-oriented exit, `exit_inputs` waits for a written input
  before choosing positional or named style. A gap at a comma belongs
  to either list. A [`here` formal](../workloads/projects/README.md#read-the-supplier-contract)
  can retain an empty name at `(` and an empty result at a comma or close
  after a written arrow. For a required reference result it records
  the plain target in the result span and keeps the mode, optional
  `const`, `in` and owner on a separate edge. A missing target leaves
  an empty span at `in`, a missing owner at the enclosing delimiter.
  Accessors and handle acquisition
  require exactly `()` and use `empty_parentheses`.
* The [product field outline](../workloads/declarations/README.md#discover-requests-before-dependency-lookup)
  preserves `const` before the field independently of `const` before
  its named type. Both plain and `val` positions admit the latter.
  The type span excludes the qualifier. A reference or pointer still
  uses the target probe that accounts for a following owner.
  See CoD v0.8.9 [stored fields](https://github.com/e-wrks/cod-lang/blob/v0.8.9/spec/Storage.md#stored-fields).
* [Stored region fields](../workloads/projects/README.md#retain-a-borrowed-region-field)
  retain the `region` marker, any fixed slot, the required target
  `const` and optional container. `Member.readonly` now holds the
  qualifier span for all field modes. A missing target qualifier leaves
  the schema for the field reader. Of the [two v0.9.0 cases](https://github.com/e-wrks/cod-lang/issues/198#issuecomment-8147786977),
  both the field and the local `region child:const Module = pkg <- source`
  now read. A `RegionBinding` keeps the keyword and binding marker in
  `RegionBorrow`, the local name and optional target in `Statement` and
  the transfer in its value. A field assignment and an explicit field
  initializer after `=` also admit the exact `<-` in their source. The
  module world groups it at rank 100, rightward. At a semicolon or
  group close the missing initializer after `=` and missing operand
  after `<-` are distinct. At bare module EOF both still stop at
  the terminal expression error. Checking the destination mode remains open. See
  CoD v0.10.0 [Source, Borrowed nested regions](https://github.com/e-wrks/cod-lang/blob/v0.10.0/spec/Source.md#borrowed-nested-regions).
* [Transfer declarations](https://github.com/e-wrks/cod-lang/blob/v0.10.0/spec/Source.md#transfer-declarations)
  have their own ordered list on `Unit`. Each policy keeps the keyword,
  product, opening and closing brace sites and the written field names.
  `Reader.through_close` admits a trailing comma and leaves an enclosing
  item at its own token after a field or comma. Missing fields and an
  inserted close have empty spans. Only `FieldName` supplies a name.
  A rejected path such as `next.tree` keeps its whole spelling when
  followed by a comma or closing brace. An incomplete path, a missing
  boundary or a semicolon in place of a comma still stops the read.
  Linking a policy to a local product, checking
  field eligibility and conflicts and carrying it with a selected type
  remain open. See [the assembly](../workloads/projects/README.md#retain-a-borrowed-region-field).
* Inside a [receiving list](../workloads/projects/README.md#keep-each-result-list-in-source-order),
  `receipt` carries the positional or labeled style from the first
  written receiver. A missing item at a comma has an empty extent and
  name. It leaves the style unchanged. The written `_` is positional.
  A `val` receiver can retain one plain type name. A [fresh reference](../workloads/projects/README.md#read-the-installed-subpath-arms)
  records `ref` as its mode and any leading `const` separately.
  Labeled reference declarations take `=` and value declarations take
  `<-`. An existing name has no mode and requires either marker.
  In a standalone list, a [function holder](../workloads/projects/README.md#receive-a-function-value)
  keeps its written `func` mode and requires `=`. The [type of a result field](#the-type-of-each-result-field)
  is read separately from the mode of a receiving declaration.
  A fresh [nullable pointer](../workloads/projects/README.md#receive-a-nullable-root)
  uses the same standalone boundary and required `=`, with `ptr` on its
  own mode span. Typed pointer receivers and `const ptr` receivers
  remain outside this subset.
  A written `val` mode can retain an empty local name at a colon.
  The colon can also have an empty
  [receiver type](../workloads/projects/README.md#keep-each-result-list-in-source-order)
  at `<-`, a comma or the closing brace. Without the colon the type
  edge is absent.
  A receiver with a marker stays labeled when the source label is absent.
  [Mixed lists](../workloads/projects/README.md#keep-each-result-list-in-source-order)
  fail at each complete item that disagrees with the first written style.
  The reader retains the items and continues past the close.
  This recovery begins only after the reader has chosen a receiving list.
  In particular, a leading comma alone cannot distinguish a receipt from
  a full scope at the start of a block.
  A [temporary reception](../workloads/projects/README.md#recognize-a-temporary-reception)
  requires two opening braces, a flat candidate, both closing braces
  and the exact `:=` before the reader commits. Its optional outer span
  keeps that distinction for the checker.
* Calls and ordinary parenthesized constructions share `supplied` for the
  optional label. Both `supplied` and a call’s [default request](../workloads/syntax/README.md#visit-the-operands-around-a-default-request)
  keep the written arrow and use `argument_label` for the name or
  [an empty label at a comma or close](../workloads/projects/README.md#keep-the-supplied-value-and-arrow).
  Where the list admits an inserted close, the same boundary can
  locate an empty label. A default request then ends at its arrow.
  The missing label and missing close each have their own finding.
  Named returns and region options use `delivery_arrow` and require the
  label. Only the [named return](../workloads/projects/README.md#keep-each-result-list-in-source-order)
  can retain an empty label at a comma or closing brace. An initial
  arrow there has a missing value. A wholly absent item at a comma
  has neither marker nor label. Named return values and case guards
  share `BeforeArrow`. A complete positional clause stays on its call
  before the guard or delivery arrow. A prefix or infix missing its operand there
  leaves the exact `->` for the enclosing rule. A guard also supplies
  the surrounding arm boundary when that arrow is gone.
  For call gaps, edit `call_argument`. It tries `forward_name` before reading an expression.
  `SuppliedItem`, `BracketArgument` and `ConstructorArgument` preserve
  the delivery arrow after an incomplete operand.
  Only calls defer the finding. An ordinary constructor reports it before
  reading the label. At a comma, `constructor_value` reports a whole
  [missing argument](../workloads/projects/README.md#keep-the-missing-argument-in-its-slot).
  Construction appends the gap without a label or a change of list role.
  The first written input on `make region`, an option and a
  positional exception input keep the stricter `CallItem` boundary.
  An initial `->` in `make` remains unsupported.
  In a call, if reading the label fails before the item joins the list,
  `incomplete_argument` reports the gap on departure.
  The enclosing `postfix` stages gaps until the suffix distinguishes a call, a header
  and a condition. A missing close in `f(x,,y;` leaves an expression gap
  and a missing delimiter. At the current `}`, or `]` in a bracket element, `value_list`
  can insert a missing `)` even [just after the opener](../workloads/projects/README.md#locate-the-final-deferred-call).
  Calls pass pcl's `AllowEmpty` through `Reader.through_close` to
  `separated`. At an enclosing delimiter this leaves the list empty.
  A leading comma still starts an argument gap. Value brackets and
  the other users of `through_close` retain `RequireFirst`.
  Calls inside that element pass `BracketArgument` down through ordinary
  arguments so each nested call can leave the same `]` for the bracket
  list. A fresh callback body starts with its own boundaries.
  At a statement semicolon `list_boundary` permits insertion for both
  calls and value brackets. It uses the current statement or payload
  position, including nonfinal statements and caller defaults.
  Both kinds of direct case arm leave a semicolon or close to
  `read_arm` after a missing operand. Only a result arm admits a
  missing result. An expression branch of `if` and a single expression
  default use the closing brace alone. Direct arms and defaults each
  admit a positional clause on their call. Ordinary call arguments
  and value brackets carry the enclosing expression's `host` through
  [nested lists](../workloads/projects/README.md#keep-a-transfer-after-a-missing-source).
  `list_boundary` uses it at a semicolon or a quoted block close.
  The immediate edge still determines the nearer closer. After a prefix or infix the operand reader uses
  the same boundary as its ordinary call or value bracket list. Both
  the missing operand and missing delimiter can then end at that byte.
  The statement forms `init a(...)` and `effect init @a(...)` can
  insert a close at their statement end, including after the opener
  or a comma. A nested call keeps that enclosing position too.
  `make` and `throw` constructors still require their own written
  close. A group, guard or callee default starts a new expression.
  At EOF the same missing close stops the read.
  With `f(x,,y) => {}` the same comma gets just
  the callback binding diagnostic. A nested callback reads its block
  before control returns to the enclosing list.
  Inside a [callback header](../workloads/projects/README.md#locate-the-bindings-in-callback-headers)
  a comma in place of a binding leaves an empty name there. The header
  still requires `=>` and a body. A non-name expression remains terminal.
* [`Reader.squares`](../workloads/projects/README.md#keep-a-lists-close-before-trivia)
  reads the opening bracket and returns the span through the written
  `]` or up to the insertion site.
  The binder, type argument and call clause readers each borrow the
  current token at `[`. The shared rule requires a first item, even at
  an immediate close. The element rule decides how to handle a gap.
  The [binder reader](grammar/binders/Binders.cod) receives the site
  from the declaration. It uses that same reader for [knowhow names](grammar/binders/knowhow/Names.cod)
  and [applied bounds](grammar/types/Applications.cod). A pack in an
  abstract type or array head fails on its written span through `...`,
  even when the current token is a later close. In a [routine declaration clause](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#generic-clause-introducers) a
  [missing binder](../workloads/projects/README.md#keep-routine-binders-after-empty-entries)
  at a comma or the immediate close of an empty clause keeps its
  position without using a slot. The clause still fails. This covers
  `RoutineClause` and `ModeRoutineClause`, including owned callables,
  receivers and free bracket families. A written `const owner` or a closed
  routine mode group can retain a missing name at a comma or close. The
  prefix ends before any following trivia. In [free symbol clauses](../workloads/projects/README.md#keep-owner-gaps-on-a-free-symbol)
  both `owner` and `const owner` require a name. A comma in place of
  the whole binder keeps a separate gap. The counted owner lists
  on cap members and implementation patterns still stop at these
  gaps. [Lexical record heads](../workloads/projects/README.md#distinguish-view-types-and-owners)
  accept plain type parameters and owner roles. A bare `owner` can
  therefore name a type parameter. A [missing entry at a comma](../workloads/projects/README.md#keep-a-gap-in-a-view-head)
  retains its position without a role. An [unnamed `const owner`](../workloads/projects/types/UnnamedOwner.cod)
  keeps its role and an empty name at the comma or close. An empty
  list still stops at `]`.
  In `type_arguments`, `name_argument`
  retains a missing argument in `T[]` and between the commas of
  `T[K,,V,]`. The final comma adds no item.
  At a [formal parameter](../workloads/projects/types/FormalCloses.cod)
  `InParentheses` keeps the nested application rules and leaves a
  current `)` for the parameter list. Each missing `]` ends its own
  list at that byte. In `Box[)` the required first argument is also
  missing. In `Box[T,)` only the close is missing. The same rule
  applies to a handler input or [annotation inside parentheses](../workloads/projects/README.md#annotate-a-failed-batch).
  Other application sites and binder lists still require the written
  close. A committed call clause can insert its close at a statement
  end or before an enclosing right parenthesis.
* For value brackets, `value_brackets` supplies `bracket_argument` and
  the outside observation to the same `value_list`. That rule takes
  the current opener and returns the closing site from
  `Reader.through_close`, also used by `squares`. That method uses
  `Reader.commas` and gives the written close priority over insertion.
  A value list allows a zero-item suffix. In `String[]` the grouped expression
  retains the head as its child and ends after `]` with no argument.
  At a leading or repeated comma the element reader registers an
  expression finding and supplies a zero-width `MissingArgument`.
  The list consumes the comma. A trailing comma adds no slot. Only head
  resolution can distinguish typed arrays, applications and indexed
  reads. See CoD v0.8.8 [Type literals](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#type-literals).
  In operand position `primary` reads a bare array such as `["Jo", "Lin"]`
  as `ArrayLiteral`. It starts at `[` and has no child. The same
  `value_brackets` reader keeps all its elements. A bare `[]` is
  syntactically present. Checking independent element-type evidence
  remains open. A following suffix keeps the whole literal as its head.
  A newline between a name and `[` still permits an indexed read.
  An index and a static element both need the operand in `a[i + ]`. That
  finding belongs to the bracket even inside a rejected callback header.
  After an element or separator, a current `}` leaves room for a
  missing `]`. So does `)` in a parenthesized expression, an argument
  in a round list or the test of `if`, `while` or `for`. The value bracket
  ends at the start of that delimiter and registers the missing token
  there. The enclosing rule keeps its delimiter. `ControlTest` also
  lets `operand_boundary` leave that `)` after a prefix or infix.
  A wholly absent test still fails. An omitted upper bound in
  `x ..` or `x ..=` constructs a slice under CoD v0.8.8
  [Range and slice values](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Iteration.md#range-and-slice-values).
  The reader now retains the [omitted stop](#open-and-stepped-selectors).
  At a complete positional list, `single_value` also recognizes
  [the control test](../workloads/projects/README.md#keep-each-clause-on-its-call)
  as a single expression. The transfer decisions remain those of `Free`.
  `BracketInRound` carries it through nested bracket elements. A call
  in such an element can still leave a nearer `]` for its own caller.
  A written `]` still ends the list at its own past. Since
  [#812](https://github.com/e-wrks/cod/pull/812) the list can also be
  empty at a confirmed enclosing delimiter. In `return m[}` the missing
  bracket leaves the brace to the block. In `m[x + }` the written
  operator also needs an operand. An annotation can leave a missing
  bracket before an enclosing `)`. In `return x:Box[Item}` the missing
  close still stops collection.
  At a statement boundary `g() where []` supplies no actual for a
  [call clause](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaration-and-call-clauses).
  For an independent indexed transfer use `g(); table[] <- h`.
  `where` cannot name the destination.
* `fields` chooses `RequireFirst` for an enum and `AllowEmpty` for a product.
  Only the required path delivers an immediate close to the item, where
  the reader reports “enum member”. The same decision preserves the
  specific diagnostics for result fields, return items and selected
  members.
* In a [structural result](../workloads/projects/README.md#keep-each-result-list-in-source-order)
  after `->` or `yields`, `result_field` retains a missing field at a
  comma. With a written colon, the label and type have distinct sites
  even when both are missing. An empty result list still stops at `}`.
* A [missing field or enum member](../workloads/projects/README.md#read-the-ascii-member-table)
  has an empty name at the unexpected comma. After a doclet the
  insertion site can also be the close. The list reader still consumes
  the delimiter. A written `:` on an ordinary field or `=` on an enum
  member keeps the type or code on a `Plain` member with a missing name.
  A wholly absent item remains `MissingMember`. Formation skips both
  empty spellings when collecting enum names. An empty enum remains
  terminal and one trailing comma after a
  member adds no entry under CoD v0.8.8 [Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists).

[Action.cod](grammar/signatures/actions/Action.cod) defines
`action_contract` and its private input reader. Parser selects the
contract through [actions](grammar/signatures/actions/__modu__.cod)
at a field or operation result. Parameters uses that entry for an action
formal. All three files select the same `ClauseSite` from types. The local probe for a bracket after `action` leaves a bare
name available as an input. Nested input and output signatures receive
their respective sites and share the current reader.

The [action input list](../design/GrammarRules.md#an-action-signature)
uses `Reader.commas` with the whole token `->` as its closer. The list
leaves the arrow for the signature. Under CoD v0.8.8
[Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists),
`[R..., -> A]` has one final pack. A second comma or an input after
the pack is refused at that token. Without a comma, the signature
requires the arrow immediately. A longer operator such as `->+` fails
that check. A [missing action result](../workloads/projects/README.md#retain-a-nested-action-result-gap)
leaves an empty site on the closing bracket of its own signature.
A [missing input](../workloads/projects/README.md#locate-a-missing-action-input)
leaves an empty plain type on the comma. After a written `in`, a
[missing owner](../workloads/projects/README.md#locate-a-missing-action-owner)
leaves its caller's delimiter or operation quantifier in place. A
[missing summary term](../workloads/projects/README.md#keep-the-action-owner-before-an-operation-binder)
before that same `in` retains a separate site at the introducer.
Missing arrows and missing `in` still stop the rule.

The binder and type argument rules use their `site` parameters directly
inside the list callback. The [seed](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/Seed/Select.lean) preserves the enum
type when capturing these immutable values. The binder element receives
the source, session, diagnostic and token explicitly. Type arguments and
action inputs borrow them through the reader.

## Read a dot or a numeral

[CoD v0.8.7 Source § Dot tokens](https://github.com/e-wrks/cod-lang/blob/v0.8.7/spec/Source.md#dot-tokens)
fixes the token before the grammar chooses its role. [Lexer](Lexer.cod)
returns a `Dot` with the exact span of `.`, `..`, `..=` or `...`.
The operator predicate stops on either side. An operator selection or
alias needs a single symbolic spelling, so neither `(+.)` nor `(.+)` works.

`Digits` supplies integer operands, ranks and enum codes. A fraction or
exponent gives a `Decimal` operand, including any exponent sign.
[Grouping](Grouping.cod) attaches an adjacent leading sign only after
resolving precedence. For a signed annotated numeral, `leaf` builds
the readonly numeric child from the sign through the numeral. The
annotation keeps its own label and argument list. Grammar callers
supply a kind and span to the same operation for a default request
or an empty syntax site. They still decide when to report a gap.
[The seed](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/Seed/Read.lean) recognizes the dot
boundaries in its trusted subset and refuses decimal fractions and
exponents at the numeral. See the [grouping examples](../workloads/syntax/README.md#group-after-reading-the-declarations).

At `d704bf67` the production reader accepted `return 1u64;` and
`return 1.5f32;` as a numeral and a separate statement. CoD v0.11.0
[Numeric literals](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/NumericLiterals.md#L28)
requires a finding on the whole spelling. Keep `1:UInt64` and
`1.5:Float32` valid, and preserve the separate calls in
`return 1; u64();` and `return 1 u64();`.

At [835d17a8](https://github.com/e-wrks/cod/tree/835d17a8e4e304b27dc1dca82783cca060adf26b)
the lexer still supplies the numeral and the word. The [reader](Parser.cod)
recognizes the retired form when an explicit return ends the block.
The [single-return guard](../workloads/projects/README.md#which-block-owns-the-next-word)
preserves the outer tail, as does an [initializer](../workloads/projects/README.md#keep-an-omitted-routine-result).
This decision needs the statement site before the guard body is
complete. It requires neither lookup nor a second read of the body.

Compared with `7e2bd551`, 396 reads varied the six suffixes,
function and immediate bodies, and three endings including a
comment and CRLF. Signed and unsigned spellings on direct returns
gained 72 findings. The other 324 outcomes agreed, including the
later independent finding. The [survey](#baseline-before-the-checked-callback)
with `2248594a` reached EOF on all 286 inputs. All outlines and 282
project reads were clean. The same four bundled copies failed.

## Choose a member list

[Selections](grammar/Selections.cod) gives [choose](../bundled/pcl/Parsing.cod) two
producers of `SelectedMembers`. The first checks the whole `..` lexeme.
`described("")` hides this tentative expectation so an empty list
reports `member name`. On success [take](TokenReader.cod) saves the accepted token's
`ByteSpan` and advances through trivia. Ordinary names, symbol names and
operators share this operation.
Each arm builds its own list and leaves the close to `member_list`.
Requests allow member aliases. A standalone mark and a default entry
disable them. The default entry’s
enclosing group can be empty, but a written member list needs a
first member. Only a complete outer close supplies the group end and
allows publication. See the [failed request](../workloads/worlds/README.md) with `X, ..`.

[Families](Families.cod) reads one name at a site supplied by the grammar.
A free family can select `( <- )` and keeps just `<-`. A call method's
`(())` retains both pairs of parentheses. Infix declarations and
expression continuations use `operator_span` for a symbolic operator.
That operation excludes fixed spellings such as `<-` and `!>`. Binding
and grouping still require the selected vocabulary.

[Grammar](grammar/__modu__.cod) supplies the lexical reader through
[its reader entry](grammar/reader/__modu__.cod). [Reader.cod](grammar/reader/Reader.cod)
defines the private type, factories, `type_name` and `saved`. It selects
Lexer, TokenReader and Spelling relative to the compiler tree.
Parser selects `type_name` through grammar. Its defining file moved from
Parser.cod to Reader.cod. The defining file for
`saved` moved from Summaries.cod to Reader.cod. Both internal entries
preserve that definition. Parser selects it through grammar and
Summaries through the reader entry. `Reader.retain` copies the current
token's span into P without advancing. A syntax reader can instead
save a completed span in N and keep it after the session ends.

Collection owns one current token and
[performs its first look inside pcl's item](../design/GrammarRules.md#enter-the-grammar-once).
The declaration loop borrows the record and uses its methods for the
optional semicolon. It passes the same reader to `declaration` and on
to the cap rules. For an action formal, field or operation result,
`current_reader` borrows the already current token. Nested action
inputs and results share that reader. The statement path still takes
the individual loans.
The parent list requires a first item before `{`. The member list allows
an immediate `}`. Both use `Reader.commas` with whole-token tests and
refresh after each comma. The rule keeps the end of the closing brace
and links a member only after its read returns. An empty recovered site
can return a node. A terminal failure leaves the cap out of the unit.

A gap or a `using` entry needs no declaration keyword. For a direct
declaration the local `MemberKind` selects the payload. The syntax
retains its existing sites, including the parentheses on both kinds
of callable. After a written arrow, a missing procedure result expects
a type label and a missing exit result expects the token `⊥`.
Both leave the member end at the arrow and the empty result at the
delimiter, even across a comment.

[The project observer](../workloads/projects/Reading.cod) uses the
same reader for insertion, retention and whole-token lists. The public
compiler entry is unchanged.

[The head probes](grammar/heads/__modu__.cod) distinguish a name after
a contextual word, a quantifier spelling and a quantifier followed by
`[`. The [implementation](grammar/heads/Heads.cod) scans any follower
on independent scratch. It borrows only the source and current lexeme.
`named_head` needs a third token that can name something after a pair
such as `raw ptr` or `own exception`. In `ref in in O` it sees the owner `O`
and preserves the first `in` as the target. `parameter_mark` identifies
a possible mode. The formal reader and the declaration probe still
distinguish a label like `ref:` from a marked input such as `ref x:`.
A bare `forall` can be a summary term. Before `[` it starts a binder
list. The symbol `∀` is a marker, so it cannot pass the identifier
check in `term_name`. The formal delimiter probe recognizes only
the comma and closing parenthesis. The member probe recognizes
the comma and closing brace. Neither consumes the delimiter.
The `name_run` probe writes two caller-supplied scratch lexemes.
On success `after` locates the first token after the run. On failure
`word` lets a tentative callback continue from a comma and test the
eventual arrow. The committed rule still owns each gap.

`symbol_after`, `callable_symbol`, `SymbolStart`, `symbol_start` and
`symbol_definition` come from that same entry. The declaration and
selection readers share these probes. A selector named `symbol` can
precede `@x()` or `@x <- y`. A colon after the symbol name supplies
declaration evidence. After `export ptr`, the private `borrowed_clause`
also looks for the written owner. In `const in in @arena` the first
`in` names the target. In `const in @arena` the probe cannot establish
both the target and the introducer. The publication can still end at
`ptr` before a separate symbol declaration.

[Names.cod](grammar/heads/Names.cod) now defines `ActionHead`,
`action_head`, `NameForm`, `name_form`, `owned_rule`, `following_symbol`,
`behavior_head` and `transfer_marker` for that entry. The bindings
entry forwards the same marker test. Immediately before `=`, `<-`
or `<-:+`, an identifier is a `WrittenDestination` at a statement
head. This also keeps `else = reserved` after an if block separate
and excludes a write from the single-return guard form.

The rule probe needs a name before
the opening parenthesis in `using::functor read(`. The same qualifier
can precede a call to `functor(`. In `M::([])(` the second opening
parenthesis supplies the call evidence. For `behave M::@go()` the
prefix reader looks past the symbol left in scratch by
`following_symbol`. A miss leaves the current token in place.

The heads entry also supplies `symbolic_head`, `symbolic_suffix`
and `target_follows`. Their defining path moved from `Parser.cod` to
`grammar/heads/Heads.cod` within the compiler project. The receiver
probe needs the follower after a symbolic name. A constructor can
accept a following `(` as well as `[`. A symbolic type needs `[`.
An [explicit receiver](../workloads/projects/README.md#two-operators-return-one-mapped-receiver)
can start with that spelling after the opening parenthesis or `const`.
The module and alias probes continue at the opening bracket.
The same bracket keeps a following explicit receiver separate from
a standalone `export func` or `export proc`. A call such as `(+)(x)`
supplies no such bracket. Only local symbolic
products participate in the receiver check.
For a possible `forall[…]` target before `in`, callers supply
`FlatTypes` or `NestedTypes` to `target_follows`. In `named_type`
the same site decision selects both the probe and the committed
application reader. Formals, [typed catches](../workloads/projects/README.md#locate-a-typed-catch),
case arms, both receiver sites,
[local exception targets](../workloads/projects/README.md#receive-an-exception-holder),
[function variable results](../workloads/projects/README.md#keep-the-result-on-a-function-variable)
and [direct routine results](../workloads/projects/types/ReceiverApplications.cod)
use the nested form. In a result the leading mode and the `const`
probe must both recognize that same application. A following `in O`
distinguishes a forbidden family such as `forall[Box[T]]` from
routine binders.
At a borrowed symbol or direct cap borrow, `borrow_target_follows`
also recognizes `in` followed by a symbol after a target named `in`,
`throws`, `throwing` or `from`. It leaves a single `in @arena` after
`const` as the owner clause of a damaged target. The ordinary result
probe still distinguishes following summary terms. Forwarding a name
with `...` remains an argument rule.

[The targets entry](grammar/targets/__modu__.cod) selects `TypeSite`,
`named_type` and `plain_type_use` from [Targets](grammar/targets/Targets.cod).
These three names moved there from Parser. The named type reader passes
the same reader through an application or function type. A short receiver leaves
`in` to its caller. Only a borrowed symbol or direct cap borrow can
take a symbolic owner. At a missing owner in either position the type
ends at the written `in` and the insertion follows any trivia.
The qualifier probe and the committed reader share `borrow_owner_boundary`.
A [free borrow](../workloads/projects/README.md#reject-two-empty-owner-names)
can end at a semicolon, a direct member at a comma or closing brace.
Both can have a quantifier with `[`. After `export ptr`, a complete binder
introducer immediately after `in` distinguishes the pointer even if the
owner name is missing. In a direct borrow,
`const throws in,` has a real target and a missing owner. This also
applies to `throwing`. The reserved `from` introduces its own clause.
A formal with a missing owner ends at the insertion.
The plain target constructor returns a writable node so a
leading `func` symbol can attach its signature and update the end.

[The types entry](grammar/types/__modu__.cod) selects `ClauseSite`,
`contract_set`, `owner_boundary` and `function_type` from
[Summaries](grammar/types/Summaries.cod). The enum and routines retain
their original names and that file as their defining path. Action and
routine summaries borrow the reader at the keyword. A function type
takes the current reader at the opening parenthesis and keeps it through
any inner summary. Each ordinary type name uses the same identifier rule.
A missing term registers its finding in P. The separator and second term, when present, have their
own spans in N.

The same entry selects `ArgumentSite`, `type_arguments` and `forward_name`
from [Applications](grammar/types/Applications.cod). That file defines
all three. Summaries also selects `symbol_output` directly from
Applications for the target of an owning or applied result on a free
function variable. This helper stays outside the namespace interface.
Parser borrows the current reader at each application. A
named type, binder bound or field saves the bracket span in N. An
annotation, construction, type declaration or implementation pattern
uses it directly. Only a nested list admits an applied argument. Its
`AppliedType` keeps the head spelling and ends at the inner close
or its insertion site. An interrupted list can leave earlier arguments
allocated. A gap and a wrong close each keep their own finding.
Callable inputs, catch inputs and annotations inside parentheses use
`InParentheses` to recognize an enclosing `)` even before the first
required argument. At an annotation the same expression boundary as
a value bracket establishes whether there is such an enclosing list.
Other wrong closes still stop this reader. [Binders](grammar/binders/Binders.cod)
reads the bound using `type_arguments`.

At a call argument, `forward_name` first checks a bare name, exact
`...` and a following comma or closing parenthesis without advancing.
It then saves the name and ellipsis separately. This includes `x..., y`.
Pack use is a later question. See CoD v0.8.8
[Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists).

TokenReader keeps the scratch token aligned with the significant byte
in one source. It recognizes reserved words. Parser decides which part
of an accessor name to check, when to retry and when to append a member.
On re-entry after a retry in the same source, refresh the token if the
session cursor moved. Restoring a checkpoint leaves ordinary writes to
the lexeme and member list intact.

[Selections.cod](grammar/Selections.cod) uses the installed
[`recover_committed`](../bundled/pcl/README.md#recover-a-committed-item)
for each dependency request. The producer has no link to the unit.
Only a present result reaches the append and both publication counters.
The synchronizer uses the original offset to avoid duplicating a malformed
byte report and resumes at the session's recovery cursor. Failure at
end of input leaves the earlier requests intact.

[Parser](Parser.cod) selects `read_request`, `defaults` and `export_name`
through [grammar](grammar/__modu__.cod). For a possible selector or
alias named `throw` before `make exception T`, a synchronous supplier
checks for a [continuation on the completed factory](../workloads/projects/README.md#throw-a-factory-result).
It runs the same factory rule with `during_input` on a private session,
draft and lexeme. The possible separate statement uses the destination
edge. A positional cause can take a call but leaves a transfer marker
for the statement. Only a consumed success supplies a stopping token,
including success with a recovered operand. The supplier returns one
Boolean. The committed read owns all findings and request discovery.

The last two operations return detached
entries. Parser links them through its pending tails and advances
`published` once. Only a completed initial default group can receive
the unit doclet.

After a group opens, `cut` commits the item. [`choose`](../bundled/pcl/README.md#choose-a-reference)
then tries the quiet wildcard and the named list. Each produces a
private request with the original path. A common `expect` checks the
closing brace before delivery. A bad close after `..` cannot retry
the named list. A quiet miss can.

In `using "./Base.cod" { E { ..; }, }`, the semicolon interrupts the
member list. The comma after its close belongs to the enclosing group.
[Recovery](../workloads/worlds/README.md#recover-a-selection-before-formation)
continues through that group, preserving the next declaration or request.
At a member comma, `data as selected` can still be an alias and
`func as() -> void {}` starts a declaration. Inside a discarded outer
group, a comma and an ordinary head such as `F as G {` establish another
member boundary. At the same outer comma, recovery can recognize a
[declaration named `as`](../workloads/projects/types/Interrupted.cod)
from a type suffix, first formal or empty parentheses and result arrow.
A separator alone can still finish a damaged alias. An unrelated brace after an operator or a symbol stays
opaque. See [the recovery rule](../design/GrammarRules.md#recover-once-and-publish-once).

### Select an operation through its head

In `using "cod/operators/Vocabulary.cod" Eq { (==) }`, find a public
family under the written spelling. Require a published slot of the same
kind and family on the offered head. Compare the defining keys. A public
alias can differ from the slot's original name. Two published slots on
one head can have the [same public spelling](../workloads/worlds/README.md#select-distinct-aliases-for-two-operations).
Check every eligible match for a single family before binding or marking
that spelling as a default. Requiring both entries distinguishes a [qualified call through Gate](../workloads/worlds/README.md#publish-one-operation-through-a-head)
from a request for a short name. A free homonym or a different local
selection cannot supply the missing public entry.

`using`, `import`, `export import` and [`export from`](#publish-a-selection-without-importing-it)
accept explicit operation names and parenthesized operators in a group.
Each operation can take its own
[alias](../workloads/projects/README.md#select-a-knowhow-operation-for-grouping).
The reader retains the original name and, if written, the `as` marker
and alias. Resolve the source operation before applying the alias.
The verb determines whether to bind the spelling and grant extension.
An operator retains its original rank. A head alias keeps the original
operation names.

`H {..}` selects H and every public spelling of a family that passes
the same slot check. A head with no matching public names still supplies
H. Repeated paths to one family under one spelling coalesce. If distinct
families would bind the same spelling, the conflict points at the
`..` that brings them together.

Member aliases in defaults and abstract method selectors remain
outside this path.
An ordinary named overload beside an imported family can still conflict
with the earlier local name collection, as with a flat import.
See CoD v0.8.8 [Selecting method families](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-method-families).

### Resolve default groups on the outgoing table

The same member check applies to `default { Eq { (==) } }`. Formation
first combines local publications and publication-only paths in the
outgoing copy. The group marks the public head and the matching
operation spelling in that copy. With `H::m` and `J::m` both public,
`default { H { m } }` picks the former. A flat `m` remains ambiguous.
A façade can publish one operation as both `mass` and `weight`.
[`default { H { mass } }`](../workloads/worlds/README.md#select-distinct-aliases-for-two-operations)
adds only H and `mass` to the defaults. `default { H {..} }` marks
both public spellings alongside H. It can also mark two distinct
families under the same spelling. The marks create no local bindings.
An omitted selector merges those marked entries under its own verb
and reports any resulting conflict at the path.
For [cap members](#call-a-stateless-rule), the default group marks
the selected public head and records its chosen symbols on that
spelling only.
See [the equality caller](../workloads/projects/README.md#share-the-existing-equality-family)
and CoD v0.8.8 [Publication prefixes and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#publication-prefixes-and-module-defaults).

[Free symbol defaults](../workloads/projects/README.md#select-the-writer-hooks-by-default)
use `var @name` or `proc @name` on an existing public spelling. A
successful kind check marks that spelling on the outgoing table.
On a [variable or procedure symbol declaration](../workloads/projects/writers/DefaultHooks.cod),
`default export` marks the newly defined symbol. Both procedure
spellings retain the prefix, the two keywords and any written colon.
Repeating the mark in a group selects the entry once. A bare symbol
or an alias in a default group, member lists on symbols and the
combined prefix on a free `here` symbol remain outside this subset.

[An ordinary named function or procedure](../workloads/projects/README.md#select-a-free-family-by-default)
can mark its whole family with `default export`. The reader checks
the name and opening parenthesis, leaving the parameters to the
ordinary list reader. `Routine.default_family` records the prefix
on those definitions, lexical procedure methods and free operator
definitions such as [composition](../workloads/projects/README.md#composition-by-function-or-procedure).
An admitted overload can mark a local or imported operator family.
An indexed family can acquire the mark on its first or a later overload
without a fixity. The prefix supplies no rank or extension permission.
The [transfer family](../bundled/os/path/PathComponents.cod) can also
take the prefix and keeps the fixed transfer rank. A transfer body
joins an imported family under the same grant check as an indexed
overload. Only the first body without a received family starts a new
one. [PathText](../workloads/projects/README.md#read-a-path-component-and-its-rejection)
exercises the two paths to the resulting publication.

The [same adapter](../workloads/projects/README.md#read-a-path-component-and-its-rejection)
renames `(<-)` to `(<+>)` directly and through a re-export. Only an
admitted transfer family gives its alias right grouping at rank 100.
As a standalone statement the grouped binary keeps its operation
and both operands. This reader admits that form when the root is a
selected transfer. Its general restriction on other binary statements
is a coverage limit.

For [RelayPoint](../workloads/projects/README.md#return-a-transferred-point),
the destination chain keeps the provisional statement at the written
`<-`. Its source is available before that chain groups. After reducing
tighter operands, a pending right tie at 100 takes the written transfer
on its right. The selected root authorizes the resulting binary
statement. An ordinary destination keeps the separate marker and
source. There is no additional source scan.

[Unfinished.cod](../workloads/projects/README.md#read-a-path-component-and-its-rejection)
keeps a zero-width operand before the semicolon in `out <+> ;`,
then a call and a later initializer gap. The incomplete chain still
needs operator lookup and grouping. Only the check for a completed
standalone statement is inapplicable. A bare prefix at the start
of a module item can still stop before expression reading.

Receiver methods and native heads remain outside this prefix subset. A grouped
constructor or a recognized product operation has no such free family.
The reader reports the unsupported prefix there at `default`.

On named `data` definitions the prefix marks the product or sum.
A sum's constructor selections still need their own marks. A valid
[narrower definition](../workloads/projects/README.md#keep-the-element-modes-of-pure)
can mark its local family. A repeated or invalid alternative leaves
the earlier marks intact. A bodyless `data D <: A;` contributes to
an existing type. The reader diagnoses the combined prefix there
at `default`. A symbolic data head retains the prefix separately from
any same-spelled operator. Only the operator can supply infix grouping.
Selection of the symbolic type across files remains open.

On an abstract type or a brand, `default export type` marks the
declared type. On a [transparent synonym](../workloads/projects/types/Positions.cod)
it marks the new spelling after its target resolves and the merge
succeeds. Other spellings of that type keep their own marks.
The same rule covers an existing single-parameter product application
with one plain named product argument.

[`default export view Cursor`](../workloads/projects/README.md#distinguish-view-types-and-owners)
marks the published type. The reader keeps the combined prefix span
as it does on an enum. A [definition doclet](../workloads/projects/README.md#locate-a-type-doclet)
ends before that prefix.
After a path, `using "./N.cod" default export view V {}` still selects
the name `default` and publishes V without defaulting it. To omit the
selector before the combined prefix, write `using "./N.cod"; default export view V {}`.
A closed group also ends an explicit selection. The same boundary
applies before an owned callable, a symbol declaration, a named
routine and named `data` and `type` definitions. It also applies to
[a named array, region schema or handle type](../workloads/projects/types/SourceIndex.cod).
Selecting a handle type leaves its native constructor local to the
defining source. The reader decides where the prefix starts from the
written tokens alone. See [Default and complete public selections](https://github.com/e-wrks/cod-lang/blob/v0.8.8/design/ModuleWorlds.md#default-and-complete-public-selections).

The [list reader](../bundled/pcl/Parsing.cod) leaves the close to its
caller. The parser requires `}` before linking a default group. An
[unfinished group](../workloads/projects/README.md#distinguish-view-types-and-owners) leaves
earlier complete groups intact and prevents publication.

Revision validates the groups before finishing diagnostics. Discovery
receives usable entries only after a clean read. A nonempty group in a
damaged module can therefore keep an unexposed copy until the project
read ends. A rejected module without such a group skips the rows.
The standalone unit reader skips the table entirely without a nonempty
group. Revisit temporary storage if rejected dependencies drive the
project peak.

## Call a stateless rule

Under [CoD v0.8.6 Source § Owned callable declarations](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#owned-callable-declarations),
`functor inside_quotes(` and `Parsing::functor off(` both introduce a
nominal type. The [reader](Parser.cod) looks through the opening parenthesis
before deciding whether a request ends or `export` marks an existing name.
Both forms retain the keyword. Only the procedure has a prefix holding
the cap name and `::`. The [source fixture](../workloads/projects/README.md#read-the-compilers-parser)
also checks a renamed cap. [Formation](Formation.cod) resolves a written cap
after selections and preserves the defining keys through publication.
Neither form adds a free overload.

An initial doclet belongs to the module only after the reader closes
the initial `default { ... }` group. In [Punctuation.cod](../workloads/projects/writers/Punctuation.cod)
the first `default` names a cap. The doclet belongs to the following
owned callable under CoD v0.8.8 [Module and definition doclets](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#module-and-definition-doclets).

The resolver takes the written cap name as a `ByteSpan` value. For
this read the seed snapshots the embedded words using their field
offsets in the actual owner. Flat input products can contain `UInt64`,
numeric brands on that backing and enum tags. Borrowing the embedded
field as an ordinary argument remains separate.

[CoD v0.8.6 Calls § Owned callables](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Calls.md#owned-callables)
requires admission even for an unused rule. For the direct zero-input
procedure used here, [the seed](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/Seed/Supply.lean) checks transitive
body requirements against the declared cap. At a call it requires the
full ceiling, including private and unused symbols.

[Paths](../workloads/rules/Paths.cod) calls the exported [inside_quotes](../workloads/rules/Inside.cod)
directly on a checked span. The seed admits a plain `functor` with zero
or one supported bits input, one bits result and no generic or owner
parameters. It uses the declaration's defining link and ordinary function
call checks. Direct use needs no receiver preparation. Presenting a named
rule as a procedure still requires the qualified form, even for an empty
cap. Function presentation, generic mapping and production checking
remain open. The seed also limits `export from` to ordinary routines
and view operation heads.

The seed applies [the type-name restriction](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#type-names)
to either owned declaration. An ordinary function can still be named
`val`. A complete owned head, a semicolon or the end of the file lets
`export func` publish a name spelled `func`. Other following declarations
can still be ambiguous to the seed. Keep an explicit selection of
`Read` in seed callers. The production reader accepts `default { Read }`
and the [combined prefix](../workloads/projects/README.md#select-an-owned-callable-by-default)
on either [owned callable](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#owned-callable-declarations).
The mark selects one nominal type. A procedure still requires resolution
of its defining cap. Selecting the type gives no separate cap binding
or free family.

In `action head in G = (using_ <|> import_) >>= module_name`, the parser
keeps the placement on the statement. In [Fields](../workloads/rules/Fields.cod)
the bare `off` gets a [read-only singleton](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Storage.md#read-only-singleton-results)
in the same owner as `on`. For these action bindings the seed resolves
one owner from the written placement and any configured operands before
preparing operands in source order. It accepts bare nonthrowing,
nongeneric rules with zero or one scalar input, returning a scalar or
a [bits product](../workloads/rules/README.md#translation-boundary).
Here a scalar can be `bool`, `UInt64` or a [numeric brand](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#numeric-brands)
backed by `UInt64`. [Frame](../workloads/actions/Frame.cod) binds the
current `settings.limit` to `frame_length` during preparation. The seed retains the defining
`ByteLength` link in the saved field and in both stored action signatures. Giving
the body a raw word or another module's distinct brand of the same
name fails before C emission. Only delivery uses the shared word carrier.
[Requests](../workloads/rules/Requests.cod)
passes the verb's Boolean to the named continuation. Its stored action
returns both the grant and the quoted identifier's byte span. Other input
shapes, explicit singleton construction and general placement inference
remain open.

After recognizing a [cap declaration](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#cap-declarations-and-binders),
[Parser](Parser.cod) calls `cap_declaration` through the
[grammar entry](grammar/__modu__.cod). [Caps.cod](grammar/Caps.cod)
builds the parents and members without access to the unit or its tail.
A short declaration ends at the semicolon that the outer loop consumes.
An incomplete body cannot return a declaration to link. A closed body
can retain gaps and their findings. Parser attaches the doclet and
publishes the returned node once.

[TextParser](../workloads/projects/README.md#combine-parsing-and-tracing)
extends two caps. The reader retains `extends` and every parent name
in order. A [missing parent](../workloads/projects/writers/CapParents.cod)
leaves an empty name at the comma and supplies no edge. Formation
resolves the written names after selection. Two aliases
of one direct parent conflict at the second name. Distinct parents
can share an ancestor. Formation keeps the immediate edges and visits
each declaring key once per ceiling, including its private requirements.
Client visibility still depends on each member's publication.

For each proposed edge, [formation](Formation.cod) searches the
admitted local edges for a path back to the child. A temporary link
on each queued layer prevents a shared ancestor from multiplying
the work. The search clears all links even on an early hit.
[Discovery](Discovery.cod) refuses a dependency still being read, so
a completed dependency cannot reach a fresh local cap. Revisit that
assumption if cyclic module selection becomes possible.

A local derived cap needs its own walk of distinct keys for publication
or a qualified member use. Private intermediate heads need no walk
just because another cap extends them. At a world boundary, formation
first copies each layer and its contracts, then reconnects every edge
by key in the destination. Building the walk and reconnecting edges
still use linear key searches.

See CoD v0.8.8 [Cap declarations and parameters](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#cap-declarations-and-parameters)
and [Inheriting knowhow implementations through caps](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#inheriting-knowhow-implementations-through-caps).
The seed's [inherited parser operations](../bundled/pcl/Inventory.md#inherit-parser-operations)
remain limited to a single chain. Production evidence selection remains open.

[Monitor](../workloads/projects/README.md#include-a-qualified-symbol-in-a-cap)
includes individual symbols with `using C::@s`. Each retains its
declaring key, contract and visibility. Formation collects full
ancestor layers first and combines subsets from the remaining keys
into a separate part of the walk. Copying preserves that boundary.
A later child can inherit the whole of C independently of an earlier
inclusion. Its siblings then join the ceiling once. An inclusion alone
introduces no parent edge.

Each formed requirement has one [completed contract](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#represent-a-formed-requirement).
Inclusions in the same world share it on distinct list entries.
[Formation](Formation.cod) copies the active alternative and its
references into the receiving world. A zero-input exit has its own
alternative. A [function with no inputs](../workloads/projects/README.md#select-a-function-variable-through-a-cap)
still carries its output type. The syntax tree keeps partial members
and their sites even when no requirement can be formed.

At a comma or close after a written `using C::`, the member ends at
`::` and the empty name points at the delimiter. The qualifier still
needs to name a cap. The gap adds no requirement or dependency on
another inclusion.

A free inclusion retains a plain `val symbol @requestId:T;` or
`symbol @level:Signal;`. [Level](../workloads/projects/README.md#include-a-qualified-symbol-in-a-cap)
keeps the latter spelling and its selected enum alias.
Formation records successful declarations, completes their contracts
after standalone publication marks, then resolves free inclusions
before qualified ones. The defining symbol key and original visibility
travel with the written type name. A selection through a cap can
therefore merge with the free variable itself. Resolving the type and
checking bits eligibility remain open.

[Counting](../workloads/projects/README.md#include-a-free-exit-in-a-cap)
also includes a free `here` symbol with written `() -> ⊥`. The reader
retains both declaration spellings. [Early](../workloads/projects/README.md#distinguish-a-free-exit-from-a-cap-member)
includes an exit with plain named inputs. The ordered labels and type
spellings travel with the symbol kind and original key. Selecting the
exit yields the same identity as `symbol from`. The written bottom site
stays in the original tree. Richer signatures and installation
remain outside this subset.

A free view such as [`@ctx`](../workloads/projects/README.md#keep-the-borrowed-input-private)
can supply a local lexical record with owner parameters alone.
Direct and included views share the same argument-to-binder map
and per-binder restrictions. A missing or duplicate binder prevents
a free contract even when every actual names a different intact binder.
The free declaration can still be read independently. An inclusion
requires the contract. [Writing](../workloads/projects/writers/Line.cod)
keeps the record's own `const` independently of the restrictions on
each owner, including across a short alias. Imported record heads
and checking access and allocation authority remain outside this step.

The reader refuses a target with pending local qualified inclusions on itself
or an ancestor, even when the pending name differs. Resolving from a
partial set could miss another visible origin. Imported targets have
completed sets. A free name already renamed at inclusion, other symbol
forms and richer targets remain outside this subset. See CoD v0.8.8
[Cap declarations and binders](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#cap-declarations-and-binders).

In a file `using` or `import`, [`Parsing as P { @reject }`](../workloads/projects/README.md#keep-the-current-parse-session-private)
selects a cap and a public symbol. Each `SymbolMember` retains the
whole `@name`. Formation searches the offering cap's public layers.
A private homonym stays in the ceiling and cannot hide an inherited
public name. Two public origins conflict at the selector. The short
binding carries the defining package, file, original name and, for
a direct member, its declaring cap.
It refers to the matching requirement in the receiving world's copy,
including the role positions and access flags of a view. Selecting
the same symbol through another head spelling preserves the binding.

A cap `{..}` visits each public spelling in the completed ceiling.
Earlier public layers determine whether that spelling has
already been considered. Resolve all public origins before binding
it. An ambiguous spelling leaves an existing binding unchanged and
the other names remain available. The two dots locate a conflict,
even for a longer member name. A [module wildcard](#select-a-complete-public-table)
selects the cap without binding its members.

For [`@reject as @stop`](../workloads/projects/README.md#keep-the-current-parse-session-private)
resolve the published member at `@reject` before applying the alias.
`MemberAlias` locates `as` and `@stop` separately. A receiving collision
points at `@stop` and identifies the declaring caps. Two local spellings
can have different selection verbs. The cap still uses the original
name for qualification.

[`default export cap Retry`](../workloads/projects/writers/Retry.cod)
marks the cap alone, as does the combined prefix on a short cap
declaration. The cap retains its own and inherited requirements.
Short names for members still need separate selections or marks.
See CoD v0.8.8 [Selecting cap members](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-cap-members).

In [`default { P { @reject }, Q, R {..} }`](../workloads/projects/writers/DefaultParsing.cod),
P, Q and R publish the same cap. P and R carry the member mark.
Named selections and `{..}` share the public layer lookup. Repeated
marks coalesce by declaring key and original symbol name. Copying a
cap clears these marks. An omitted `using` or `import` takes them from
the offering table and binds each symbol to its receiving contract.
After a head merges, record each symbol attempted in this request.
Even a failed short binding counts, so two paths to the same symbol
give [one conflict](../workloads/projects/writers/DefaultConflict.cod).
An [omitted `export import`](../workloads/projects/writers/PublishDefaults.cod)
publishes the expanded selection. A [cap wildcard](../workloads/projects/writers/PublishAll.cod)
publishes that cap and all its public symbols. A module wildcard
on [the original provider](../workloads/projects/writers/Choices.cod) selects
both caps without exposing either nested symbol as a short name.

[An explicit `export import`](../workloads/projects/writers/Short.cod)
can publish a named cap member under its own spelling or an alias.
A repeated path to the same symbol preserves both publication and
extension permission. The short entry carries the declaring key and
a copy of its requirement. That copy needs neither the cap nor a link
to the next member. A [client selecting only the symbol](../workloads/projects/writers/ShortOnly.cod)
can use `symbol from` for any admitted contract. A view, a
[`val` with a plain type name](../workloads/projects/README.md#follow-a-value-symbol-through-a-derived-cap),
a [direct borrowed target](../workloads/projects/README.md#declare-a-borrowed-target-on-a-cap)
and a [direct function value](../workloads/projects/README.md#select-a-function-value-declared-on-a-cap)
also accept `var`. A `here` symbol accepts neither `var` nor `proc`.
For `val`, the type spelling travels with the declaring package, file
and cap. It still needs type resolution and a storage category check.
A module wildcard includes these public short entries.

A direct `ref` or `ptr` member needs a plain type and one matching
lexical owner binder in this reader. The syntax can retain a region
symbol there. The lexical-owner finding is a current formation limit.
A short alias retains the declaring cap and the contract of a
complete member. A missing type, a
richer target or an unsupported owner leaves no requirement.

A [free reference or pointer](../workloads/projects/README.md#include-a-borrowed-target-in-a-cap)
can supply a cap with a borrowed target. This path requires a plain
type name and one matching lexical owner binder. The original variable
key, target spelling, nullability, target access and owner restriction
survive selection. Applied targets, function signatures and
`in @arena` still lack a borrowed contract for inclusion.

A [lone comma](../workloads/projects/README.md#keep-a-missing-function-input-at-the-comma)
inside a function type retains an empty input site at the comma.
A missing input or output prevents a function contract for a direct
member or a free symbol. Both function-valued
[free declaration forms](../workloads/projects/README.md#keep-the-function-result-gap-at-the-terminator)
can retain a missing output at the semicolon. A function type in a
[formal parameter](../workloads/projects/README.md#keep-the-function-result-gap-in-a-parameter-list)
uses its enclosing comma or closing parenthesis instead. A
[written owner suffix](../workloads/projects/README.md#keep-the-owner-after-a-missing-function-result)
can locate the missing output in a field, formal or
[functor-valued symbol](../workloads/projects/README.md#keep-the-receiver-after-a-missing-functor-result).

A field or formal can also retain a missing output at a
[written throwing summary](../workloads/projects/README.md#keep-the-summary-after-a-missing-function-result)
that starts with an unambiguous term.

In a data field holding a function or a lexical record component
marked `ref` or `ptr`, an `in` followed by the comma or close keeps
an [empty owner name](../workloads/projects/README.md#retain-a-missing-field-owner).
On a [formal input](../workloads/projects/README.md#keep-an-incomplete-owner-on-a-parameter)
the empty owner also determines the end of the written type use.

On a [direct cap borrow](../workloads/projects/README.md#keep-an-incomplete-owner-on-a-cap-member)
the missing owner can also precede a written binder list. The type
ends at `in` and the empty owner points at the next token.

On a [receiver-bound function symbol](../workloads/projects/README.md#keep-an-incomplete-receiver),
a written `in` keeps the receiver site even if its name is absent.
Such a declaration cannot supply a receiverless function contract.

When a [routine returns a function](../workloads/projects/README.md#read-past-a-missing-output-on-a-returned-function),
its inner output can be empty at the body opener or at a quantifier
followed by `[`. The formal and result still see the written binders.

A direct `func` member keeps the keyword and a zero- or one-input
signature with a plain output name. A gap after the arrow prevents
a requirement. Importing the member still gives a variable.

A [function variable](../workloads/projects/README.md#select-a-function-variable-through-a-cap)
can supply a cap with a zero- or one-input function value. Its
optional input and written output names travel with the original
variable key. Both declaration orders support this path. A bare
type named `func` follows the plain value path. An application
`func[T]` cannot yet supply this inclusion.

A [functor variable](../workloads/projects/README.md#keep-the-receiver-owner-on-a-functor-valued-variable)
with `in O` needs one matching written owner binder for inclusion.
The receiver role retains its name and whether it was declared
`const owner`. Missing, mismatched or additional binders leave the
declaration without a usable contract. Type resolution, actual
receiver ownership and installation remain separate.

A [free procedure](../workloads/projects/README.md#include-a-free-procedure-in-a-cap)
can supply a cap inclusion with `()` or plain named inputs and one
written result name. A [missing procedure result](../workloads/projects/README.md#keep-a-missing-procedure-result-at-the-terminator)
after the arrow retains a type gap at the semicolon and withholds
the contract. A short selection retains the original free
family and the result spelling, including `void`. An incomplete input,
a mode, a richer type, a bottom result or an additional contract
clause prevents this inclusion. Other declarations still have their
ordinary syntax and identity.

[A direct cap exit](../workloads/projects/README.md#select-an-exit-with-a-site)
has an empty or plain named input list followed by `-> ⊥`. Its
parentheses have their own span, as do those on an ordinary `here`
formal. Only the cap reader restricts these inputs to plain names.
A missing input, label, type or bottom result leaves the declaration
in the tree without reserving the member name.

[A direct cap procedure](../workloads/projects/README.md#extend-a-procedure-selected-from-a-cap)
has a written input list and an optional [arrow and result name](../workloads/projects/README.md#keep-the-written-result-of-a-cap-procedure).
A missing name after a written arrow prevents a requirement.
For a procedure without an arrow the selected contract retains no result name.
A selected short name retains the declaring cap and the ordered
labels and plain type spellings, including a distinct procedure
contract for `()`. It accepts a `proc` selector or publication mark.
A lexical method needs extension permission on its actual spelling.

For either direct callable the reader checks the
[retained parameters](../design/GrammarRules.md#one-input-list-per-committed-callable)
during collection, including for an outline. If the ordinary formal
reader finishes a list containing richer inputs, the first such input
causes one finding at the opening parenthesis. Neither that list nor
one with gaps can supply a requirement. An unfinished list can still
stop at its ordinary syntax error. See CoD v0.8.8
[Cap declarations and binders](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#cap-declarations-and-binders).
Richer contracts, result semantics and matching remain open.

The selector verb is retained separately from symbol access checks.
A [standalone `export var`](../workloads/projects/writers/SelectedLine.cod)
can publish a selected variable under a local alias without publishing
the cap. The mark preserves that spelling's existing permissions.
A procedure mark on a variable fails. Neither mark publishes a `here`
symbol. Installation and invocation checking remain open. See CoD v0.8.8
[Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#public-selectors),
[Selecting cap members](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-cap-members),
[Publication prefixes and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#publication-prefixes-and-module-defaults)
and [Bottom-returning here symbols](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#bottom-returning-here-symbols).

[Pointer symbols](../workloads/projects/README.md#read-a-nullable-limit)
retain the explicit `ptr` mode, target access, owner name and binder.
[Free view symbols](../workloads/projects/README.md#borrow-the-string-cursor)
retain `view`, record access, the ordered owner arguments and their
separate binders. The receiving table records a variable and its key.

Both `export ptr` and `export view` can be standalone marks before a
bare symbol declaration. To recognize a declaration prefix, the reader
looks past `symbol @name:` for an optional `const` and a plain name.
A pointer with a lexical owner then needs `in O` and a view needs
a nonempty flat list of names in brackets with an optional trailing comma. A following
`∀ [` or `forall [` commits to the prefix before reading the binders.
A [region symbol](../workloads/projects/README.md#read-the-region-symbol-on-a-borrowed-target)
after `in` also identifies a pointer declaration on its own.
Otherwise the split stays at the standalone mark. A singleton selector
or alias named `ptr` or `view` before `symbol` also keeps its role.
Use a request terminator or a closed group before a declaration there.

These are reader limits. Applied pointer targets in the publication
prefix, nested view arguments, grouped declarations,
installation and checking access and owner relationships remain open.

A lexical record with type positions or gaps carries the same kind
of slot table as a product. Formation uses the table for receivers and
implementation patterns. Cap view contracts currently represent only
owner arguments, so [a type position](../workloads/projects/types/CursorCap.cod)
prevents formation even when every written argument names a bound owner.
A gap or an unnamed owner also prevents building a cap contract.
Formation still checks known owner positions without inferring arity
from the damaged list.

[Free `here` symbols](../workloads/projects/README.md#distinguish-a-free-exit-from-a-cap-member)
use either declaration order with named inputs or `()`, a written
`-> ⊥` and a semicolon. The routine retains the input list and result.
A [missing bottom result](../workloads/projects/README.md#keep-the-terminator-after-a-missing-bottom-result)
after the arrow leaves an empty type site at the semicolon. The
declaration keeps its terminator and supplies no exit contract.
A short binding carries the free symbol's kind and defining key.
`symbol from` selects the identity. Neither `var` nor `proc` can select
or mark it. In the type-oriented spelling a list of
[plain positional types](../workloads/projects/README.md#preserve-positional-types-on-a-free-exit)
has a style on the symbol head and no labels on the copied inputs.
Each written type remains distinguishable from a missing name at
a colon and from a whole gap. A mixed list retains all readable
entries but supplies no contract. Richer positional types, additional
contract clauses and checking handlers remain open.

In the [command entry](../workloads/projects/README.md#read-a-command-entry-as-source),
`not::cmp("a":Rune, "b":Rune)` uses a selected spelling of `Comparable`.
The qualified name retains the qualifier, separator and suffix spans.
The ordinary postfix reader owns the arguments. `T::action()` and
`T::functor()` follow this same path. A cap assertion or owned declaration
has a further name before its marker or input list.

Formation checks the named operation against the completed knowhow head
under its selected spelling. Private requirements are callable within the
defining source. Importing the head to implement one gives no direct
access to that private operation. An [export on its implementation](../workloads/worlds/README.md#publish-one-operation-through-a-head)
makes the matching slot visible through the enriched head. The original
defining view stays private. Selecting the head alone binds no short
name. See CoD v0.8.8
[Selecting knowhow implementations](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-knowhow-implementations)
and [Knowhow operation identity and calls](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#knowhow-operation-identity-and-calls).

[Qualifications.cod](grammar/qualifications/Qualifications.cod) reads
one detached use through the [qualifications entry](grammar/qualifications/__modu__.cod).
Parser links ordinary uses in source order for expression heads, action
assertions and installations. A [cap inclusion](../workloads/projects/writers/CapIncludes.cod)
keeps its own qualification outside that chain. A missing symbol at the
member delimiter leaves the member end at the written end of `::`
and the empty suffix at the delimiter after trivia.

After a failed named cap selection or qualification, [Formation](Formation.cod)
retains the use and definition spans for a single known private requirement.
The declaring layer supplies the package, path and original head through
[aliases](../workloads/projects/writers/Grammar.cod), inheritance and inclusion.
An unknown name or competing private declarations supply no target.
See CoD v0.10.0 [Declaration identities](https://github.com/e-wrks/cod-lang/blob/v0.10.0/spec/Modules.md#declaration-identities)
and [Selecting cap members](https://github.com/e-wrks/cod-lang/blob/v0.10.0/spec/Modules.md#selecting-cap-members).
The receiving [revision](Revision.cod) retains this evidence on failure.
In [project reads](Project.cod), `declared_in` finds the provider text by
package and resolved path among the [reached texts](Project.cod).
The requesting diagnostic links to that declaration in its own text.
[Document.conflicts](Revision.cod) retains one session error at each
affected declaration with links back to all its distinct requesting
sites. It leaves provider validity unchanged. This covers denials in
selection and qualification.
A publication default check is a separate operation.

In [`M::(>>=)(x,k)`](../workloads/projects/types/QualifiedOperator.cod)
the `QualifiedName` ends just after the closing parenthesis of `(>>=)`.
The `OperatorCall` qualification retains `M`, `::` and the inner `>>=`
separately. Formation checks the operator on the head selected as M.
No short binding or infix lookup is needed. A hidden operation still
fails beside a public free homonym. See CoD v0.8.8
[Operation families](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Monad.md#operation-families).
Type-qualified calls still fail at the qualifier. Matching actuals,
selecting evidence and reporting family UUIDs remain open.

## Borrow a lexical record through a knowhow constraint

The seed accepts one nonthrowing void function on a unary knowhow
head. The operation takes a borrowed view of the type parameter,
a readonly input in its own nonallocating owner and a UInt64.
A direct qualified call requires a visible operation and an implementation
for the head and nominal view. Two paths to one body coalesce.
Different bodies for the same pair conflict.

A nonthrowing void helper can take one borrowed view, with one type
parameter and one demand on it. Its defining world resolves the
qualified operation, which can be private there. Each concrete caller
supplies the implementation selected in its world. Forwarding the same
demand preserves that implementation and the original slots, even if
the intermediate helper has a different implementation in scope.
See CoD v0.8.6 [Knowhow constraints and operation families](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Calls.md#knowhow-constraints-and-operation-families).

The seed requires explicit head selection across files and refuses a
short operation selector even beside a free homonym. The actual view
can have zero owner parameters or a single uniformly borrowed owner.
Ordinary head aliases, separately publishing the body and general
evidence selection remain open.

### Applied implementation heads

For an implementation of the form `knowhow K[V[T]] ∀[const owner T]`
with operation bodies, `Knowhow.brackets` covers `[V[T]]`.
The first argument names `V`. Its optional `KnowhowApplication`
records the inner `[T]` and the implementation clause. Production
formation checks the selected type's slot roles, including through a
rename. For `data Pair[owner O, A]`, receiver and implementation checks
both reject the type spelling `ptr` in `Pair[T,ptr]`. The first slot
in `Pair[ptr,UInt64]` allows that owner spelling.
See CoD v0.8.6 [Type names](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#type-names).

Production accepts a single applied type with flat arguments and a
written owner clause here. Arity, substitution, implementation coverage
and general owner matching remain open. The seed requires the operation
to borrow the same application `V[T]`. Each fixed reference involving
the view's owner uses `T` by slot, independently of the operation's
readonly input owner. The actual owners can coincide or differ.
Neither binder grants allocation. That uniformity permits lookup by
head and nominal view. See [Lexical records](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Storage.md#lexical-records)
and [Owner-qualified construction](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Storage.md#owner-qualified-construction).

## Select a complete public table

[`using "string" {..}`](../workloads/projects/README.md#select-the-complete-string-entry)
retains one `AllEntries` selection. Its two spans cover the same
complete `..` token. An omitted selector has no selection node.
The module and member wildcard rules share the exact spelling check.
Only a closed group can commit a request to the unit.

A [following receipt](../workloads/projects/types/ReceivePosition.cod)
or full scope can begin immediately after the path or a singleton.
The request finishes before the first brace in either case. A broken
full scope can therefore follow a live request, including one with a
missing dependency. A brace inside a selector group still belongs to
the member reader. `export from` still requires an explicit selector.

For file requests, `using`, `import` and `export import` apply their
ordinary permissions to each public entry. An empty public table
still requires reading the dependency. The name comes from each
public row and a conflict points at the dots. A type carries its
published view. Selecting the module does not expose each enum
member, sum constructor or cap member as a short name. Checking
constructor calls remains separate. See CoD v0.8.8
[Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#public-selectors)
and [Selecting cap members](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-cap-members).

## Publish a knowhow head with its operations

A [local mark](../workloads/worlds/README.md#select-distinct-aliases-for-two-operations)
keeps the head and the ordered member spans on one `ExportName`.
An immediate brace after the spelling also ends the standalone-name
probe for `func`, `proc`, `type`, `data`, `enum`, `array`, `using` and
`import`. A declaration like `export data default {}` still has a name
before the brace. See CoD v0.8.8 [Publication prefixes and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#publication-prefixes-and-module-defaults).

The shared member reader requires names with an optional trailing
comma or a single `..`. As in a default group, it admits no aliases.
A second opening brace or a destination list ending in `} :=` starts
the next statement. This leaves `{ _, }` available for an operation
named `_` and keeps `{} := report()` an empty reception.

Formation matches the declaring head and operation key. This reader
can publish a local requirement, a local implementation's family or
a separately bound spelling of an associated visible operation. The
last case includes a renamed operation and an explicitly shared free
operator. An admitted implementation associates independently bound
aliases of the same family with its head before any mark is applied.
An alias-only mark publishes only that spelling. Selecting just a head can permit qualified calls. In this
subset it contributes no short spelling for a local mark. A wildcard
with no eligible operations still publishes the head. Publication
does not add a bare local binding. This covers knowhow families,
leaving module selection of abstract method families and
overload resolution at a call separate. See CoD v0.8.8
[Selecting method families](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-method-families)
and [Receiving destinations and overlap](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/ResultsAndCleanup.md#receiving-destinations-and-overlap).

## Publish a selection without importing it

For `export from "./Characters.cod" { initial, following }`, the
[outline](../workloads/declarations/README.md#discover-requests-before-dependency-lookup)
uses the same request and selection spans as an import. The
`publication_only` predicate identifies the file request that publishes
without granting extension. Formation copies its entries separately
from the file's own bindings and operators. Standalone exports still
need a local name. Defaults see the public spelling after those marks,
even when a private homonym exists. Two public paths for the same type
combine their parent contributions in the [public view](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#a-type-in-the-receiving-module-world).
For example, forwarding String from both Output and interfaces gives a
client both rendering parents and Hashable. A separate private selection
in the façade neither receives nor supplies those forwarded parents.

For `export from "./Compare.cod" ByWeight { cross_cmp }`, copy the
head and the selected operation into the outgoing view. Resolve each
member on the original offer. Another head can publish a different
`cross_cmp` in the same table. A [client binding the short name](../workloads/worlds/README.md#select-distinct-aliases-for-two-operations)
must disambiguate it. Two unrelated free families still conflict at
publication, even with a third operation under that spelling.
For [`export from "./Mix.cod" H {..}`](../workloads/worlds/README.md#select-distinct-aliases-for-two-operations),
each name comes from the offering public table. Retain the dots as
the location of a conflict in the forwarding file, including one with
a local public definition. No short name enters that file's vocabulary.

For [a cap member list](../workloads/projects/writers/ForwardMembers.cod),
resolve the original names on the offering cap, even beside an independent
symbol of the same spelling in the source. Forward each selected contract
under its public spelling. A private local homonym stays independent.
A local publication that conflicts with the forwarded symbol is reported
at the explicit name, alias or wildcard in the forwarding request.

For [variable and procedure symbols](../workloads/projects/README.md#publish-two-symbols-without-binding-them),
check the requested kind on the source entry before publishing the
alias. The copy preserves the kind and defining identity. The reader
does not check the full storage or callable contract, install a
procedure or execute a call.

A [module wildcard](../workloads/projects/README.md#forward-the-complete-symbol-table)
on `export from` sends each public row to the same detached table.
It carries each public spelling and defining identity through the
next selection. The forwarding file supplies its own defaults.
A local publication of another symbol with the same spelling
conflicts at the forwarding dots.

This production path also covers explicit names, operators, symbol
selectors and knowhow groups from files, including aliases. A [standalone operation](../workloads/projects/README.md#select-a-knowhow-operation-for-grouping)
must identify one public family before renaming. Forwarding just the
operation preserves its declaring identity without publishing the head.
See the
[private and public ranks](../workloads/worlds/README.md#publish-without-a-local-binding).
Omitted selectors, other nested selections and `std:` resources on this
path remain outside the subset.
The [seed example](../workloads/worlds/README.md#execute-the-two-answers)
uses explicit names in the selection header. It covers free routines and
unary view operation heads. No local grant or vocabulary entry is added.

## Change a local binding head

After `using "./Names.cod"`, the line `const ptr current:Node in O = start`
starts a fixed binding even if the file exports a function called `const`.
For `val`, `ref`, `ptr` and the supported `const` and `raw` prefixes,
edit `binding_or_transfer` in [Bindings](grammar/heads/bindings/Bindings.cod).
Its bounded lookahead reads whole lexemes without moving the session
or staging a request. See CoD v0.8.8 [Binding, access and placement](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#binding-access-and-placement).

* `BesideSelector` requires the name and distinguishing marker. Omitted
  selections, interrupted groups and alias recovery use this decision
  through `begins_binding`. A grouped or terminated selector stays explicit.
* `InStatement` lets the binding reader report a missing marker after
  `ptr current`. The fixed pointer still requires its colon. The reader
  retains the binding qualifier separately from target access.

The [bindings entry](grammar/heads/bindings/__modu__.cod) shares
these probes with Parser. For example, `action` can finish a selector
before `x = value`. At a statement the same text can bind an action.
For [direct initialization](../design/GrammarRules.md#direct-symbol-initialization)
the probe requires `init` and a free or qualified symbol. A cap named
`init` can still qualify a transfer. `DirectInstallation` retains the
keyword on `InstallationSite`, the target on the statement and either
a block or `InstallationInputs` with the written parentheses. A comma
gap stays in the argument chain. A missing close still stops the read.
The [Progress caller](../workloads/projects/README.md#read-a-direct-bits-installation)
exercises both forms. Storage checks and execution remain separate.

`installation_or_transfer` asks callables for `method_arrow` on an
unqualified symbol with a list. A qualified `effect Cap::@name = x`
needs the symbol and transfer marker. Parser reads the written raw
pointer markers. It shares `statement_head` and the expression `prefix`
probe with selection recovery through the bindings entry. The
[braced exception](../workloads/projects/README.md#construct-an-exception-with-a-cause)
probe can then leave a selector named `throw` before an assertion or
a qualified symbol call. The case subject probe stays with Parser,
where it can use the live input to follow a symbol's suffix.

For a [following receipt](../workloads/projects/types/ReceivePosition.cod),
`separate_braces` leaves the actual opening untouched. It accepts a
second opening for a new scope or temporary receipt. Otherwise
`single_receipt` probes the flat list through `} :=`. The same private
scan in Bindings serves `temporary_list`, which requires both closes.
Only the committed reader checks the individual destinations.

The [callables entry](grammar/heads/callables/__modu__.cod) supplies
the shared declaration, receiver and method probes. Their definitions
moved from Parser to [Callables.cod](grammar/heads/callables/Callables.cod).
That file selects the heads entry for name runs, symbolic suffixes and
callable symbols. Its `receiver_suffix` stays private. Publication also uses
`past_inputs` to find a complete `in region (` after a positional
exception constructor. Without that prefix, a call can still follow
a selector named `throw`.
After `receiver_arguments`, scratch still holds the follower
if there was no bracket. At a module statement, `named_continuation` looks
past a selected name and any parenthesized list. An exact result arrow
there leaves the head for the declaration reader, even when the list
is missing. A failed list scan also stays on the declaration path.
The statement reader checks transfers, suffixes and explicit discards.

The [publication entry](grammar/heads/publication/__modu__.cod)
assembles the probes for ordinary declarations, standalone publication
and the ends of selection lists. [Publication.cod](grammar/heads/publication/Publication.cod)
uses the same first-formal and type suffix evidence for a standalone
mark and for a declaration named `as` after a damaged group comma.
`SelectionBoundary` tells `following_item` which continuation to check.
These probes read the source on scratch. The selection reader still
owns the checkpoints and links a request only after success.

Alias precedence remains local to `selector`. For example, a singleton
`one as val` can finish before a [value transfer](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#binding-access-and-placement).

After `Q as export`, the [publication probe](grammar/heads/publication/Publication.cod)
looks for a complete operation list on the next head. In
[`ExportAfterAs.cod`](../workloads/projects/types/ExportAfterAs.cod),
`default { X }` follows a completed alias. In the second request,
`export H { do_it, }` starts a new item. The alias error leaves the
absent file out of discovery. A receipt following the head also
distinguishes a standalone mark. A full scope can instead belong to
`defer`, `try`, `return` or `assert`.

In the overlap with `try { return }`, a catch binding followed by
its handler block keeps the alias. This includes `catch(e)` with no
written target. A `finally` block can also complete the try on its own.
The selection and following-handler probes recognize nested catch
targets, including `ptr` arguments. The `CatchTypes` probe permits
an enclosing `)` to end an interrupted application, just as the
committed input does. The following block must still establish the
handler role before any missing closes are reported. The selection probe also
recognizes the zero- or one-input function type. An expression continuation
in `catch(x:T + 1)` or a receipt after `catch(x)` or `catch(x:T)` leaves
an ordinary call after the mark. The statement reader still owns handler errors.
See CoD v0.8.8 [Selecting method families](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-method-families)
and [Receiving destinations and overlap](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/ResultsAndCleanup.md#receiving-destinations-and-overlap).

The separate
[`declaration_after_as` check](../workloads/projects/README.md#keep-the-routine-after-an-unfinished-alias)
recognizes the exact result arrow after an ordinary routine name or
the matching close of its input list. For example,
`as proc f(x:T) -> T` leaves a declaration and withholds the request.
In `as proc f(x:T):void`, the alias can end at `proc` before a call.
Only `func` can also introduce a grouped constructor with `of { (`.
`proc @name`, `effect @name` and `effect proc @name` use the same
lookahead for a method arrow. The symbol and installation readers
still decide the meaning of those heads. After an unfinished alias,
a [short or explicit receiver](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#short-and-explicit-instance-receivers)
can precede a named method, `(())`, `([])`, `([]<-)` or `([]=)`.
The probe requires the method's complete input list and exact result
arrow. At both the alias and module boundary,
`receiver_arguments` looks past [nested applications](../workloads/projects/README.md#distinguish-view-types-and-owners)
and leaves any gaps for the committed reader. That reader also checks
operator adjacency and [type names](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#type-names),
including a forbidden `const` target.

`past_inputs` scans significant tokens on scratch. It matches nested
parentheses, brackets and braces in order, stopping on a lexical
failure, a mismatched close or a separator outside a braced body.
Quoted tokens stay whole. Only the committed rule interprets an
apostrophe or checks the parameters. The probe holds the current
opening locally and reuses one link per additional open level in
its own lexical owner. This limits storage to simultaneous nesting.
It does not bound recursion in the subsequent grammar.

These decisions can precede recovery inside a routine. In
[RoutineAfterAs](../workloads/projects/types/RoutineAfterAs.cod),
replace `keep(f());` with `keep(f(x;`. With a live
`using "./ReadResult.cod" Missing as name` on line 19, with or without
a semicolon, the declaration reader reports both missing closes at
20:60 and reaches 25:30. With the original dangling `N as`, even
`keep(f(x);` prevents the probe from reaching the outer arrow. The
reader takes `proc` as the alias, opens the absent path at 19:8 and
stops at `pick` at 20:18. A real separator after a live `Missing as proc`
also leaves `nested(here pick…` to the call reader. By contrast,
`nested(here:UInt64)` and `nested(here(x:T) -> T)` both work as calls
after that alias with or without a separator.
See CoD v0.8.8 [Selecting a module](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-a-module).

The same check shares the module statement's bracket probe.
`func([])` can call a contextual name with one empty array, while
`func ([])(` opens a bracket declaration and `export ([])` alone marks a
family. See CoD v0.8.8 [Type literals](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#type-literals)
and [Publication prefixes and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#publication-prefixes-and-module-defaults).

## Change a spelling or a grant

The five words excluded by [CoD v0.8.6 Source § Type names](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#type-names)
live in [Spelling](Spelling.cod). The lexer uses its byte comparisons.
[Parser](Parser.cod) can check a declared type name immediately.
[Formation](Formation.cod) can check a receiver argument once the selected
declaration establishes a type slot. Change extension permission on a
renamed receiver in Formation, where the grant on that spelling is known.
Spelling has no access to bindings.

After the grant check, a dotted receiver that omits the entire
application of a view with a known owner position gets a finding at
the [receiver spelling](../workloads/projects/types/BadCursors.cod).
A written `const owner` establishes a role even with a missing name.
A missing binder alone establishes none. In `[owner]` the word names
a type parameter. Empty brackets keep their own syntax finding.
This checks omission only. General arity and owner resolution remain
open under CoD v0.8.8 [Storage § Lexical records](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#lexical-records).

For a bodyless `data D <: A;`, `product_target` first checks the actual
spelling of D. A plain product can receive the contribution in its
[defining file](../workloads/projects/README.md#keep-constructor-labels-separate-from-arm-names)
or on an imported spelling. Local synonyms have been collected at
this point. A forward chain can reach the mutable local product by
its full defining key. A new synonym of a foreign product cannot
borrow another name's grant. The parent needs only to be visible.
This path covers plain products and plain abstract parents.

The [readonly accessor fixture](../workloads/projects/README.md#locate-a-readonly-accessor)
exercises `const func T.@name()`. The routine retains the short receiver,
the `@` and the identifier separately. The reader requires an empty input
list and checks the receiver grant. Writable accessor heads and
production member lookup and execution remain open.

The [seed](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/Seed/Select.lean) selects an exported readonly `@name`
function on the receiver's type. A stored field of the same name
conflicts during formation. Only an array has an intrinsic `size`.
A borrowed record or array passes its readonly loan, evaluating any
subscript once. A flat product received as a parameter, local value,
lexical value slot or direct call result supplies its value once.
The [C emitter](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/Seed/Emit.lean) keeps that copy live through the call
and cleanup. It checks the displacement of the product and each field
before graph loads can read it. The receiver grants no allocation and
only a bits result leaves the call.

This subset of [member selection](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#member-selection-and-receiver-access)
covers flat receipts of words, numeric brands and enum tags. A nested
product can supply a projected flat field. Lending the whole nested
value, arbitrary receiver expressions and writable accessors remain open.
The two `byte_length` accessors on `Bytes` and `ByteSpan` exercise the
borrowed array and flat value paths.

For the [v0.8.8 byte operations](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Bytes.md#moving-between-endpoints),
the seed can extend the selected catalog `(+)` and `(-)` with ordinary
functions of two distinct UInt64 brands returning one branded word.
The [reader](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/Main.lean) carries the original rank through a prefix
or separate publication mark. [Formation](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/Seed/Form.lean) checks
the import grant and merges the contributions to the operator family. Two paths to one
definition agree. Two different bodies for one operand pair conflict
even without a call.

For `past - first` on two offsets the intrinsic result is still an
offset. For `past - count` on an offset and a length, [selection](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/Seed/Select.lean)
uses the ordered operand types and passes the two evaluated values to
the selected body. The expected result cannot select a different
method. Symbolic renames, general numeric promotion and mixed compound
assignments remain outside this seed subset.

[Revision](Revision.cod) coordinates a full read. Its `parse_source`
calls `collect` once to fill the unit and receive the head of the saved
chains in the same owner. Formation runs even when that head is null.
With chains to group, [Vocabulary](Vocabulary.cod) translates the formed
operators to the ranks consumed by [Grouping](Grouping.cod). The parser
uses Grouping to build chains and depends on neither Formation nor
Vocabulary. An [outline](../workloads/declarations/README.md#discover-requests-before-dependency-lookup)
can stop after collection. The draft stays private to the parser.

This [dependency cut](../design/Parsing.md#separate-the-compiler-modules)
leaves the recursive grammar together. To change which file supplies a
request, follow `discover` in [Discovery](Discovery.cod). A confirmed
project candidate can conflict with the distribution. Only a failed
child adds a dependency path. Either outcome can explain an absent
explicit selection under its written receiving name.
For [a free inclusion](../workloads/projects/README.md#trace-a-failed-symbol-selection-through-rating),
`include_free` checks actual bindings first. On a miss, either symbol
selector can account for the name, including `symbol from` and a
written short member selection. This diagnostic use never inserts a
member. For a [refused group from an available provider](../workloads/projects/README.md#distinguish-a-withheld-free-symbol-from-a-cap-member),
only a unique free requirement under its original spelling explains
that omission. The same kind and contract check applies to an admitted
binding. A direct member keeps its declaring cap. The reader still
requires the original free spelling for unqualified inclusion.
The project driver supplies reads and presence checks. Discovery owns
the acquisition records. Each collecting read has its own sequence of
answers, including failures. At formation, `deliver` checks the path
offset and on success supplies the readonly table and this request's
parent access together through `here found`. It has no
access to the receiving scope.

To change what a renamed selection grants, follow `select_group` in
Formation. It checks the public spelling first. Before a clean child’s world
retires, Formation separately copies its private ordinary families, enums,
lexical records and plain products. A product must have a nominal binding
and the plain product shape. A shared default nominal form would also
admit unrelated types. A plain product can have managed fields, as in the
two links in Parser’s `Parameters`.
An eligible [parent interface](../workloads/projects/README.md#assemble-a-parent-namespace)
can select one by name on a public miss. Omission, wildcards and
`export from` stay on the public table. The copy grants no permissions of
its own. Formation has no file provider or acquisition set.
[Revision](Revision.cod) connects the two in `parse_source`. It checks
that `form` consumed all the file answers. The shared [prefix check](formation/Requests.cod)
keeps every `std:` request in Formation.

## Reader survey for CoD v0.11.0

Can an author open the compiler, follow a dependency, break a selection
and then inspect the earlier read after repair? The shared reader keeps
the entry and all reached syntax together. See the [same-path edit and
cost comparison](#full-revisions-through-the-last-project-visit).
The earlier survey below used a reader that released each child tree.

### Recheck the compiler after the call and list changes

Use [3495a94](https://github.com/e-wrks/cod/tree/3495a946f8f661c791b0e4fdefd345d619ed1037)
for both reader and inputs in this coverage check. The earlier
[5f3e534 survey](#separate-source-reads-from-publication) defines the
file sets and distinguishes a clean outline from a clean project.
The disposable caller again used [read_bytes](Files.cod), a fresh
pcl session per outline and a fresh 32-bit tree per project.

| Inputs at 3495a94 | Files | Source bytes | Clean outlines | Clean project entries |
| --- | ---: | ---: | ---: | ---: |
| Compiler | 54 | 868,369 | 54 | 54 |
| Example entries at any depth | 41 | 161,578 | 41 | 41 |
| Other `examples/*/*.cod` | 63 | 814,576 | 63 | 63 |
| Below `bundled/` | 67 | 296,199 | 67 | 63 |

All 225 project entries reached the source end. The four exceptions
remain the project copies of cod/operators, containers/interfaces,
string/Output.cod and string, with 10, 9, 10 and 13 findings respectively.
In another 67 entries each installed selector failed only at the
deliberately absent public name. Neither observation establishes
execution of a library, access by filename or coverage of every export.

The [compiler edit](#follow-a-damaged-compiler-dependency) now reaches
420 file requests among 84 texts in each tree. After all three reads,
the caller followed each link, checked the written path between the
quotes against the requesting revision and located the provider
in that same document. All 420 requests succeeded before damage and
after repair. The damaged read has 318 available and 102 failed
requests. Its 40 errors in 38 files still identify the three uses,
the shared declaration and 36 dependency paths described below.

### Compare the readers on the same inputs

Translate [24ee906](https://github.com/e-wrks/cod/tree/24ee906147733bf9e4854310bc5e7ee94c5ae456)
and 3495a94 with the same independently verified Lean 4.37.1 seed
from [3052201](https://github.com/e-wrks/cod/tree/30522016b69e9f11a0f28937a90990b2b9cb58df)
(executable SHA-256 prefix `42992668`). Run each reader on both sets
of prepared compiler edits. Compare the two CPU columns **within each
row**. Input sizes, source positions and the work of reading the graph
differ between sets.

| Inputs | Read | Bytes read | CPU ms 24ee906 | CPU ms 3495a94 | Peak bytes | Live after call |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| [839b0a5](https://github.com/e-wrks/cod/tree/839b0a589d1802f4def1a0692bf4dc408bfdd769) | Original | 944,509 | 181.866 | 183.367 | 4,722,138 | 1,251,164 |
| 839b0a5 | Damaged | 944,640 | 179.636 | 179.154 | 5,746,271 | 2,600,996 |
| 839b0a5 | Repaired | 944,640 | 183.867 | 184.850 | 7,323,278 | 3,852,144 |
| 3495a94 | Original | 1,055,465 | 202.398 | 204.131 | 5,591,618 | 1,477,900 |
| 3495a94 | Damaged | 1,055,596 | 198.368 | 199.181 | 6,804,127 | 3,111,116 |
| 3495a94 | Repaired | 1,055,596 | 200.771 | 206.457 | 8,702,878 | 4,589,000 |

The reader reuses compiled CoD rules across fresh sessions. There is
no separate runtime grammar construction. The same [three-result
workload and accounting](#cost-with-three-results-live) below used
GCC 14.2 at `-O1`. Here each CPU figure is the median of three means
of five sequences, alternating which reader ran first. The two readers
agreed on tracked backing in every row and returned to zero after each
sequence. Both made 96 open attempts on each older read and 97 on
each newer one, with 84 bodies read. Separate captures of the three
message buffers matched byte for byte between readers on each input set
(0, 8,760 and 0 bytes). These measurements include prior live trees and
messages. They give no bound for retaining every dependency's syntax.

### What an editor or command still needs

* The editor can now follow the request after repair and inspect the
  earlier provider's grouped syntax, denial sites and selected findings.
  The project caller can discard its original message builder. The
  reader does not publish a partial collection on a checked departure.
* [List recovery](#where-collection-still-stops) has improved since the
  initial inventory. A damaged positional clause and a committed
  delivery have different evidence. At 3495a94 a missing `]`
  before the `)` in `inspect(g() where [N -> A)` stopped collection.
  [The next change](../workloads/projects/README.md#recover-a-name-after-the-call-clause-is-certain)
  leaves that close with its caller. A bare EOF still differs. In a
  statement, `init(res_var) where [Item]() where [N -> W]` can still
  stop at the first `where`. The same two calls inside `inspect(...)`
  read through. The reader cannot use lookup to retry an ambiguous
  parse.
* Both [command entries](../design/Building.md#one-compiler-two-entries)
  still need integration. On 3495a94, selecting `argv` or `exit` alone
  with `using "os"` opens the installed file but fails at 1:12. The
  matching seed refuses those selections too. The production reader
  now [selects both published names](../workloads/projects/README.md#select-the-launch-arguments-in-a-dependency)
  from the installed builtin. Reading the [dependency](../workloads/projects/types/RequireOperand.cod)
  establishes no runtime argument vector. See CoD v0.11.0
  [Host modules](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#host-modules).
  A [clean project read](../workloads/projects/README.md#distinguish-read-failures)
  permits checking. A damaged entry, failed dependency or I/O failure
  must stop both commands before launch or publication.

### Separate source reads from publication

The [5f3e534 survey](https://github.com/e-wrks/cod/tree/5f3e534000c6a6e3c11829dec3674995c64202d0)
and a fresh [a036cc7 archive](https://github.com/e-wrks/cod/tree/a036cc7cc8788998c9155ac012d237beb040ff2f)
have identical compiler, bundled and example sources. Each used its
own independently built Lean 4.37.1 seed (executable SHA-256 prefixes
`a14a62f4` and `14025909` respectively). The observations and rendered
messages matched byte for byte.

| Input set | Files | Source bytes | Clean outlines | Clean as project entries |
| --- | ---: | ---: | ---: | ---: |
| All compiler sources, including [Identities](Identities.cod) | 54 | 782,012 | 54 | 54 |
| All example `__main__.cod` entries, including nested entries | 41 | 149,979 | 41 | 41 |
| Other modules matching `examples/*/*.cod` | 63 | 738,284 | 63 | 63 |
| All sources below `bundled/` | 67 | 295,926 | 67 | 63 |

Each outline used [read_bytes](Files.cod), the CoD line index and a
fresh pcl run for [read_outline](Parser.cod). A clean outline required
success at the source size with an empty finished bundle. Separately,
each `read_project` used a fresh 32-bit tree, the repository root and
`bundled`. All 225 entries reached a checked end of input. Clean means
the call succeeded, the revision passed `parsed_cleanly` and the
message buffer stayed empty.

A third caller selected `DeliberatelyAbsent` once per installed module
from a separate project entry, for example
`using "pcl/Rules.cod" DeliberatelyAbsent` or `using "pcl" DeliberatelyAbsent`
for a namespace. Each of the 67 reads completed and failed solely at
that selection with “published name”. This exercises access to the
provider's publication. It does not enumerate its exports or execute
its implementation.

The four project-entry failures are reproducible by passing the literal
`bundled/…` path to `read_project`. All four outlines were clean.

| Project entry | Findings | First cause and consequence |
| --- | ---: | --- |
| [cod/operators](../bundled/cod/operators/__modu__.cod) | 10 | At 2:18 the fixity for `(+)` needs a local family. The project copy has none of the ten intrinsic catalog families. |
| [containers/interfaces](../bundled/containers/interfaces/__modu__.cod) | 9 | At 13:6 `data String <: Hashable` requires a local or imported plain product. The same applies to UInt32 and UInt64. Their receiver and export checks also fail. |
| [string/Output.cod](../bundled/string/Output.cod) | 10 | At 24:6 `data UInt64 <: DisplayRenderable` has no such product. String, both DiagnosticRenderable declarations, exports and receivers also fail. |
| [string](../bundled/string/__modu__.cod) | 13 | Relative `./Output.cod` reaches that same project-side failure. The entry reports the failed dependency, lacks the required String import for `Iterable[Rune]` at 12:6 and rejects the receiver at 23:20. |

Keep these controls when replacing the current [source roles](Project.cod).
A project filename grants no intrinsic authority. The installed-side
exceptions for rendering, Hashable and String traversal in
[formation](Formation.cod) are **implementation limits**. Under CoD v0.11.0
[Intrinsic dependencies](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#intrinsic-dependencies)
a privileged mechanism must be builtin. A replaceable default must use
operations available to other packages too. The [two-root reader](../design/Packages.md#migrate-the-current-readers)
rejects competing providers at committed requests. It does not resolve a
complete package inventory or activate replacements.

### Follow a damaged compiler dependency

Use the [three prepared roots](../workloads/projects/prepare.sh) with
`compiler/Project.cod` as entry. The edited roots each add a local
Grammar in TokenReader and Selections. Damage changes three uses of
`@reject` in TokenReader to private `@active`. Repair restores just those
uses. Each read retained 84 distinct texts with lines and 417 file
requests. Original and repair had 417 available routes and no errors.
The damaged read had 317 available and 100 failed routes.

The damaged report had 40 errors in 38 files. Three denials at 21:17,
65:25 and 68:21 in [TokenReader](TokenReader.cod) link to
[Parsing](../bundled/pcl/Parsing.cod) at 33:10. One definition-side
session error links back to all three uses. The provider stays usable.
The other 36 errors each give one dependency path. The entry's path
runs through Revision and Parser to TokenReader. The visitor saw the
same routes, locations and messages with the 8beae65 and a036cc7
readers. Those runs predate [retained dependency syntax](#full-revisions-through-the-last-project-visit).

### Cost with three results live

Each sequence kept the original, damaged and repaired trees (32, 64
and 32 bits) and their three message buffers. After repair the caller
checked all three entry revisions for completion and the respective
clean, failed and clean results. Each sequence released all tracked
backing. The table compares the same work within each row using
[8beae65](https://github.com/e-wrks/cod/tree/8beae65b068b342fbcc4ea76e53d8ca35a14298f)
(`ddedc134`) and a036cc7 (`14025909`). Both used the same CoD reader
sources with different seed translations.

| Input snapshot | Read | Bytes read | CPU ms 8beae65 / a036cc7 | Peak bytes | Live after call |
| --- | --- | ---: | ---: | ---: | ---: |
| 5f3e534 | Original | 968,835 | 187.113 / 169.197 | 4,511,738 | 1,358,780 |
| 5f3e534 | Damaged | 968,966 | 182.946 / 167.545 | 5,643,575 | 2,866,428 |
| 5f3e534 | Repaired | 968,966 | 183.705 / 169.004 | 7,378,310 | 4,225,192 |
| [839b0a5](https://github.com/e-wrks/cod/tree/839b0a589d1802f4def1a0692bf4dc408bfdd769) | Original | 944,509 | 183.992 / 175.217 | 4,469,322 | 1,241,348 |
| 839b0a5 | Damaged | 944,640 | 178.327 / 175.075 | 5,483,639 | 2,578,460 |
| 839b0a5 | Repaired | 944,640 | 184.986 / 174.947 | 7,047,926 | 3,819,792 |

Linux x86-64, GCC 14.2, `-O1`. Mean process CPU time over five
sequences by `clock()` around each `read_project`, including file reads
and reporting. There were 97 open attempts per read on 5f3e534 and
96 on the older inputs, each with 84 successful opens and 84 bodies
read. The two translations agreed on peak and retained bytes in every
row. Counts track requested backing sizes at generated reallocations
and frees, including prior live results. They exclude stack, allocator
overhead and native file internals. They cannot establish process RSS
or a speed comparison with a hand-written implementation.

### Full revisions through the last project visit

For [#829](https://github.com/e-wrks/cod/issues/829),
[6af453e](https://github.com/e-wrks/cod/tree/6af453e826e2ca3672a69a56ebef0989354036ce)
keeps the syntax behind both routes in [Main.cod](../workloads/projects/graph/Main.cod).
The [project visitor](../workloads/projects/Read.cod) follows them after
repair. A separate same-path caller replaced only `low/Math.cod` at
each entry open. For each release order, the four reads used the
original rank, changed rank, damaged definition and repair. Each read
acquired four bodies through the bundled file API. Both Main and the
unchanged helper gave 14, then 10. The damaged provider recorded two
initializer errors and retained the final return. Neither client could group
the operation. Repair restored 14. The caller released the earlier or
later read and rescored the other without another open.

For the [three-read workload](#cost-with-three-results-live) fix
the **inputs** at [3dbdee1](https://github.com/e-wrks/cod/tree/3dbdee1bfe067a963c00a02bd48e1a3948dc6e75).
Use its prepared Project, TokenReader edit and repair. Compare three
**readers** on those same files. The first released child trees with
their bindings. [4fbcf3a](https://github.com/e-wrks/cod/tree/4fbcf3a9e6646aa179ad4c4f4a04ce865f79148e)
separated the worlds and still released the child trees. The last
reader keeps all reached revisions, including failed ones.

| Reader | Read | CPU ms | Peak bytes | Live after call |
| --- | --- | ---: | ---: | ---: |
| 3dbdee1 | Original | 209.867 | 5,620,194 | 1,482,028 |
| 3dbdee1 | Damaged | 205.480 | 6,836,423 | 3,120,204 |
| 3dbdee1 | Repaired | 210.067 | 8,740,542 | 4,602,216 |
| 4fbcf3a | Original | 215.793 | 5,535,565 | 1,466,732 |
| 4fbcf3a | Damaged | 209.727 | 6,761,906 | 3,084,364 |
| 4fbcf3a | Repaired | 214.461 | 8,620,073 | 4,551,080 |
| 6af453e | Original | 210.171 | 14,785,878 | 14,186,148 |
| 6af453e | Damaged | 209.535 | 36,428,441 | 36,127,644 |
| 6af453e | Repaired | 214.343 | 50,914,530 | 50,314,640 |

On Linux x86-64 with GCC 14.2 at `-O1` and seed `f57f599c`, rotate
which reader runs first and take the median of three five-sequence
means. Time each `read_project` by process CPU clock. Each call made
97 open attempts and collected 84 bodies, totaling 1,057,944 bytes for
the original and 1,058,075 for each edit. After all three reads the
message buffers matched byte for byte across readers (0, 8,760 and 0
bytes, 40 errors on the edit). Peak and live bytes count requested
runtime backing, including earlier results and messages, with the
same exclusions as above. Each sequence returned to zero. The growth
buys access to 83 dependency trees per read. The earlier readers
delivered less, so this comparison cannot establish performance against
a hand-optimized implementation delivering the same result.

### Keeping the selected issues after parsing

Fix all **inputs** at [3ad08698](https://github.com/e-wrks/cod/tree/3ad086987aca649055bd35071601230611410b8d)
and prepare its [edits](../workloads/projects/prepare.sh). Compare that
reader with [093f6a54](https://github.com/e-wrks/cod/tree/093f6a54425471e04773812bd44f0dcf8829a8a6).
Both append the same reports during the read. The second also leaves
enough structured evidence to [render them again](../workloads/projects/README.md#replay-a-completed-read)
after the builder and parse runs retire. These reads are independent,
unlike the earlier three live results.

| Input | Owner bits | Peak bytes before → after | Live bytes before → after | CPU ms before → after |
| --- | ---: | ---: | ---: | ---: |
| `compiler/__modu__.cod` | 32 | 14,842,197 → 14,842,205 | 14,240,504 → 14,240,512 | 997 → 1,026 |
| Same | 64 | 22,594,053 → 22,594,749 | 21,992,360 → 21,993,056 | 1,027 → 1,028 |
| `damaged-reader/compiler/Project.cod` | 32 | 14,567,383 → 14,572,887 | 14,239,216 → 14,244,888 | 959 → 1,021 |
| Same | 64 | 22,319,285 → 22,326,909 | 21,991,784 → 21,999,408 | 972 → 1,004 |

For each width also read the original and broken Math graphs, the two
private clients together, the bracket edits and an absent entry. Across
the 14 calls, the two output streams matched byte for byte (28,146
bytes, 164 error headings plus the two missing-entry messages). On the
32-bit broken graph retention added 392 live bytes. With two clients
naming the private declaration it added 688.

Linux x86-64, GCC 14.2 at `-O0`, matching seed `a8cb9331`. Count the
requested bytes of generated frame and region backings at each resize
and release, excluding allocator overhead, native buffers and stack
locals. Peak includes rendering and sending the initial output. Live is
after the sending helper returns with only the tree held. Each release
returned the count to zero. CPU time is the median of three process
clock samples through that first visit, starting at the first allocation.
The timings include the measuring hooks and exclude replay. The earlier
reader lacks that later operation.

### Released forms beyond the earlier survey

- [Direct initialization](../workloads/projects/README.md#read-a-direct-bits-installation)
  retains the block or constructor arguments. In `effect init::@s <- value`,
  `init` names the cap. The Progress client also executes the two
  installation forms through the seed.
- [Borrowed nested regions](../workloads/projects/README.md#retain-a-borrowed-region-field)
  retain the target qualifier, declaration, existing child or transfer,
  and both field policies in `assemble`. A complete qualified field path
  ending at a comma or close gets an unqualified-name diagnostic and
  remains a rejected path. A semicolon or incomplete path can still
  terminate collection. This covers source structure, leaving placement,
  policy checking and region transfer execution open.
- [Reference identity](../workloads/projects/README.md#recognize-a-saved-diagnosis)
  groups at 1200 and preserves both words in `is not`. The [bundle visitor](../workloads/bundles/Review.cod)
  distinguishes two separately registered snapshots with identical
  contents. Seed execution here needs nonempty records of the same
  nominal type with a proven common owner.
- The [builtin catalog](../bundled/cod/lang/__modu__.cod) declares Iterable
  and UUID. [RequestId](../workloads/projects/types/RequestId.cod) reads
  through the ordinary uuid defaults. [Issued](../workloads/projects/types/Issued.cod)
  executes named and positional construction through the builtin,
  TypeId conversions and a reordered product pattern. The five compiler
  brands do not yet assign stable keys to declarations. Full native
  execution of the uuid library and general checking of iteration
  remain open.

These are observations of the shared source API and individual seed
clients. The production commands still need to reject a failed read
before launch or publication.

## Released syntax and current limits

The earlier baseline is [CoD v0.8.8 Source](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md). This table describes exercised forms. Each row leaves further language work, including checks after syntax.

| Area | What the reader retains | Boundaries |
| --- | --- | --- |
| [Words and literals](../workloads/projects/README.md#check-escapes-in-runtime-text) | Unicode names, symbol names, [complete symbolic runs](../design/Parsing.md#recognize-the-complete-dot-spelling), [dot tokens and numerals](#read-a-dot-or-a-numeral), adjacent signed literals after grouping, ordinary and triple-quoted text, module, [type, constructor and field](../workloads/projects/README.md#locate-a-type-doclet), [enum member](../workloads/projects/README.md#read-the-ascii-member-table), routine, [free variable symbol](../workloads/projects/README.md#select-the-writer-hooks-by-default), [cap and direct member](../workloads/projects/README.md#keep-the-current-parse-session-private), [knowhow head](../workloads/projects/README.md#select-a-knowhow-operation-for-grouping) and [knowhow operation doclets](../workloads/projects/README.md#keep-the-rune-comparison-doclets-separate) | Runtime escapes are validated. Numeric conversions, decoded values, Rune cardinality, general documentation positions and quoted type-level code remain open. |
| [Selection](../workloads/worlds/README.md#check-publication-and-lifetime) | Explicit names, [parent access to ordinary families, enums, lexical records and plain products](../workloads/projects/README.md#assemble-a-parent-namespace), grouped requests, [module wildcards](#select-a-complete-public-table), aliases, publication marks, re-exports, [bare nominal defaults](../workloads/worlds/README.md#select-one-public-type-spelling-by-default) such as `default { Unit }` or `default { Routine }`, nested sum constructors, explicit enum selections and [omitted selectors for named enum defaults](../workloads/projects/README.md#select-the-default-ascii-names) and [nested `{..}` for enum and sum members](../workloads/projects/README.md#select-all-members-of-ordering), [variable](../workloads/projects/README.md#retain-the-path-policy-symbol) and [procedure symbols](../workloads/projects/README.md#read-the-installed-reuse-policy), cap members, [independent knowhow head and operation defaults](../workloads/projects/README.md#select-the-scalar-head-and-operation) and [the shared equality requirement, unary fallback and three implementations](../workloads/projects/README.md#share-the-existing-equality-family) | Synchronous roots, a limited operator catalog and selected `std:io`, `std:exceptions`, `std:os-storage` and `std:text-storage` heads. No general packages, declaration cycles, UUID generation or module wildcards on `std:`. [UUID](../workloads/projects/README.md#keep-constructor-labels-separate-from-arm-names) selects the existing equality family through its head and [defaults the operation](#resolve-default-groups-on-the-outgoing-table) for consumers. |
| [Declarations](../workloads/projects/README.md#follow-the-defining-type) | Products, sums including [a three-mode element binder](../workloads/projects/README.md#read-the-installed-maybe-family), [enum codes and aliases](../workloads/projects/README.md#read-the-ascii-member-table), arrays including [the VectorCells family and raw pointer syntax](../workloads/projects/README.md#read-the-installed-backing-declarations), [pointer formals, raw pointer locals and results](../workloads/projects/README.md#read-the-two-fixed-extent-requests), brands, transparent aliases, [lexical records and ordinary view inputs](../workloads/projects/README.md#retain-both-loans-in-a-revision), region declarations, [zero- and one-input function types and both function variable heads](../workloads/projects/README.md#read-a-function-valued-variable-symbol), [functor-valued variables with a receiver owner](../workloads/projects/README.md#keep-the-receiver-owner-on-a-functor-valued-variable), [owning handle symbols](../workloads/projects/README.md#keep-an-owning-handle-on-a-symbol), [region symbols as owners of free ref and ptr targets](../workloads/projects/README.md#read-the-region-symbol-on-a-borrowed-target), ordinary and bodyless routines including [both procedure symbol heads](../workloads/projects/README.md#read-the-installed-reuse-policy), [parameterized abstract declarations and receivers](../workloads/projects/README.md#read-the-collection-interfaces), [readonly and writable short view receivers](../workloads/projects/README.md#read-the-string-iterator) and [private native handle constructors with optional throws](../workloads/projects/README.md#read-a-native-handle-constructor-with-a-checked-departure) | Nested named arguments in [field types](../workloads/projects/README.md#read-the-two-fixed-extent-requests), [formals and case receivers](../workloads/projects/README.md#read-nested-bucket-inputs), [make](../workloads/projects/README.md#separate-nested-construction-from-an-indexed-destination) and [brand backings](../workloads/projects/README.md#read-an-applied-brand-backing). Synonym and parent applications remain flat. Checking the substituted bits representation is open. Code assignment, alias checking, wider defaults, general inheritance and constructor resolution remain open. Procedure symbol declarations require a terminating semicolon. [Lexical procedure methods](../workloads/projects/README.md#check-a-lexical-procedure-method) admit flat named inputs with `export`, `default export` or no prefix. Each contribution needs extension permission on its spelling before it can mark the family. Grouped declarations, method matching, overlap checks and full family identity reports remain open. |
| [Contracts](../workloads/projects/README.md#read-the-generic-expression-drafts) | [Borrowed region parameters](../workloads/projects/README.md#borrow-a-region-by-name), type, view, cap and owner binders, [unary knowhow demands on routines](../workloads/projects/README.md#keep-the-equality-demand-on-find_slot), [parameter-local argument contracts and named view reception](../workloads/projects/README.md#read-an-action-parameter-with-a-local-contract), [flat applications in view annotations](../workloads/projects/README.md#receive-an-applied-view), named type defaults, [definition-context defaults](../workloads/projects/README.md#group-a-default-in-the-declaring-world) and [single-return caller defaults](../workloads/projects/README.md#locate-a-return-in-a-caller-default) on [unmarked formals](../workloads/projects/README.md#keep-the-owner-on-a-readonly-default), mode specializations, formal packs, action and function contracts, checked exits and incoming requirements | The [monad cases](../workloads/projects/README.md#read-all-three-binding-receivers) preserve distinct written callables. General family coverage and overload resolution remain open. Bare results can name a view binder from the same signature. |
| [Expressions](../workloads/syntax/README.md#group-after-reading-the-declarations) | [Located `is` and `is not`](../workloads/projects/README.md#recognize-a-saved-diagnosis) at fixed rank 1200 (reference identity and owner tests share syntax, checking remains separate), [direct, perform and behave symbol calls](../workloads/projects/README.md#keep-the-invocation-mode-on-a-symbol-call), [Labeled and positional call arguments](../workloads/syntax/README.md#keep-labels-on-ordinary-call-arguments), two-bound ranges with `..` and `..=`, prefix and infix operators including [Boolean words](../workloads/projects/README.md#group-boolean-words-at-the-operator-site), [the installed tree index](../workloads/projects/README.md#read-the-installed-tree-index), [the installed hash index](../workloads/projects/README.md#read-the-installed-hash-index) and [the extent manager’s selections](../workloads/projects/README.md#group-the-extent-manager-in-its-own-vocabulary), groups, field, call, bracket and annotation suffixes including [raw pointer erasure](../workloads/projects/README.md#read-the-raw-pointer-annotation), conditionals, cases, immediate full scopes, constructions with [a manager name or field after placement](../workloads/projects/README.md#keep-the-manager-with-its-construction) and [call clauses](../workloads/projects/README.md#keep-each-clause-on-its-call) | [Open and stepped ranges](#open-and-stepped-selectors) include saved expressions, calls, loop inputs and bracket selectors. [Mirrored patterns](#mirrored-slice-patterns) retain each written field. A bracket's head remains unresolved. Ordinary calls can label multiple supplied values and [request declared defaults](../workloads/syntax/README.md#visit-the-operands-around-a-default-request). A separate `where` clause accepts a nonempty list of names with optional labels. The reader recognizes purely positional lists in an expression list, control test, case subject, case guard, direct arm, formal default, named return, conditional result or single unnamed braced constructor input, at a supported ordinary group boundary, before `case` with a named subject at a statement boundary or before a [following brace in a full scope or grouped value arm](../workloads/projects/README.md#recognize-a-temporary-reception). A written `where` before [either brace form or a supplier with `=>`](../workloads/projects/types/Suppliers.cod) also works in module and CodeBlock statements, in full scopes and after standalone `behave`. These sites also keep the clause before a [separate named call](../workloads/projects/types/Placements.cod) such as `where(next)`, before a free or qualified symbol such as `init::@module` or a call such as `behave init::@reject()`, before another [`where [`](../workloads/projects/README.md#keep-each-clause-on-its-call), at a semicolon or at their own end (module EOF, adjacent `'}` in a CodeBlock, or a group close). In a full scope the current item, a statement value such as a return and a transfer source keep a written `where [N]` before the close, a semicolon, a brace or another `where [`. A [following receipt](../workloads/projects/README.md#keep-each-clause-on-its-call) stays separate. A separator before `where[i]` allows an indexed tail. An indexed transfer keeps its destination. See [positional clauses before another invocation](../workloads/projects/README.md#a-clause-before-the-next-call). Defaults on other signatures, default matching and evaluation, pipeline grammar and broader transfer combinations remain open. |
| [Statements and blocks](../workloads/projects/README.md#limits) | Module statements, single and full scopes, [direct named function tails](../workloads/projects/README.md#read-the-last-expression-of-a-function), fresh receptions, [local function holders and function result fields](../workloads/projects/README.md#receive-a-function-value), [positional and labeled case receipts](../workloads/projects/README.md#read-the-installed-subpath-arms), [typed local values](../workloads/projects/README.md#read-a-typed-local-value), [typed local references and fixed pointers](../workloads/projects/README.md#read-a-typed-local-reference), value and reference transfers, assertions, guards, loops, case arms, [local actions with optional placement](../workloads/projects/README.md#read-the-field-rules), payload and [name-only procedure installations](../workloads/projects/README.md#read-a-name-only-procedure-installation), [local procedure bodies](../workloads/projects/README.md#keep-a-local-method-on-its-installation), callbacks, [direct initialization places and braced throw](../workloads/projects/README.md#read-a-path-component-and-its-rejection), [positional throw](../workloads/projects/README.md#read-a-positional-throw), defer and [catch bindings](../workloads/projects/README.md#locate-a-typed-catch) | [Ordered handlers and optional finally](../workloads/projects/README.md#follow-a-second-handler-and-finally) on a try statement, including a located empty list for a missing clause at a statement end. [Deferred blocks](../workloads/projects/README.md#follow-a-deferred-block-through-its-own-handlers) can carry their own handlers. [Prepared calls](../workloads/projects/README.md#locate-the-final-deferred-call) keep the final invocation on the deferred statement. A [bodyless deferred handler](../workloads/projects/README.md#visit-deferred-failures-without-a-delayed-block) keeps its required catch and optional finalizer without a group. Local methods cover [empty or flat named inputs](../workloads/projects/README.md#read-the-inputs-of-a-local-method), a plain result and a block. Shared installation headers remain open. Throw and rethrow retain [written causes](../workloads/projects/README.md#construct-an-exception-with-a-cause). Matching, propagation and cleanup checks remain open. Opening triples such as `return { {{ v }} -> x }` are unsupported. The [module-level call decision](../workloads/projects/README.md#read-a-command-entry-as-source) for `proc(box).mark()` and `func(box).mark()` covers named calls and field continuations. A field alone still requires an explicit discard. |
| [Recovery](../workloads/projects/README.md#keep-the-missing-argument-in-its-slot) | Ordered findings and original byte spans for [each unavailable infix spelling](../workloads/projects/README.md#report-each-unavailable-operator), [missing mapping names](../workloads/projects/README.md#recover-either-side-of-a-mapping), missing enum codes, [missing outputs in function-valued result fields](../workloads/projects/README.md#receive-a-function-value), [local reference and pointer targets](../workloads/projects/README.md#read-a-typed-local-reference), [view annotations](../workloads/projects/README.md#read-an-action-parameter-with-a-local-contract), [missing routine bound targets](../workloads/projects/README.md#keep-the-marker-of-a-missing-bound), field types, [flat type application gaps](../workloads/projects/README.md#keep-a-missing-argument-on-an-applied-type) and [parameter types](../workloads/projects/README.md#keep-the-delimiter-after-a-missing-parameter-type), initializers, [installation payloads](../workloads/projects/README.md#preserve-the-installation-marker), transfer sources, [argument slots in calls and ordinary constructions](../workloads/projects/README.md#keep-the-missing-argument-in-its-slot), operands at separators or closes in calls and value brackets or before a closing group parenthesis, missing call and value bracket closes at a body brace, an enclosing list delimiter or a statement semicolon, [missing operands in final expressions](../workloads/projects/README.md#read-the-last-expression-of-a-function), [operands at statement delimiters](../workloads/projects/README.md#keep-the-rest-of-a-routine-after-an-incomplete-expression), [case guards, direct results and their operands](../workloads/projects/README.md#distinguish-bare-bars-from-incomplete-guards-and-results) and [either requirement term](../workloads/projects/README.md#recover-a-missing-requirement-after-a-bar) at supported boundaries | Recovery is local. An unfinished routine, a missing operand without a supported delimiter or an unclosed list can stop collection. Later declarations are then unavailable. General synchronization between damaged declarations remains open. |

[The installed collection interfaces](../workloads/projects/README.md#read-the-collection-interfaces), `string/Output.cod` and the complete [string entry](../workloads/projects/README.md#read-the-string-iterator) supply the supported builtin parent declarations. A selected builtin keeps its key while the receiving world combines those public contributions under all aliases, including a selection that precedes the first local contribution. The [path diagnostics adapter](../workloads/projects/README.md#add-the-path-diagnostic-to-a-selected-product) extends an imported plain product with a plain abstract parent. The parent key includes its package, original filename and name, keeping project and bundled definitions distinct. Only `Iterable[Rune]` carries an argument. The string entry needs an import grant on its spelling of `String` and the original `Iterable` in [cod/lang](../bundled/cod/lang/__modu__.cod). The interfaces and aggregate entries forward that same definition. The two-root check uses the installed origin and defining file. Package UUIDs, the required member check and array iteration remain open under [CoD v0.11.0 Intrinsic dependencies](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#intrinsic-dependencies). Its `Utf8WriteError` declaration selects the `std:exceptions` head `Error`. General inheritance order and implementation checks remain open.

[Routine](Syntax.cod) keeps the whole input list and the result marker.
`Routine.inputs` also covers native inputs, formerly on `NativeHead`.
`marker_kind` distinguishes an arrow, `yields` and the absence of a marker.
Native and [grouped constructors](../workloads/projects/README.md#keep-constructor-labels-separate-from-arm-names)
have empty result and marker spans at `inputs.past`. For a grouped
constructor, `methods` keeps the typed arm, its own inputs, arrow and
block. The reader currently accepts one such braced arm for an ordinary
`func` with the name of a local unparameterized product. Multiple arms,
value patterns, expression arms and explicit-result groups remain open.
On the caller side, [parenthesized construction](../workloads/syntax/README.md#keep-construction-arguments-in-caller-order)
retains supplied labels in source order. A labeled first written argument
on a type named `region` still takes the region option path and requires
a root block. If the list has no written values, a following root block
distinguishes explicit options from positional construction.

Only an ordinary named function or
procedure immediately followed by `->` can recover a
[missing parameter list](../workloads/projects/README.md#keep-the-result-arrow-after-a-missing-parameter-list).
A missing opener before actual parameters remains terminal.
Inside a written list a [missing parameter](../workloads/projects/README.md#keep-a-missing-parameter-in-its-list)
has an empty name at the comma and no type or callback. The reader
checks a preceding final pack before admitting another position.
A [leading colon](../workloads/projects/README.md#keep-the-delimiter-after-a-missing-parameter-type)
leaves a missing identifier there and still requires a type. Its target
retains the type site even when that site is empty.

[The four installed zip overloads](../workloads/projects/README.md#read-all-four-zip-generators)
retain a written `yields` group and flat applied routine bounds.
Explicit feedback and other handoff forms remain open.

[The string renderers](../workloads/projects/README.md#read-the-string-renderers) exercise simple named bounds on routine type parameters and ordinary free families in default groups. The private `std:text-storage` selections `result_in_scope` and `prepare_display_operands` are bootstrap linkage only. The installed path entry retains the bare policy declaration, installation and both matches in `subpath`. The [path join](../workloads/projects/README.md#publish-the-selected-path-operator) receives the extended `(/)` family at its defining rank. A symbolic routine alone with no selection or local fixity supplies no infix. Its two OS lookup failure families are also bootstrap linkage. Checking the bounds, selecting implementations and running the collectors remain open.

[Reader.cod](grammar/reader/Reader.cod) defines `leading_doclet`.
The declaration, member, variant, cap member and knowhow operation
readers decide whether to call it and where to attach the result.
A triple-quoted expression remains text. The doclet reader saves
the extent in the syntax owner before advancing. In an allocation
failure trial, a deferred caller saw the original token and offset.
Taking the token before saving it exposed the next word in that
cleanup. `Reader.retain` uses the same private operation to save the
current span in the session owner without advancing.

For [knowhow constraints and operation families](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#knowhow-constraints-and-operation-families),
[Names.cod](grammar/binders/knowhow/Names.cod) supplies three operations
through the [knowhow entry](grammar/binders/knowhow/__modu__.cod).
The declaration reads the first name before deciding whether an inner
`[` starts an applied pattern. Otherwise it finishes the list. A trailing
comma adds no name. A second name after a cap parameter fails at that
name. A demand and either list in a relation can use the complete
reader. Their callers decide which names have a type role.

For [publication prefixes](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#publication-prefixes-and-module-defaults)
the declaration decides when `default export` applies. The
[reader entry](grammar/reader/__modu__.cod) supplies `default_mark`.
Equal endpoints leave the link null without allocating. A written prefix
keeps the bytes from the start of `default` through the end of `export`,
including intervening trivia. A cap reader saves the prefix after taking
the cap name. When that allocation failed in a cleanup trial, the caller
still saw the next token. A module's `default {}` uses its own list rule.

A [knowhow doclet](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#module-and-definition-doclets)
attaches after the head closes. The reader recognizes a cap parameter
or a bodyless first operation as evidence of a requirement. It still
classifies empty plain heads and heads with only bodies as implementations.
A doclet before such an implementation or a `defaults` or `reduces` rule
gets a finding at the written name. This limit leaves the following
definition free to carry its own doclet.

[The ordering vocabulary](../workloads/projects/README.md#resolve-the-two-ordering-mappings) exercises binary knowhow heads, a diagonal reduction with one operation mapping and a fallback over the same ordered pair. Formation copies the prerequisite and mapped keys with the head. General patterns, substitution and operation-only evidence remain open.

An explicitly imported symbolic operation can receive a [standalone overload](../workloads/projects/README.md#select-a-knowhow-operation-for-grouping) on that spelling while keeping its declaring head and fixity. This grants no implementation evidence.

[Symbolic defaults](../workloads/projects/README.md#select-a-knowhow-operation-for-grouping) can precede a re-export. Expanding a default uses the published spelling and the same defining key and rank as explicit selection. See CoD v0.8.6 [Selecting user-defined infix operators](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Modules.md#selecting-user-defined-infix-operators).

See the current [name and body rules](#reserved-words-and-body-openings).

The reader adopts the CoD v0.8.6 list rule. One trailing comma is accepted in a nonempty [comma-separated list](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#comma-separated-lists), including index arguments and static array elements. At equal rank an [infix groups before an adjacent prefix or postfix](https://github.com/e-wrks/cod-lang/pull/177). [`export data default {}`](https://github.com/e-wrks/cod-lang/pull/179) publishes the empty product. The [current entry sample](../workloads/projects/README.md#entry-coverage) covers the seven static array sites in the unchanged inputs.

An ordinary named routine with an arrow result or an omitted result can recover from [`where` introducing its binders](../workloads/projects/README.md#read-declaration-binders-after-a-misplaced-where).
The diagnostic retains the introducer site and the routine keeps the binders.
At the first clause position after a call the reader can [suggest `where` for a misplaced `forall` or `∀`](../workloads/projects/README.md#suggest-where-at-a-call).
These checks leave other declaration heads, repeated misplaced introducers
and competing indexed suffixes outside their scope.

Once a call clause is established, a [missing generic argument](../workloads/projects/README.md#recover-a-name-after-the-call-clause-is-certain)
between commas has no binding. Before a written arrow the empty argument
keeps its binding. A missing label stays with the arrow at a comma,
close or enclosing statement end. At that end or before an enclosing
`)` the list also reports its own missing `]`. A trailing comma creates no additional argument.
An initial `[-> S]` now keeps the missing actual and the label.

[Selection recovery](../workloads/worlds/README.md#recover-a-selection-before-formation) removes requests from abandoned alternatives before formation. [Vocabulary](Vocabulary.cod) compares the significant decimal digits of ranks before mapping them to pcl rows. [Grouping](Grouping.cod) consumes the saved chains once. The [two vocabularies](../workloads/worlds/README.md) give 14 and 10 for the same `a ⊗ b + c` at 1450 and 1550. A renamed re-export preserves the original family. The [installed path writes](../workloads/projects/README.md#group-the-path-writes) use five private operator families. Unused conflicting bindings still fail. `甲⊗+乙` keeps one operator token.

An ordinary `Call` retains its own [parentheses](../workloads/projects/README.md#keep-the-missing-argument-in-its-slot)
in `label`, through the close or up to the insertion site. The call's
extent can also include a clause and supplier. For `PerformCall` and
`BehaveCall` the label continues to identify the verb.

The [grouped owner projection](../workloads/projects/README.md#separate-a-projected-owner-from-a-delivery-label)
`(cb -> state)` in an ordinary operand or a delivered value retains a `Group`
around an `OwnerProjection`. Its child is a simple name. Its `label`
covers the arrow and `placement` the owner name, possibly empty on
the inner close. Each additional enclosing pair retains its own group.
An outer argument can have its own arrow and label.
Wider receiver expressions and owner and permission checks remain open.

An [explicit operator call](../workloads/projects/README.md#keep-each-clause-on-its-call)
such as `(<|>)(p,q)` retains an `OperatorName` expression. Its extent
includes the parentheses and its label covers the symbol. Grouping checks
a user-defined symbolic spelling in the completed infix vocabulary.
[Explicit negation calls](#explicit-negation-calls) use fixed spellings. For `([])`,
`([]<-)` and `([]=)` it asks whether the completed scope contains the
corresponding free family. These operations need no infix rank. The call still
has [ordinary postfix rank](../workloads/syntax/README.md#group-after-reading-the-declarations).
This form requires an operand position and a following argument list,
ignoring trivia. The qualified form checks the head separately. Isolated
operator values remain open. A free [explicit transfer call](../workloads/projects/README.md#read-a-path-component-and-its-rejection)
uses the same postfix rule. The fixed `<-` spelling is available even
without a selected author method. [Transfer § Selecting the operation](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Transfer.md#selecting-the-operation)
still requires checking the operands and any derivation.
[Returning a point](../workloads/projects/README.md#return-a-transferred-point)
keeps `out <- input` as one expression under `return`, including when
the source is missing. The same payload position admits a transfer in
a value initializer. A statement destination still ends before the
written marker. A [named result](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#lexical-record-results)
can receive that expression before its delivery arrow. A
[case guard](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control)
uses the same expression boundary. The [byte reader](../workloads/projects/README.md#keep-the-byte-readers-guard-with-its-case-arm)
keeps a written bar separately from the optional predicate. Only a
started expression can owe an operand. If the transfer lacks a source,
the missing operand leaves the arrow for the enclosing rule.

The argument in [ReadPoint](../workloads/projects/README.md#return-a-transferred-point)
can supply a transfer with or without a label. A leading arrow still
requests a default. An arrow after `out <-` follows a missing operand
in a supplied expression. This also preserves the ordinary checks on
a callback header after a call. A value bracket takes the expression
directly too. In [Midpoint](../workloads/projects/README.md#keep-a-transfer-after-a-missing-source),
the transfer is the index of `lines`. When the bracket itself is a
destination, any following assignment marker belongs to the surrounding
statement. Interpreting a bracket head as a type or a value is separate.

[ChoosePoint](../workloads/projects/README.md#return-a-transferred-point)
uses a transfer directly in `if` branches and direct case arms. The
same expression positions as for positional call clauses admit it,
including defaults, control tests and case subjects. After a written
arm arrow, deleting the entire direct expression up to the next
semicolon or closing brace leaves a zero-width `MissingArmBody`
in a statement case and `MissingArmResult` in a result case.
An empty written block still has its own braces. Deleting only the
right operand of a transfer keeps that operation.

In [a case subject](../workloads/projects/README.md#distinguish-bare-bars-from-incomplete-guards-and-results),
an operator can leave its operand missing at `of {`. The two significant
tokens belong to the enclosing case. In `active <- on of {` the
operand is `on`. Deleting it leaves a gap at `of`. At the beginning of
the subject that same pair leaves a zero-width `MissingSubject` at
`of` in statement and expression cases.

Every `case` introduces a match. Each nested subject takes its own
arm list. No lookahead for a call named `case` is needed. A symbol can
supply a direct read in the
[path policy](../workloads/projects/README.md#retain-the-path-policy-symbol)
or a [call to the selected procedure](../workloads/projects/README.md#match-the-installed-level).

The [syntax client](../workloads/syntax/__main__.cod) isolates
`case @transfer.lookup(child) of` from the v0.11.0
[handwritten graph transfer](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/GraphTransfer.md).
The [complete example](../workloads/projects/types/LinkGraph.cod) selects
the nondefault `@transfer` symbol from the installed language catalog
and reads the [initialization formal](../workloads/projects/README.md#read-an-initialization-destination)
and both arms. This provisional binding carries no source contract.
Selection supplies no live session or readiness proof. The Lean seed
still rejects this selection.
The [reference group](../workloads/projects/README.md#reserve-the-slots-of-a-reference-group)
keeps one ordered list of typed slots and a single body. A comma
after a typed `ref` also distinguishes a misplaced group from a
receiver arm. In `ref a:, b:Node in , {` each comma keeps the gap
in its own slot. The second type ends at the written `in`, before any
trivia leading to the absent owner. Outside a case head the typed
[standalone declaration](../workloads/projects/types/CreateNode.cod)
`ref node:Node in arena;` has no initializer. Inserting `=` before
the semicolon leaves a located missing initializer. Without either
token the adjacent `create(node)` still starts a separate statement.
A symbol or ordinary name can begin the next statement after
`make Link in D`. In the miss arm the symbol starts the registration.
In the two-node group the second reservation and first `init` follow
without separators. A written `by self.reuser` stays with the placement
and `is` can still continue the expression. An exception construction
still requires its arguments or fields.

In a [case pattern](../workloads/projects/README.md#match-the-installed-level),
digits and an adjacent minus have one head span. The digits, a written
colon and the numeric type name have their own ranges. The head can
be parenthesized and guarded. Type context, brand requirements and
range checks belong to later checking. If an unterminated direct arm
result precedes `-1 ->`, the reader can consume the minus as subtraction
and stop at the arrow. A semicolon or braced result separates the arms.

In a [case receiver](../workloads/projects/README.md#receive-a-tally-slot-and-a-byte),
`ref` or `val` followed by a name gives the mode and binding separate
sites, with or without parentheses. Either word alone can still name
a pattern. A written colon retains the type use, including an empty
type at the arrow, guard bar or closing parenthesis during recovery.
At the same boundaries, a missing owner after `in` has its own empty
name span. The type ends at `in`, before any following trivia.
`raw ptr candi` keeps the separate `raw` and `ptr` sites. Checking the
type test and the access available in the guard and body remains open.

The [tally audit](../workloads/projects/README.md#receive-a-tally-slot-and-a-byte)
uses `fallthrough` before a closing brace. Inside a braced arm a
standalone `fallthrough` at a semicolon or close has its own statement
kind. A nested control group keeps that context. The arm's own double
braces also allow it, while an independent full scope starts fresh.
Guards, results and call arguments can still use the name. Control
destinations, completion and cleanup require later checks. See
CoD v0.11.0 [Case heads and control](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control)
and [Actions during matching and fallthrough](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/DomainLanguageDesign.md#L830-L853).

The [case expression client](../workloads/syntax/__main__.cod) distinguishes
the first arm's optional semicolon in each case, including nested cases.
Under CoD v0.11.0 [Short case heads and arm separators](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/DomainLanguageDesign.md#short-case-heads-and-arm-separators),
one written semicolon between arms is both the earlier arm's terminator
and the next arm's prefix. The two fields refer to the same span. With
two tokens the fields have distinct spans. A trailing semicolon belongs
only to the last arm.

A [misplaced direct call](../workloads/projects/README.md#keep-a-misplaced-call-between-real-arms)
and its expression continuations use the ordinary grammar. In a
`CaseValue` or `Match`, `arms` now refers to `CaseItems`. Its `first`
starts the real arm chain and `misplaced` starts a separate statement
chain in source order. A misplaced statement owns its first terminator.
Only a further semicolon can prefix the following arm. The local check
runs on committed items, independently of grouping and reachability.
After an identifier, a call, field or index opener or an immediate
write marker rules out a short pattern. The ordinary statement keeps
`=`, `<-` or `<-:+` on the outer destination, separately from any
transfer in an index or argument. A missing source retains its own
finding. `return` and `assert` introduce their grammatical forms.
Neither can be a destination name. Use a name such as `items` for
an indexed destination.

A lone name or unsigned integer at a semicolon or closing brace
can be a direct expression. A complete bare statement keeps its
ordinary role. `throw;` in that position is distinct from the
throwing fallback in an arm. A receiver, field receipt, guard bar, wildcard or empty pattern
instead supplies arm evidence. At a written separator or closing
brace a missing arrow and body then share an empty span and one
arrow finding. A guard operator can separately lack its operand
at that same byte. Signed and annotated integer expressions and
general infix starts remain separate.

A local `val` or `ref` binding with its initializer marker takes the
same path. A short receiving arm can share everything up to that
marker. The probe admits simple value targets and ordinary named
reference targets with flat arguments and an optional owner.

A [place alias](../workloads/projects/README.md#distinguish-a-slot-alias-from-a-receiving-arm)
retains its optional slot qualifier and mode, `var` and arrow in
`Statement.alias`. Only the extra name before the arrow distinguishes
`ref var selected -> current` from the short receiving head `ref var ->`.
The written arrow followed by a statement terminator or enclosing
close keeps a zero-width `MissingOperand` for the absent place.
The optional colon, target restriction and slot owner stay on the
alias. A named target and its type arguments use `Statement.target`.
An owner without a type and a target restriction alone are both
valid spellings. Omitted syntax differs from a missing name at the
arrow. The alias probe covers ordinary named targets with nested arguments.
An unprefixed statement can also read a symbolic application or a
function type. A mode prefix or a choice beside a selector or arm
still needs the narrower probe.
Other expression starts, further declarations and an extra separator
before another misplaced call remain open.

For the [explicit throwing fallback](../workloads/syntax/README.md#distinguish-an-explicit-throwing-fallback)
the direct arm keeps a `ThrowingFallback` leaf at the written `throw`
and a separate semicolon. This recognition requires an unguarded
`_`, `(_)` or `()` and the actual terminator. A missing head at the
arrow supplies no fallback. The reader leaves error construction and
completion to later stages. Inside braces a [bare throw](../workloads/projects/README.md#forward-a-caught-failure)
has statement kind `Throw` with no value.

In value expressions the [rate installation](../workloads/projects/README.md#keep-a-local-method-on-its-installation)
and [output argument](../workloads/syntax/__main__.cod) exercise the
retired suffix diagnostic. For the six representations in v0.11.0
[Numeric conversions](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#numeric-conversions)
the reader recognizes an adjacent whole word `u8`, `u32`, `u64`, `i64`,
`f32` or `f64` at a value boundary. A `RetiredSuffix` keeps the numeral
and word separately. The suggestion copies the digits verbatim.
Grouping still distinguishes `-1i64`, `- 1i64` and `n-1i64`.

Where the name can supply a separate value tail, start a statement
or introduce the next arm, those readings remain available. Recovery
does not yet cover `make RetryPlan { job_id <- 10u64 upload_id <- 2 }`
without a separator. In `job_id <- 10u64 <- 2` the field `u64` can
itself own the second marker. This diagnostic does not cover numeric
pattern heads, enum codes or fixity ranks.

An ordinary named `proc` or `func` [can omit its result](../workloads/projects/README.md#keep-an-omitted-routine-result)
before a body, `throws`, `throwing`, `from` or a quantifier. The reader
keeps `NoMarker` and the ordinary function or procedure body. A written
arrow still requires a result. This coverage does not add omission on
methods, operators, callable symbols or bodyless declarations.

The [vector declaration](../workloads/projects/README.md#read-the-vector-declaration-through-len)
covers a three-mode product followed by an index default and an owner
schema, the required `raw ref` field and the applied receiver on `len`.
On an ordinary named `func` or `proc`, a free bracket overload or an
[indexing method](../workloads/projects/README.md#locate-an-indexing-method) with `->`, the first written
[routine binder](../workloads/projects/README.md#read-the-vector-routine-binders)
can carry `(val)`, `(ref)`, `(ptr)` or the pair of `val` and `ref`
in either order. The mode words and parentheses belong to that binder.
The [indexed copy loops](../workloads/projects/README.md#read-the-access-on-an-indexed-operand)
use rank-1900 annotations with `ref` or `ptr`, optional `const`, a plain
type name and an explicit owner. A target followed by `in` requires an
owner even when the target is a contextual word. Without `in`, a name
inside an argument or parenthesized expression can still reveal a missing
`in`. At statement boundaries the reader keeps the ordinary type-name
finding on a bare mode and leaves the next statement or value tail alone.
An isolated `x:ref T` in a return can still stop at a missing transfer marker.
The [free bracket families](../workloads/projects/README.md#select-the-free-bracket-families)
`([])`, `([]<-)` and `([]=)` retain their inner spellings. They can be
declared, selected, published and called without a fixity. In operand
position `([])` alone groups an empty literal, and `([i])(m)` calls a
group. In `([])(m,i)` the call head is the bracket operator. Internal trivia,
renaming and resolution of indexed uses remain open. A receiver method
keeps the whole parenthesized name as for `(())`. Its receiver is checked
separately. It supplies no bare operator.
The [three append heads](../workloads/projects/README.md#distinguish-the-append-inputs)
distinguish explicit `val item:E`, unmarked `item:E in O` and `ptr item:E in O`.
The formal marker also works on a published routine named `func` or `proc`.
A parameter named `val` followed by a colon stays unmarked. An
[initialized place](../workloads/projects/README.md#read-a-path-component-and-its-rejection)
has separate `init`, `val` and `var` sites, including on a published
routine whose name could start another declaration. In
[`init dst:Link in D`](../workloads/projects/types/LinkTarget.cod)
both the ordinary mode and the slot marker are absent. The mode
in `init ref var:Link in D` is `ref` and the name is `var`.
The [identity-only peer](../workloads/projects/types/Peer.cod) retains
the preceding `not` in `not init ref peer:Node in O`. Its `ref`
is the written mode and the caller-slot marker is absent. Reading
the signature does not check initialization duties or payload access.
The [two-node construction](../workloads/projects/README.md#reserve-the-slots-of-a-reference-group)
retains both `init a(...)` and `init b(...)` as in-place constructions
with simple named destinations. They share constructor inputs with
`effect init`. An extra comma or a missing close at a semicolon
retains both calls. A label deleted after `->` together with the
close leaves two gaps at the semicolon.

The installed [vector entry](../bundled/containers/vector/__modu__.cod)
selects five operators privately. The [projects client](../workloads/projects/README.md#select-the-free-bracket-families)
observes all 14 routines and selects the indexed families both directly
and through the full `containers` entry. Reading the same entry
as project text at `bundled/containers/__modu__.cod` keeps `./Zip.cod`
in that project and selects [interfaces](../bundled/containers/interfaces/__modu__.cod)
by logical name. The [keyed client](../workloads/projects/types/Keyed.cod)
selects the same dictionary directly and through the aggregate. It reaches
one storage definition through the aggregate and the four keyed collections.
These reads check the distributed paths, with full package resolution
[still open](../design/Packages.md#resolve-the-dictionary-before-reading-its-implementation).
The [earlier survey](#installed-source-survey-at-ccf9842) describes the
reader and files at that revision.

All three [quoted guards](../workloads/projects/README.md#keep-the-quoted-bounds-guards)
retain their [positional throws](../workloads/projects/README.md#read-a-positional-throw).
The reader admits the juxtaposition `'unless (opt "name") {'` statements
`'}'` inside a block. The name is ordinary quoted text. Both `{'` and
`'}` require adjacent tokens. An apostrophe outside this syntax keeps
the unexpected-token diagnostic. A missing initializer, assignment,
transfer or installation payload can recover at `'}`, as can a missing
operator operand in a direct statement payload. Nested calls and
indexes can leave the close to the block even immediately after
`(` or `[`. A missing `]` at that boundary adds no element.
A written comma with a missing value keeps its own argument gap.
An ordinary nested group keeps its own closing brace. A bare `}` or the opening quote of
a following guard cannot end the code block.

This is syntax only. All written blocks still participate in grouping
and visibility checks. Effective options, excluding ordinary demands from
an omitted block and general type-level application remain open. See
CoD v0.11.0 [Compile-time selection of ordinary statements](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#compile-time-selection-of-ordinary-statements).

The reader preserves a completed
selector or alias named `throw` before an ordinary call or a semicolon.
The statement reader distinguishes [`throw;` and `throw e;`](../workloads/projects/README.md#forward-a-caught-failure).
For an existing value it accepts a single identifier before `;`, `}`
or the end of a module.
The [standard wrapper](../workloads/projects/README.md#wrap-an-exception) has
its own `Rethrow` statement. A bare `rethrow;` has no cause clause.
After `rethrow from`, the reader keeps the keyword and the cause
expression, including a zero-width `MissingOperand` before `;` or `}`.
[Positional constructors](../workloads/projects/README.md#construct-an-exception-with-a-cause)
keep the verb, constructor and optional cause separate. Their arguments
share label and gap handling with direct installations. A braced throw
retains the type, optional cause, field list and statement extent.
An outer cause call with a trailing single-brace body still needs
grouping before the fields. A [fresh exception budget](../workloads/projects/README.md#locate-a-fresh-exception-budget)
follows the positional arguments or precedes the fields. Its arrow
and label belong to the allocator. The verb and a preceding cause
remain available for the placement check.

[Exception factories](../workloads/projects/README.md#construct-an-exception-for-return)
keep a `make exception` expression distinct from an ordinary construction
of a type named `exception`. An extra type name introduces the holder.
Its site includes the target through any type arguments and the actual
input list. An intact delimiter in place of the list gives
`MissingExceptionInputs`. A nested call can keep a missing cause and
missing inputs at the same comma.

[Local holders](../workloads/projects/README.md#receive-an-exception-holder)
retain the receiving type, including a written `const`, and the optional
`own`. The reader distinguishes a local declaration in a
[catch](https://github.com/e-wrks/cod-lang/blob/v0.11.0/design/ExceptionControl.md#L489-L499)
from borrowing a field or passing a helper parameter. It does not
decide which object transfers, whether access permits it or who cleans up.
[Direct propagation](../workloads/projects/README.md#throw-a-factory-result)
keeps `make exception` and its clauses on the operand of `throw`.
General expression operands, including a grouped factory, remain open.
Checking the catch lifetime, validating placement and
choosing the standard wrapper type remain open.

In a [batch traversal](../workloads/projects/README.md#follow-an-exception-batch-through-a-loop)
`Iteration` keeps the same exception receipt as the local declaration.
Its value is the generator. `BeforeLoop` leaves either body opener to
the control reader and permits a missing generator at that site. A
parenthesized `for (i in source)` has no such receipt. This covers the
explicit exception header. Other [generator handoffs](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Iteration.md#generator-and-loop-body),
feedback, checking and execution remain separate.

The [audit helper](../workloads/projects/README.md#pass-an-exception-to-an-audit-helper)
retains `exception` in the parameter's mode span when a name follows.
The same distinction applies to the first parameter after a selector.
In [take_tip](../workloads/projects/README.md#return-an-exception-holder),
the owning result mode runs through the colon, as in `own region :`.
An absent type after either mode stays empty at a body opener or a
procedural symbol family terminator. The mode and arrow remain available.
A [function-valued variable](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type)
uses a different type reader. Both [free spellings](../workloads/projects/README.md#keep-the-result-on-a-function-variable)
keep the entire written output for the contract copy. For an applied
type or `exception :` result, `FunctionOutput` also keeps a located
`TypeUse` and any owning mode. `output_head` gives the actual name for
checking and for `complete_function`, including a gap before `;` or
a functor receiver. A plain output still needs only its span.
This is a spelling projection. It establishes no structural equality
of types. Function inputs still admit zero or one plain name. This
extension does not cover function types in fields or formal parameters.
Ownership checks, supported defaults and direct capability contracts
are unchanged.

The production reader selects the 22 public types of `std:exceptions`
through the ordinary [resource selection](../workloads/projects/README.md#follow-file-reads-into-the-shared-library)
path. A rename preserves the builtin declaration. Selection alone
does not check the v0.11.0 [exception classifications](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#standard-exceptions-and-output),
establish `PostPublishSyncException` as a checked subtype of
`IOException` or implement wrapper construction. The [Lean seed](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#select-a-standard-exception-by-its-defining-name)
can also select the names but handles only `IOException`.

The installed tree and hash indexes read through their original
sibling requests. A [shared project](../workloads/projects/README.md#read-all-four-keyed-collections)
selects both maps and both sets with their common store alias. Each
[product](../workloads/projects/README.md#read-the-installed-tree-map)
retains its binders, one applied abstract parent and its fields. A completed world can classify a known
abstract family's type arguments. A [missing name before the parent
arguments](../workloads/projects/types/ParentGap.cod) on a product family
leaves an empty span at `[` and preserves the body. Unresolved names,
wrong-kind parents, arity, conformance and multiple parents remain open.
The installed
[deque](../workloads/projects/README.md#read-the-installed-deque-arms)
retains the product, same-named function, manager field and both
short and parenthesized case patterns. The same reader accepts the
[empty head](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control)
`()` with or without a predicate. At the start of the arm list, after
a terminator or after a braced arm, an arrow alone marks a
[missing pattern](../workloads/projects/README.md#distinguish-bare-bars-from-incomplete-guards-and-results).
Its empty span at the arrow has no surrounding pair. Structural matching,
constructor selection and general product parents remain open.
The [direct result before a parenthesized head](#an-enclosed-head-after-a-direct-result)
now leaves `(null)` to the next arm in `0 (null) -> 1`.

## Integrated reader after list recovery

At [025a5d6](https://github.com/e-wrks/cod/tree/025a5d6ab26d2c2aa3e2161dbc2fada53b5ebf31)
the reader finishes three earlier [interrupted reads](#remaining-caller-limits-at-this-cut).
It keeps the nested [result application](../workloads/projects/types/ReceiverApplications.cod)
through the second `]` and the [positional clause](grammar/Selections.cod)
on a call returned from a full callback. In `return m[[,],i,,j, }` it
reports both missing elements, then the missing bracket at the brace,
then the next declaration's missing initializer. Restoring the last
`]` removes only the third finding. Both revisions finish with errors.
See CoD v0.8.8 [Comma-separated lists](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists)
and [Declaration and call clauses](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaration-and-call-clauses).

The [project cases](../workloads/projects/README.md#keep-the-missing-argument-in-its-slot)
check each list against its own last argument. In `m[f(g(x]` both calls
end at the same byte. The bracket ends one byte later. In `f(m[[x)`
the two brackets end at the insertion and the call owns the parenthesis.
In `g([x,}` both insertions precede the brace. The finished bundle
reports `)` then `]` at the same byte. Each insertion still fails the read.

### Repeated reads and cost

The [frontend](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/verify.py) passed with the matching pair
of Lean 4.37.1 builds. [Independent acceptance](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh)
also passed on 025a5d6, including two clean builds and prior pcl cases.
Repeating the [entry survey](#entry-and-installed-reads) gave 220 clean
outlines. All 50 compiler files, 41 example entries and 62 other example
modules succeeded as projects. Of 67 bundled files, the same nine failed
as direct projects. All 67 installed wildcard requests succeeded, seven
omitted selectors succeeded and every absent-name control failed.

All four [edited entries](#what-survives-an-edit) succeeded before damage
and after repair. TokenReader, Selections, Parser and Project again gave
3, 97, 200 and 204 rendered findings when damaged. Only two of Project's
204 belonged to its own revision. The cascade still spans 37 files.
At both `-O0` and `-O2`, the 16 lifetime combinations again gave 14
and 10 for the two fixities of the same entry. After either tree was
released, the other kept its result through a fresh read of the released
project.

Both readers used the same verified seed and the [same measurement
procedure](#cost-on-fixed-inputs) on each 81-file graph.
Times are process CPU milliseconds for [647b7ff](https://github.com/e-wrks/cod/tree/647b7fface77b33120243371e549a099374cb7e5)
and 025a5d6 in that order. Collection is part of project time.
For a given input both readers made the same number of backing requests
and reached the same peak. The larger graph adds 2,323 source bytes.
The live byte counts on return were 82,884, 306,700 and 389,440 on
both graphs. All measured backing was released after each triple.
The comparison includes all collection work on the compiler graph.
It does not isolate the cost of inserting a close.

| Input | Read | Source bytes | Project ms | Collection ms | Backing requests | Peak live bytes |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 647b7ff | Original | 890,083 | 169.94 / 169.48 | 147.91 / 147.58 | 298,907 | 3,449,231 |
| 647b7ff | Damaged | 890,214 | 167.02 / 167.97 | 146.98 / 147.57 | 292,516 | 3,522,265 |
| 647b7ff | Repaired | 890,214 | 169.23 / 170.54 | 147.20 / 148.09 | 298,984 | 3,757,523 |
| 025a5d6 | Original | 892,406 | 168.47 / 172.71 | 146.78 / 149.79 | 299,714 | 3,478,071 |
| 025a5d6 | Damaged | 892,537 | 164.70 / 167.92 | 145.80 / 148.28 | 293,311 | 3,551,617 |
| 025a5d6 | Repaired | 892,537 | 168.44 / 169.47 | 146.85 / 147.41 | 299,791 | 3,786,363 |

### Where collection still stops

These observations are pinned to 025a5d6. The subsequent
[nested list change](#change-a-list-rule) handles the first pair.
The [routine binder change](../workloads/projects/README.md#keep-routine-binders-after-empty-entries)
and [formal application change](../workloads/projects/types/FormalCloses.cod)
also preserve the next declaration after `forall[]` and `Box[Box[T])`
respectively.

At [#812](https://github.com/e-wrks/cod/pull/812), `g(x + }` preserved
both the operand and closing gaps and `return m[}` reported a missing
`]` at the block close. In `proc test() { x <- f() where [; audit() }`
the reader could not commit a generic clause. It stopped with “call
clause or indexed transfer” at 1:24 and a missing `]` at 1:31.
[Recovery at that outer bracket](../workloads/projects/README.md#recover-a-name-after-the-call-clause-is-certain)
now keeps both findings, `audit()` and the next declaration.

At 3495a94, `return g(m[x;` and `return m[g(x;` both retained the
next declaration. Each list reported its own missing close. With
`(+)` selected, `return g(x + }` kept the operand and closing gaps.
`return m[}` retained an empty index with one missing close.

The following list records the earlier behavior at 025a5d6.

* In `return g(m[x;` the inner bracket lacks a direct statement boundary.
  The missing `]` is terminal. Restoring either close lets the other
  list recover and preserves the next declaration. The same distinction
  holds for `return m[g(x;`.
* In `return g(x) where [T;`, the clause probe lacks a complete positional
  list or a labelled arrow. The reader reports “labeled call clause or
  indexed transfer” at `where` and a missing `]` at the semicolon, then
  stops. A separator before `where` starts an independent index and
  preserves later findings.
* `m[}` and `g(x + }` still need an expression. An unfinished type
  application in `func f(x:Box[Box[T]) -> T {return 0}` and an empty
  routine binder clause in `func f()->T forall[] { return 1 }` also
  stop before the next declaration.
* `func main()->UInt64 {return missing(1)}` still reads cleanly.
  [Name and type checking](../design/Checking.md), diagnostic delivery
  and [command integration](../design/Building.md#one-compiler-two-entries)
  remain open. These measurements cover the shared reader.

## Integrated reader after the grammar split

At [3bd04c3](https://github.com/e-wrks/cod/tree/3bd04c30e618708049413d540f67aa9c3fde62f9)
the [frontend run](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/verify.py) rebuilt the clients with the
verified Lean 4.37.1 seed pair from [34fb455](https://github.com/e-wrks/cod/commit/34fb4559a1d4a8d75a69363a7538ae2856c310d1).
All 153 direct reads passed. The preceding [module cut](https://github.com/e-wrks/cod/pull/595)
also passed [independent acceptance](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh).
The three intervening fixes recover a missing borrow owner, function
receiver owner and returned function output. Seed and pcl inputs are
unchanged. The language reference is CoD v0.8.8.

### Entry and installed reads

Use a fresh result owner per read. For each tracked path below, a
separate outline caller used [read_bytes](Files.cod), [source_lines](SourcePosition.cod)
and [read_outline](Parser.cod). Success requires a successful pcl outcome,
the cursor at the byte size and an empty final bundle. The project
caller used [read_project](Project.cod) with roots `.` and `bundled`,
the tracked path as entry, and checked the return, entry revision and
messages. All 220 direct entries reached the end.

| Inputs | Files | Bytes | Clean outlines | Successful projects |
| --- | ---: | ---: | ---: | ---: |
| All compiler sources | 50 | 702,460 | 50 | 50 |
| Example entries including nested `__main__.cod` | 41 | 140,324 | 41 | 41 |
| Other `examples/*/*.cod` | 62 | 722,750 | 62 | 62 |
| All bundled sources as project paths | 67 | 295,094 | 67 | 58 |

The nine complete entries with findings are the same
[project paths as in the UUID survey](#follow-up-with-the-installed-uuid-entry).
The first failures come from the operator catalog at 2:18, container
interfaces at 13:6 or string Output at 24:6. Reading a file by its
project path gives it project identity even under a directory called
`bundled`. See [Project roots and entry files](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#project-roots-and-entry-files).

For installed lookup, put a single request in a separate project entry
with no shadow. Use the path relative to `bundled/`, omitting the final
`/__modu__.cod` for directory entries. All 67 requests like
`using "pcl" {..}` succeeded. With `DeliberatelyAbsent` in place of
`{..}` each failed with only a published-name finding in the caller.
Omitting the selector succeeded for ASCII, ordering and its three
children, string and uuid. Each of the other 60 callers got one request
for an explicit selector. See [Publication prefixes and module defaults](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#publication-prefixes-and-module-defaults).

### What survives an edit

[Prepare the three project roots](../workloads/projects/prepare.sh).
The edited Selections calls its own `cursor()` in the member-list guard.
The damaged TokenReader tries to invoke private `@active` through the
parent alias and child. Repair changes just those uses back to `@reject`.
The [project observer](../workloads/projects/Read.cod) visits the retained
units after other reads. In independent entries the following counts
distinguish the revision's own errors from all rendered errors.

| Damaged entry | Entry errors | Rendered errors including dependencies |
| --- | ---: | ---: |
| TokenReader | 3 | 3 |
| grammar/Selections | 5 | 97 |
| Parser | 15 | 200 |
| Project | 2 | 204 |

All four damaged revisions were complete and failed. Original and
repaired projects succeeded without findings. For Project the first
three errors at 21:17, 65:25 and 68:21 in TokenReader appear once.
The remaining 99 failed requests and 102 unbound publication marks
bring the total to 204 findings across 37 files. This cascade can bury
the original problem. Only the two failed requests for Files and Revision
belong to Project itself.
[Discovery](Discovery.cod) withholds a failed dependency's table.
A clean outline cannot establish project success.

In a separate lifetime check, read [Main](../workloads/projects/graph/Main.cod)
and its prepared `changed` counterpart. The entry bytes match. Raising
the dependency's rank for `⊗` from 1450 to 1550 changes the [tree
observer](../workloads/worlds/Score.cod) from 14 to 10. Read either one
first, retain either one, then release the other tree and read its
project again in fresh storage. The surviving tree kept its answer in
all 16 combinations of order, survivor and 32/64-bit owner widths at
both `-O0` and `-O2`. This exercises [infix grouping](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#user-defined-infix-fixity)
in the receiving world. The observer supplies its own arithmetic.

### Cost on fixed inputs

Compare [df8d0ed](https://github.com/e-wrks/cod/tree/df8d0ed8c36befd7123461175931ecf60c18bd5e)
and 3bd04c3 on **each** prepared graph. Use `compiler/Project.cod` as
entry and keep the three results live in 32, 64 and 32-bit regions.
Each read acquired 81 files, 49 compiler and 32 bundled, once each.
Both readers used the same backing sizes and request counts on a given
input. Times below are process CPU milliseconds, in reader order
df8d0ed / 3bd04c3. The collection column sums time in `collect` over
all files, already included in project time. The latter also includes
file reads, indexing, formation, grouping and rendering.

| Input graph | Read | Source bytes | Project ms | Collection ms | Backing requests | Peak live bytes | Live on return |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| df8d0ed | Original | 888,842 | 157.02 / 156.64 | 136.83 / 137.15 | 298,596 | 3,447,031 | 82,884 |
| df8d0ed | Damaged | 888,973 | 154.94 / 153.87 | 136.84 / 136.39 | 292,253 | 3,520,497 | 306,700 |
| df8d0ed | Repaired | 888,973 | 155.68 / 155.53 | 136.25 / 136.65 | 298,673 | 3,755,315 | 389,440 |
| 3bd04c3 | Original | 889,488 | 157.30 / 160.21 | 137.77 / 139.98 | 298,779 | 3,447,463 | 82,884 |
| 3bd04c3 | Damaged | 889,619 | 159.77 / 160.86 | 139.75 / 141.10 | 292,388 | 3,520,489 | 306,700 |
| 3bd04c3 | Repaired | 889,619 | 157.21 / 158.39 | 138.72 / 139.86 | 298,856 | 3,755,747 | 389,440 |

Linux x86-64, Ryzen 7 3700X, GCC 14.2 at `-O1`. Alternate reader
order and take the median of six means per reader, ten triples per
mean with `clock()`. The compiled grammar has no separate runtime
construction pass. Collection on the later reader ranged from 6.30
to 6.52 MB/s. Count generated runtime requests at `realloc` and track
live requested sizes through `free`, including prior results. Exclude
the stack, static storage, native file library and allocator overhead.
Live backing returned to zero after each triple. These measurements
compare adjacent implementations. They establish neither a speedup
nor parity with a hand-optimized parser.

### Remaining caller limits at this cut

* `func same(x:Parcel[Box[UInt64]]) -> Parcel[Box[UInt64]] { return x }`
  reads the nested input but stops at the inner result bracket, column
  47. The same application works on [receivers](../workloads/projects/types/ReceiverApplications.cod).
* `p() {{ return choose() where [T,N] }}` still stops at `where`. Grouping
  the invocation or labelling the actuals lets the reader finish.
* In `return m[[,],i,,j,]` both gaps and a later declaration's bad
  initializer survive. Removing the last bracket keeps both gaps but
  stops at the body close before that later finding.
* `func main()->UInt64 {return missing(1)}` reads cleanly. General name
  and type checking, diagnostic delivery and execution through
  [both commands](../design/Building.md#one-compiler-two-entries) remain open.

## Installed source survey at [ccf9842](https://github.com/e-wrks/cod/tree/ccf98423f146b5d4ca6702179a205f78095bc980)

On 26 December 2026 the 67 tracked `.cod` files under `bundled/`
totalled 292,281 bytes. Use the reader and inputs at that revision.
For each path in `git ls-files 'bundled/*.cod'`, start each read with
fresh result storage. These three questions have different answers.

* **Installed lookup.** Write only `using "pcl/Rules.cod" DeliberatelyAbsent`
  in `Project.cod`, substituting each path relative to `bundled/`.
  For each `__modu__.cod` use its directory, e.g. `"pcl"`.
  Call [read_project](Project.cod) with roots `.` and `bundled`
  and no project shadow. All requests intentionally fail. **64** report
  only `published name`, including all 25 pcl and both monad files.
  The other three report an unusable dependency.
* **Individual outlines.** Read the tracked path with [read_bytes](Files.cod),
  build [source_lines](SourcePosition.cod) and call [read_outline](Parser.cod)
  with a fresh run. For **64** files the read succeeds, the cursor reaches
  `source.size` and the diagnostic bundle is empty. See the
  [outline client](../workloads/declarations/Check.cod). This checks the
  file itself without resolving requests or grouping pending chains.
* **Direct project entries.** Pass the tracked path including `bundled/`
  as the entry to `read_project` with the same roots. Check the return,
  the retained revision's `complete` flag and the report. **56** succeed,
  eight complete with findings and three stop early.

The same three files stop early in all three readings. Locations below
are one-based line and byte column, with zero-based terminal byte offsets.

| Installed entry | First finding | Terminal stop |
| --- | --- | --- |
| [containers](https://github.com/e-wrks/cod/blob/ccf98423f146b5d4ca6702179a205f78095bc980/bundled/containers/__modu__.cod#L13) | At 13:29 the `[` in `([])` needs an operator selector. The discarded group leaves `export vector` without a binding at 22:8. | At [23:9](https://github.com/e-wrks/cod/blob/ccf98423f146b5d4ca6702179a205f78095bc980/bundled/containers/__modu__.cod#L23) the `[` in `export ([])` stops the read at byte 569, expecting an expression. |
| [containers/vector](https://github.com/e-wrks/cod/blob/ccf98423f146b5d4ca6702179a205f78095bc980/bundled/containers/vector/__modu__.cod#L52) | At 52:9 the routine binder reader expects an identifier at `(` in `(val) E`. | Same token, byte 2,040. |
| [uuid](https://github.com/e-wrks/cod/blob/ccf98423f146b5d4ca6702179a205f78095bc980/bundled/uuid/__modu__.cod#L2) | At 2:63 the default member reader expects an identifier at `(` in `Eq { (==) }`. | Same token, byte 110. |

The eight complete entries with findings have project identities.
[The operator catalog](https://github.com/e-wrks/cod/blob/ccf98423f146b5d4ca6702179a205f78095bc980/bundled/cod/operators/__modu__.cod#L2) first
needs a local operator family at 2:18. In `containers/`, the entries
`HashIndex.cod`, `Zip.cod` and the `dict`, `hash_set` and `interfaces`
directories first need an imported plain product in
[interfaces at 13:6](https://github.com/e-wrks/cod/blob/ccf98423f146b5d4ca6702179a205f78095bc980/bundled/containers/interfaces/__modu__.cod#L13).
The `string` entry and `string/Output.cod` first encounter the same
requirement in [Output at 24:6](https://github.com/e-wrks/cod/blob/ccf98423f146b5d4ca6702179a205f78095bc980/bundled/string/Output.cod#L24).
A project path beginning with `bundled/` does not confer the installed
declaration identities. See CoD v0.8.8 [Project roots and entry files](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#project-roots-and-entry-files)
and [Declaration identities](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#declaration-identities).

### Follow-up with the installed UUID entry

On 27 December 2026 UTC the [4cdb87f reader and inputs](https://github.com/e-wrks/cod/tree/4cdb87fa46fc2abb3cb1d570c280af8623a20453)
with only the [UUID entry](../bundled/uuid/__modu__.cod) updated
(Git blob `7af92f7`) covered 67 bundled files totalling 292,410 bytes.
Repeating the three reads above gave these results.

* All 67 installed lookups deliberately requested an absent name.
  Each failed with only `published name`.
* All 67 individual outlines reached the end with an empty diagnostic bundle.
* As direct project entries, 58 succeeded and nine completed with findings.

The nine are the eight project paths listed
above and `bundled/containers/__modu__.cod`, which reaches the same
[interfaces declaration](../bundled/containers/interfaces/__modu__.cod#L13).
Project and installed identities still differ. See the separate
[containers](../workloads/projects/README.md#select-the-free-bracket-families)
and [UUID](../workloads/projects/README.md#keep-constructor-labels-separate-from-arm-names)
consumers. These results establish source reading and formation for
these callers. Checking and execution remain separate.

## Read three revisions with the current and frozen inputs

On 27 December 2026 UTC the [f5d708c reader](https://github.com/e-wrks/cod/tree/f5d708c337a96c25cf6975c8d20e87268448b67e)
read two sets of compiler sources. The reader, its compiled libraries
and the caller stayed fixed. Only the source files being read changed.
The table compares two workloads on one implementation.

| Inputs | Read | Files | Source bytes | Collection ms | Project ms | Peak backing bytes | Live at return |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Frozen | Original | 43 | 637,339 | 81.29 | 90.50 | 3,662,137 | 81,956 |
| Frozen | Damaged | 43 | 637,417 | 79.81 | 89.01 | 3,783,645 | 208,460 |
| Frozen | Repaired | 43 | 637,417 | 80.06 | 89.36 | 3,871,781 | 290,272 |
| Current | Original | 46 | 678,654 | 83.24 | 94.96 | 3,805,457 | 82,588 |
| Current | Damaged | 46 | 678,770 | 83.73 | 93.68 | 3,924,229 | 210,660 |
| Current | Repaired | 46 | 678,770 | 82.43 | 91.99 | 4,017,301 | 293,104 |

Use the preparation script and bundled root of each input revision.
The [frozen inputs](https://github.com/e-wrks/cod/blob/bee88bc70b9a13a3e449d3b3c1b0f86845cfa685/examples/projects/prepare.sh)
damage Parser. The [current inputs](https://github.com/e-wrks/cod/blob/f5d708c337a96c25cf6975c8d20e87268448b67e/examples/projects/prepare.sh)
damage TokenReader. Pass `compiler/Project.cod` to `read_project` in
`original-reader`, `damaged-reader` and `repaired-reader` order. Use fresh
entry trees of widths 32, 64 and 32 respectively and a separate message
builder per read. Keep all three results through the last read, then
check complete revisions and success, failure, success. The
[project example](../workloads/projects/README.md#read-the-project-driver)
also checks the ordered reports independently. A separate open trace
found one successful open per source in each read.

A disposable caller alternated four batches per workload on Linux
x86-64, Ryzen 7 3700X, Lean 4.37.1 and GCC 14.2 at `-O1`. Times are
median batch means in CPU milliseconds over ten triples per batch.
`clock()` covered each project call including input, formation, grouping
and rendering. Collection is the sum of the nested timings around
`collect` across those files, already included in the project time.
Backing tracks requested sizes at `realloc` and `free`, including earlier
live results and excluding allocator overhead, stack and static data.
It returned to zero after every triple.

## Integrated read at [ffa325d](https://github.com/e-wrks/cod/tree/ffa325d89c7a015dc3d901eede922c759862acf6)

At this revision the [project command](https://github.com/e-wrks/cod/blob/ffa325d89c7a015dc3d901eede922c759862acf6/examples/projects/README.md) uses the prepared roots. [input_sources](https://github.com/e-wrks/cod/blob/ffa325d89c7a015dc3d901eede922c759862acf6/examples/projects/Read.cod) reads `compiler/Project.cod` three times. The first root is unchanged. In the second, [the edit](https://github.com/e-wrks/cod/blob/ffa325d89c7a015dc3d901eede922c759862acf6/examples/projects/prepare.sh) selects `Parsing` as `not` and changes three legal `@reject` uses in Parser to private `@active`. The repair keeps the alias and restores the three members. The client checks all nine entry routines and the body of `analyze` in each tree after the repair.

The damaged graph reports three private uses in Parser, one failed request in Revision, one in Files and two in Project, in that order. It reads Revision once despite the two incoming requests. The [direct Parser reads](https://github.com/e-wrks/cod/blob/ffa325d89c7a015dc3d901eede922c759862acf6/examples/projects/README.md#read-the-compilers-parser) separately check the earlier and later qualifications. They are different requests.

Each graph opened 41 distinct source files once each. All ten compiler sources, 24 pcl files including the public entry, the operator catalog, byte storage, path storage, two file sources and two string sources participated. [Rules](../bundled/pcl/Rules.cod) and [monad](../bundled/monad/__modu__.cod) are exercised separately by the [Fields client](../workloads/projects/README.md#read-the-field-rules).

| Read | Source bytes | Entry owner bits | Mean CPU ms | Peak live backing bytes | Live on return |
| --- | ---: | ---: | ---: | ---: | ---: |
| Original | 485,837 | 32 | 47.466 | 2,452,010 | 72,572 |
| Damaged | 485,824 | 64 | 47.819 | 2,554,837 | 180,692 |
| Repaired | 485,824 | 32 | 47.584 | 2,632,542 | 253,120 |

These figures describe one Linux x86-64 host, Ryzen 7 3700X, Lean 4.37.1 and GCC 14.2 at `-O1`. A disposable caller timed each `read_project` with `clock()` over 50 three-read sequences. The three trees and message builders were initialized before timing and held until the end of each sequence. Each call includes file input, indexing, lexical and grammar work, discovery, formation, grouping and rendering. It excludes the seed build, C compilation and observer comparisons. There was no cache reset or separate runtime grammar construction. A trace counted successful source opens and summed file sizes.

Backing counts track requested sizes across the generated runtime's `realloc` and `free`, including earlier live results. They exclude allocator overhead, stack and native file library storage. Each sequence finished with zero live backing bytes. Five separate processes without allocation counters reported 6,004–6,184 KiB peak RSS for one sequence each. A separate moving allocator displaced 339,235 backings across 449,073 requests. Failing the first and every 4,093rd request thereafter in separate runs released all backing storage in 110 samples.

## Coverage samples at the same revision

* All ten compiler files read cleanly as direct entries. [The entry sample](../workloads/projects/README.md#entry-coverage) read 35 of 39 example entries and 52 of 53 ordinary example modules cleanly. The four affected projects have seven written static array comma sites, four in the manifest alone. The [native suite](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh) independently builds and runs all 39 clients through the Lean seed.
* A separate probe made one fresh project per installed source, requesting a deliberately absent name. Each `__modu__.cod` used its directory spelling. For 37 of 66 requests, the project reached the expected missing-publication diagnostic, including all 25 pcl files and both monad files. The other 29 reported an unusable module. At that revision the limits included explicit enum codes in [ASCII](../bundled/ASCII/__modu__.cod), the procedure symbol declaration in [cod/lang](../bundled/cod/lang/__modu__.cod), broader defaults in [ordering](../bundled/ordering/Vocabulary.cod) and unsatisfied dependencies in [string](../bundled/string/__modu__.cod). All 66 probe requests intentionally fail. Reaching publication lookup alone establishes neither API coverage nor valid executable code.
