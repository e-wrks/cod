#!/bin/sh
# Compile the selected interpreter from source for this invocation only.
set -eu
if [ "$#" -lt 2 ] || [ "$#" -gt 3 ] || { [ "$#" -eq 3 ] && [ "$3" != --emit ]; }; then
    echo "usage: $0 COD_LEAN PROJECT [--emit]" >&2
    exit 64
fi
root=$(CDPATH='' cd -- "$(dirname -- "$0")/../../.." && pwd)
project=$(CDPATH='' cd -- "$2" && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/cod-labels.XXXXXXXX")
work=$(CDPATH='' cd -- "$work" && pwd)
trap 'rm -r -- "$work"' EXIT
trap 'exit 1' HUP INT TERM
"$1" "$root" workloads/booter/labels/__main__.cod > "$work/unit.c"
"${CC:-cc}" -O0 -std=c11 -Wall -Wextra -Werror -D_POSIX_C_SOURCE=200809L \
    -include "$work/unit.c" -include "$root/bundled/os/file/InputPosix.c" \
    "$root/workloads/booter/Sink.c" -o "$work/labels"
shift 2
(cd "$project" && "$work/labels" "$@")
