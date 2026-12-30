#!/bin/sh
# Run from the repository root. Build twice without any pre-existing Lake products.
set -eu
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
entry=workloads/positions/__main__.cod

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

run_file_case() {
    "$seed" "$work" "workloads/$1/__main__.cod" > "$work/$build-$1.c"
    "${CC:-cc}" -std=c11 -Wall -Wextra -Werror -O1 -D_POSIX_C_SOURCE=200809L \
        -include "$work/$build-$1.c" "$work/bundled/os/file/InputPosix.c" -o "$work/$build-$1"
    local_binary=$work/$build-$1
    run_dir=$2
    shift 2
    (cd "$run_dir" && "$local_binary" "$@") > "$work/actual"
    diff -u "$work/expected" "$work/actual"
}

indexed=workloads/indexed/__main__.cod
revisions=workloads/revisions/__main__.cod
runes=workloads/runes/__main__.cod
contracts=workloads/contracts/__main__.cod
predicates=workloads/predicates/__main__.cod
unicode=workloads/unicode/__main__.cod
lines=workloads/lines/__main__.cod
state=workloads/state/__main__.cod
expectations=workloads/expectations/__main__.cod
snapshots=workloads/snapshots/__main__.cod
registration=workloads/registration/__main__.cod
bundles=workloads/bundles/__main__.cod
runs=workloads/runs/__main__.cod
failures=workloads/failures/__main__.cod
fixities=workloads/fixities/__main__.cod
checkpoint=workloads/checkpoint/__main__.cod
choice=workloads/choice/__main__.cod
records=workloads/bytes/__main__.cod
builder=workloads/builder/__main__.cod
render=workloads/render/__main__.cod
output=workloads/output/__main__.cod
display=workloads/display/__main__.cod
stream=workloads/stream/__main__.cod
context=workloads/context/__main__.cod
manifest=workloads/manifest/__main__.cod
operators=workloads/operators/__main__.cod
slots=workloads/slots/__main__.cod
groups=workloads/groups/__main__.cod
expressions=workloads/expressions/__main__.cod
results=workloads/results/__main__.cod
actions=workloads/actions/__main__.cod
rules=workloads/rules/__main__.cod
syntax=workloads/syntax/__main__.cod
worlds=workloads/worlds/__main__.cod
declarations=workloads/declarations/__main__.cod
# Keep the in-memory revision identical to the file-backed caller’s input.
checkpoint_text=$(sed -n 's/^.* := verify("\(.*\)")$/\1/p' "$declarations" | sed 's/\\"/"/g')
printf '%b' "$checkpoint_text" > "$work/checkpoint"
cmp bundled/pcl/State.cod "$work/checkpoint"
# Keep the supplied catalog identical to the file-backed one.
catalog=$(sed -n 's/^.* := verify("\(.*\)")$/\1/p' "$worlds")
printf '%b' "$catalog" > "$work/catalog"
cmp bundled/cod/operators/__modu__.cod "$work/catalog"
cp -R workloads bundled compiler "$work/"
workloads/projects/prepare.sh "$work"
# Reach the published dependency example through a selected name.
# Only its initializer calls require_operand.
mkdir "$work/operand"
cp workloads/projects/types/RequireOperand.cod "$work/operand/Require.cod"
echo 'export require_operand' >> "$work/operand/Require.cod"
echo 'using "./Require.cod" require_operand' > "$work/operand/__main__.cod"
mkdir "$work/input" "$work/编辑"
printf 'a界!\r\n界🚀!' > "$work/编辑/marks"
sed 's/visible:GrammarMark/visible:/' bundled/pcl/State.cod > "$work/编辑/State.cod"
printf 'a\000界🚀\r\n' > "$work/input/图.bin"
: > "$work/input/empty"
for build in first second; do
    mkdir "$work/$build-build"
    cp -R lean-toolchain lakefile.toml Main.lean Seed "$work/$build-build/"
    (cd "$work/$build-build" && lake build)
    seed="$work/$build-build/.lake/build/bin/cod-lean"
    printf '1\n5\n2\n8\n' > "$work/expected"
    run_case "$build"
    echo 42 > "$work/expected"
    run_case "$build-grammar" workloads/projects/graph/__main__.cod
    printf '1\n5\n2\n8\n2\n1\n2\n8\n' > "$work/expected"
    run_case "$build-indexed" "$indexed"
    printf '1\n5\n2\n8\n2\n4\n2\n13\n2\n1\n2\n9\n' > "$work/expected"
    run_case "$build-revisions" "$revisions"
    printf '2\n128640\n5\n' > "$work/expected"
    run_case "$build-runes" "$runes"
    printf '%s\n' 3 3 > "$work/expected"
    run_case "$build-contracts" "$contracts"
    echo 12 > "$work/expected"
    run_case "$build-predicates" "$predicates"
    printf '7\n9\n15\n' > "$work/expected"
    run_case "$build-unicode" "$unicode"
    printf '1\n5\n0\n4\n10\n' > "$work/expected"
    run_case "$build-lines" "$lines"
    printf '%s\n' 3 2 4 4 11 1 4 8 > "$work/expected"
    run_case "$build-state" "$state"
    echo 7 > "$work/expected"
    run_case "$build-expectations" "$expectations"
    printf '%s\n' 1 5 3 9 4 12 > "$work/expected"
    run_case "$build-snapshots" "$snapshots"
    printf '%s\n' 3 20 1 2 3 11 11 8 > "$work/expected"
    run_case "$build-registration" "$registration"
    printf '%s\n' 0 6 144447 276658 45 > "$work/expected"
    run_case "$build-bundles" "$bundles"
    printf '%s\n' 2 7 2 7 > "$work/expected"
    run_case "$build-runs" "$runs"
    printf '%s\n' 4 5 7 9 4 5 7 9 > "$work/expected"
    run_case "$build-failures" "$failures"
    printf '%s\n' 1 0 1 2 3 17 41 > "$work/expected"
    run_case "$build-fixities" "$fixities"
    printf '%s\n' 8 4 0 4 7 7 > "$work/expected"
    run_case "$build-checkpoint" "$checkpoint"
    printf '%s\n' 14 22 16 17 > "$work/expected"
    run_case "$build-choice" "$choice"
    printf '%s\n' 14 17 3 31 > "$work/expected"
    run_case "$build-bytes" "$records"
    printf '%s\n' 18 19 18 19 > "$work/expected"
    run_case "$build-builder" "$builder"
    printf '%s\n' 314 314 > "$work/expected"
    run_case "$build-render" "$render"
    printf '%s\n' 13 6 1 > "$work/expected"
    run_case "$build-output" "$output"
    printf '%s\n' 16 21 82 > "$work/expected"
    run_case "$build-display" "$display"
    printf '%s\n' 5 18446744073709551615 > "$work/expected"
    run_case "$build-stream" "$stream"
    echo 9 > "$work/expected"
    run_case "$build-context" "$context"
    printf '%s\n' 332 83 123 98 > "$work/expected"
    run_case "$build-manifest" "$manifest"
    echo 13 > "$work/expected"
    run_case "$build-operators" "$operators"
    printf '%s\n' 3 2 > "$work/expected"
    run_case "$build-slots" "$slots"
    echo 7 > "$work/expected"
    run_case "$build-groups" "$groups"
    printf '%s\n' 29 25 60 80 25 60 96 26 15 66 85 122 > "$work/expected"
    run_case "$build-expressions" "$expressions"
    printf '%s\n' 5 8 2 > "$work/expected"
    run_case "$build-results" "$results"
    printf '%s\n' 12 12 > "$work/expected"
    run_case "$build-actions" "$actions"
    printf '%s\n' 5 4 4 2 0 > "$work/expected"
    run_case "$build-rules" "$rules"
    printf '%s\n' 76 77 78 62 58 64 > "$work/expected"
    run_case "$build-syntax" "$syntax"
    printf '%s\n' 14 10 > "$work/expected"
    run_case "$build-worlds" "$worlds"
    printf '%s\n' 478 467 478 > "$work/expected"
    run_file_case declarations "$work"
    printf '%s\n' 0 0 1 2 2 2 > "$work/expected"
    run_file_case files "$work/input"
    printf '%s\n' 478 "$(wc -c < compiler/Syntax.cod | tr -d ' ')" > "$work/expected"
    run_file_case sources "$work"
    echo 10 > "$work/expected"
    run_file_case projects "$work"
    printf '%s\n' 6 0 > "$work/expected"
    run_file_case launch "$work" __main__.cod "" 账单 账单 "$work/$build-launch"
    printf '0\n0\n2\n1\n' > "$work/expected"
    run_case "$build-numbering" workloads/booter/core/__main__.cod
    "$seed" "$work" workloads/booter/projection/__main__.cod > "$work/$build-projection.c"
    "$seed" "$work" workloads/booter/word/__main__.cod > "$work/$build-word.c"
    "$seed" "$work" workloads/booter/labels/__main__.cod > "$work/$build-labels.c"
    "$seed" "$work" workloads/booter/jit/__main__.cod > "$work/$build-jit.c"
    python3 workloads/booter/line/check.py "$seed" --translate > "$work/$build-line.c"
    python3 workloads/booter/decimal/check.py "$seed" --translate > "$work/$build-decimal.c"
    python3 workloads/booter/header/check.py "$seed" --translate > "$work/$build-header.c"
    python3 workloads/booter/payload/check.py "$seed" --translate > "$work/$build-payload.c"
    workloads/booter/check.sh "$seed" "$work/$build-booter.c"
    python3 workloads/booter/lookup/check.py "$seed" --unit "$work/$build-lookup.c"
    python3 workloads/delivery/check.py "$seed" "$work/$build-delivery.c" "$work/$build-retry.c"
    compile_case "$build-operand" operand/__main__.cod
    expect_status 64 "$work/$build-operand"
    expect_status 0 "$work/$build-operand" ""
