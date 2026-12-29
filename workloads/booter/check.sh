#!/bin/sh
# Run from the repository root with the trusted translator.
set -eu
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
seed=${1:-.lake/build/bin/cod-lean}
unit=${2:-$work/driver.c}
"$seed" . workloads/booter/billing/__main__.cod >"$unit"
cc=${CC:-cc}
"$cc" -std=c11 -Wall -Wextra -Werror -O1 -D_POSIX_C_SOURCE=200809L \
    -include "$unit" -include bundled/os/file/InputPosix.c workloads/booter/Sink.c -o "$work/driver"

project=$work/project
mkdir -p "$project/billing"
entry=$project/__main__.cod
billing=$project/billing/__modu__.cod
math=$project/billing/Math.cod
cat >"$work/entry" <<'COD'
using "billing" { rate }
symbol from "std:io" @print
behave @print(rate())
COD
cat >"$work/rate" <<'COD'
using "./Math.cod" (⊗)
using "cod/operators" (+)

export func rate() -> UInt64 {
    return 3:UInt64 ⊗ 4:UInt64 + 10:UInt64
}
COD
original=workloads/projects/graph/low/Math.cod

run_rate() {
    "$work/driver" "$project" >"$work/rate.c"
    "$cc" -std=c11 -Wall -Wextra -Werror "$work/rate.c" -o "$work/price"
    "$work/price" >"$work/actual"
    printf '%s\n' "$1" >"$work/expected"
    diff -u "$work/expected" "$work/actual"
}

reject() {
    status=0
    "$work/driver" "$project" >"$work/rejected.c" || status=$?
    if [ "$status" != "$1" ] || [ -s "$work/rejected.c" ]; then
        echo "expected status $1 without C, got $status" >&2
        exit 1
    fi
}

cp "$work/entry" "$entry"
cp "$work/rate" "$billing"
cp "$original" "$math"
run_rate 42
sed 's/1450/1550/' "$original" >"$math"
run_rate 22
sed 's/[*]/+/g' "$original" >"$math"
run_rate 17

sed 's/return/val lost <- ; return/' "$original" >"$math"
reject 1
sed 's/x [*] y/x * x/' "$original" >"$math"
reject 2
cp "$original" "$math"
echo 'type UInt64 =: Int32' >>"$math"
reject 2
sed 's/x:UInt64/init x:UInt64/' "$original" >"$math"
reject 2
sed 's/x:UInt64/init ref var x:UInt64/' "$original" >"$math"
reject 2
sed '/^export/i\
audit()' "$original" >"$math"
reject 2
cp "$original" "$math"
sed 's/(⊗)/(⊙)/' "$work/rate" >"$billing"
reject 1
sed 's/4:UInt64/4:UInt64[Item]/' "$work/rate" >"$billing"
reject 2
sed 's/4:UInt64/4:UInt8/' "$work/rate" >"$billing"
reject 2
sed '/^export/i\
audit()' "$work/rate" >"$billing"
reject 2
cp "$work/rate" "$billing"
echo 'type UInt64 =: Int32' >>"$billing"
reject 2
cp "$work/rate" "$billing"
echo 'behave @print(rate())' >>"$entry"
reject 2
cp "$work/entry" "$entry"
discount() {
    sed "s/(+)/{ (+), (-) }/;s/10:UInt64/10:UInt64 - $1:UInt64/" "$work/rate" >"$billing"
}
discount 0
run_rate 42
discount 2
run_rate 36
discount 11
run_rate 9
discount 12
run_rate 6
discount 14
run_rate 0
discount 15
reject 3
discount 22
reject 3
discount 23
reject 3
sed 's/1450/1550/' "$original" >"$math"
reject 3
discount 22
run_rate 0
discount 15
run_rate 7
discount 14
run_rate 8
discount 11
run_rate 11
discount 2
run_rate 20
discount 0
run_rate 22
echo "verified billing rates, provider edit, discounts and refusals"
