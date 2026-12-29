# Can we build the translator from its prepared graph?

The [lookup translator](../workloads/booter/lookup/Translate.cod) recognized
an edited library. Rebuilding that translator from source with the same
edit stopped in pcl at 9:13. Its own reader needed the new overload too.
[Extending Lean](BooterAssessment.md#change-a-library-on-both-sides)
enabled both builds. Can we keep Lean fixed across the next such change?

Run the **CoD IR Core pilot** in [workloads/booter](../workloads/booter/README.md).
The [direct Lean build](Bootstrap.md) remains the baseline. Whether to add
a booter stays [open](BooterAssessment.md#should-we-add-a-cod-booter).

## Start inside the translator

[Methods.word](../workloads/booter/lookup/Methods.cod) recognizes names
such as `SourceLines` while the translator is establishing a formal type.

```cod
return named(text, site.first, site.past, name)
```

For `x SourceLines`, the byte span [2, 13) selects the eleven bytes of
the name. Wire the third argument to `site.first` by mistake. The number
and types of the inputs still agree, but [named](../compiler/Spelling.cod)
gets an empty span and rejects the name. Checking that the two offsets
differ would reject legitimate empty spans elsewhere.

**Source experiment.** On [7bd3c2e7](https://github.com/e-wrks/cod/blob/7bd3c2e76715ec4ca8ef9784a67ab4308a8d3d99/workloads/booter/lookup/Methods.cod#L22-L25)
the verified seed `71526664` built the original and a disposable edit
replacing just `site.past` with `site.first`. With the same caller at
`-O1`, both rejected `SourceLine` and `SourceLineX`. Both matched the
empty name at [2, 2) and rejected `SourceLines` there. Only the original
matched `SourceLines` at [2, 13). This establishes the expected behavior
before either graph experiment.

The pilot puts `word` **in the booter**. The [compiler's lookup](../compiler/SourcePosition.cod)
is code **translated by the booter**. Emitting a hand-wired version of the
latter could exercise a backend without translating a single line of CoD.

## What belongs in Core?

Take the [fused program](CoDIR.md#carry-the-checked-program-to-both-commands)
at the point where operations have been prepared for execution. Start with
the facts needed to emit the call above. Add a fact when omitting it loses
an observable distinction in a real operation.

| Consumer | Facts it needs |
| --- | --- |
| The booter's own entry | The actual roots, definitions in their selected interpretations, calls to the chosen methods or prepared dispatch alternatives, ordered operands and their formal links, and continuations. |
| An operation on a borrowed value | The selected object or field, type, access, actual owner and lifetime. A new backing must preserve the same selection. |
| A call that can fail | Normal results and their destinations, checked departures, live supplies, and the cleanup and restoration obligations on each exit. |
| The native booter reading trusted compiler sources | Whatever those sources require of reading, world formation, type and method selection, preparation and emission. Starting with a fused booter removes none of the source program's required distinctions. |

Build the booter's own [directed graph admitting cycles](https://github.com/e-wrks/cod-lang/blob/v0.11.0/docs/Glossary.md#dcg)
in memory. Its construction starts after selection. Skip package discovery,
dependency resolution and parsing of the program it directly describes.
No authored DBMR, persistent format or editor is required. Its trusted inputs
still have to translate faithfully or stop at an unsupported form. The
production compiler is responsible for checking applications.

## Keep construction boring

The agent writing the booter's construction program in `.cod` does the
repetitive work by hand. Allocate each node explicitly. Write each operand,
its position and its target. Wire forward references after allocation,
repeat a reference for sharing and write each back edge for a cycle.
The two field projections above share the site input. Both edges must be
visible in the authored source.

Do not generate that source or hide its wiring behind helpers, combinators,
a DSL, inferred connections or other productivity abstractions. Count the
manual edits and review effort when changing this graph. The restriction
is local to this construction program.

Write reusable operations in idiomatic production CoD. Use
[stateful data receivers with call operators](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#owned-callables)
where operations need state. Ergonomic construction helpers belong to the
production compiler. Lower prepared operations through the LLVM C interface
on the [production emission path](Execution.md#preserve-the-checked-choice).
Keep LLVM handles in the individual emission session and release them on
success and failure. The graph and its operations must [supply the program's
meaning](Execution.md#keep-hlvm-program-meaning-in-the-graph-and-its-operations).

## One mistake in two independent graphs

**Proof** works exclusively on a native Lean DCG in memory in the
[CoD¹ reference](https://github.com/e-wrks/cod-lang/blob/main/ir/README.md).
There is no inspection or import of a DCG from a CoD process or DBMR.
Lean does not authorize emission.

For the selected `word` root, can a Lean check reject the rewired call?
Follow the resolved `named` definition and the formal links in preparation
order. Anchor the expected field identities independently of the edges
under test.

| Input to `named` | Source in `word` |
| --- | --- |
| Source bytes | The original text loan and its owner |
| First byte | `ByteSpan.first` on the site input |
| Past byte | `ByteSpan.past` on that same input |
| Name | The original name loan and its owner |

Prove the relation for accepted Lean graphs and follow the Boolean result
back to `word`. Change only the edge for `past` in a Lean counterexample.
Keep the projection allocated. Renumbering rows while preserving all
links should leave the answer unchanged.

**Dev** independently changes the corresponding edge in a disposable
copy of the manually authored `.cod` program. Run the real operation
on the nonempty spelling above. Observe whether the build rejects the
wiring or the native program reports a mismatch instead of a match.
Keep a valid control with a zero-width span and an empty name.
Record the stage and result alongside the working version.

The two checks share a caller and an expected outcome. A reference proof
establishes no correspondence with production storage or LLVM output.
The existing Lean seed still translates the construction program as
trusted source.

## Where can the emitter live?

The first emission turns the booter graph into native code. The second
emission turns the program it translates into native code. Both should
reach the same production CoD operations. Two options need comparison.

* Link a CoD library built by the seed. Count the entire library and its
  dependencies against Lean. Expose explicit entry points and account for
  ownership across them. If it also supplies the reader, repeat the shared
  pcl edit. The native booter still makes translation decisions.
* Include the emitter in the authored graph. Count the extra wiring,
  edits and verification for that copy of the operations. Check how the
  two invocations stay consistent as the production emitter changes.

A single emitted `word` linked into a seed-built translator could test
one call boundary. It would leave translation of the rest with Lean.

## Compare cold builds

1. Start from the pinned Lean 4.37.1 toolchain and sources, without a
   prebuilt CoD compiler or saved booter. Build the seed, then the construction
   program, Core and CoD emitter with their actual dependencies. Record what
   Lean reads, including native interfaces.
2. Construct the booter graph in memory. Use the emitter to produce the
   native booter. Identify how that executable reaches the shared emitter
   again, including the runtime, layout and linking assumptions. A second
   handwritten backend would change the comparison.
3. Change a real compiler or library operation that the fixed seed cannot
   translate. Show the direct refusal. Have the native booter translate the
   changed trusted sources and their dependencies. Only the booter translates the
   target in this run. List any dependency also needed to build the translator and
   rebuild with the edit on both sides. Identify any separately pinned copy.
4. Run the resulting caller. For lookup, keep the independent
   [4,206-span comparison](../workloads/booter/README.md#rebuild-with-the-same-line-table-edit)
   through EOF. A wrong byte-column computation could pass a wiring check.
   Exercise refusal, cleanup and failed publication too. Only the completed
   [two commands](Building.md#one-compiler-two-entries) can establish
   application delivery.

Reassess [all 19 released specification areas](BooterAssessment.md#start-from-the-released-language)
for the finished compiler and its dependencies. The lower bound includes
everything Lean must build and maintain on the first side. For an upper
bound, identify which later edits still force changes on that side,
especially to shared Core, emitter and library code. A single cold build
cannot establish stability. No permanent subset is proposed.

Separate production work we would keep anyway from booter-only nodes,
rewiring, seed additions, reference work and verification. Record
clean and edited build times, memory, inputs and outcomes. Compare on the
same revisions with the [direct estimate](BooterAssessment.md#compare-the-remaining-effort)
of roughly 60–130 changes for a first serial build. Costs and bounds for
this new route remain unmeasured.
