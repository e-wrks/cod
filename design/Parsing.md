# Parsing and reporting damage

[Decision index](README.md) · [Production parser](https://github.com/e-wrks/cod-lang/blob/main/design/ProductionCompilerRoadmap.md#the-production-parser) · [CoD v0.8.3 pcl](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/libraries/Parser.md)

See the [source reader inventory](../compiler/Inventory.md) for grammar coverage,
ownership on failed reads, the measured dependency edit and command integration limits.

## Locate a span in the read revision

Read the original bytes through the [bundled file API](Native.md#reading-compiler-source-files). Keep the bytes and line starts together for the lifetime of that revision. In ordinary CoD, record zero and the byte immediately after each LF. Reuse [pcl's locator](../bundled/pcl/SourceStorage.cod) with those bytes and that index for each finding. Preserve [one-based byte columns](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/BuiltinModules.md#source-locations). Splitting text into normalized lines first can move every later span.

**File-backed acceptance.** Read a real file containing `a界!\r\n界🚀!` through the compiler's bundled API path. The CR and LF occupy bytes 5 and 6. The second line starts at 7 and the final `!` at byte 14 is at (2, 8). Check the original span as well as the coordinates. A reader that drops the CR can report the same coordinates for a different byte offset. Check that a read failure releases acquired resources and reports the input failure.

**Current coverage.** [Files.cod](../compiler/Files.cod) reads editable regular files through the [shared POSIX path](../examples/files/README.md). [SourcePosition.cod](../compiler/SourcePosition.cod) indexes the acquired bytes in CoD. The [file-backed caller](../examples/sources/README.md) checks both CRLF spans above, retained trees across an edit and a separate outline of the compiler's syntax declarations. The [array caller](../examples/revisions/README.md) still accepts borrowed input. The [project caller](../examples/projects/README.md) discovers explicit operators, types, free families and reference symbols under a project root and a bundled root during formation. The [compiler project](../examples/projects/README.md#read-the-project-driver) reads all ten compiler sources through the installed [pcl entry](../bundled/pcl/__modu__.cod). The [parser edit](../examples/projects/README.md#read-the-compilers-parser) keeps three revisions live through discovery and grouping. Smaller projects still exercise ordinary shadowing and re-exports. General project lookup and delivery through `cod` and `cfe` remain open.

## Group with the selected vocabulary

For `a ⊗ b + c` let `⊗` multiply and `+` have rank 1500. The same grammar must produce these results for inputs 2, 3 and 4.

| Selected left-associative `⊗` | Grouping | Result |
| --- | --- | ---: |
| 1450 | `2 * (3 + 4)` | 14 |
| 1550 | `(2 * 3) + 4` | 10 |

Select [operator families](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Modules.md#selecting-user-defined-infix-operators) in the caller's [module world](ModuleWorlds.md). Renaming a re-export preserves the defining fixity. Report a conflict between the two origins selected under the same spelling even when unused. Group [before method selection](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Source.md#user-defined-infix-fixity). A fixed operator vocabulary loses this distinction.

Use pcl for the lexer and parser in both commands. Production carries its own pcl sources initially. A common home remains open. Use combinators where they express the grammar clearly and ordinary CoD procedures, loops or recursion in the same session when appropriate. Share [transactional state](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/libraries/Parser.md#transactional-parsing-state), commitment and recovery.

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
