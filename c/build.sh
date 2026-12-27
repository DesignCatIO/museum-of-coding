#!/bin/sh
set -eu
cd -- "$(dirname -- "$0")"
for tool in gcc pkg-config; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
pkg-config --print-errors --exists 'gtk4 >= 4.24'
flags=$(pkg-config --cflags gtk4)
libs=$(pkg-config --libs gtk4)
mkdir -p bin
gcc -std=c17 -O2 -Wall -Wextra -Wpedantic $flags gui.c calc.c $libs -lm -o bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
