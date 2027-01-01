# Read requests and quotas through bind and choice

[Example expectations](../README.md#retained-cod-examples) · [Rules](../../bundled/pcl/Rules.cod) · [Operations](../../bundled/monad/Operations.cod)

## Call a function on the checked token

[Paths.cod](Paths.cod) uses the compiler's [lexer](../../compiler/Lexer.cod)
twice with the same Lexeme. Once the caller has checked for an ordinary
quoted token, [inside_quotes](Inside.cod) needs just the two byte offsets.
A triple-quoted token would have different delimiters.

```cod
return inside_quotes(make ByteSpan { first <- token.first; past <- token.past })
```

The first result still covers [2,10) after the second scan and call.
Those bytes include 界, an escaped quote, a hash and an escaped backslash.
The second pair of quotes gives [13,13). The helper neither consults
parser state nor decodes escapes.

A plain `functor` binds a nominal type. This direct call uses its function
body without preparing a receiver. A qualified `Parsing::functor` instead
calls a procedure under the full cap. See CoD v0.8.6
[Owned callable declarations](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#owned-callable-declarations)
and [Owned callables](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Calls.md#owned-callables).

## Prepare a request once

[Requests.cod](Requests.cod) uses three [owned callables](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Calls.md#owned-callables)
and the installed [parser operations](../../bundled/pcl/Rules.cod).

```cod
action request in G = (using_ <|> import_) >>= module_name
```

All three names are bare. The binding supplies their common owner.
The choice hands a Boolean to `module_name(extend:bool)`, which reads
one quoted identifier and returns the grant and name span together.

```cod
data ModuleHead { extend:bool, path:ByteSpan }
data Requests[owner G] { action head:[-> ModuleHead] with Parsing in G }
```

The action stays in the prepared reader. Each call delivers a fresh
value after the closing quote. The compiler has its own rules for paths,
trivia, publication and selector recovery.

The outer input is `using "a"`. Before consuming its first byte, the
caller runs the same action on `import "bc"` and `using ""`. Each call
gets the input and cursor of its own `during`. The inner success delivers
true and [8,10). The missing name fails at byte 7. The resumed outer
parse delivers false and [7,8). On `usingX` the keyword boundary fails
at byte 5 and the choice restores byte zero. Neither failure delivers
a result.

`validate` borrows the record and calls its stored action directly.
On the first line, `rules.head():void` consumes `using "a"` and discards
the whole result. The caller reads the newline at byte 9. On the second
line, `rules.head()` rejects `using ""` at byte 17 and skips the next
assertion. See [calling an action as a statement](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#call-an-action-as-a-statement)
and CoD v0.9.0 [Normal tails in a void context](https://github.com/e-wrks/cod-lang/blob/v0.9.0/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context).
These checks run silently before the printed quota results.

## Keep the spans of two names

[Names.cod](Names.cod) reads a rename. Either name can be a symbol, an
identifier or a quoted identifier. The last alternative reuses the same
[function](Inside.cod) as the direct lexer caller.

```cod
action name in here = symbolic <|> identifier <|> (quoted_identifier <&> inside_quotes)
```

The parentheses matter. Choice has rank 600 and the flipped map has
rank 500. Only a successful quoted identifier needs its delimiters
removed. This small grammar requires an identifier between literal
quotes. It saves the end of the closing quote before skipping horizontal
space. The compiler lexer handles the richer tokens in Paths separately.

Each successful rename returns two independent spans. The first is
`⊗` at [0,3) with the cursor at 4. After `as`, the same prepared action
reads the second name starting at 7.

| Second name | Result after the call | Cursor |
| --- | --- | --- |
| `mul` and one space | [7,10) | 11 |
| `"名"` and two spaces | [8,11) | 14 |
| `""` | Missing identifier at 8 | 7 |
| `"mul` | Missing closing quote at 11 | 7 |

Both failures leave the mapper uncalled and the rename undelivered.
[Choice](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/Parser.md#backtracking-at-choice)
restores the start of the second name and keeps the deeper diagnostic.

## Read a quota

[Fields.cod](Fields.cod) reads two switch spellings. A modern field ends
in `=`. A legacy field spells `on?`. The example selects the two
[knowhow implementations](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#selecting-knowhow-implementations)
from Rules and the operators through the [monad entry](../../bundled/monad/__modu__.cod).
Outside any parse session the ceiling action first takes a
[byte argument](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#prepare-a-selected-value-input)
below its limit and returns 17. Then `initial >>= cap_value` binds under
`Ordinary` and caps the requested 64 at 42. That result supplies the
modern grammar's maximum. The prepared `Quota` fixes that maximum and
the permission to read the field. Each is an inline scalar. Either
position of `const` protects the stored value after initialization.
See [scalar field access](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/design/LeanSeed.md#preserve-scalar-field-access).

```cod
action modern in here = on $ commit <|> off >>= amount
action rule = modern <|> legacy >>= check
```

[Binding one argument](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/Monad.md#binding-one-argument)
prepares `on` and saves the current Boolean policy once. The resulting
rule needs no arguments. Reading input and committing the choice both
wait until invocation. The other spelling needs no configuration.

```cod
Parsing::functor on(commit:bool) -> bool {
    token("o")
    token("n")
    if (commit) { cut() }
    return true
}

Parsing::functor off() -> bool {
    assert offset() == 0
    token("off")
    return false
}
```

`in here` names the current callable’s owner. The seed checks that
`on` and `amount` agree with it. The second binding takes the common
owner of its operands. With two bare names and no other source of
placement, write the owner on the binding.

Preparing the choice obtains the [read-only receiver](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Storage.md#read-only-singleton-results)
for each of `on` and `off` in that owner. Each preparation checks allocation authority,
including reuse. Each composition has its own operands. Only invocation
reads the current input. A direct `off()` call skips receiver construction.
See CoD v0.8.6 [Owned callables](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Calls.md#owned-callables).

The [defining fixities](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#user-defined-infix-fixity)
give `$` rank 800, `<|>` rank 600 and `>>=` rank 500. The prepared
`on $ commit` is the first alternative. Each choice groups before its
bind. The first bind supplies a Boolean to
the quota reader. The second supplies a UInt64 to a check that returns a
Boolean. The caller checks the result before consuming the final LF.

| Input before LF | Observation | Printed byte offset |
| --- | --- | --- |
| `off=` | The first arm consumes `o` and misses `n`. Retry starts at zero. False reaches the quota reader and zero reaches the check. | 5 |
| `on=` | The quota is 42. | 4 |
| `on?` | The missing `=` after `on` permits a retry from entry. The legacy quota is 17. | 4 |
| `on?` with a cut after `on` | The missing `=` commits the rejection at byte 2. Entering the legacy reader would fail its assertion. | 2 |
| `x` | Both switch arms miss. Entering the quota reader would fail its assertion. The legacy reader also misses. | 0 |

## Translation boundary

The seed reads both complete requirements and their implementations.
It checks the same-owner action constructor initializers in written
order and carries the prepared operands in the typed operations.
The three bind and choice call bodies use their defining world's operations.
Each has one native body for its scalar presentations.
At invocation the emitted `switch (action.tag)` uses the target already
bound to the action. It performs no [overload resolution](../../design/CoDIR.md#what-does-the-call-still-need).
Each invocation has its own delivery slot. A delivered
false or zero still completes its [parser choice](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Monad.md#parser-choice-and-sequencing).

[Scalar result reception](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/ResultsAndCleanup.md#scalar-result-reception)
also keeps each bits product independent. Sharing one output slot
would lose an earlier result when a callback invokes another action.
The seed checks the generic body once. For each selected receiver and
presented product it emits that body and its callbacks with typed
locals for the result binder. Repeated uses share this code. A pending
result belongs to its invocation through cleanup. Only a normal exit
delivers it to the caller. This trades additional code for keeping a
large product out of unrelated scalar frames.

The example uses nonthrowing actions returning Boolean, UInt64,
ByteSpan, or ModuleHead.
A bits result can contain words, enum tags, Booleans and other
admitted bits products. The seed emits each contained type before
its container, then evaluates the written initializers in source
order. Delivery requires no backing allocation. Lending lexical slots
and reading whole products from graph storage still require flat
layouts of words and enum tags.

The same result type can appear on a stored action and on a formal.
Even an unused helper can call that formal. Its generated call needs
a typed entry point for the result even when no matching action is
presented. Only actual presentations add targets
or instantiate generic receivers. No helper can supply a missing cap
by naming the result.

For [mapping](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/libraries/Monad.md#one-mapped-receiver-family),
the seed relates each selected factory to the receiver and its readonly
call method in the defining world. It checks the two bindings and the
single call of the mapper on the source result. The two factories prepare
their operands in opposite orders. Each initializes its own receiver in
the order written in its body.

The mapper must be a named monomorphic plain functor. Its defining link
determines both the intermediate type and the result. Two maps can return
bool while one receives a span and the other receives bool. Inside the
same receiver method, the second switch reads the stored mapper tag to
enter the matching specialization. The method identity stays fixed. Sharing
this code leaves each source's full cap on the resulting action.
A polymorphic or configured mapper would need a fresh review of that key.

For `$` and `\`, the seed supports binding a Boolean, a
[UInt64](../actions/README.md) or a numeric brand on UInt64 to a named
procedure rule.
Method selection fixes the value overload at compile time. The seed
checks the two initializers against that factory's receiver. Each binding has fresh
storage even when it reuses a stateless target. All presentations of a
receiver method must agree where to read the stored target tag.
At invocation that target determines the saved value's type
and position. Revisit that key for larger layouts or a target with
multiple signatures. Nonempty remaining parameter lists, reference or
action arguments and configured binding targets are outside this slice.

A mapper can take a flat bits product by value. Nested ordinary product
inputs and general product arguments to actions remain outside this subset. The supported [continuation handoff](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Calls.md#passability-at-an-action-parameter)
passes one matching scalar to a private formal. The declared pack and
independent result remain part of the receiver contract. Other modes,
checked departures and general knowhow inference remain outside this
slice. See the [full inventory](../../bundled/pcl/Inventory.md) for the
other monad templates and their translation limits.
