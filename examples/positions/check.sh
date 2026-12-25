#!/bin/sh
# Run from the repository root. Build twice without any pre-existing Lake products.
set -eu
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
entry=examples/positions/__main__.cod

expect_status() {
    expected=$1
    shift
    status=0
    "$@" || status=$?
    if [ "$status" != "$expected" ]; then
        echo "expected exit $expected, got $status" >&2
        exit 1
    fi
}

compile_case() {
    "$seed" "$work" "${2:-$entry}" > "$work/$1.c"
    "${CC:-cc}" -std=c11 -Wall -Wextra -Werror -O1 "$work/$1.c" -o "$work/$1"
}

run_case() {
    compile_case "$@"
    "$work/$1" > "$work/actual"
    diff -u "$work/expected" "$work/actual"
}

indexed=examples/indexed/__main__.cod
mkdir -p "$work/examples/positions" "$work/examples/indexed"
cp "$indexed" "$work/$indexed"
cp -R bundled compiler "$work/"
cp "$entry" "$work/$entry"
for build in first second; do
    mkdir "$work/$build-build"
    cp -R lean-toolchain lakefile.toml Main.lean Seed "$work/$build-build/"
    (cd "$work/$build-build" && lake build)
    seed="$work/$build-build/.lake/build/bin/cod-lean"
    printf '1\n5\n2\n8\n' > "$work/expected"
    run_case "$build"
    printf '1\n5\n2\n8\n2\n1\n2\n8\n' > "$work/expected"
    run_case "$build-indexed" "$indexed"
done
cmp "$work/first.c" "$work/second.c"
cmp "$work/first-indexed.c" "$work/second-indexed.c"

# The right operand types the literal. Subtraction also observes operand order.
source_file=compiler/SourcePosition.cod
sed 's/line_index + 1/10 - line_index/' "$source_file" > "$work/$source_file"
printf '10\n5\n9\n8\n' > "$work/expected"
run_case descending

# An ordinary conditional inside a loop cannot introduce a fresh local.
sed 's/count <-:+ 1/val old <- count/' "$source_file" > "$work/$source_file"
expect_status 1 "$seed" "$work" "$indexed" > "$work/rejected.c" 2> "$work/actual"
test ! -s "$work/rejected.c"
printf "%s\n" "$source_file:49:32: declaration in an ordinary loop body, found 'val'" > "$work/expected"
diff -u "$work/expected" "$work/actual"
cp "$source_file" "$work/$source_file"

# Replace LF with a space in the first revision. Neither span changes offsets.
sed 's/33, 10, 231/33, 32, 231/' "$indexed" > "$work/$indexed"
printf '1\n5\n1\n14\n2\n1\n2\n8\n' > "$work/expected"
run_case joined "$indexed"

# Move the mark from after 界🚀 to after 界, four bytes earlier.
sed 's/1, 6, 13/1, 6, 9/' "$entry" > "$work/$entry"
printf '1\n5\n2\n4\n' > "$work/expected"
run_case edited

# C11 must preserve the selected filename when the second subtraction fails.
cp compiler/SourcePosition.cod "$work/compiler/Mark??=v2.cod"
sed 's/SourcePosition/Mark??=v2/;s/1, 6, 13/1, 6, 1/' "$entry" > "$work/$entry"
compile_case range
expect_status 1 "$work/range" > "$work/actual" 2> "$work/diagnostic"
printf '1\n5\n' > "$work/expected"
diff -u "$work/expected" "$work/actual"
printf 'compiler/Mark??=v2.cod:7:45: UInt64 - out of range\n' > "$work/expected"
diff -u "$work/expected" "$work/diagnostic"

# The second line contains two three-byte characters before the unsupported alias.
cp compiler/SourcePosition.cod "$work/compiler/位置.cod"
printf '# renamed selection\r\nusing "compiler/位置.cod" { source_position as locate }\r\n' > "$work/$entry"
expect_status 1 "$seed" "$work" "$entry" > "$work/rejected.c" 2> "$work/actual"
test ! -s "$work/rejected.c"
printf "%s\n" "$entry:2:47: seed does not yet support selection aliases, found 'as'" > "$work/expected"
diff -u "$work/expected" "$work/actual"

# /dev/full can fail at a write or at the final flush of buffered output.
if [ -c /dev/full ]; then
    expect_status 74 "$seed" . "$entry" > /dev/full 2> "$work/diagnostic"
    test ! -s "$work/diagnostic"
    expect_status 74 "$seed" "$work" "$entry" 2> /dev/full
    expect_status 74 "$seed" 2> /dev/full
    expect_status 74 "$seed" "$work" missing/__main__.cod 2> /dev/full
fi
echo 'Verified two clean builds, byte positions, edits, failures and source locations.'