done
cmp "$work/first.c" "$work/second.c"
for example in grammar indexed revisions runes contracts predicates unicode lines state expectations snapshots registration bundles runs failures fixities checkpoint choice bytes builder render output display stream context manifest operators slots groups expressions results actions rules syntax worlds declarations files sources projects launch numbering projection word labels jit line decimal header payload booter lookup delivery retry operand; do
    cmp "$work/first-$example.c" "$work/second-$example.c"
done

python3 workloads/booter/labels/check.py "$seed" --unit "$work/second-labels.c"

# Both seeds translated all LLVM callers. A configured run must exercise
# every provider. The direct build also runs on machines without LLVM.
if [ -n "${LLVM_CONFIG:-}" ] || command -v llvm-config >/dev/null; then
    workloads/booter/providers.sh "$seed" "$work/second"
else
    echo "projection, jit, word, line, decimal, header and payload translated only (no LLVM)"
fi

# The Rune head cannot hide the nominal distinction at the first input.
# Only the second input distinguishes that head from both callbacks.
mkdir "$work/mixed"
cat >"$work/mixed/Inputs.cod" <<'COD'
default {}
using "cod/operators" (==)
data Left { value:UInt64 }
data Right { value:UInt64 }
proc visit(item:const Left in S, here run() -> void) -> void ∀[const owner S] {
    assert item.value == 13
    run()
}
proc visit(a:Rune, b:Rune) -> void { assert false }
proc visit(item:const Right in S, here run() -> void) -> void ∀[const owner S] {
    assert item.value == 17
    run()
}
export proc check() -> void {
    const ref left = make Left { value <- 13:UInt64 }
    const ref right = make Right { value <- 17:UInt64 }
    val called <- false
    visit(left, () => { called <- true })
    assert called
    visit(right, () => { called <- false })
    assert !called
}
COD
printf '%s\n' 'using "./Inputs.cod" check' 'check()' > "$work/mixed/__main__.cod"
: > "$work/expected"
run_case mixed_inputs mixed/__main__.cod

# A nested here body writes the live signed slot only on successful
# preparation. On failure the outer cleanup must still observe 55.
mkdir "$work/status"
cat >"$work/status/Capture.cod" <<'COD'
using "cod/operators" (==)
symbol from "std:io" @print

proc during(here run() -> void) -> void { run() }

proc command_status(complete:bool) -> Int32 {
    defer { assert complete }
    return 74
}

export proc answer(complete:bool) -> Int32 {
    val status <- 55:Int32
    defer {
        if (status == 55:Int32) { behave @print(55) }
        status <- 1:Int32
    }
    during() { during() { status <- command_status(complete) } }
    return status
}
COD
cat >"$work/status/__main__.cod" <<'COD'
using "cod/operators" (==)
using "./Capture.cod" answer
assert answer(true) == 74:Int32
assert answer(false) == 74:Int32
COD
compile_case capture status/__main__.cod
expect_status 1 "$work/capture" >"$work/actual" 2>"$work/error"
echo 55 >"$work/expected"
diff -u "$work/expected" "$work/actual"
echo 'status/Capture.cod:7:13: assertion failed' >"$work/expected"
diff -u "$work/expected" "$work/error"

# LiteralReturn keeps a located expression beside a four-byte signed result.
# A truncated 4294967360 would return 64 and wrongly pass the last assertion.
cat >"$work/status/Stored.cod" <<'COD'
using "cod/operators" (==)
symbol from "std:io" @print

