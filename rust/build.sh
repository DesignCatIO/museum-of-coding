#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"

cargo +stable build --locked --jobs 2 --target-dir target
mkdir -p bin
install -m 755 target/debug/calc-gui bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
