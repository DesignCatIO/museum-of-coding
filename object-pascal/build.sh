#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
for tool in fpc lazbuild; do
  command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
mkdir -p bin build/lazarus
# Arch supplies precompiled LCL units for Qt 6. Keep IDE state local.
lazbuild --lazarusdir="${LAZARUSDIR:-/usr/lib/lazarus}" --pcp="$PWD/build/lazarus" --max-process-count=2 --no-write-project \
  --skip-dependencies --build-all --ws=qt6 meridian.lpi >&2
test -x bin/calc-gui
printf '%s\n' "$PWD/bin/calc-gui"