data Site { first:UInt64 }
data LiteralReturn { const ref expression:const Site, value:Int32 }
region Checks { ref root:Site }

func checks(width:UInt64) -> own region :Checks {
    return make region(width -> ptr_bits) { root = make Site { first <- 17 } }
}

proc measured(n:UInt64) -> UInt64 {
    behave @print(n)
    return n
}

proc narrow(n:UInt64) -> Int32 {
    defer { behave @print(9:UInt64) }
    return measured(n):Int32
}

export proc verify() -> void {
    own region a:Checks <- checks(32)
    own region b:Checks <- checks(64)
    const ref left = make LiteralReturn in a { expression = a.root; value <- -2147483648 }
    const ref right = make LiteralReturn in b { expression = b.root; value <- narrow(2147483647) }
    assert left.expression.first == 17
    assert left.value == -2147483648:Int32
    assert right.expression.first == 17
    assert right.value == 2147483647:Int32
    assert narrow(4294967360) == 64:Int32
}
COD
printf '%s\n' 'using "./Stored.cod" verify' 'verify()' >"$work/status/__main__.cod"
compile_case stored status/__main__.cod
expect_status 1 "$work/stored" >"$work/actual" 2>"$work/error"
printf '%s\n' 2147483647 9 4294967360 9 >"$work/expected"
diff -u "$work/expected" "$work/actual"
echo 'status/Stored.cod:19:24: InexactError: UInt64 outside Int32' >"$work/expected"
diff -u "$work/expected" "$work/error"

# The UUID loan in the location must belong to the installed catalog.
# A client may forward its public definition, but a foreign record with
# identical fields cannot take its place in the catalog itself.
origin="$work/origin"
mkdir -p "$origin/bundled/cod/lang"
cat >"$origin/Bridge.cod" <<'COD'
export from "cod/lang" { UUID as ID, source_location as origin }
COD
cat >"$origin/Check.cod" <<'COD'
using "./Bridge.cod" { ID, origin }
symbol from "std:io" @print
proc inspect(id:const ID in S) -> void ∀[const owner S] { behave @print(id.high) }
export proc check() -> void {
    const ref site = origin()
    inspect(site.pkg_uuid)
}
COD
printf '%s\n' 'using "./Check.cod" check' 'check()' >"$origin/__main__.cod"
language="$origin/bundled/cod/lang/__modu__.cod"
printf '%s\n' 'data UUID { high:UInt64, low:UInt64 }' 'export UUID' >"$language"
"$seed" "$origin" __main__.cod >"$origin/site.c"
"${CC:-cc}" -std=c11 -Wall -Wextra -Werror -O1 "$origin/site.c" -o "$origin/site"
"$origin/site" >"$work/actual"
echo 0 >"$work/expected"
diff -u "$work/expected" "$work/actual"
mv "$language" "$origin/Foreign.cod"
echo 'export import "Foreign.cod" UUID' >"$language"
expect_status 1 "$seed" "$origin" __main__.cod >"$work/rejected.c" 2>"$work/actual"
test ! -s "$work/rejected.c"
echo 'seed needs UUID defined and published by cod/lang for SourceLocation' >"$work/expected"
diff -u "$work/expected" "$work/actual"

# Keep every throws clause and catch in the real file observer on the
# selected IOException. A different type under that alias has no seed ABI.
reader=workloads/files/Read.cod
sed 's/IOException/FileFailure/g; s/"std:exceptions" FileFailure/"std:exceptions" IOException as FileFailure/' "$reader" > "$work/$reader"
"$seed" "$work" workloads/files/__main__.cod > "$work/renamed.c"
cmp "$work/second-files.c" "$work/renamed.c"
sed 's/IOException/FileFailure/g; s/"std:exceptions" FileFailure/"std:exceptions" PostPublishSyncException as FileFailure/' "$reader" > "$work/$reader"
expect_status 1 "$seed" "$work" workloads/files/__main__.cod > "$work/rejected.c" 2> "$work/actual"
test ! -s "$work/rejected.c"
grep -Fq "'FileFailure' selects std:exceptions PostPublishSyncException" "$work/actual"
# Keep the declarations valid so the handler itself must check its type.
sed -e 's/throws IOException/throws Real/g' \
    -e 's/"std:exceptions" IOException/"std:exceptions" { IOException as Real, PostPublishSyncException as IOException }/' \
    "$reader" > "$work/$reader"
expect_status 1 "$seed" "$work" workloads/files/__main__.cod > "$work/rejected.c" 2> "$work/actual"
test ! -s "$work/rejected.c"
grep -Fq "Read.cod:41:28: seed supports only std:exceptions IOException here, but 'IOException' selects std:exceptions PostPublishSyncException" "$work/actual"
cp "$reader" "$work/$reader"

# Each edited contract must fail before the translator writes any C.
member=workloads/contracts/Member.cod
reject_contract() {
    sed "$1" "$member" > "$work/$member"
    expect_status 1 "$seed" "$work" "$contracts" > "$work/rejected.c" 2> "$work/actual"
    test ! -s "$work/rejected.c"
    grep -Fq "$2" "$work/actual"
}
reject_contract 's/in D { value = copied }/in D { value = fn }/' 'matching target, owner and access'
reject_contract 's/assert loan.nullable/loan.nullable <- false/' 'readonly destination'
reject_contract 's/target = loan/target = fn/' 'matching target, owner and access'
reject_contract 's/assert classify(exit) == 6/val invalid <- make EmptyExit {}/' 'stored sum requires a reference'
reject_contract '/EmptyExit -> { return 6 }/d' 'seed requires exhaustive cases'
reject_contract 's/EmptyExit -> { return 6 }/EmptyExit | true -> { return 6 }; _ -> {}/' 'final value return'
cp "$member" "$work/$member"

# Both substitutions used to compile and change the tree at a unary tie.
for boundary in prefix postfix; do
    case "$boundary" in
        prefix)  actual=table.count ;;
        postfix) actual=step.first ;;
    esac
    sed "s/table, ranks\.$boundary/table, $actual/" compiler/Grouping.cod > "$work/compiler/Grouping.cod"
    if cmp -s compiler/Grouping.cod "$work/compiler/Grouping.cod"; then
        echo "missing rank substitution for $boundary" >&2
        exit 1
    fi
    expect_status 1 "$seed" "$work" "$syntax" > "$work/rejected.c" 2> "$work/actual"
    test ! -s "$work/rejected.c"
    grep -Fq "incompatible value type, found '${actual#*.}'" "$work/actual"
done
cp compiler/Grouping.cod "$work/compiler/Grouping.cod"

