#!/bin/sh
set -eu
cd "$(dirname "$0")"
for tool in tclsh8.6 wish8.6 install; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
tclsh8.6 tests/engine.test >&2
install -d bin
install -m 644 engine.tcl bin/engine.tcl
install -m 755 tangent.tcl bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
