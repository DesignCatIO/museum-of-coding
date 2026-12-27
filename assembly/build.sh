#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
for tool in nasm gcc; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
mkdir -p bin
for unit in engine tests window; do
    nasm -f elf64 -Werror -o "bin/$unit.o" "$unit.asm"
done
gcc -no-pie -Wl,-z,noexecstack -o bin/calc-gui bin/{window,engine,tests}.o -lX11 -lXft -lm
printf '%s/bin/calc-gui\n' "$PWD"
