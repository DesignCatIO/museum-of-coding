#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
for tool in gbc3 gba3 gbr3; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
# Keep the archive free of IDE state, tests and any previous build.
mkdir -p bin
work=$(mktemp -d "$PWD/bin/.build.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
mkdir -p "$work/Meridian/.src"
cp .project "$work/Meridian/"
cp .src/{Engine.module,FMain.class,FMain.form} "$work/Meridian/.src/"
gbc3 -j 1 -a -p -w -q "$work/Meridian"
gba3 -o "$work/calc-gui" "$work/Meridian"
chmod +x "$work/calc-gui"
mv -f "$work/calc-gui" bin/calc-gui
printf '%s\n' "$PWD/bin/calc-gui"
