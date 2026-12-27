#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
for tool in ponyc pkg-config; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
pkg-config --print-errors --exists 'sdl2 >= 2.0.0' 'SDL2_ttf >= 2.0.18'
for font in DejaVuSansMono{,-Bold} DejaVuSans{,-Bold}; do
    [[ -r "/usr/share/fonts/TTF/$font.ttf" ]] || {
        echo "Missing $font.ttf. Install ttf-dejavu." >&2
        exit 1
    }
done
mkdir -p bin
ponyc -V0 -o bin -b calc-gui app >&2
test -x bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
