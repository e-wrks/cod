#!/bin/sh
# Only this checkout step runs outside the candidate.
set -eu
if [ "$#" -lt 2 ]; then
    echo "usage: $0 REVISION routine [CLIENT ...] | frontend | milestone" >&2
    exit 2
fi
revision=$(git rev-parse --verify --end-of-options "$1^{commit}")
shift
echo "candidate $revision tree $(git rev-parse "$revision^{tree}")"
cache="$PWD/.lake/verified"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
git archive -o "$work/source.tar" "$revision"
mkdir "$work/source"
tar -xf "$work/source.tar" -C "$work/source"
(
    cd "$work/source"
    if [ "$1" = milestone ]; then
        test "$#" = 1
        workloads/positions/check.sh
    else
        python3 -EsBu workloads/verify.py "$revision" "$cache" "$@"
    fi
)
echo "verified $revision $*"
