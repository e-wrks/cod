# Name and operator boundaries

[Example expectations](../README.md#retained-cod-examples) · [Production pcl](../../bundled/pcl/README.md) · [CoD v0.8.7 Unicode names and operator characters](https://github.com/e-wrks/cod-lang/blob/v0.8.7/spec/Source.md#unicode-names-and-operator-characters)

[Names.cod](Names.cod) asks [rune_end](../../bundled/pcl/RuneInput.cod) for
a name, an operator and a second name in the same revision. Each scan starts
where the previous one stopped. A scan that rejects the first Rune leaves
its offset unchanged. The three results are exclusive byte offsets.

| Input | First name | Operator | Second name | Printed offsets |
| --- | --- | --- | --- | --- |
| [总价2·税率](__main__.cod) | 总价2 | · | 税率 | 7 9 15 |
| `_9·𐐀x` | _9 | · | 𐐀x | 2 4 9 |
| `é·∀` | e followed by U+0301 | · | Empty | 3 5 5 |

The [archived checks](https://github.com/e-wrks/cod/blob/2d8e4231d66c5aee5ea16a53dae3d89e73cb760a/workloads/positions/check.sh) used all three inputs. A digit continues
a name. The four-byte Deseret letter can start one. The combining mark
continues the preceding letter without normalization. The grammar token ∀
belongs to neither run.

[Characters.cod](../../bundled/pcl/Characters.cod) supplies the predicates.
[CharacterData.cod](../../bundled/pcl/CharacterData.cod) does the arithmetic
to select a page and unpack a pair of Unicode 18.0.0 classes. Its two
[immutable strings](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/String.md#immutable-text)
remain under the image owner. The seed implements the checked byte read for
`std:text-storage.utf8_byte` and accepts unescaped single-line String literals
here. The [standard operator vocabulary](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#standard-operator-vocabulary)
sets the grouping of the arithmetic. Boolean disjunction evaluates its right
operand only on a false left operand.

This client selects the defining child directly. Check the packed
data using the [generator instructions](../../bundled/pcl/README.md#unicode-data).
The [context example](../context/Grammar.cod) checks the same Symbol
predicate through the
[Parsing.cod selections](https://github.com/e-wrks/cod-lang/blob/v0.8.7/spec/libraries/Parser.md#rune-predicates-and-lexemes).