# The example stays inside the doclet. Its first quote is escaped.
cat > "$work/workloads/positions/Doc.cod" <<'COD'
default {}
"""Example \"""
export func run() -> UInt64 { return 41:UInt64 }
# """ export func run() -> UInt64 { return 17:UInt64 }
COD
cat > "$work/$entry" <<'COD'
using "./Doc.cod" run
symbol from "std:io" @print
behave @print(run())
COD
printf '%s\n' 17 > "$work/expected"
run_case doclet

# A repeated source label initializes independent destinations after one call.
cat > "$work/workloads/positions/Receipt.cod" <<'COD'
default {}
using "cod/operators" (+)
export func mark(ref calls:UInt64 in R) -> { line:UInt64 } ∀[const owner R] {
    calls <-:+ 1
    return { calls -> line }
}
export func advance(ref line:UInt64 in R) -> void ∀[const owner R] {
    line <-:+ 1
}
COD
cat > "$work/$entry" <<'COD'
using "./Receipt.cod" { mark, advance }
symbol from "std:io" @print
val calls <- 0:UInt64
{ val a <- line, val b <- line } := mark(calls)
a <- 9:UInt64
behave @print(a)
behave @print(b)
advance(b)
behave @print(a)
behave @print(b)
behave @print(calls)
COD
printf '%s\n' 9 1 9 2 1 > "$work/expected"
run_case repeated

# Input preparation visits the three writes in source order. The
# received coordinates use saved arguments 3, 1, 2 in formal order.
cat >> "$work/workloads/positions/Receipt.cod" <<'COD'
export func take(ref calls:UInt64 in R) -> UInt64 ∀[const owner R] {
    calls <-:+ 1
    return calls
}
COD
cat > "$work/$entry" <<'COD'
using "./Receipt.cod" take
using "bytes" ByteOffset
using "compiler/SourcePosition.cod" source_position as locate
symbol from "std:io" @print
val calls <- 0:UInt64
{ val line <-, val byte_column <- } := locate(
    take(calls):ByteOffset -> line_start,
    take(calls):ByteOffset -> offset,
    take(calls -> calls) -> line_index,
)
behave @print(line)
behave @print(byte_column)
behave @print(calls)
COD
printf '%s\n' 4 2 3 > "$work/expected"
run_case labelled
cp "$entry" "$work/$entry"

# An identifier consumes input but its callback withholds the promised node.
# Both the bare and grouped expression must fail before publishing a tree.
recursive=workloads/expressions/Recursive.cod
sed 's/else { name(first, past, output) }/else { return }/' "$recursive" > "$work/$recursive"
cat > "$work/$expressions" <<'COD'
using "./Read.cod" { Grammar, check }
symbol from "std:io" @print
val bare <- check(Recursive:Grammar, UInt8[97,10], UInt8[43,226,138,149,60],
    "1:2: error\n  a\n", 32:UInt64, 64:UInt64)
val group <- check(Recursive:Grammar, UInt8[40,97,41,10], UInt8[43,226,138,149,60],
    "1:3: error\n  (a)\n", 64:UInt64, 32:UInt64)
behave @print(bare)
behave @print(group)
COD
printf '%s\n' 15 17 > "$work/expected"
run_case missing_result "$expressions"
cp "$recursive" "$work/$recursive"
cp "$expressions" "$work/$expressions"

# An extra space before the closer changes the group span only.
sed 's/32,41,32/32,32,41,32/;s/32:UInt64/64:UInt64/' "$groups" > "$work/$groups"
echo 8 > "$work/expected"
run_case wider_group "$groups"
cp "$groups" "$work/$groups"

printf '%s\n' 3 2 > "$work/expected"
# The generic slot uses its actual result owner after the parse run retires.
sed 's/32:UInt64/64:UInt64/' "$slots" > "$work/$slots"
run_case wide_slots "$slots"
cp "$slots" "$work/$slots"

# An extra decimal digit changes only the second completed leaf.
sed 's/52,50,10/52,50,51,10/' "$slots" > "$work/$slots"
printf '%s\n' 3 3 > "$work/expected"
run_case longer_decimal "$slots"
cp "$slots" "$work/$slots"

# A decimal cannot be published in the name slot, even at the same width.
leaves=workloads/slots/Leaves.cod
sed 's/publish(name, key)/publish(name, value)/' "$leaves" > "$work/$leaves"
expect_status 1 "$seed" "$work" "$slots" > "$work/mismatch.c" 2> "$work/actual"
test ! -s "$work/mismatch.c"
printf "%s\n" "$leaves:40:19: incompatible type argument, found 'value'" > "$work/expected"
diff -u "$work/expected" "$work/actual"
cp "$leaves" "$work/$leaves"

sed 's/32:UInt64/64:UInt64/' "$operators" > "$work/$operators"
echo 13 > "$work/expected"
run_case wide_operators "$operators"
cp "$operators" "$work/$operators"

printf '%s\n' 332 83 123 98 > "$work/expected"
# Each fixture must retain its route and render the same bytes at either width.
sed 's/^], 32:UInt64/], narrow/;s/^], 64:UInt64/], 32:UInt64/;s/^], narrow/], 64:UInt64/' "$manifest" > "$work/$manifest"
run_case swapped_manifest "$manifest"
cp "$manifest" "$work/$manifest"

# Repeat the grammar with two independent wide sessions.
sed 's/32:UInt64/64:UInt64/' "$context" > "$work/$context"
echo 9 > "$work/expected"
run_case wide_context "$context"

# A caller can require the private context but cannot read it directly.
printf '%s\n' 'using "pcl" cut' 'cut()' > "$work/$context"
expect_status 1 "$seed" "$work" "$context" > "$work/unbound.c" 2> "$work/actual"
test ! -s "$work/unbound.c"
printf "%s\n" "$context:2:1: call needs an active binding for Parsing::@active, found 'cut'" > "$work/expected"
diff -u "$work/expected" "$work/actual"
printf '%s\n' 'using "pcl" Parsing' 'val forbidden <- Parsing::@active.run.cuts' > "$work/$context"
expect_status 1 "$seed" "$work" "$context" > "$work/unbound.c" 2> "$work/actual"
test ! -s "$work/unbound.c"
printf "%s\n" "$context:2:27: no accessible cap member, found '@active'" > "$work/expected"
diff -u "$work/expected" "$work/actual"
cp "$context" "$work/$context"

# The second invocation is after the forwarding callee restored its writer.
relay=workloads/output/Relay.cod
sed '/^    during(body, log)$/a\
    relay(body)' "$relay" > "$work/$relay"
expect_status 1 "$seed" "$work" "$output" > "$work/unbound.c" 2> "$work/actual"
test ! -s "$work/unbound.c"
printf "%s\n" "$output:8:15: call needs an active binding for @sout, found 'forwarded'" > "$work/expected"
diff -u "$work/expected" "$work/actual"
cp "$relay" "$work/$relay"

