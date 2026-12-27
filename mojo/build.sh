#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
export MODULAR_CACHE_DIR="$PWD/.cache/modular" MODULAR_TELEMETRY_ENABLED=0
export UV_CACHE_DIR="${UV_CACHE_DIR:-$PWD/.cache/uv}"
export UV_PROJECT_ENVIRONMENT="$PWD/.venv"
pkg-config --print-errors --atleast-version=6.2 raylib
uv sync --locked >&2
mkdir -p bin
.venv/bin/mojo build -j 2 -O 3 -Xlinker -lraylib main.mojo -o bin/calc-gui >&2
test -x bin/calc-gui
printf '%s\n' "$PWD/bin/calc-gui"
