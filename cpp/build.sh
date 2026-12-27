#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")" && pwd)
for tool in cmake ninja; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
cmake -S "$root" -B "$root/build" -G Ninja -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=ON >&2
cmake --build "$root/build" --parallel 2 >&2
cmake --install "$root/build" --prefix "$root" >&2
test -x "$root/bin/calc-gui"
printf '%s\n' "$root/bin/calc-gui"
