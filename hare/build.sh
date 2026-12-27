#!/bin/sh
set -eu
cd -- "$(dirname -- "$0")"
for tool in hare harec qbe as ld pkg-config; do
    command -v "$tool" >/dev/null || { echo "Missing build tool: $tool" >&2; exit 1; }
done
pkg-config --print-errors --exact-version=6.2.0 raylib
for face in DejaVuSans-Bold DejaVuSansMono; do
    test -r "/usr/share/fonts/TTF/$face.ttf" || { echo "Install ttf-dejavu for $face" >&2; exit 1; }
done
mkdir -p bin
export HARECACHE="$PWD/.cache/build"
hare build -j 1 -lraylib -o bin/calc-gui .
test -x bin/calc-gui
printf '%s\n' "$PWD/bin/calc-gui"
