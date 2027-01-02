# Writing a cap member, an action signature and a module selection

[Parser decisions](Parsing.md) · [Module boundaries](CompilerModules.md) · [Delivered grammar](../compiler/Inventory.md)

These are proposed CoD implementations for the forms below. Read them as
one authoring exercise against [CoD v0.8.8](https://github.com/e-wrks/cod-lang/releases/tag/v0.8.8).
The examples use real grammar operations and proposed interfaces. They
have not been compiled together. Existing callers and missing implementation
support are identified [after the rules](#what-the-callers-require).

* [Cap members](#a-cap-member) read each committed list once.
* [Action signatures](#an-action-signature) leave the exact arrow to its rule.
* [Module selections](#a-module-selection) publish only complete requests.

## Enter the grammar once

One invocation borrows its revision, the active pcl session and issue,
and the current CoD token. Keep the syntax destination N explicit at
the point that makes a node. A probe borrows the source and uses its
own token. A nested read gets its own reader.

```cod
view Reader[owner I, owner P, owner L] {
    const ref source:const SourceBytes in I,
    const ref run:ParseSession in P,
    const ref issue:Diagnostic in P,
    const ref token:Lexeme in L,
}

func reader(source:const SourceBytes in I, run:ParseSession in P,
            issue:Diagnostic in P, token:Lexeme in L)
    -> Reader[I,P,L] ∀[const owner I, owner P, const owner L] {
    look(source, run, token)
    return { source -> source, run -> run, issue -> issue, token -> token }
}

func Reader[I,P,L].missing(label:const String in S)
    -> val ByteSpan ∀[const owner I, owner P, const owner L, const owner S] {
    val at <- self.start()
    self.issue.expected_failure(self.source, at, self.token.byte_length, Label:Expectation, label)
    self.run.register_diagnostic(self.issue)
    return span(at, at)
}

proc read_items(unit:Unit in N, pending:Pending in N,
                source:const SourceBytes in I, lines:const SourceLines in I,
                run:ParseSession in P, issue:Diagnostic in P)
    -> void ∀[owner N, const owner I, owner P] {
    const ref word = new_lexeme() where [here -> L]
    during(source, lines, run, issue) {{
        item() {{
            view r := reader(source, run, issue, word)
            declarations(r, unit, pending)
        }}
    }}
}
```

[Collection](../compiler/Parser.cod) makes the token in the supplier
and receives the [reader](../compiler/grammar/reader/Reader.cod)
inside `item`. Its first look can consume leading trivia. If the factory
runs before `item`, the child starts at the first significant token
and reports empty success for a comment alone or empty failure for a
comment followed by `)`. [Both consume input](../workloads/declarations/Check.cod).

`declarations` chooses a rule at the next significant token, leaves an optional
semicolon to the enclosing loop and requires end of input. The entry
caller checks both completion and findings. Use these conventions throughout.

* `r.at(text)` compares the complete token. `r.ahead(text)` tests the
  next significant token on independent scratch. `r.start()` returns
  the first byte of the current token. All three observe the cursor of
  the current branch. On a restored cursor, refresh the scratch before
  inspecting it. A deterministic token at the same byte in the same
  immutable revision can be reused. When the reader uses [shared
  pieces](Parsing.md#use-piece-as-the-written-leaf), keep this refresh
  after a separator and on retry. Never reuse facts about a grammar
  mark merely because the bytes match.
* `r.take()` saves the half-open `ByteSpan` before advancing.
  `r.expect(text)` requires and takes it. `r.accept(text)` consumes
  only on a match. `r.reject(label)` records the ordinary located failure
  and invokes `Parsing::@reject`. Preserve the lexical failure for a
  malformed token. `r.missing(label)` registers a finding and returns
  `[start,start)` without consuming. The finding can cover a nonempty
  delimiter. A token expectation such as `⊥` retains its token category.
* `r.commas(close, first) {{ ... }}` runs an element at each position,
  leaves the complete closer untouched and returns whether it consumed
  a final comma. An empty element may leave progress to the separator.
  A returned reference is formed in the named destination. Constructors
  such as `new_member` initialize absent optional edges and `next` to
  null. `append` sets the appropriate first, last and successor links
  in source order on that list alone.

## A cap member

Apply [Cap declarations and binders](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#cap-declarations-and-binders) and the [comma rule](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Source.md#comma-separated-lists).
Start with [CapInputs](../workloads/projects/writers/CapInputs.cod) and
[CapResults](../workloads/projects/writers/CapResults.cod). The first
`@log` below has two damaged inputs and one real input. Its later
namesake must be usable. The final comma introduces no extra member.

```cod
export cap Logging {
    export proc @log(, : , message:String,),
    export proc @log(message:String),
    export here @quit() -> ,
    export here @cancel() -> ⊥,
}
default { Logging { @log, @cancel } }
proc write(text:String) -> UInt64 {
    val bad <- ;
    perform Logging::@log(text)
    return 42
}
```

[Caps.cod](../compiler/grammar/Caps.cod) reads the name and any parents.
It includes a short head's semicolon in its extent and leaves consumption
to the declaration loop. A braced head requires the closing brace.
Only after `cap_declaration` returns does [Parser](../compiler/Parser.cod)
attach the doclet, link the cap into the unit and count it.
`cap_member` makes a single unlinked syntax node. Its location starts
after any description,
at `export` when present. `using` introduces neither a declaration nor
a new publication mark.

The private list operation in `Caps.cod` is
`append_cap_member(decl, cap_member(r) where [N -> N])`. The grammar
maintains both ends of the list until the cap is ready to link.
The `decl.append` spelling below illustrates the operation. Defining
an OO method in `Caps.cod` would require an [import of Cap](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#public-selectors).
Defining a public method on [Cap](../compiler/Syntax.cod) itself would
expose list construction to syntax clients.

[Named dotted calls](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#named-dotted-calls)
also allow a free family. In the absence of an applicable OO member,
a private `append` in `Caps.cod` could supply the second tier. An applicable
one there would precede a public free `append` in the defining module
of Cap. The language calls for a default warning when a dotted call
can reach a free family. The explicit rule name keeps this operation
independent of other families called `append`. The seed currently
requires a visible member family for this dotted call.

```cod
proc members(view r:Reader[I,P,L], decl:Cap in N)
    -> void ∀[const owner I, owner P, const owner L, owner N] {
    r.expect("{")
    r.commas("}", AllowEmpty:FirstItem) {{
        decl.append(cap_member(r) where [N -> N])
    }}
    decl.past <- r.expect("}").past
}

proc cap_member(view r:Reader[I,P,L])
    -> ref CapMember in N ∀[const owner I, owner P, const owner L, owner N] {
    if (r.at("using")) {
        val start <- r.take()
        if (r.is_symbol()) {
            return free_inclusion(start, r.take()) where [N -> N]
        }
        const ref use = qualified_name(r, CapInclusion:QualificationSite) where [N -> N]
        return member_inclusion(start, use) where [N -> N]
    }

    ptr doc:const ByteSpan in N = leading_doclet(r) where [N -> N]
    val first <- r.start()
    if (r.at(",") || r.at("}")) {
        return member_gap(doc, r.missing("cap member")) where [N -> N]
    }
    val published <- r.accept("export")
    val kind <- member_keyword(r)
    val keyword <- r.take()
    val label <- if (r.at(name_follower(kind))) {
        r.missing("symbol name")
    } else { r.symbol_name() }
    const ref m = new_member(doc, first, published, label) where [N -> N]

    if (kind == (Procedure:MemberKind) || kind == (Exit:MemberKind)) {
        callable_member(r, m, kind, keyword)
        return m
    }
    if (kind == (Function:MemberKind)) {
        const ref fn = function_type(r, BracedResult:ClauseSite) where [N -> N]
        m.set_function(keyword, fn)
        return m
    }

    val colon <- r.expect(":")
    if (kind == (Value:MemberKind)) {
        val ty <- if (r.at(",") || r.at("}")) {
            r.missing("value type")
        } else { r.type_name() }
        m.set_value(keyword, colon, ty)
        return m
    }

    val view_member <- kind == (View:MemberKind)
    const ref ty = cap_target(r, !view_member) where [N -> N]
    m.set_target(kind, keyword, colon, ty)
    if (!empty(ty.type_name) && r.owner_clause_start()) {
        r.take()
        val site <- if (view_member) { OwnerList:BinderSite } else { SymbolOwners:BinderSite }
        m.set_owners(binder_list(r, site) where [N -> N])
    }
    return m
}
```

`member_keyword` recognizes exactly `val`, `view`, `ref`, `ptr`, `func`,
`proc` and `here` before consumption and rejects any other introducer.
`name_follower` is `:` on the first four and `(` on the last three.
A bare `export` cannot turn into a whole-member gap. An orphan doclet
before a comma or close belongs to the gap. A free inclusion keeps
the entire symbol. A qualified inclusion keeps both colons, qualifier
and suffix. For `using Clock::` at a delimiter, keep the empty suffix
there and end the member at the separator. Resolve the qualifier but
create no dependency on the absent suffix.

The quantifier is consumed before the bracketed binder list.
The setters fill just the corresponding [syntax fields](../compiler/Syntax.cod).
Preserve `ptr` versus `ref`, target access separately from owner access,
and actual binder sites. A missing target leaves the end at the colon.
A missing function output leaves it at the arrow. Otherwise finish at
the last written type, owner or binder close. Use the normal function
output name check. A missing borrower role after `in` ends its written
target at `in`, even if a subsequent binder list extends the member.
Keep the [direct borrow checks](../workloads/projects/writers/Cells.cod)
before uniqueness, including a nonempty matching role.

### One input list per committed callable

```cod
proc callable_member(view r:Reader[I,P,L], m:CapMember in N,
                     kind:MemberKind, keyword:ByteSpan)
    -> void ∀[const owner I, owner P, const owner L, owner N] {
    const ref inputs = new_parameters() where [N -> N]
    val parens <- method_inputs(r, inputs)
    check_cap_inputs(r, kind, parens, inputs)

    if (kind == (Procedure:MemberKind)) {
        const ref proc_head = m.set_procedure(keyword, parens, inputs.first)
        if (r.at("->")) {
            val arrow <- r.take()
            val result <- if (r.at(",") || r.at("}")) {
                r.missing("result type")
            } else { r.type_name() }
            proc_head.set_result(arrow, result)
            m.past <- if (empty(result)) { arrow.past } else { result.past }
        }
        return
    }

    val arrow <- r.expect("->")
    val result <- if (r.at(",") || r.at("}")) {
        r.missing_token("⊥")
    } else { r.expect("⊥") }
    m.set_exit(keyword, parens, inputs.first, arrow, result)
    m.past <- if (empty(result)) { arrow.past } else { result.past }
}

proc method_inputs(view r:Reader[I,P,L], inputs:Parameters in N)
    -> val ByteSpan ∀[const owner I, owner P, const owner L, owner N] {
    val left <- r.expect("(")
    r.commas(")", AllowEmpty:FirstItem) {{ parameter(r, inputs) }}
    val right <- r.expect(")")
    check_inputs(r, inputs)
    return span(left.first, right.past)
}

func check_cap_inputs(view r:Reader[I,P,L], kind:MemberKind,
                      parens:ByteSpan, inputs:const Parameters in N)
    -> void ∀[const owner I, owner P, const owner L, const owner N] {
    each_parameter(inputs) (input) => {
        if (unsupported_cap_input(input)) {
            if (kind == (Procedure:MemberKind)) {
                r.expected_at(parens.first, 1:ByteLength, "plain named cap procedure inputs")
            } else {
                r.expected_at(parens.first, 1:ByteLength, "plain named cap exit inputs")
            }
            return
        }
    }
}
```

`set_procedure` initializes the end at `parens.past`. No arrow means
no result syntax. An explicit `void` is a real type. The ordinary
parameter rule retains a whole missing item at a comma, the missing
label at the colon in `:T`, and the absent type in `x:` at the comma
or close. `()` has no item and `(,)` has one missing item. A label
`ref:T` is a name. `x:ref` reaches the type-name check.

`each_parameter` invokes a synchronous `here` callback. Its single-brace
`return` leaves `check_cap_inputs` after the first limitation in the list.
`unsupported_cap_input` checks written storage modes, initial places,
raw markers, packs, callback and action forms and richer targets. A gap
alone is never evidence of one of those forms. `expected_at` registers
a finding without moving the cursor.

`check_cap_inputs` inspects the returned parameters during collection,
including on the outline path. While support is limited to flat named
types, diagnose a written richer input such as `ref x:T` at the opening
parenthesis. Inspect
the real entries even if a different slot is missing. Never turn an
unsupported entry into an unreported absence. Remove that restriction
as its contract is implemented. Share that structural decision with
formation. Missing names, gaps, unsupported shapes and a written arrow
without a result cannot reserve a requirement. Two complete declarations
still conflict. Keep the later initializer finding and `return 42`.

No second scan is needed here. Keep a separate exact-arrow probe when
`using "./N.cod" X as effect @score(x:T)` may end the alias at `effect`
and leave a call. A tentative probe changes neither the cursor nor the
grammar. The distinction is visible in [the committed-input comparison](Parsing.md#read-committed-inputs-once).

## Direct symbol initialization

In [Progress.cod](../workloads/projects/writers/Progress.cod), a parent
uses a block to initialize two fields. Its child supplies two arguments
to the declared type's constructor. CoD v0.8.9
[Direct initialization of a bits symbol](https://github.com/e-wrks/cod-lang/blob/v0.8.9/spec/Source.md#direct-initialization-of-a-bits-symbol)
puts the type on the symbol declaration. Inserting a construction
expression here would invent a type spelling and lose the distinction
between an executable field write and a constructor argument.

[The head probe](../compiler/grammar/heads/bindings/Bindings.cod)
distinguishes `effect init::@s <- value` from `effect init init::@s()`.
The second spelling has an introducer followed by a qualified symbol.
After the symbol, [Parser](../compiler/Parser.cod) reads a group of
statements or a round list. Both `{}` and `()` have extents even when
neither contains an item. The committed constructor list owns its
argument findings through the close or a rejection. A later `=>`
cannot reinterpret them as callback parameters. On departure
`report_gaps` visits only the linked arguments and uses a separate
diagnostic so the terminal issue survives.

[The project observer](../workloads/projects/README.md#read-a-direct-bits-installation)
checks the syntax. Resolving the contract, preparing an independent
payload and restoring an earlier installation belong to
[the supplying scope](ControlFlow.md#prove-supply-at-the-use).

## Read a producer result

Start at the first spelling after the caller's arrow. The
[shared rule](Parsing.md#read-result-contracts-recursively) returns one
result with its optional marker and complete target. For `action` keep that keyword
and attach the invocation read from its opening bracket. Read the
inner result recursively. A missing name before the close or the
next binder clause has an empty site there. The caller consumes
the boundary. No second scan has to match brackets or find the end
of an owner clause.

For [choice](Parsing.md#keep-the-producers-result-through-choice)
read a synchronous formal's result immediately after its own arrow.
Keep the exact `view` token separately from the following name, the
optional checked clause and the enclosing routine result. A missing
element in `here first() -> view , here second() -> E` retains the
marker and an empty name at the comma. The parameter list still owns
that comma. Preserve the existing `ref T in O` sites, and keep the
[cap exit](../compiler/grammar/Caps.cod) confined to its bottom result.

The [action signature](#an-action-signature) owns its own arrow and
closing bracket. In `[-> view E]` the mode belongs to this invocation,
including when nested. The signature's `in G` still places the
receiver. Keep a missing name at `]` distinct from an omitted marker.
Publish only with the selected declaration. Until checking can preserve
the result, withhold a header before resolving the bare name as an
ordinary value. In particular `view bool` could lend a scalar.

## An action signature

Read [BoundAction, both operators and join](../bundled/monad/__modu__.cod)
under CoD v0.13.1 [Asserting and forwarding a cap](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#asserting-and-forwarding-a-cap).
One field supplies an action as an input. The formal of `join` supplies
one as a result. The inner `in O` belongs to the inner contract in both.

```cod
action target:[action[-> I] throwing XI from FI in O, R... -> A] throwing X from F in O
action source:[-> action[-> A] throwing X2 from F2 in O] throwing X1 from F1 in O
```

The field rule has already selected the action form. It owns the
introducer and field name. The ordinary member loop owns the comma
after the field. The formal reader calls the same rule with `ActionFormal`.
For a returned action, `result_contract` passes the enclosing site
to the signature, including `ActionOperation` for a knowhow operation
and `ActionRoutine` for an ordinary factory.

```cod
proc action_field(view r:Reader[I,P,L], fields:Members in N)
    -> void ∀[const owner I, owner P, const owner L, owner N] {
    val keyword <- r.expect("action")
    val label <- r.name()
    r.expect(":")
    const ref contract = action_contract(r, ActionField:ClauseSite) where [N -> N]
    fields.append(new_action_field(keyword, label, contract) where [N -> N])
}

proc action_contract(view r:Reader[I,P,L], site:ClauseSite)
    -> ref const ActionContract in N ∀[const owner I, owner P, const owner L, owner N] {
    val left <- r.expect("[")
    const ref inputs = new_action_inputs() where [N -> N]
    r.commas("->", AllowEmpty:FirstItem) {{
        if (inputs.ends_in_pack()) { r.reject_token("->") }
        inputs.append(signature_input(r) where [N -> N])
    }}
    val arrow <- r.expect("->")
    const ref result = result_contract(r, NestedOutput:ClauseSite) where [N -> N]
    ptr clause:const ByteSpan in N = null
    ptr binders:const Binder in N = null
    if (owner_clause_start(r.source, r.token)) {
        val intro <- r.take()
        const ref roles = binder_list(r, OwnerList:BinderSite) where [N -> N]
        clause = make ByteSpan in N { first <- intro.first; past <- roles.past }
        binders = roles.first
    }
    val right <- r.expect("]")

    ptr capability:const ByteSpan in N = null
    if (r.accept("with")) {
        capability = saved(r.name()) where [N -> N]
    }
    ptr exits:const ContractSet in N = null
    ptr incoming:const ContractSet in N = null
    if (r.at("throwing")) {
        exits = contract_set(r, site) where [N -> N]
    }
    if (r.at("from")) {
        incoming = contract_set(r, site) where [N -> N]
    }
    r.expect("in")
    val role <- if (owner_boundary(site, r.source, r.token)) {
        r.missing("identifier")
    } else { r.name() }
    return make ActionContract in N {
        signature <- span(left.first, right.past)
        inputs = inputs.first
        arrow <- arrow
        result = result
        clause = clause
        binders = binders
        capability = capability
        exits = exits
        incoming = incoming
        owner_name <- role
    }
}

proc signature_input(view r:Reader[I,P,L])
    -> ref Parameter in N ∀[const owner I, owner P, const owner L, owner N] {
    const ref input = new_positional_parameter(r.token.first) where [N -> N]
    if (r.at(",")) {
        input.target = plain_type_use(r.missing("action input")) where [N -> N]
        return input
    }
    val invocation <- r.at("action")
    if (invocation || r.at("ref") || r.at("view")) {
        input.mode = saved(r.take()) where [N -> N]
    }
    input_tail(r, input, NestedInput:ClauseSite, invocation)
    return input
}
```

[Read the input tail](Parsing.md#share-callable-signatures) after
a positional mode or a named formal's colon. For a nested action
reenter `action_contract` with that caller's boundary. Otherwise
read a type including its qualifier, actuals and any owner suffix.
After `view const`, leave a comma or the exact arrow for the
invocation and record an empty target there. A named formal has
its own closing parenthesis. Only the positional form with no
mode admits the final pack expansion in this list.

`saved` stores a copy of the span in N. `ends_in_pack` checks the last
item's real ellipsis. It runs only if another item is to be read.
`[R..., -> A]` is complete. Reject `[R...,, -> A]` at the second comma
and `[R..., S -> A]` at `S`. Never accept a prefix of a longer operator
as the arrow. CoD v0.13.1 [reserves these words](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#reserved-words).
A `ref` input needs its target. A written result `action` needs
its opening bracket. The older operation and invocation readers
could take the keyword alone as an ordinary name. In `[-> action]`
the shared reader now expects `[` at `]`.

| Signature | Result at the enclosing rule |
| --- | --- |
| `[-> A]` | No inputs, real arrow and output |
| `[, -> A]` | One empty type at the comma and an input finding |
| `[T, -> A]` | One real input |
| `[T,, R... -> ]` | T, an empty input and a pack, plus an empty result at the close |
| `[action[-> ] in O -> A]` | The inner finding leaves both arrows, both closes and A intact |

`owner_boundary` examines the follower of the **written** `in`. For a
field allow comma or `}` and for a formal comma or `)`. A
[typed local](Parsing.md#bind-a-local-action) leaves the initializer's
`=` for the binding. A nested input stops at comma or exact `->`.
A nested output stops at the outer close or a complete binder introducer. An operation or ordinary factory may
also start its own binders there. A routine body or terminator stays
with the routine. In `in forallOwner ∀[owner forallOwner]` the name
is complete. In `in forall[owner G]` the owner is missing. The
summary and owner readers use the same `ClauseSite` and nonconsuming
test. In `from in ∀[A, owner O]` on an operation, keep an empty term
at `in` and an empty owner at `∀`. In `throwing incoming in O`,
`incoming` names the term and `in` introduces O. Leave each delimiter
for its owner. An absent arrow or absent `in` is an ordinary rejection
here. Check the next field, binder list or routine body independently
after a recovered gap. A damaged tree remains inspectable and fails
compilation.

## A module selection

Follow [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#public-selectors) and [Selecting cap members](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-cap-members).
In [Watch](../workloads/projects/writers/Watch.cod) a short procedure
name arrives by two paths. Only the last request grants extension at
`@write`. An interrupted alias in that request must leave the earlier
bindings and their permissions intact.

```cod
using "./Logging.cod" Logging { @log as @write }
using "./Monitor.cod" var @requestId
import "./Monitor.cod" Monitor { @requestId, @log as @write }
proc @write(message:String) -> void {}
```

The declaration rule has recognized a request and consumed any
`export`. It leaves `using`, `import`, `from` or `symbol` to the rule.
In particular `export from` needs the path witness, and `symbol from`
is distinct from a symbol declaration. Every attempt owns its draft.
The caller below runs at the outer item boundary, where no enclosing
choice can undo a successful item. Only then may the [module reader](Parsing.md#report-a-failed-dependency)
start a recursive read. A pcl checkpoint cannot retract an opened file.
See CoD v0.9.0 Parser, [Transactional parsing state](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/libraries/Parser.md#transactional-parsing-state).

```cod
enum SelectionLevel:UInt8 { BeforeList, OuterSelectors, SingleMembers, NestedMembers }

proc read_request(here committed(ref request:Request in N) -> void,
    view r:Reader[I,P,L], unit:Unit in N, published:bool)
    -> void ∀[const owner I, owner P, const owner L, owner N] {
    val level <- BeforeList:SelectionLevel
    ptr accepted:Request in N = recover_committed(
        () => {{ return selection(r, published, level) where [N -> N] }},
        (original_at) => {{ return recover_selection(r, original_at, level) }}
    ) where [Request -> T, N -> O]
    case accepted of {
        null -> {};
        ref request:Request in N -> {
            unit.append_request(request)
            r.publish_request()
            committed(request)
        }
    }
}

proc selection(view r:Reader[I,P,L], published:bool, ref level:SelectionLevel in R)
    -> ref Request in N ∀[const owner I, owner P, const owner L, owner N, const owner R] {
    val identity <- r.at("symbol")
    val extend <- r.at("import")
    if (published) {
        if (!extend && !r.at("from")) { r.reject("import or from") }
    } else {
        if (!extend && !identity && !r.at("using")) { r.reject("selection") }
    }
    r.take()
    if (identity) { r.expect("from") }
    const val path <- r.quoted_path()
    if (!identity && r.accept("{")) {
        level <- OuterSelectors:SelectionLevel
        cut()
        const ref group = choose(
            () => {{
                val dots <- require_wildcard(r)
                const ref all = new_request(path, extend, published) where [N -> N]
                all.append(all_entries(dots) where [N -> N])
                return all
            }},
            () => {{
                const ref list = new_request(path, extend, published) where [N -> N]
                r.commas("}", RequireFirst:FirstItem) {{
                    list.append(selector(r, GroupedSelector:SelectorSite, level) where [N -> N])
                }}
                return list
            }}
        ) where [Request -> T, N -> O]
        r.expect("}")
        return group
    }

    const ref request = new_request(path, extend, published) where [N -> N]
    if (identity || !omitted(r)) {
        val site <- if (identity) { SymbolSelector:SelectorSite } else { SingleSelector:SelectorSite }
        request.append(selector(r, site, level) where [N -> N])
    } else {
        if (publication_only(request)) {
            cut()
            r.reject("explicit public selector")
        }
    }
    return request
}
```

`quoted_path` requires a quoted token and returns its interior extent
in the original source. `new_request` leaves both list ends, `next` and
`shadow` null. Preserve the actual path spelling for [parent access](CompilerModules.md).
`extend` is set by `import`, including `export import`. `export from`
introduces no local binding. A `symbol from` request takes one symbol.
`omitted` uses the existing [contextual boundaries](../compiler/grammar/heads/publication/Publication.cod)
on independent scratch. At end of input, a semicolon or a witnessed
next declaration, leave the selector list empty. A possible name such
as `proc` followed by `@score` still needs the method-head distinction.
`default { @stop }` can select a cap named `default`. A witnessed
`default { var @count }` starts a separate default group. Preserve a
following doclet or damaged lexical item for its own diagnostic.

`require_wildcard` uses a quiet expectation for exactly `..`. The cut
after `{` commits the open choices. The **later** choice still retries
from just inside the brace. A successful wildcard followed by a comma
fails at the required close. That failure cannot reenter the named arm.
Both module and member `{..=}`, `{...}` and `{}` fail. A wildcard's name
covers both dots. It is the sole entry. Omission and wildcard stay
distinct until formation.

### Names and nested members

```cod
proc selector(view r:Reader[I,P,L], site:SelectorSite, ref level:SelectionLevel in R)
    -> ref Selection in N ∀[const owner I, owner P, const owner L, owner N, const owner R] {
    val grouped <- site == (GroupedSelector:SelectorSite)
    if (grouped && following_item(r, GroupName:SelectionBoundary)) {
        r.reject("selector")
    }
    val kind <- if (site == (SymbolSelector:SelectorSite)) {
        SymbolFrom:SelectionKind
    } else { take_selector_kind(r) }
    val original <- selected_name(r, kind)
    val local <- original
    if (r.at("as") && !rule_or_qualified_call(r)) {
        r.take()
        if (!grouped && interrupted_alias(r)) {
            cut()
            r.reject("alias of the same name form")
        }
        if ((grouped && following_item(r, GroupName:SelectionBoundary)) ||
            ((kind == (OperatorName:SelectionKind)) != r.at("("))) {
            r.reject("alias of the same name form")
        }
        local <- selected_name(r, kind)
    }
    const ref item = new_selection(kind, original, local) where [N -> N]
    if (kind == (Ordinary:SelectionKind) && r.at("{")) {
        val enclosing <- level
        level <- if (grouped) { NestedMembers:SelectionLevel } else { SingleMembers:SelectionLevel }
        if (!grouped) { cut() }
        const ref list = member_list(r, true) where [N -> N]
        level <- enclosing
        item.members = list.first
    }
    return item
}

proc explicit_member(view r:Reader[I,P,L], aliases:bool)
    -> ref SelectedMember in N ∀[owner N, const owner I, owner P, const owner L] {
    val site <- if (aliases) { MemberName:SelectionBoundary } else { ItemStart:SelectionBoundary }
    if (r.at("}") || following_item(r.source, r.token, site)) {
        reject(r.source, r.run, r.issue, r.token, Label:Expectation, "member name")
    }
    val kind <- member_kind(r.source, r.token)
    val original <- member_name(r, kind)
    ptr alias:const MemberAlias in N = null
    if (aliases && r.at("as") && !rule_or_qualified_call(r.source, r.token)) {
        val marker <- r.take()
        if (kind != member_kind(r.source, r.token) || following_item(r.source, r.token, ItemStart:SelectionBoundary)) {
            reject(r.source, r.run, r.issue, r.token, Label:Expectation, "alias of the same name form")
        }
        val local <- member_name(r, kind)
        alias = make MemberAlias in N { marker <- marker; name <- local }
    }
    return make SelectedMember in N {
        name <- original; kind <- kind; alias = alias; next = null
    }
}

proc require_wildcard(view r:Reader[I,P,L]) -> val ByteSpan ∀[const owner I, owner P, const owner L] {
    described("") {{ require("..", r.source, r.run, r.issue, r.token) }}
    return r.take()
}

proc member_list(view r:Reader[I,P,L], aliases:bool)
    -> ref SelectedMembers in N ∀[owner N, const owner I, owner P, const owner L] {
    if (r.token.first != r.run.state.offset) { look(r.source, r.run, r.token) }
    r.expect("{")
    const ref members = choose(
        () => {{
            val dots <- require_wildcard(r)
            const ref all = make SelectedMember in N {
                name <- dots; kind <- AllMembers:MemberSelection; alias = null; next = null
            }
            return make SelectedMembers in N { first = all; last = all }
        }},
        () => {{
            const ref list = make SelectedMembers in N { first = null; last = null }
            r.commas("}", RequireFirst:FirstItem) {{
                append_member(list, explicit_member(r, aliases) where [N -> N])
            }}
            return list
        }}
    ) where [SelectedMembers -> T, N -> O]
    r.expect("}")
    return members
}
```

`take_selector_kind` consumes a kind word only on `var` or `proc` with
a following symbol. `selected_name` reads the whole symbol on those
paths and on `symbol from`, the inner spelling of an operator between
parentheses, or an ordinary family name. `member_kind` distinguishes
those same three name forms without a kind prefix. An unaliased
selection's local span equals its original span. A member alias has
its own marker and local name. Keep the original spelling for lookup
and the selected spelling for the local grant. Validate a type alias
as a type name after resolving the entry.

`interrupted_alias` is the singleton after-`as` probe. Reuse the
declaration, accessor, installation, binding and default witnesses.
For example, preserve `X as default { (==) }` and `X as val` ahead of
a separate transfer. In [RoutineAfterAs](../workloads/projects/types/RoutineAfterAs.cod)
the `V as` immediately before `default { var @count }` must reject at
`default` and leave it untouched. A grouped selector already has a cut
and uses the group boundary. A contextual `using` before a comma can
name a member. Before a quoted path it starts a new request.

### Recover once and publish once

```cod
func recover_selection(view r:Reader[I,P,L], original_at:ByteOffset, level:SelectionLevel)
    -> bool ∀[const owner I, owner P, const owner L] {
    if (r.token.first != r.run.state.offset) { look(r.source, r.run, r.token) }
    val current <- level
    val depth <- if (current == (NestedMembers:SelectionLevel)) { 1:UInt64 } else { 0:UInt64 }
    val site <- ItemStart:SelectionBoundary
    while (!r.end()) {
        if (depth == 0 || (depth == 1 && current == (NestedMembers:SelectionLevel))) {
            if (following_item(r, site)) return true
            if (r.accept(";")) {
                if (depth != 0 && r.accept("}") && r.at(",")) {
                    depth <- 0
                } else {
                    r.accept("}")
                    return true
                }
            }
        }
        if (depth == 0 && r.accept("}")) return true
        if (r.malformed() && r.token.first != original_at) {
            report_malformed(r.run, r.issue, r.token.first)
        }
        if (depth == 0 && current == (NestedMembers:SelectionLevel)) { current <- OuterSelectors:SelectionLevel }
        site <- ItemStart:SelectionBoundary
        if (r.at(",")) {
            site <- GroupName:SelectionBoundary
            if (depth == 0 && current == (OuterSelectors:SelectionLevel)) {
                if (sibling_members(r)) { current <- NestedMembers:SelectionLevel }
                else { site <- AfterGroupComma:SelectionBoundary }
            }
            if (current == (NestedMembers:SelectionLevel) || current == (SingleMembers:SelectionLevel)) {
                site <- MemberName:SelectionBoundary
            }
        } else {
            if (depth == 0 && r.at("as")) { site <- GroupName:SelectionBoundary }
        }
        if (r.at("{")) { depth <- depth + 1 }
        if (r.at("}")) { depth <- depth - 1 }
        r.take()
    }
    return false
}
```

Use the recovery cursor chosen by pcl. A restored cursor can leave
the last attempted token stale. Refresh with [look](../compiler/TokenReader.cod)
at that cursor before examining a token. The original byte offset is
only for avoiding a duplicate malformed-byte report. Use the reader's
working issue to allocate separate diagnostic scratch in P.

Scan significant tokens. Braces in comments and strings have no
effect. [SelectionLevel](../compiler/grammar/Selections.cod) records the list the
grammar actually entered. Save the enclosing level and restore it only
on a successful member close. This local fact survives a failed named
arm and has no part in deciding retry.

A Boolean sufficed to count the extra close. It could not say which
names can follow a comma. In a singleton member list, `default { (==) }`
begins a default group. In an outer selector list it can select from
a head named `default`. At a member boundary `func as x` selects a member
but `func as() -> void {}` begins a declaration. A single enum loan
also keeps the before-list case distinct. In
`export from "./Live.cod" @, F { using "./Missing.cod" Y } }`
there was no opening selector brace. Opening Missing here would
manufacture a dependency. The seed still lends Boolean slots, including
the managed `previous` in [choice](../bundled/pcl/Choice.cod).

At an outer comma in recovery, keep `func as x` and `default { (==) }`
as selector readings. A new declaration can itself be named `as`.
Use a positive witness such as `enum as:`, `data as {`, `func as() ->`
or a first formal as in [Interrupted.cod](../workloads/projects/types/Interrupted.cod).
An operator such as `(==)` or `([])` supplies no formal. The semicolon
in `type as ; }` can synchronize a missing alias. This extra lookahead
only helps resume a failed group. Ordinary selection still follows
CoD v0.8.8 [Selecting a module](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-a-module).

A semicolon can precede both closes. When an inner close leaves an
outer comma, continue that group. At such a comma `sibling_members`
checks an ordinary name, optional ordinary alias and opening brace on
independent lookahead. It leaves the comma on a miss and stops on the
brace on a hit. That witness restores the member boundary for the next
list. Inside it a quoted path after `using` starts a following request,
even if closes appear later. A raw brace or a brace after an operator
or symbol confers no such boundary. Count deeper braces without
selecting a new item inside them. Report additional malformed bytes
once. Reaching end without synchronization propagates the failure.

`recover_committed` registers the original finding once on accepted
recovery. Only a successful parse delivers a request. The append and
the single increment each of the visible `GrammarMark` and published
count form one nonrejecting step. There is no path from an abandoned
list to a dependency open, fixity change or grant. The dependency
reader sees only linked requests. A valid request can still name a
damaged provider. Fail both requests to that provider, retain the
ordered findings and read a repair in a fresh world. In the clean
Watch case both paths to `@write` merge at `Logging::@log`. Replacing
the import by `using` leaves the method without a grant.

## What the callers require

These are proposed operations. The released semantics come from
[choice](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Parser.md#backtracking-at-choice),
[commitment](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Parser.md#committing-to-a-production)
and [transactional state](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Parser.md#transactional-parsing-state).
Keep the existing callers of [Parsing](../bundled/pcl/Parsing.cod)
working. Check the existing direct child selection for `separated`. Check
any namespace publication through [pcl](../bundled/pcl/__modu__.cod)
and review new public contracts with the owning library.

### Reading a separated list

Today the after-separator action synchronizes the borrowed lexeme
with the byte cursor. When [pcl reads the token stream](Parsing.md#read-tokens-with-one-session-cursor),
the grammar still owns trivia policy and the closer predicate. Advancing
or restoring the session must suffice to observe the correct leaf.
In the [indexed example](Parsing.md#index-the-input-in-its-own-domain),
the comma advances from piece 4 to 5. Consuming the space, comment
and CRLF with indentation advances to 8. Restoring 5 must expose
the same space. Keep the current refresh until the stream supplies
that behavior.

```cod
proc Reader[I,P,L].commas(here element() -> void,
                          close:const String in S, first:FirstItem)
    -> bool ∀[const owner I, owner P, const owner L, const owner S] {
    return separated(element,
        () => {{ return self.at(close) }},
        () => {{ self.refresh() }},
        ",":Rune, first)
}
```

[Parsing](../bundled/pcl/Parsing.cod) supplies the `separated` overload
with synchronous `here at_close() -> bool` and the after-separator action.
The Rune overload delegates to it for single-rune clients. The closer
may refresh private scratch. It cannot
consume input, change grammar state or emit a finding. A checked
departure still propagates. The grammar owns the exact token and the
location of its eventual consumption. pcl owns the following loop.

1. For `AllowEmpty`, an initial close returns false. For `RequireFirst`
   run the element even there so it supplies the required expectation.
2. Invoke the element once. Preserve its rejection or checked departure.
   Enforce the existing session and cursor range checks. Without a
   separator, finish with false and let the caller require the close.
3. Consume the separator, run the supplied trivia and refresh action,
   then test the closer. Return true at a close. Otherwise continue
   with step 2. Every repeat has advanced over a real separator, even
   when the element retained an empty site.

Check a second caller with an exact multibyte closer and an element
which rejects after consuming. Compare an initial close, an interior
gap and a final comma. Preserve the recovery position independently of the retry cursor. No
implicit choice or cut surrounds an element. A boolean suffices for
[postfix and conditional](../compiler/Parser.cod). Pass it alongside
the real parenthesis extent to distinguish `if(test,)` without asking
`call_argument` to predict a separator. Keep the caller's delayed gap
reporting until it knows whether the list belongs to a callback.

### Choosing a result and recovering a committed item

In both sketches T names the result target and O names its
nonallocating owner role. The outer `where [Request -> T, N -> O]`
establishes the expected producer signature before checking either
body. Neither an inline return nor a receiving slot supplies that
evidence. The producer has no open owner slot when invoked. Inside
it, `selection` requests allocation separately through its own
`where [N -> N]` in the sketch. The [production declaration](../compiler/grammar/Selections.cod)
puts `owner N` first, so the producer writes `where [N]`.
A semicolon after the clause still ends that return. See CoD v0.8.8 Calls,
[Declaration and call clauses](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#declaration-and-call-clauses)
and [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Calls.md#direct-lexical-access).

[`choose`](../bundled/pcl/Parsing.cod) takes two synchronous producers
of a required reference with the same target, access and owner.
Each arm assigns a local pointer through `combine`. Even a
producer returning normally can leave a failed parse outcome. A retry
replaces that tentative selection. A rejection skips delivery to the
caller. [The digit comparison](../workloads/context/Grammar.cod) keeps
the receiving span distinct from both producer spans.
Deliver once after cleanup.
`{{ return value }}` supplies the callback's result. A single-brace
supplier's outward return has a different destination. Preserve that
distinction in [result delivery](../bundled/pcl/Rules.cod). Cover
empty successes including false and zero, ordinary consumed failures
and a failure after a successful choice. The latter cannot retry a
sibling. Restore cursor, visible state, publication count, history
and incoming hints on retry. Retain the farthest failure and the
proper expectations at a tie, including custom error priority.
Preserve the committed failure even if a discarded branch went farther.

Keep both choices, including the quiet wildcard expectation. Even
disjoint first tokens need a checkpoint. In the outline comparison
on [c438a15](https://github.com/e-wrks/cod/blob/c438a15222d6a8aad5f9964c32e679c7726cee7b/compiler/Parser.cod),
`using "./X" { E { (` followed by LF and end of input kept the
error and recovery at byte 20. The residual cursor moved from 14 to 18
when the first token alone chose the outer group and to 20 when it
chose both groups. For `export from "./X" { ..=` the retry
expectation at 20 disappeared. A cut before the choice leaves that
choice free to retry. Each arm builds its own list because restoring
parse state cannot undo an ordinary append.

[`recover_committed`](../bundled/pcl/Parsing.cod) takes the active
session and its working diagnostic from the same installation. A
type argument naming an owner could not identify a particular session.
The producer returns `ref T in O`. The synchronizer receives only
`original:ByteOffset` and returns a Boolean. The saved diagnostic stays
with pcl. [The comparison](../workloads/context/Recovery.cod) uses
byte 3 for the original, byte 4 to start recovery and byte 2 for
the residual cursor on failure.

Deliver the reference on ordinary success. Propagate an uncommitted
rejection. On committed failure clear any tentative target and restore
the entry report count and history **before** [with_recovery](../bundled/pcl/Choice.cod)
saves the failed state. Restoring them only inside the synchronizer
would bring back a discarded report on its failure. On true with a
successful outcome register the original once, keep the recovery changes
and return null. On false, rejection or a failed outcome, discard
recovery changes and propagate failure. The receiving slot keeps
its prior selection. Keep outer cuts across nested recovery.
Checked departures run cleanup and skip the remaining normal steps.
Grammar rules need no cut counter, checkpoint restoration or outcome
comparison.

Observe the request list, both grammar counters, diagnostic order,
actual opens and the receiving operator table. Combine a malformed
nested alias, a worse discarded failure, a later independent initializer
and a following valid selection. Check an explicit terminator and a
following item without one. Then close the group in a fresh revision.
A parser that opens the abandoned path and later suppresses its error
fails this comparison even if the printed diagnostics agree.

### Reader placement and compiler support

In [the reviewed Parser](https://github.com/e-wrks/cod/blob/21810909943df4742c34519778c01f9e57151cde/compiler/Parser.cod)
114 of 248 routine heads mention all four types. The literal argument
sequence `source, run, issue, token` appears 594 times. Each object has a
real role. Repeating their wiring makes the grammar hard to see.
Prefer the explicitly borrowed lexical record here. A second private
active context installed by the compiler would shorten some procedure
calls, but a `func` cannot acquire that installation implicitly.
It would also need to agree with the private `Parsing::@active` during
nested sessions. Keep `during` for pcl and keep tokenization with CoD.
A name probe can still take only the source and a lexeme.

[Reader](../compiler/grammar/reader/Reader.cod) now borrows the source,
session, issue and token. Its allocating role P supports storing an
expectation, its spelling and registered history in `r.missing`. I stays
readonly. L grants no allocation but permits token updates. The
[reader interface](../compiler/grammar/reader/__modu__.cod) assembles
the private record and both factories through [named parent selection](CompilerModules.md).
The seed can borrow the record in synchronous callbacks, forward the
element and receive a Boolean observation from the closer. Both cap
lists and the action input list use this path.
[Reading](../workloads/projects/Reading.cod) checks the exact arrow and
the longer operator.

`reader` performs the initial look inside the item and forwards the
fresh result of `current_reader`. A field borrows the current token at
the action head. A knowhow operation shares one reader from its formals
through the result. [Parameters](../compiler/grammar/signatures/Parameters.cod)
passes the list reader to `input_tail` after the colon.
Nested inputs and results share that token and pcl outcome.
[Parser](../compiler/Parser.cod) selects `action_contract` and
`result_contract` through the [actions entry](../compiler/grammar/signatures/actions/__modu__.cod).
[Action.cod](../compiler/grammar/signatures/actions/Action.cod) uses
the reserved `action` token to enter the nested signature directly.
It passes the same reader to [named_type](../compiler/grammar/targets/Targets.cod)
through the [targets entry](../compiler/grammar/targets/__modu__.cod).
[Summaries](../compiler/grammar/types/Summaries.cod) now reads the
throwing and origin terms and the function type through the
[types entry](../compiler/grammar/types/__modu__.cod).
The list uses private free operations for the final pack check and
append. The [three gaps](../compiler/Inventory.md#change-a-list-rule) now leave the
comma, closing bracket or enclosing boundary with its caller.
A missing action result uses the same identifier expectation as
a written owner clause without its name.

The [retained request check](../workloads/worlds/README.md#recover-a-selection-before-formation)
uses a full producer with a named reference target. The seed checks the
body with the owner supplied by the enclosing call. The [syntax
visitor](../workloads/projects/README.md#read-the-supplier-contract)
also reads the producer's target, access and owner from the original
source. The seed matches explicit type and nonallocating
owner arguments in declaration order on the outer invocation.
Use labels or group a positional call where a following index could
instead supply the final expression of a value block.

[Selections.cod](../compiler/grammar/Selections.cod) calls `recover_committed`
in `read_request`. Only this caller receives both the optional result
and the unit. It appends and advances both counters directly in the
present arm. The sketch names these operations `append_request` and
`publish_request`. The synchronizer checks the recovery token against
the session cursor before scanning. Only pcl interprets cuts and
outcomes for this item.

At the outer group, `choose` returns the successful arm's request.
Both arms see the same immutable unquoted path. A mutable local
product slot in that position still fails seed capture. The selector
does update its own local span when there is an alias, without
capturing that slot. Private `append_selection` takes the returned
selector and maintains both list ends. The inner choice also returns
a list. The wildcard links its one member to both ends. The other
arm appends completed names one by one. The default caller passes
`false` for aliases and uses the item boundary at a name. Its outer
`AllowEmpty` list takes the end from `r.expect("}").past`. Only a
completed initial group can receive the module doclet.
[Parser](../compiler/Parser.cod) makes that decision after receiving
the detached group through [grammar](../compiler/grammar/__modu__.cod).
It also links a standalone mark only after `export_name` returns.
A grouped mark uses the same member list with aliases disabled.
Preserve the result type and destination owner through calls, forwarding,
rejection and cleanup. A required reference
can become optional at the recovery boundary. A callback may not escape
the lifetime of the producing region.

**Evidence boundary.** With [16f2d38](https://github.com/e-wrks/cod/tree/16f2d38f6b0353ffc0e69dba40c7bf547239d72c)
the production project reader accepted the combined rule bodies with
the standard operator selections. The damaged Logging example gave
five findings in source order at the first comma, the colon, the
next comma, the missing bottom and the later initializer. That run checked
only the reader on those source texts.

At that revision the lexical-record experiment reached the
nonallocating owner restriction in [Form](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/Seed/Form.lean). The ordinary `here` reader in
[Read](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/Seed/Read.lean) required `void` and the capture path in
[Select](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/Seed/Select.lean) could reject an outer lexical record.
Exercise each operation independently, then run the combined grammar.
Extend the seed and production readers for the settled features these
callers need. Keep any unsupported syntax explicit until that stage
lands. Recheck the original pcl clients, cost per actual revision,
growth, cleanup and independent tree lifetimes under the
[architecture criteria](Parsing.md#accept-an-architecture-change).
