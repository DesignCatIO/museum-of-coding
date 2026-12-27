#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
for tool in node npm git gjs pkg-config; do
  command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
pkg-config --atleast-version=4.12 gtk4 || { echo "GTK 4.12 or newer required" >&2; exit 1; }
export PATH="$PWD/node_modules/.bin:$PATH" XDG_CACHE_HOME="$PWD/.cache"
export GHCRTS=-N2 GOMAXPROCS=2
if [[ ! -x node_modules/.bin/purs || ! -x node_modules/.bin/spago ||
      ! -x node_modules/.bin/esbuild || package-lock.json -nt node_modules/.package-lock.json ]]; then
  npm ci --no-audit --no-fund >&2
fi
spago build --pure --strict >&2
mkdir -p bin
printf '%s\n' 'import { main } from "./output/Main/index.js"; main();' |
  esbuild --platform=neutral --bundle --format=esm '--external:gi://*' \
    --loader:.ui=text --loader:.css=text --banner:js='#!/usr/bin/gjs -m' \
    --outfile=bin/calc-gui >&2
chmod +x bin/calc-gui
printf '%s\n' "$PWD/bin/calc-gui"
