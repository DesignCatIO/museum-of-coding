#!/usr/bin/env bash
set -euo pipefail
here=$(cd -- "$(dirname -- "$0")" && pwd)
exec "$here/private-x11.sh" timeout 40 bash "$here/window.sh" "${1:-$here/../bin/calc-gui}"