# A writer alias and the host symbol cannot share one receiving spelling.
sed '/^symbol from "std:io"/i\
symbol from "./Field.cod" @sout as @print' "$output" > "$work/$output"
expect_status 1 "$seed" "$work" "$output" > "$work/conflict.c" 2> "$work/actual"
test ! -s "$work/conflict.c"
printf "%s\n" "$output:4:22: conflicting selections, found '@print'" > "$work/expected"
diff -u "$work/expected" "$work/actual"
cp "$output" "$work/$output"

# The selected host input gives 7 its type and widens the one returned byte.
cat > "$work/workloads/output/Byte.cod" <<'COD'
using "std:text-storage" utf8_byte
symbol from "std:io" @print
export proc once() -> UInt8 {
    behave @print(7)
    return utf8_byte("*", 0)
}
COD
cat > "$work/$output" <<'COD'
using "./Byte.cod" once
symbol from "std:io" @print
behave @print((once()))
COD
printf '%s\n' 7 42 > "$work/expected"
run_case output_byte "$output"
cp "$output" "$work/$output"

# Projecting first to bits cannot provide the original target of @cell.
free_ref=workloads/projects/writers/FreeReference.cod
sed 's/effect @cell = first;/effect @cell = (first);/' "$free_ref" > "$work/$free_ref"
expect_status 1 "$seed" "$work" workloads/projects/__main__.cod > "$work/projected.c" 2> "$work/actual"
test ! -s "$work/projected.c"
printf "%s\n" "$free_ref:11:20: expected an existing scalar place, found '('" > "$work/expected"
diff -u "$work/expected" "$work/actual"
cp "$free_ref" "$work/$free_ref"

# A loop-local name can link a record in S. Moving the record and
# both byte arrays into the iteration instead would leave a dangling head.
revision=compiler/Revision.cod
sed -e 's/make DeniedAccess in S/make DeniedAccess in here/' \
    -e '/copy_bytes(access\./s/\[S -> S\]/[here -> S]/' "$revision" > "$work/$revision"
expect_status 1 "$seed" "$work" workloads/projects/__main__.cod > "$work/rejected.c" 2> "$work/actual"
test ! -s "$work/rejected.c"
copy_line=$(awk '/null -> [{] sites = copy [}];/ { print NR }' "$revision")
printf "%s\n" "$revision:$copy_line:39: expected matching target, owner and access, found 'copy'" > "$work/expected"
diff -u "$work/expected" "$work/actual"
cp "$revision" "$work/$revision"

# Repeat the same counts with a wide session and diagnostic owner.
sed 's/32:UInt64/64:UInt64/' "$stream" > "$work/$stream"
printf '%s\n' 5 18446744073709551615 > "$work/expected"
run_case wide_stream "$stream"
cp "$stream" "$work/$stream"

# A shorter last payload moves only the EOF finding.
sed 's/58,88,89,/58,88,/' "$records" > "$work/$records"
printf '%s\n' 14 17 3 30 > "$work/expected"
run_case shorter_record "$records"
cp "$records" "$work/$records"

# One more digit pushes the unexpected x and the recovery point one byte farther.
sed 's/12 x/123 x/' "$choice" > "$work/$choice"
printf '%s\n' 14 22 16 18 > "$work/expected"
run_case extra_digit "$choice"
cp "$choice" "$work/$choice"

# The two-byte name α grows only the successful attempt by one byte.
sed 's/149,65/149,206,177/' "$checkpoint" > "$work/$checkpoint"
printf '%s\n' 9 4 0 4 7 7 > "$work/expected"
run_case longer_name "$checkpoint"
cp "$checkpoint" "$work/$checkpoint"

# A changed fill affects untouched rows. The explicit rank stays at 41.
lookup=workloads/fixities/Lookup.cod
sed 's/return 17:UInt64/return 29:UInt64/' "$lookup" > "$work/$lookup"
printf '%s\n' 1 0 1 2 3 29 41 > "$work/expected"
run_case rank "$fixities"

# The out-of-bounds row must fail before the transfer source runs.
sed 's|{ (+), (==) }|{ (+), (==), (/) }|;s|rows\[1\]\.rank <- 41|rows[3].rank <- 41:UInt64 / 0:UInt64|' \
    "$lookup" > "$work/$lookup"
compile_case bad_row "$fixities"
expect_status 1 "$work/bad_row" > "$work/actual" 2> "$work/diagnostic"
test ! -s "$work/actual"
echo "$lookup:35:5: IndexOutOfBoundsError: 3 outside [0, 3)" > "$work/expected"
diff -u "$work/expected" "$work/diagnostic"
cp "$lookup" "$work/$lookup"

# The second distinct custom message now duplicates the first.
choose=workloads/failures/Choose.cod
sed 's/left.custom_failure(1:ByteOffset, "🚀")/left.custom_failure(1:ByteOffset, "界")/' "$choose" > "$work/$choose"
printf '%s\n' 4 5 3 9 4 5 3 9 > "$work/expected"
run_case same_message "$failures"
cp "$choose" "$work/$choose"

# Only the second record now has its terminator. The first history stays live.
sed 's/159, 154, 128]/159, 154, 128, 59]/' "$runs" > "$work/$runs"
printf '%s\n' 2 0 2 0 > "$work/expected"
run_case terminated "$runs"
cp "$runs" "$work/$runs"

# An unsupported second width fails while the first region is still owned.
parse=workloads/runs/Parse.cod
sed 's/fresh_run(64:UInt64)/fresh_run(48:UInt64)/' "$parse" > "$work/$parse"
compile_case bad_width "$runs"
expect_status 1 "$work/bad_width" > "$work/actual" 2> "$work/diagnostic"
test ! -s "$work/actual"
printf 'bundled/pcl/Run.cod:10:5: unsupported region pointer width\n' > "$work/expected"
diff -u "$work/expected" "$work/diagnostic"
cp "$parse" "$work/$parse"

# The visitor knows which snapshot it has only within a proven shared owner.
identity=workloads/bundles/Snapshots.cod
sed 's/current:const Diagnostic in P/current:const Diagnostic in R/;s/owner P]/owner P, const owner R]/' \
    "$identity" > "$work/$identity"
expect_status 1 "$seed" "$work" "$bundles" > "$work/rejected.c" 2> "$work/actual"
test ! -s "$work/rejected.c"
grep -Fq "$identity:8:18: reference identity needs a proven shared owner" "$work/actual"
cp "$identity" "$work/$identity"

# Move just the terminal failure before the tied registrations.
review=workloads/bundles/Review.cod
sed 's/mark(issue, 4:ByteOffset, 7:ByteOffset)/mark(issue, 3:ByteOffset, 7:ByteOffset)/' "$review" > "$work/$review"
printf '%s\n' 0 6 134447 276658 45 > "$work/expected"
run_case earlier_terminal "$bundles"
cp "$review" "$work/$review"

