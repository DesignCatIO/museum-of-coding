#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/.."
export MODULAR_CACHE_DIR="$PWD/.cache/modular" MODULAR_TELEMETRY_ENABLED=0
./build.sh
for component in engine bench panel; do
    .venv/bin/mojo -j 2 -I . "tests/${component}_test.mojo"
done
.venv/bin/mojo build -j 2 -Xlinker -lX11 -o bin/gui-test tests/gui_test.mojo
tests/private-x11.sh timeout 35 bash -euo pipefail <<'SESSION'
./bin/calc-gui >"$XDG_RUNTIME_DIR/log" 2>&1 &
app=$!
trap 'kill "$app" 2>/dev/null || true; tail "$XDG_RUNTIME_DIR/log"' EXIT
window=$(timeout 10 xdotool search --onlyvisible --sync --all --pid "$app" --name '^Mantissa')
[[ $window =~ ^[0-9]+$ ]]
sleep .5
./bin/gui-test "$window"
wait "$app"
SESSION
