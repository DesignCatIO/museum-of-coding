#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
for tool in nim nimble gcc git pkg-config; do
  command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
pkg-config --print-errors --exists gtk4
mkdir -p .build/home bin
HOME="$PWD/.build/home" nimble --nimbleDir:"$PWD/.build/deps" --useSystemNim \
  --accept build --parallelBuild:2 --hints:off -d:release >&2
test -x bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
