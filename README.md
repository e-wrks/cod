# CoD production compiler

## Needs human decision

No decision is needed now. Revisit [booter adoption](design/BooterAssessment.md#should-we-add-a-cod-booter) after the pilot.

## Current work

### Dev

- **First priority** `prod-compiler` — [Complete the production CoD lexer and parser](design/Parsing.md#complete-the-production-parser) using [bundled pcl](bundled/pcl/Inventory.md). Cover valid language and library forms and retain their syntax across project reads. [Keep recovery simple before self-hosting](design/Parsing.md#recovery-before-self-hosting), with whole-input coverage and located errors.
- **In progress** `prod-compiler` — Extend [open and stepped ranges](compiler/Inventory.md#open-and-stepped-selectors) to saved and nested expressions, including the boundary with a following statement.
- **Delivered** `prod-compiler` — [Bracket selectors](workloads/projects/README.md#keep-the-next-axis-after-a-step) retain omitted bounds, the step and the next axis. [Choosing the step marker](https://github.com/e-wrks/cod-lang/blob/main/spec/Iteration.md#choosing-the-step-marker) implements the [decision on contextual `by`](https://github.com/e-wrks/cod-lang/issues/32#issuecomment-8197931947) here.
- **Delivered** `prod-compiler` — A [missing parameter close](workloads/projects/README.md#resume-an-open-list-at-the-result-arrow) leaves the outer result, later initializer error and following routine available.
- **Delivered** `prod-compiler` — The [checked callback](workloads/projects/README.md#whose-throws-clause-is-it) keeps its own `throws` site. A missing type leaves the enclosing clause and later errors visible.
- **In progress** `lean-seed` — [Build and exercise the reader and its dependencies](compiler/Inventory.md#what-still-fails-when-building-the-reader). For larger gaps, [study both earlier compilers](design/LeanSeed.md#study-the-earlier-compilers) and reimplement suitable algorithms in idiomatic Lean.
- **Delivered** `lean-seed` — After [block cleanup](design/LeanSeed.md#release-the-run-in-its-declaring-full-scope), the outline visitor verifies that the source and line index are the [original arrays](design/LeanSeed.md#compare-the-arrays-kept-by-an-outline).
- **Deferred** `core-pilot` — Preserve the [completed comparisons](#cod-ir-core-pilot). Further booter work follows the parser. Direct bootstrap stays in place.
- **Delivered** `prod-compiler` — The [binder setup](compiler/core/Requests.cod) reads with positional owner clauses before another binding or a return.
- **Delivered** `lean-seed` — Two [emission counters](workloads/booter/core/__main__.cod) advance independently through writable call operators, including a discarded result.

### Proof

- **Verified** `cod-ir` — Independent Lean graphs separate [the two index failures](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#which-subscript-fails-first) and keep the [earlier tail](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#which-links-survive-an-interrupted-copy) on a later failure.
- **Verified** `cod-ir` — The independent Lean [working issue](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#what-changes-on-the-same-working-issue) supplies [registered headers](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#which-header-reaches-the-callback). The [retained finding](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#which-owner-supplies-the-retained-finding) keeps both chains while note selection uses the original registration.
- **Verified** `cod-ir` — The [independent Lean expected list](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#which-lf-ends-the-expected-list) emits one LF on duplicate exhaustion and nothing for an empty list.
- **Verified** `cod-ir` — The [independent Lean selection](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#which-custom-message-comes-next) compares custom spellings. [Output](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#which-lf-completes-the-custom-line) separates the embedded escape from the final LF.
- **Verified** `cod-ir` — The [independent Lean continuation](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#which-message-follows-the-excerpt) distinguishes a custom message from ordinary EOF and checks nine refusal points after LF.
- **Verified** `cod-ir` — With supplied primitive responses the [Lean excerpt](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#does-the-caller-append-the-newline) keeps 55 bytes at a refused LF, including all [escape digits](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#which-digit-was-refused).
- **Verified** `cod-ir` — The [Lean decimal call](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#what-survives-a-refused-digit) preserves the prefix at a refused append. The [header graph](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#when-can-the-excerpt-start) distinguishes a refused header from a later index failure.
- **Verified** `cod-ir` — The [independent Lean rendering call](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#which-bytes-reach-the-builder) prepares the excerpt [2,21) and unexpected bytes [11,14) separately. An edited EOF index fails after the position and header, before the excerpt.
- **Verified** `cod-ir` — The [independent Lean line lookup](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#which-writes-survive-a-failed-line-lookup) returns false before any write for a past-end offset. A bad next start leaves the point written and the end offset unchanged. Inputs are supplied.
- **Verified** `cod-ir` — The [independent Lean location graph](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#which-revision-supplied-the-line-starts) selects both overloads and follows direct and saved revision loans with supplied declarations and live edges.
- **Delivered** `cod-ir` — The [archive policy](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#which-receiver-produces-the-batch) keeps the shelf receiver selected while the inner call prepares the batch. Execution remains open.
- **Verified** `cod-ir` — The [independent Lean span](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#which-record-received-the-end-position) preserves the first record through a second-call failure and distinguishes shared destinations.
- **Verified** `cod-ir` — The [Lean search](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#which-line-owns-an-exact-start) keeps exact starts. Exchanging the offsets [fails before receipt](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#does-a-prepared-line-reach-its-receiver).
- **Delivered** `cod-ir` — [Rune predicates](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#which-predicate-gets-the-first-rune) retain each caller-selected function through its formal.
- **Delivered** `cod-ir` — The [result views](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#which-two-trees-share-an-owner) retain shared or independent owner bindings. The [selected reader](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#which-reader-supplies-the-tree) can supply one tree or choose among three owners.
- **Delivered** `cod-ir` — The [reader contracts](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#when-does-the-reader-supply-h) distinguish choosing an owner once from choosing one on each call. The [combined reader](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md#which-owners-can-abc-supply) retains all three possible owners. The data types represent these facts. Inferring them remains open.
- **Verified** `cod-ir` — In the [Lean argument check](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md#which-argument-supplies-the-line-start), written arguments target slots 1/2/0. The callee reads saved positions 2/0/1. Exchanging two offsets can satisfy binding and fail the independent origin check.

## Milestones

### Production compiler

| Stage | Demonstrated | Still to show |
| --- | --- | --- |
| [Shared frontend](compiler/Inventory.md#keep-the-outline-run-in-its-full-scope) | At `dd758f6b` all 286 outlines were clean. All 286 project reads reached EOF and 282 were clean, including all 62 compiler inputs. The four failures were bundled modules in the project role. The [project reader](design/CompilerState.md#keep-full-syntax-for-each-project-read) keeps each reached revision’s grouped syntax and [selected findings](compiler/Inventory.md#keeping-the-selected-issues-after-parsing) after return. | Retain slice bounds and steps. Check omitted bounds separately from a missing step. The [stable schema and local experiment](design/Packages.md#select-the-production-schema-beside-an-experiment) remain a design case for package selection. |
| [Checking and CoD IR](design/CoDIR.md) | The reader connects source locations and requests to module formation. | Carry checked operations, ownership and departures through the production graph to execution. |
| [Two commands](design/Building.md#one-compiler-two-entries) | The [launch workload](workloads/launch/Read.cod) reads two billing projects using a host argument and returns a status through cleanup. The [diagnostic workload](workloads/delivery/README.md) delivers live or retained findings and returns 74 through cleanup on a failed write or final flush. | For a rate of 42, `cod` prints 42 once. `cfe` builds silently and the saved program prints 42 on launch. Failure prevents launch or replacement. |
| [Independent self-hosting](design/Bootstrap.md#what-each-build-establishes) | Planned after the first milestone. | The production compiler checks and builds its successor without a seed. |

### CoD IR Core pilot

Further work is deferred. The following results remain available for comparison.

- **Delivered** `core-pilot` — [Payload retention](workloads/booter/payload/README.md) checks the destination before the source and preserves earlier bytes through backing movement. The linked probe assumes distinct owners.
- **Delivered** `core-pilot` — The [expected visitor](workloads/booter/header/README.md#which-lf-ends-the-expected-list) finishes both LF paths. Refusing `⊕` preserves 59 bytes. The finding and revision are supplied.
- **Delivered** `core-pilot` — The [custom visitor](workloads/booter/header/README.md#which-custom-message-comes-next) prints distinct messages in byte order. Refusing the embedded escape or final LF leaves 268 or 273 bytes.
- **Delivered** `core-pilot` — The [linked excerpt](workloads/booter/header/README.md#which-bytes-are-tried) renders [2,21) through LF. Malformed UTF-8 escapes one byte at a time. A refused rocket write leaves 17 bytes and stops.
- **Delivered** `core-pilot` — The [linked renderer](workloads/booter/decimal/README.md) prints both fields across four backing moves. With room for nine more bytes, refusal of digit 7 preserves `file.cod:184467440`.
- **Delivered** `core-pilot` — The [isolated G₀ component](workloads/booter/line/README.md) emits five production line lookup methods. The linked probe distinguishes early false, a miss after writing 2:3 and a failed index.
- **Delivered** `core-pilot` — The [LLVM target](workloads/booter/jit/README.md#follow-the-provider) follows the provider's revision through either overload order. Two equal-size files give different coordinates at the same offsets.
- **Delivered** `core-pilot` — [LLVM span lookup](workloads/booter/jit/README.md#write-both-ends-of-a-span) computes both predecessors. Failure in the second call leaves the first point written. Passing one point twice lets the later call overwrite it.
- **Delivered** `core-pilot` — Inside the binder, [both Core entries](workloads/booter/labels/README.md#which-order-does-core-use) pass saved operands by formal identity. Three text loans target slots 3/4/2 and supply the callee from positions 4/2/3.
- **Delivered** `core-pilot` — The [interpreter](workloads/booter/labels/README.md#run-the-prepared-call) and [MCJIT](workloads/booter/jit/README.md) both drive the existing C comparison. At byte 9 they prepare 7, 9, 1 in the three-cycle. Passing saved positions 2/0/1 gives the callee 1, 7, 9.

| Evidence | Result |
| --- | --- |
| [Isolated construction](workloads/booter/line/README.md#count-the-construction-work) | The line probe built with 14 CoD files, **zero reader and zero pcl files**. It emitted 6,847 bytes of LLVM IR. The linked probe receives its inputs. A [full cold build](design/CorePilot.md#compare-cold-builds) through B₀ to G₁ remains open. |
| [Connected renderer](workloads/booter/header/README.md#count-the-work) | 1,928 explicit allocations cover 22 methods through both visitors. The 14-file host emits 39,780 bytes of IR. The observer supplies the finding, links and revision. |
| [Position rendering](workloads/booter/decimal/README.md#count-the-work) | A separate 14-file host with the same isolation emits three recursive and ordinary methods in 3,344 bytes of LLVM IR. The linked observer supplies a point and storage. |
| [One CoD process](workloads/booter/word/README.md) | Hand-wired `word` and `named` run without a saved DBMR. Redirecting one operand loses two nonempty matches. |
| [Maintaining G₀](design/CorePilot.md#when-to-revisit-a-dbmr) | Rebuild from explicit CoD source in memory. Compare versioned DBMRs only once Core ADTs are sufficiently stable. Every required step must work without a production compiler. |
| [Two entries on demand](design/CorePilot.md#what-the-two-entries-still-share) | Four variants per entry each matched **4,206 spans** with the C target. Eleven LLVM variants each matched **4,206 spans** through the provider. Rebuilding either entry with the edited pcl [fails at 37:72](design/CorePilot.md#why-does-the-reader-need-this-call). The reader uses that routine to report a missing label. |
| [Lean reference](https://github.com/e-wrks/cod-lang/blob/main/ir/Core.md) | Checks cover operand origins, a byte loop and argument order on native Lean graphs in memory. They never inspect a CoD process or DBMR. The [coverage map](https://github.com/e-wrks/cod-lang/blob/main/ir/Coverage.md) tracks the ADTs separately. |

### Lean seed acceptance

**0/2 production commands built from Lean** (`cod`, `cfe`). The [remaining estimate](design/Bootstrap.md#remaining-lean-seed-work)
is **roughly 60–120 verified seed changes** for the first serial build.
Confidence is low. [Later rebuild costs](design/BooterAssessment.md#compare-the-remaining-effort)
remain open.

| Check | Verified result |
| --- | --- |
| [Clean bootstrap](design/Bootstrap.md#lean-seed-acceptance-evidence) · [dd758f6b](https://github.com/e-wrks/cod/tree/dd758f6b977575d243fa411050eecffd686d02c1) | **2/2** Lean builds. **54/54** generated C comparisons matched. **47** direct entries ran. Separate LLVM runs linked and exercised [projection](workloads/booter/projection/README.md), [word](workloads/booter/word/README.md), [native labels](workloads/booter/jit/README.md), [line lookup](workloads/booter/line/README.md), [position rendering](workloads/booter/decimal/README.md), [diagnostic rendering](workloads/booter/header/README.md) and [payload retention](workloads/booter/payload/README.md). |
| [Frontend](workloads/README.md#verify-a-committed-frontend-change) · [87c15ea5](https://github.com/e-wrks/cod/tree/87c15ea539b4e2adfb7fc7aac1f56fad17df99ca) | **7/7** groups passed, including **218/218** direct project reads. |
| [Sources reached during translation](design/Bootstrap.md#lean-seed-acceptance-evidence) · [dd758f6b](https://github.com/e-wrks/cod/tree/dd758f6b977575d243fa411050eecffd686d02c1) | **62/62** current compiler files and **38/68** bundled files, including **25/25** pcl. An opened file can contain unused operations. |
| [Idiomatic callers](design/Bootstrap.md#open-caller-checks) | **5 open checks** on public library routes. The grouping overloads and both [retained syntax edits](design/Bootstrap.md#two-more-checks-from-the-retained-syntax) run. |
