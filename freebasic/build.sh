#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
for tool in fbc gcc as ld; do
    if ! command -v "$tool" >/dev/null; then
        printf 'Missing required build tool %s\n' "$tool" >&2
        exit 1
    fi
done
mkdir -p bin
fbc -lang fb -w all -O 2 console.bas -x bin/calc-gui >&2
test -x bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
