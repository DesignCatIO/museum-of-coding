#!/bin/sh
set -eu
cd "$(dirname "$0")"
for tool in zig pkg-config; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
pkg-config --print-errors --exists sdl3
export ZIG_GLOBAL_CACHE_DIR="$PWD/.zig-global-cache"
zig build -j2 --prefix "$PWD" >&2
test -x bin/calc-gui
printf '%s\n' "$PWD/bin/calc-gui"
