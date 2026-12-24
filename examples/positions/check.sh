#!/bin/sh
# Run from the repository root. Build twice without any pre-existing Lake products.
set -eu
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
entry=examples/positions/__main__.cod

run_case() {
    "$seed" "$work" "$entry" > "$work/$1.c"
    "${CC:-cc}" -std=c11 -Wall -Wextra -Werror -O1 "$work/$1.c" -o "$work/$1"
    "$work/$1" > "$work/actual"
    diff -u "$work/expected" "$work/actual"
}

mkdir -p "$work/examples/positions"
cp -R bundled compiler "$work/"
cp "$entry" "$work/$entry"
printf '1\n5\n2\n8\n' > "$work/expected"
for build in first second; do
    mkdir "$work/$build-build"
    cp -R lean-toolchain lakefile.toml Main.lean Seed "$work/$build-build/"
    (cd "$work/$build-build" && lake build)
    seed="$work/$build-build/.lake/build/bin/cod-lean"
    run_case "$build"
done
cmp "$work/first.c" "$work/second.c"

# Move the mark from after 界🚀 to after 界, four bytes earlier.
sed 's/1, 6, 13/1, 6, 9/' "$entry" > "$work/$entry"
printf '1\n5\n2\n4\n' > "$work/expected"
run_case edited

# The second line contains two three-byte characters before the unsupported alias.
cp compiler/SourcePosition.cod "$work/compiler/位置.cod"
printf '# renamed selection\r\nusing "compiler/位置.cod" { source_position as locate }\r\n' > "$work/$entry"
if "$seed" "$work" "$entry" > "$work/rejected.c" 2> "$work/actual"; then
    echo 'unexpected success for an unsupported alias' >&2
    exit 1
fi
test ! -s "$work/rejected.c"
printf "%s\n" "$entry:2:47: seed does not yet support selection aliases, found 'as'" > "$work/expected"
diff -u "$work/expected" "$work/actual"
echo 'Verified two clean builds, byte positions, an edited input and a located rejection.'
