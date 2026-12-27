#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
for tool in ldc2 dub pkg-config; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
pkg-config --print-errors --atleast-version=3.24 gtk+-3.0
mkdir -p .dub/home
HOME="$PWD/.dub/home" dub build --compiler=ldc2 --cache=local >&2
[[ -x bin/calc-gui ]] || { echo "Missing executable bin/calc-gui" >&2; exit 1; }
printf '%s/bin/calc-gui\n' "$PWD"
