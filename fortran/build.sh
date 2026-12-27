#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
for tool in gfortran pkg-config; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
pkg-config --print-errors --exists 'gtk4 >= 4.0'
libs=$(pkg-config --libs gtk4)
read -r -a flags <<< "$libs"
mkdir -p bin
gfortran -std=f2018 -O2 -Wall -Wno-unused-dummy-argument -Jbin engine.f90 session.f90 gtk.f90 panel.f90 \
    "${flags[@]}" -o bin/calc-gui
cp panel.ui panel.css bin/
printf '%s/bin/calc-gui\n' "$PWD"
