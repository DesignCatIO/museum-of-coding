#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
mkdir -p bin
valac --pkg gio-2.0 -X -lm -X -Wno-discarded-qualifiers -d bin -o tests engine.vala tests.vala
./bin/tests
