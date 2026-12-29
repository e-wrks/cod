# Organizing the compiler around its callers

[Parser decisions](Parsing.md#design-the-namespace-interface) · [Three rules](GrammarRules.md) · [World formation](ModuleWorlds.md)

## Keep the project reader small

A client selects `read_project`, `new_tree` and the retained syntax
through [compiler/__modu__.cod](../compiler/__modu__.cod). A change to
cap input syntax should affect the rule, the corresponding check of a
completed contract and its observers. There is no reason for that change
to give the client access to the draft list or require it to learn a
new dependency route.

Organize large implementations into a directory tree. Give each level
with consumers a `__modu__.cod` that assembles the operations **its**
clients need. Keep implementation definitions private in ordinary
files. Do not add an `export` to let another implementation file reach
a helper. A smaller namespace can present a narrow interface to both.
Where a direct child already has intentional clients, preserve that
interface through the migration. The language's rules for an explicitly
published child still apply, including the [pcl child interfaces](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/libraries/Parser.md#direct-child-selections).

## Exercise the boundary before moving a definition

The small example below replaces a long grammar with a routine whose
actual result is easy to tell apart from another implementation.
These are proposed inputs for both compilers. Apply CoD v0.8.8
[Selecting a module](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#selecting-a-module),
[Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#public-selectors)
and [Project roots and entry files](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#project-roots-and-entry-files).
The [freight example](https://github.com/e-wrks/cod-lang/blob/v0.8.8/design/NamespaceModules.md)
shows why a second route matters.

```cod
# grammar/signatures/Leaf.cod
func identify() -> UInt64 { return 42 }
func detail() -> UInt64 { return 13 }
```

```cod
# grammar/signatures/__modu__.cod
"""Identify a signature."""
default {}
using "./Leaf.cod" identify as signature_id
export signature_id
```

```cod
# grammar/__modu__.cod
"""Expose one identity by its grammar spelling."""
default {}
using "./signatures" signature_id as identify
using "./signatures/Leaf.cod" identify
export identify
```

```cod
# __main__.cod
using "./grammar" identify
symbol from "std:io" @print
behave @print(identify())
```

The root should print 42. Either route alone and both orders together must
supply the same family from `grammar/signatures/Leaf.cod`. The grammar
entry chooses which names to publish. Selecting `detail` through either
entry fails. So does direct private lookup from an ordinary sibling.
A parent is allowed to name `detail` explicitly via the relative file.
That authority never passes to the sibling. A logical selection even
from that parent still sees the public table.

At [16f2d38](https://github.com/e-wrks/cod/tree/16f2d38f6b0353ffc0e69dba40c7bf547239d72c)
both the Lean seed and the production project reader stopped at an
unpublished name in the simpler unaliased example. We tried named
`using` and `import`, immediate and deeper files. Publishing the routine
made the plain controls pass, including native 42. On an ordinary
published family alias the seed stopped at `as` while production
accepted it. The four files above produced the same split. Removing
both renamings exposed the private-name failure in both readers.
Confirm the private source itself runs in each stage.
A public control isolates the failure but cannot replace that evidence.

### Compute permission on the use

1. Check the selecting source is the actual `__modu__.cod`. Require a
   named selection in `using` or `import`, including `export import`,
   and a path written with leading `./`. Preserve that fact before
   normalization. Resolve the dependency by the ordinary package rules.
2. Check that the resolved target is a descendant of that entry in
   the same package. Compare complete directory components. Include
   `./signatures` and `./signatures/__modu__.cod` and deeper files.
   From `grammar/` check `./../grammar/signatures/Leaf.cod` against
   `./../other/Leaf.cod` and `./../grammar2/Leaf.cod`. Only the first
   resolves below `grammar/`. Keep root escapes and module cycles
   erroneous. A leading `../` is a different written form.
3. Look up the requested spelling among completed public entries first.
   On a miss, and only for an eligible use, consult that target's own
   bindings, including a private selection under a local alias.
   A published homonym wins even if its kind then fails the request.
   Never fall through to a more convenient private definition.
   A publication-only `export from`, omission, and `{..}` draw solely
   on the public interface. Keep existing member visibility checks.
4. Carry the actual definition and contributions through normal
   formation. An alias changes the spelling. Apply the written verb
   to the spelling in this receiving world. A sibling `using` path
   cannot borrow a grant on another spelling. Neither mark a binding
   public on account of the selection nor register a global answer.

Check an ordinary logical use first and last, then two parents requesting
different names. Reuse the same completed dependency. Keep public
and parent-accessible facts distinct even when the first request
did not need private access. The seed can consult completed local
bindings during formation. In production compare copying a separate
index of private bindings with materializing the needed facts while
the child region is live. The latter needs evidence that **all**
later eligible requests are known. Neither a second run of the pass
nor a pointer into a retired child is acceptable. Exercise the two
orders across child disposal and growth, a failed provider with
two requests, and a repair in a fresh world. Measure the storage kept
for an ordinary project with no parent lookup too.

## Move one responsibility at a time

At that revision [Parser](https://github.com/e-wrks/cod/blob/16f2d38f6b0353ffc0e69dba40c7bf547239d72c/compiler/Parser.cod)
has 6,292 lines and [Formation](https://github.com/e-wrks/cod/blob/16f2d38f6b0353ffc0e69dba40c7bf547239d72c/compiler/Formation.cod)
has 5,647. Choose boundaries by who needs a fact and who can change
it. There is no target file length. This is a proposed dependency
order. The first column names directories under `compiler/`. Each
gets an entry when its interface is extracted. Ordinary files in the
second column keep their helpers private.

| Namespace | Work that belongs together | Interface to the next caller |
| --- | --- | --- |
| `grammar/reader` | `Reader.cod` borrows the current lexical state and implements token and list operations | A reader and its operations over the existing lexer and pcl |
| `grammar/heads` | `Heads.cod` probes contextual words and delimiters. `Names.cod` recognizes name forms on independent scratch | Specific probes for ambiguous heads, including after a path or alias |
| `grammar/heads/callables` | [Callables.cod](../compiler/grammar/heads/callables/Callables.cod) uses heads to look through a receiver or tentative input list | Distinguish a following call from a declaration at an alias or statement boundary |
| `grammar/heads/bindings` | [Bindings.cod](../compiler/grammar/heads/bindings/Bindings.cod) uses Syntax, heads and callables to recognize bindings, receipts, transfers and installations | Distinguish statement heads from contextual names beside a selector |
| `grammar/heads/publication` | [Publication.cod](../compiler/grammar/heads/publication/Publication.cod) uses Families, Syntax, heads, bindings and callables | Recognize standalone marks, declaration prefixes and the end of a selection at each boundary |
| `grammar/types` | [Summaries.cod](../compiler/grammar/types/Summaries.cod) reads function types and summary terms. [Applications.cod](../compiler/grammar/types/Applications.cod) reads flat and nested type arguments and recognizes a forwarded name. Summaries selects its `symbol_output` directly to keep an applied or owning result separate from a functor receiver | Located application, function type and clause readers for targets, signatures and Parser |
| `grammar/targets` | [Targets.cod](../compiler/grammar/targets/Targets.cod) reads named types, using the heads, reader and types entries | `TypeSite`, `named_type` and `plain_type_use` for signatures and bindings, plus `bare_type` for defaults and delayed contract checks |
| `grammar/binders/knowhow` | [Names.cod](../compiler/grammar/binders/knowhow/Names.cod) reads one or two names using reader and TokenReader | Start and finish a head separately or read a complete name list for a demand or relation |
| `grammar/binders` | [Binders.cod](../compiler/grammar/binders/Binders.cod) reads the list and its modes using reader, heads, types and the knowhow entry | `BinderSite`, `Binders`, `binder_list` and `three_modes` for the enclosing declaration |
| `grammar/qualifications` | [Qualifications.cod](../compiler/grammar/qualifications/Qualifications.cod) reads the qualifier, separator and suffix using Families, reader and heads | `QualificationSite` and `qualified_name` for the ordinary use chain and detached cap inclusions |
| `grammar/signatures/actions` | [Action.cod](../compiler/grammar/signatures/actions/Action.cod) reads nested action inputs and results together, using targets and types | `action_contract` takes the enclosing `ClauseSite` from types |
| `grammar/signatures/names` | [Names.cod](../compiler/grammar/signatures/names/Names.cod) checks delayed spellings against the actual binders, using the targets entry | Checks for method inputs, action fields, knowhow operations and routine signatures |
| `grammar/signatures` | [Parameters.cod](../compiler/grammar/signatures/Parameters.cod) reads formals, nested callbacks and type-oriented exits | `Parameters`, `parameter`, `parameter_list`, `exit_inputs` and `method_inputs` |
| `grammar` | [Caps.cod](../compiler/grammar/Caps.cod) completes a detached declaration. [Selections.cod](../compiler/grammar/Selections.cod) reads requests, defaults and standalone marks. [Progress.cod](../compiler/grammar/Progress.cod) owns the private grammar state | `cap_declaration`, `read_request`, `defaults`, `export_name`, shared reader operations and [module progress](Parsing.md#keep-progress-for-one-module) |
| `formation/contracts` | `Inputs.cod` checks completeness of written input shapes and `Owners.cod` checks use and binder sites | Facts over syntax and spelling shared by formation and collection where needed |
| `formation` | Resolve names, form requirements and combine contributions in dependency order | Narrow world operations as the representation permits |

The [actions entry](../compiler/grammar/signatures/actions/__modu__.cod)
assembles the nested action rules. The input routine is private and
mutually recursive with the contract reader. Parser selects the entry
directly for a field or operation result. The formal reader selects the
same operation and its site type through the two entries below.

```cod
# compiler/grammar/signatures/actions/__modu__.cod
"""Read the action contract at a known enclosing site."""
default {}
using "./Action.cod" action_contract
export action_contract
```

```cod
# compiler/grammar/signatures/Parameters.cod
using "./../types" ClauseSite
using "./actions" action_contract
```

In the [action rule](GrammarRules.md#an-action-signature) the caller passes
one `ClauseSite` through the signature, its two summaries and the owner
check. The [types entry](../compiler/grammar/types/__modu__.cod) supplies
the enum defined in Summaries alongside the summary reader. The [graph example](../workloads/projects/graph/grammar/signatures/__modu__.cod)
has its own `ActionSite` to exercise private enum selection. Its
[plain product](../workloads/projects/README.md#assemble-a-parent-namespace)
exercises the same two routes with a stored edge. The
[signatures entry](../compiler/grammar/signatures/__modu__.cod) selects
`Parameters` and its four readers from one child. [Parser](../compiler/Parser.cod)
makes the draft at four declaration sites. [Caps](../compiler/grammar/Caps.cod)
makes it for a callable member. The sixth construction, for a nested
callback, stays beside the two links to `Parameter` and their append
operation. An ordinary routine needs the current input back to
attach its own default. For a list with no binder clause, `method_inputs` calls the
[names entry](../compiler/grammar/signatures/names/__modu__.cod) as
soon as it has the closing parenthesis. Parser still owns the following
body and the three other delayed checks.

An ordinary file cannot reach the private bindings of its neighbor or
load the entry that selects it. For two consumers of a private operation
put that operation below both. For example, a signature implementation
and a selection implementation may both select `compiler/grammar/heads`.
The [formal, symbolic head and type probes](../compiler/grammar/heads/Heads.cod)
share scratch scanning there. The [entry](../compiler/grammar/heads/__modu__.cod)
assembles `named_head`, `parameter_mark`, `symbolic_head`, `symbolic_suffix`,
`target_follows` and
`borrow_target_follows` from the leaf. The helpers that distinguish a clause word from a
target name stay private. The entry also supplies `symbol_after`,
`callable_symbol`, `SymbolStart`, `symbol_start` and `symbol_definition`.
Only the leaf sees `borrowed_clause`. The declaration and selector can
recognize the same symbol head without calling the committed reader.
[Names.cod](../compiler/grammar/heads/Names.cod) shares the probes for
qualified calls, owned rules, actions and symbol uses. Only this leaf
needs `Families.operator_call` to recognize a qualified operator call.
Families depends on Lexer and TokenReader and has no dependency on heads.
Parser selects [callables](../compiler/grammar/heads/callables/__modu__.cod)
and [bindings](../compiler/grammar/heads/bindings/__modu__.cod) directly.
Both select the heads entry. Having heads assemble either entry in
turn would create a cycle. Bindings selects `method_arrow` from
callables for installation heads. Parser needs only the complete
`symbol_method_head` probe for that decision on a symbol declaration.
Bindings owns the shared brace decisions. A singleton selector and a
local mark use `separate_braces` on the real opening. `single_receipt`
and `temporary_list` advance only scratch, starting inside the first
opening and on the second opening respectively. Parser keeps the
earlier comma decision in `starts_receipt` for groups and calls.
Parser and Selections select [publication](../compiler/grammar/heads/publication/__modu__.cod)
directly. That entry uses bindings and callables without depending on
the readers it serves. Selections reaches the reader through `./reader`,
so its parent can assemble the three committed readers without a cycle.
Only `read_request` needs the unit. It sees the outcome of committed
recovery and links a surviving request. Parser keeps its pending tails
when appending a completed default group or standalone mark.

Use a module doclet and
an intentional default group at each interface. Availability through
an internal namespace does not add a name to `"compiler"`.

A scan of direct same-file calls at 16f2d38 identifies the pairs
`signature_input` and `action_contract`, `parameter` and `parameter_list`,
`name_argument` and `type_arguments`, and in formation `nominal` and
`resolve`. Keep each pair together. A much larger group connects
expression, postfix, callback, statement and block reading. For example,
a call takes a callback whose block can contain another call. Keep that
group together initially. Split it only at a genuine narrow operation,
such as a synchronous block reader supplied to callback parsing. Check
nested rejection and the return destination through both calls.
A textual scan suggests boundaries to inspect. It cannot establish module
independence or resolve overloads.

On the formation side start with checks consuming only syntax and
source bytes. In particular two empty name spans can compare equal.
Require both the owner use and binder name to be present before
`single_owner` can establish the role. Keep a gap, a mismatch and a
matching complete pair distinct. A shared predicate on syntax used
by both stages belongs below both, with no dependency on `Bindings`.
Keep [the completed contract](LeanSeed.md#represent-a-formed-requirement),
its constructors and exhaustive copy together until their dependencies
on destination storage are explicit. Preserve the separate membership
link on same-world inclusion. Rebuild the selected payload and its
children on transfer between worlds. A function copied as an empty
exit passes an exhaustive case check and breaks [ScoreOnly](../workloads/projects/writers/ScoreOnly.cod).

## Account for identity before moving code

* [Revision](../compiler/Revision.cod) selects `collect` and `new_unit`
  from `Parser.cod`. [The outline client](../workloads/declarations/Check.cod)
  also needs `Outline` and `read_outline`. Keep these definitions in
  place as callers of the extracted operations. Keep mutable `Pending`
  local to collection. A lower rule can return a completed node
  without knowing the enclosing list or pending chain.
* [Discovery](../compiler/Discovery.cod) consumes `Package`, `SourceRole`
  and `Bindings`. [Vocabulary](../compiler/Vocabulary.cod) consumes
  `Operator` and `Operators`. Keep those definitions and the public
  operations of `Formation.cod` in place during the first extractions.
  A lower helper that takes `Bindings` creates a cycle if its defining
  module must import that helper. Pass the required narrower fact or a
  synchronous operation instead. Keep grouping dependent only on
  completed chains and vocabulary.
* For each move list the old and new defining package, filename, kind,
  enclosing declaration and name, its consumers and any persisted
  identity. A moved definition changes its key even if a re-export
  restores every former spelling. Preserve established identities
  in their original files where clients rely on them. Review an
  unavoidable public identity change before the move. Check layout
  compatibility separately. See [Declaration identities](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Modules.md#declaration-identities).
* Exercise the actual compiler through the project-only namespace
  client and the specialist observers. Check that the old and new
  routes agree on identity where promised, and that unselected
  helpers stay inaccessible. Compare edited revisions, retained
  sites, independent errors, opened files and actual ownership costs.
  Use [the verification scope for the change](../AGENTS.md).
