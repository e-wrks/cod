#!/bin/sh
# Exercise the actual command and real builds in a disposable local clone.
set -eu
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
git clone -q --local --no-hardlinks . "$work/repo"
cd "$work/repo"
printf '\n# Candidate edit\n' >>workloads/projects/__main__.cod
git -c user.name=Verification -c user.email=test@example.invalid commit -qam 'Edit project client'
origin=$(git rev-parse HEAD)
echo broken >>Main.lean
echo broken >>workloads/projects/__main__.cod
echo broken >workloads/verify.py

check() {
    echo "checking $1"
    if ! workloads/verify.sh "$2" routine >"$work/log" 2>&1; then
        cat "$work/log"
        exit 1
    fi
    grep '^verified ' "$work/log"
    if [ "$1" = hit ]; then
        grep -F "reusing clean builds from $origin " "$work/log"
    else
        grep '^paired translations ' "$work/log"
    fi
}

check miss HEAD
check hit HEAD
check hit HEAD^
set -- .lake/verified/*
test "$#" = 1
# Give a one-build receipt a matching checksum. It still proves too little.
python3 -EsB - "$1" <<'PY'
import json
from pathlib import Path
import sys
sys.path.insert(0, "workloads")
from build_seed import key
entry = Path(sys.argv[1])
path = entry / "receipt.json"
receipt = json.loads(path.read_text())
receipt["builds"].pop()
path.write_text(json.dumps(receipt))
(entry / "checksum").write_text(key(receipt))
PY
check incomplete HEAD
echo damaged >>"$1/cod-lean"
check damaged HEAD
mv .lake/verified .lake/saved
echo blocked >.lake/verified
if workloads/verify.sh HEAD routine >"$work/log" 2>&1; then
    echo "accepted failed publication" >&2
    exit 1
fi
grep '^paired translations ' "$work/log"
test "$(cat .lake/verified)" = blocked
echo "verified clean builds, reuse, damage and publication failure"
