# One expression under two selections

[Production parser](../../design/Parsing.md#group-with-the-selected-vocabulary) · [CoD v0.8.5 module lookup](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#selecting-a-module) · [Operator selection](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Modules.md#selecting-user-defined-infix-operators) · [Grouping](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#user-defined-infix-fixity)

The [project client](Score.cod) supplies two different definitions of
`(⊗)`, each multiplying its operands. Both clients select addition at
1500. They read the same routine.

```cod
func score(a:UInt64,b:UInt64,c:UInt64) -> UInt64 { return a ⊗ b + c }
```

| Defining file | Selected rank | Tree | Observer at 2, 3, 4 |
| --- | ---: | --- | ---: |
| `low/Math.cod` | 1450 | `a ⊗ (b + c)` | 14 |
| `high/Math.cod` | 1550 | `(a ⊗ b) + c` | 10 |

[Run the examples](../../README.md#run-the-first-caller) for the native
output `14 10`. The observer applies the two known operations to the
located tree. It makes no decisions about precedence. Method selection
and execution of input programs belong to later compiler work.

## Check publication and lifetime

The [driver](Read.cod) gives each read a fresh tree region and parse run.
It supplies one revision per package-relative path and role, with dependencies
before consumers. The [catalog literal](__main__.cod) is compared byte for
byte with [cod/operators](../../bundled/cod/operators/__modu__.cod) by
[the clean suite](../positions/check.sh). Only the supplied catalog role
establishes intrinsic declarations.

The [formation code](../../compiler/Formation.cod) copies public spelling,
defining filename, original family name, significant rank digits and
associativity. This stage has one project and a separate catalog, and all
keys are for top-level operator families. The source tree and private
bindings can retire immediately after publication. The [grouping step](../../compiler/Grouping.cod)
receives an ordinary pcl table with no lookup path.

- Supply the two definitions in either order. The low namespace re-exports
  `(⊗)` as `(⊙)`. Selecting it back as `(⊗)` alongside the direct definition
  preserves one family. Its helper still groups at 1450 after reading both clients.
- Two origins under one unused spelling conflict even with identical ranks.
  Check both original filenames, both family names and the entire conflicting
  span. Different local names work. A use of `甲⊗+乙` reports the whole `⊗+`.
- Relative lookup cannot fall back. A logical request after a relative
  request still records the project shadow of the bundled path, once for
  the group. A failed project source blocks fallback and publishes no entries.

## Current limits

These are supplied bytes. The shared file path, package discovery, cycles
and persistent declaration identifiers remain open. This stage covers
explicit operator selectors, grouping, renaming and `export import`.
Defaults, wildcard and ordinary named selections, broader grammar recovery,
transactional vocabulary changes and command reporting remain ahead.
