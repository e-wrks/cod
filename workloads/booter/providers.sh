#!/bin/sh
# From the repository root, rebuild all seven providers with the selected pair.
set -eu
case $# in
    1|2) seed=$1 ;;
    *) echo "usage: $0 SEED [COMPARED-UNIT-PREFIX]" >&2; exit 2 ;;
esac
units=${2-}
version=23.1.7
export LLVM_CONFIG=${LLVM_CONFIG:-llvm-config}
llvm=$("$LLVM_CONFIG" --version)
tools=$("$LLVM_CONFIG" --bindir)
clang=$("$tools/clang" -dumpversion)
if [ "$llvm" != "$version" ] || [ "$clang" != "$version" ]; then
    echo "expected LLVM and Clang $version, found LLVM $llvm and Clang $clang" >&2
    exit 1
fi
echo "LLVM $llvm and Clang $clang in $tools"
# A host linked by CC can lack the loader path supplied by conda-forge Clang.
lib=$("$LLVM_CONFIG" --libdir)
export LD_LIBRARY_PATH="$lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

for provider in projection jit word line decimal header payload; do
    echo "checking $provider"
    set -- "workloads/booter/$provider/check.py" "$seed"
    if [ "$provider" = jit ]; then
        set -- workloads/booter/jit/run.py "$seed" --check
    fi
    if [ -n "$units" ]; then
        set -- "$@" --unit "$units-$provider.c"
    fi
    python3 -B "$@"
done
