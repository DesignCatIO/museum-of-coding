#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"

for tool in crystal shards git pkg-config g-ir-inspect; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
pkg-config --print-errors --exists 'gtk4 >= 4.12' gobject-introspection-1.0
g-ir-inspect Gtk --version=4.0 --print-shlibs >/dev/null

export SHARDS_CACHE_PATH="$PWD/.cache/shards"
export CRYSTAL_CACHE_DIR="$PWD/.cache/crystal"
export CRYSTAL_WORKERS=2
shards check >/dev/null 2>&1 || shards install --frozen --jobs=2 >&2
bin/gi-crystal >&2
crystal build src/main.cr --threads 2 -o bin/calc-gui
test -x bin/calc-gui
printf '%s\n' "$PWD/bin/calc-gui"