# Both duplicate registrations see the new offset. The saved head stays at 2.
history=workloads/registration/History.cod
sed 's/issue.offset <- 9/issue.offset <- 6/;s/issue.unexpected_past <- 9/issue.unexpected_past <- 6/' "$history" > "$work/$history"
printf '%s\n' 3 14 1 2 3 11 11 8 > "$work/expected"
run_case duplicate "$registration"
cp "$history" "$work/$history"

# Later writes to the working header leave both saved findings intact.
save=workloads/snapshots/Save.cod
sed 's/issue.offset <- 12/issue.offset <- 16/;s/issue.unexpected_past <- 12/issue.unexpected_past <- 16/' "$save" > "$work/$save"
printf '%s\n' 1 5 3 9 4 16 > "$work/expected"
run_case changed_issue "$snapshots"
cp "$save" "$work/$save"

# A label contributes no token bytes. An empty list contributes nothing.
report=workloads/expectations/Report.cod
sed '/const ref head =/s/Token:Expectation/Label:Expectation/' "$report" > "$work/$report"
echo 3 > "$work/expected"
run_case label "$expectations"
sed 's/expected = head/expected = null/' "$report" > "$work/$report"
echo 0 > "$work/expected"
run_case no_items "$expectations"
cp "$report" "$work/$report"

# Change only the enclosing mark, then give the speculative operator a name.
sed 's/], 2, 4:ByteOffset)/], 6, 4:ByteOffset)/' "$state" > "$work/$state"
printf '%s\n' 7 6 4 4 11 1 4 8 > "$work/expected"
run_case mark_changed "$state"
sed 's/32\], 2, 4:ByteOffset)/120], 2, 4:ByteOffset)/' "$state" > "$work/$state"
printf '%s\n' 3 3 12 4 4 2 11 0 > "$work/expected"
run_case named "$state"

# The next start, the empty final line and a miss beyond EOF.
line_at() {
    sed "s/], 4:ByteOffset)/], $1:ByteOffset)/" "$lines" > "$work/$lines"
    shift
    printf '%s\n' "$@" > "$work/expected"
    run_case excerpt "$lines"
}
line_at 5 2 1 5 10 11
line_at 11 3 1 11 11 11
line_at 12 0 0 12 12 12

# A miss in the forwarded lookup leaves the first end in the same slot.
excerpt=workloads/lines/Excerpt.cod
sed 's/end + 1:ByteLength, end/source.size + 1:ByteLength, end/; s/assert extended/assert !extended/' "$excerpt" > "$work/$excerpt"
line_at 4 1 5 0 4 4
cp "$excerpt" "$work/$excerpt"

# _9·𐐀x includes a supplementary-plane name. In é·∀ the mark continues
# the name and the separate grammar token stops the operator.
sed 's/UInt8\[.*\]/UInt8[95, 57, 194, 183, 240, 144, 144, 128, 120]/' "$unicode" > "$work/$unicode"
printf '2\n4\n9\n' > "$work/expected"
run_case plane "$unicode"
sed 's/UInt8\[.*\]/UInt8[101, 204, 129, 194, 183, 226, 136, 128]/' "$unicode" > "$work/$unicode"
printf '3\n5\n5\n' > "$work/expected"
run_case mark "$unicode"

# A literal zero divisor is harmless until the operation is reached.
for op in / %; do
    cat > "$work/$unicode" <<EOF
using "cod/operators" { ($op), (==) }
symbol from "std:io" @print
val x <- 3:UInt64
assert x == 3 || x $op 0 == 1
behave @print(x)
behave @print(x $op 0)
EOF
    compile_case divisor "$unicode"
    expect_status 1 "$work/divisor" > "$work/actual" 2> "$work/diagnostic"
    echo 3 > "$work/expected"
    diff -u "$work/expected" "$work/actual"
    if [ "$op" = / ]; then reason=division; else reason=remainder; fi
    echo "$unicode:6:17: $reason by zero" > "$work/expected"
    diff -u "$work/expected" "$work/diagnostic"
done

# The decoder overwrites the Rune after the value read and before the callback.
printf '69\n128640\n' > "$work/expected"
run_case arguments workloads/predicates/order/__main__.cod

# The predicate fails if reached. Only a decoded scalar can reach it.
spelling=workloads/predicates/Spelling.cod
scan_range() {
    sed "s/], 1:ByteOffset, 15:ByteOffset)/], $1:ByteOffset, $2:ByteOffset)/" "$predicates" > "$work/$predicates"
    echo "$3" > "$work/expected"
    run_case scan "$predicates"
}
sed '/^func initial(/a\
    assert 1:UInt64 == 2:UInt64
' "$spelling" > "$work/$spelling"
scan_range 1 1 1   # empty
scan_range 2 15 2  # continuation byte at entry

sed '/^func following(/a\
    assert 1:UInt64 == 2:UInt64
' "$spelling" > "$work/$spelling"
scan_range 4 15 4  # a rocket cannot start the spelling
scan_range 1 4 4   # exact end after 界
scan_range 1 7 4   # incomplete rocket after 界
cp "$predicates" "$work/$predicates"
compile_case tail_failure "$predicates"
expect_status 1 "$work/tail_failure" > "$work/actual" 2> "$work/diagnostic"
test ! -s "$work/actual"
printf '%s\n' "$spelling:15:5: assertion failed" > "$work/expected"
diff -u "$work/expected" "$work/diagnostic"
cp "$spelling" "$work/$spelling"

# An exclusive bound inside the rocket leaves a truncated first scalar.
probe() {
    sed "s/], 1:ByteOffset, 6:ByteOffset)/], $1:ByteOffset, $2:ByteOffset)/" "$runes" > "$work/$runes"
    printf '%s\n' "$3" "$4" "$5" > "$work/expected"
    run_case probe "$runes"
}
probe 1 4 1 0 1
probe 1 5 2 128640 5
probe 5 5 0 0 5
probe 5 6 1 0 5
probe 0 1 2 0 1

# Overlong encodings, surrogates and values above U+10FFFF have no Rune.
for bytes in '192, 128, 128, 128' '237, 160, 128, 128' '244, 144, 128, 128'; do
    sed "s/240, 159, 154, 128/$bytes/" "$runes" > "$work/$runes"
    printf '1\n0\n1\n' > "$work/expected"
    run_case malformed "$runes"
done

