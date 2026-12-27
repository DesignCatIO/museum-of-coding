#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
mkdir -p bin
# Vala marks the StyleContext class deprecated. GTK still provides its static CSS loader.
# The generated C passes mutable string arrays to the read-only GTK accelerator API.
valac --enable-deprecated --pkg gtk4 --pkg gio-2.0 -X -lm \
    -X -DVALA_STRICT_C -X -Wno-incompatible-pointer-types -X -Wno-discarded-qualifiers \
    -d bin -o calc-gui engine.vala window.vala app.vala
test -x bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
