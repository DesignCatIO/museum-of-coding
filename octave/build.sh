#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
command -v octave >/dev/null || { echo "GNU Octave with Qt is required" >&2; exit 1; }
octave-cli -qfH --path src:tests --eval 'test_scalar; test_console; nargin ("phase_console");' >&2
mkdir -p bin
install -m 644 src/*.m bin/
install -m 755 launch.sh bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
