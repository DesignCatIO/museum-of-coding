#!/bin/sh
set -eu
cd "$(dirname "$0")"
for tool in ocamlopt dune ocamlfind install; do
    command -v "$tool" >/dev/null || { echo "Missing tool: $tool" >&2; exit 1; }
done
ocamlfind query lablgtk3 >/dev/null
dune build --root . -j 2 app/main.exe
install -Dm755 _build/default/app/main.exe bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
