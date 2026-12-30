#!/bin/bash
# Runs the tests of the package. Run from anywhere:
#
#   bash tests/run.sh [compiler]
#
# Without a compiler named it is the one of the Kiln source tree this folder lies in (packages/zstd),
# or else the `kilnc` on PATH. The standard library is the compiler's own.
here=$(cd "$(dirname "$0")/.." && pwd) || exit 1
kilnc=${1:-}
if [ -z "$kilnc" ]; then
    if [ -x "$here/../../bootstrap/kilnc" ]; then kilnc=$here/../../bootstrap/kilnc; else kilnc=$(command -v kilnc); fi
fi
[ -x "$kilnc" ] || { echo "no Kiln compiler: name one, or put kilnc on PATH"; exit 1; }
kilnc=$(realpath "$kilnc")
out=$(mktemp -d) || exit 1
# in a source tree, that tree's library whatever compiler is named
[ -f "$here/../../stdlib/core.k" ] && ln -s "$(realpath "$here/../../stdlib")" "$out/stdlib"
mkdir -p "$out/t/kiln-packages/zstd"
cp "$here"/tests/*.k "$out/t/"
cp "$here"/*.k "$out/t/kiln-packages/zstd/"
(cd "$out" && ulimit -v 8000000 2>/dev/null; cd "$out" && timeout 100 "$kilnc" test t)
code=$?
rm -rf "$out"
exit $code