# An invalid range fails in the CoD caller before decoding.
sed 's/], 1:ByteOffset, 6:ByteOffset)/], 1:ByteOffset, 7:ByteOffset)/' "$runes" > "$work/$runes"
compile_case bad_limit "$runes"
expect_status 1 "$work/bad_limit" > "$work/actual" 2> "$work/diagnostic"
test ! -s "$work/actual"
printf '%s\n' 'bundled/pcl/RuneDecode.cod:11:5: assertion failed' > "$work/expected"
diff -u "$work/expected" "$work/diagnostic"

# Executable field writes can be adjacent. A positional comma is an error here.
sed '5s/0; byte_column/0 byte_column/' "$revisions" > "$work/$revisions"
printf '1\n5\n2\n8\n2\n4\n2\n13\n2\n1\n2\n9\n' > "$work/expected"
run_case adjacent "$revisions"
sed '5s/0; byte_column/0, byte_column/' "$revisions" > "$work/$revisions"
expect_status 1 "$seed" "$work" "$revisions" > "$work/rejected.c" 2> "$work/actual"
test ! -s "$work/rejected.c"
printf "%s\n" "$revisions:5:50: use a statement boundary between field writes, found ','" > "$work/expected"
diff -u "$work/expected" "$work/actual"

# A relative read cannot settle a later choice between two providers.
client=workloads/revisions/Compare.cod
mkdir -p "$work/bundled/workloads/revisions"
touch "$work/bundled/$client"
sed '2a\
using "workloads/revisions/Compare.cod" { compare_revisions }
' "$revisions" > "$work/$revisions"
expect_status 1 "$seed" "$work" "$revisions" > "$work/rejected.c" 2> "$work/actual"
test ! -s "$work/rejected.c"
printf '%s\n' "$revisions:3:7: conflicting providers of $client: project/$client and bundled/$client" > "$work/expected"
diff -u "$work/expected" "$work/actual"
rm "$work/bundled/$client"
# A dangling link still occupies the other path. Do not silently select
# the previously completed project file.
ln -s Missing.cod "$work/bundled/$client"
expect_status 1 "$seed" "$work" "$revisions" > "$work/rejected.c" 2> "$work/actual"
test ! -s "$work/rejected.c"
grep -Fq "$work/bundled/$client" "$work/actual"
if grep -Fq 'conflicting providers' "$work/actual"; then exit 1; fi
rm "$work/bundled/$client"
printf '1\n5\n2\n8\n2\n4\n2\n13\n2\n1\n2\n9\n' > "$work/expected"
run_case converged "$revisions"
sed '3a\
using "./Missing.cod" { missing }
' "$work/$revisions" > "$work/missing"
mv "$work/missing" "$work/$revisions"
expect_status 1 "$seed" "$work" "$revisions" > "$work/rejected.c" 2> "$work/actual"
test ! -s "$work/rejected.c"
grep -Fq 'Missing.cod' "$work/actual"

# An ordinary file cannot take over the equality fallback's Ordering.
mkdir -p "$work/ordering"
printf '%s\n' 'export data Ordering { value:UInt64 }' > "$work/ordering/Scalar.cod"
printf '%s\n' 'using "ordering/Scalar.cod" Ordering' > "$work/$revisions"
expect_status 1 "$seed" "$work" "$revisions" > "$work/rejected.c" 2> "$work/actual"
test ! -s "$work/rejected.c"
printf '%s\n' "$revisions:1:7: project/ordering/Scalar.cod conflicts with builtin ordering/Scalar.cod" > "$work/expected"
diff -u "$work/expected" "$work/actual"
rm "$work/ordering/Scalar.cod"

# Remove only the edited revision's LF. Both lookups in the original must survive.
sed 's/UInt8\[10, 231/UInt8[32, 231/' "$revisions" > "$work/$revisions"
printf '1\n5\n2\n8\n1\n5\n1\n14\n2\n1\n2\n9\n' > "$work/expected"
run_case edited_revision "$revisions"

# The binding stays fixed and the target becomes writable. Only the
# writable record path lets the helper change a byte in the caller.
cp "$revisions" "$work/$revisions"
sed 's/bytes:const SourceBytes/bytes:SourceBytes/; s/source:const SourceBytes/source:SourceBytes/;
    /^using "pcl"/i\
