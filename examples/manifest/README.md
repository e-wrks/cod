# Replay the four recovery manifests

[Build](../../README.md#run-the-first-caller) · [pcl coverage](../../bundled/pcl/README.md) · [CoD v0.8.5 parser API](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#parser-library-api) · [Roadmap cases](https://github.com/e-wrks/cod-lang/blob/v0.8.5/design/ProductionCompilerRoadmap.md#preserving-diagnostic-hints-after-failed-recovery)

Run from the repository root with the pinned Lean toolchain and a C11 compiler.

```sh
git rev-parse HEAD
lake build
d=$(mktemp -d)
.lake/build/bin/cod-lean . examples/manifest/__main__.cod > "$d/replay.c"
cc -std=c11 -O1 -Wall -Wextra -Werror "$d/replay.c" -o "$d/replay"
"$d/replay"
```

The program checks each rendered byte and prints the four message lengths
in table order. Offsets are zero-based. The route excludes the final LF.

| Input | Bytes | Saved error and recovery | Ordered bundle | Surviving route | Rendered bytes |
| --- | ---: | ---: | --- | --- | ---: |
| recover | 96 | 14 | 14, 39, 54, 55 | [75, 95) | 332 |
| oversize | 53 | 22 | 22 | [32, 52) | 83 |
| length-adjacent | 44 | 16 | 16 | [23, 43) | 123 |
| length-spaced | 45 | 17 | 17 | [24, 44) | 98 |

[Replay.cod](Replay.cod) indexes each input once and uses two fresh runs.

1. The [declaration grammar](Declarations.cod) leaves the first choice
   uncommitted. The frame failure wins over the route miss at entry.
   The [shared observer](../choice/Recover.cod) verifies the original
   diagnostic at the recovery cursor. The recovery arm retries the
   route reader there. It fails without consuming or publishing and
   replaces the working diagnostic with the route expectation.
   After `observing`, the cursor is 0 and the sole hint is the token
   `route`. A fresh failure at 0 uses it. The saved frame header still
   has its original offset, unexpected input and expectations or custom
   message. Only the adjacent case has both bracket and length labels.
2. The complete read uses [cut](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/libraries/Parser.md#committing-to-a-production)
   after the frame keyword. Only the unknown declaration and the final
   route can try the second arm. Line recovery registers each original
   finding. The client visits and renders the ordered bundle against the
   same revision. After both run owners close it checks the route span,
   both names, the intervening bytes and the complete rendered text.

The grammar covers counted payloads, frame aliases and a single surviving
route. These cases exercise short and malformed payloads, a missing alias
target, an unknown declaration and a valid route. They do not exercise
a successful payload, multiple output routes or name resolution.

## Input provenance

[The entry](__main__.cod) contains the exact byte arrays from the
[pinned data files](https://github.com/e-wrks/cod-seed/tree/47b5362961be71025755dbc3dc0d28f429e4940a/workloads/level-3/transfer-manifest),
including the trailing LF. The expected message strings are separate
literals. Neither build nor execution reads another checkout. For an
optional byte comparison with the data files in a sibling checkout, run

```sh
python3 - <<'PY'
from pathlib import Path
import re, subprocess

entry = Path('examples/manifest/__main__.cod').read_text()
arrays = re.findall(r'val (\w+) <- replay\(UInt8\[(.*?)\n\],', entry, re.S)
assert len(arrays) == 4
pin = '47b5362961be71025755dbc3dc0d28f429e4940a:workloads/level-3/transfer-manifest/'
for key, body in arrays:
    name = key.replace('_', '-') + '.manifest'
    data = bytes(map(int, re.findall(r'\d+', re.sub(r'#[^\n]*', '', body))))
    assert data == subprocess.check_output(['git', '-C', '../cod-seed', 'show', pin + name])
    print(name, len(data))
PY
```