using "cod/operators" (==)
    /    locate_span(revision/i\
    revision.bytes[0:ByteOffset] <- 98:UInt8
    /    locate(revision, 4/a\
    assert source[0:ByteOffset] == 98
' "$client" > "$work/readonly"
cp "$work/readonly" "$work/$client"
expect_status 1 "$seed" "$work" "$revisions" > "$work/rejected.c" 2> "$work/actual"
test ! -s "$work/rejected.c"
grep -Fq "readonly destination, found 'bytes'" "$work/actual"
sed 's/view revision:const Revision/view revision:Revision/' "$work/readonly" > "$work/$client"
printf '1\n5\n2\n8\n2\n4\n2\n13\n2\n1\n2\n9\n' > "$work/expected"
run_case writable_view "$revisions"
cp "$client" "$work/$client"

# A result label chooses the type, even after the first receipt.
sed 's/first_line -> first_line, first_column -> first_column/first_column -> first_line, first_line -> first_column/' "$client" > "$work/$client"
expect_status 1 "$seed" "$work" "$revisions" > "$work/rejected.c" 2> "$work/actual"
test ! -s "$work/rejected.c"
grep -Fq "incompatible value type, found 'first_column'" "$work/actual"
cp "$client" "$work/$client"

# The scalar helper belongs to the child. The namespace publishes only the selected API.
printf 'using "pcl" { source_position }\n' > "$work/$revisions"
expect_status 1 "$seed" "$work" "$revisions" > "$work/rejected.c" 2> "$work/actual"
test ! -s "$work/rejected.c"
printf "%s\n" "$revisions:1:15: no such exported name, found 'source_position'" > "$work/expected"
diff -u "$work/expected" "$work/actual"

# The right operand types the literal. Subtraction also observes operand order.
source_file=bundled/pcl/SourceStorage.cod
sed 's/line_index + 1/10 - line_index/' "$source_file" > "$work/$source_file"
printf '10\n5\n9\n8\n' > "$work/expected"
run_case descending
cp "$source_file" "$work/$source_file"

# An ordinary conditional inside a loop cannot introduce a fresh local.
source_file=compiler/SourcePosition.cod
sed 's/count <-:+ 1/val old <- count/' "$source_file" > "$work/$source_file"
expect_status 1 "$seed" "$work" "$indexed" > "$work/rejected.c" 2> "$work/actual"
test ! -s "$work/rejected.c"
printf "%s\n" "$source_file:23:32: declaration in an ordinary loop body, found 'val'" > "$work/expected"
diff -u "$work/expected" "$work/actual"
cp "$source_file" "$work/$source_file"

# Replace LF with a space in the first revision. Neither span changes offsets.
sed 's/33, 10, 231/33, 32, 231/' "$indexed" > "$work/$indexed"
printf '1\n5\n1\n14\n2\n1\n2\n8\n' > "$work/expected"
run_case joined "$indexed"

# Move the mark from after 界🚀 to after 界, four bytes earlier.
sed 's/1, 6:ByteOffset, 13:ByteOffset/1, 6:ByteOffset, 9:ByteOffset/' "$entry" > "$work/$entry"
printf '1\n5\n2\n4\n' > "$work/expected"
run_case edited

# The pcl entry republishes the same offset. A length with the same bits cannot replace it.
sed 's/using "bytes" ByteOffset/using "pcl" { ByteOffset, ByteLength }/' "$entry" > "$work/$entry"
printf '1\n5\n2\n8\n' > "$work/expected"
run_case from_pcl
sed 's/13:ByteOffset/13:ByteLength/' "$work/$entry" > "$work/length"
cp "$work/length" "$work/$entry"
expect_status 1 "$seed" "$work" "$entry" > "$work/rejected.c" 2> "$work/actual"
test ! -s "$work/rejected.c"
grep -Fq "incompatible value type, found 'ByteLength'" "$work/actual"

# A reversed pair reaches the ordered-distance assertion. Keep the first two results.
sed 's/1, 6:ByteOffset, 13:ByteOffset/1, 6:ByteOffset, 1:ByteOffset/' "$entry" > "$work/$entry"
check_distance() {
    compile_case range
    expect_status 1 "$work/range" > "$work/actual" 2> "$work/diagnostic"
    printf '1\n5\n' > "$work/expected"
    diff -u "$work/expected" "$work/actual"
    echo "bundled/bytes/$1:16:5: assertion failed" > "$work/expected"
    diff -u "$work/expected" "$work/diagnostic"
}
check_distance Storage.cod

# Preserve the selected filename under C11 even when it contains a trigraph.
cp bundled/bytes/Storage.cod "$work/bundled/bytes/Mark??=v2.cod"
sed 's|./Storage.cod|./Mark??=v2.cod|' bundled/bytes/__modu__.cod > "$work/bundled/bytes/__modu__.cod"
check_distance 'Mark??=v2.cod'
cp bundled/bytes/__modu__.cod "$work/bundled/bytes/__modu__.cod"

# Reach the same routine through a child interface and a private binding.
mkdir -p "$work/locations/helper"
cat > "$work/locations/helper/Marks.cod" <<'END'
using "pcl/SourceStorage.cod" source_position as locate
func offset() -> UInt64 { return 13 }
END
cat > "$work/locations/helper/__modu__.cod" <<'END'
using "./Marks.cod" { locate as position, offset }
export position
export offset
END
cat > "$work/locations/__modu__.cod" <<'END'
using "./helper" position
import "./../locations/helper/Marks.cod" { locate as position, offset }
export position
export offset
END
sed 's|"compiler/SourcePosition.cod" { source_position }|"locations" { position, offset }|
     s/source_position(/position(/g
     s/13:ByteOffset/offset():ByteOffset/' "$entry" > "$work/$entry"
printf '1\n5\n2\n8\n' > "$work/expected"
run_case assembled

# Loading the file via its parent cannot publish its private spelling.
printf 'using "locations" position\nusing "locations/helper/Marks.cod" locate\n' > "$work/$entry"
expect_status 1 "$seed" "$work" "$entry" > "$work/rejected.c" 2> "$work/actual"
test ! -s "$work/rejected.c"
grep -Fq "no such exported name, found 'locate'" "$work/actual"

# The normalized sibling shares a string prefix but is outside locations/.
mkdir -p "$work/locations2"
cp "$work/locations/helper/Marks.cod" "$work/locations2/Marks.cod"
printf 'using "./../locations2/Marks.cod" offset\nexport offset\n' > "$work/locations/__modu__.cod"
printf 'using "locations" offset\nsymbol from "std:io" @print\nbehave @print(offset())\n' > "$work/$entry"
expect_status 1 "$seed" "$work" "$entry" > "$work/rejected.c" 2> "$work/actual"
test ! -s "$work/rejected.c"
grep -Fq "no such exported name, found 'offset'" "$work/actual"

# The same routine can be published under an ordinary contextual name.
printf '13\n' > "$work/expected"
for spelling in using import var; do
    printf 'using "./helper/Marks.cod" offset as %s\nexport %s\n' "$spelling" "$spelling" > "$work/locations/__modu__.cod"
    printf 'using "locations" %s\nsymbol from "std:io" @print\nbehave @print(%s())\n' "$spelling" "$spelling" > "$work/$entry"
    run_case contextual
done

# A written member list cannot disappear into a simple routine selection.
printf 'using "./helper/Marks.cod" offset {} as size\nexport size\n' > "$work/locations/__modu__.cod"
printf 'using "locations" size\nsymbol from "std:io" @print\nbehave @print(size())\n' > "$work/$entry"
expect_status 1 "$seed" "$work" "$entry" > "$work/rejected.c" 2> "$work/actual"
test ! -s "$work/rejected.c"
grep -Fq "expected a nonempty member selection, found '{'" "$work/actual"

# The second line contains two three-byte characters before the missing alias.
cp compiler/SourcePosition.cod "$work/compiler/位置.cod"
printf '# renamed selection\r\nusing "compiler/位置.cod" { source_position as }\r\n' > "$work/$entry"
expect_status 1 "$seed" "$work" "$entry" > "$work/rejected.c" 2> "$work/actual"
test ! -s "$work/rejected.c"
printf "%s\n" "$entry:2:50: expected an ASCII name, found '}'" > "$work/expected"
diff -u "$work/expected" "$work/actual"

# /dev/full can fail at a write or at the final flush of buffered output.
if [ -c /dev/full ]; then
    expect_status 74 "$seed" . "$entry" > /dev/full 2> "$work/diagnostic"
    test ! -s "$work/diagnostic"
    expect_status 74 "$seed" "$work" "$entry" 2> /dev/full
    expect_status 74 "$seed" 2> /dev/full
    expect_status 74 "$seed" "$work" missing/__main__.cod 2> /dev/full
fi
echo 'Verified two clean builds, byte positions, line bounds, bounded Runes, stored contracts, predicate calls, Unicode spellings, checkpoints, expectations, snapshots, registration, bundles, region-backed runs, failure selection, exact fixity lookup, attempt and lookahead, recovery hints, byte records, frozen messages, diagnostic rendering, scoped writing, display and diagnostic text, bounded decimals, scoped rejection, complete manifests, operator scans, typed leaves, group spans, recursive and iterative expressions, outward results, nested parser actions, parser bind and choice, file input, project discovery, edits, failures and source locations.'
