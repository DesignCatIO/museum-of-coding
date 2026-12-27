#!/bin/sh
set -eu
cd -- "$(dirname -- "$0")"
# Keep native and raylib-linked test runtime objects separate.
HARECACHE="$PWD/.cache/calc-tests" hare test -j 1 calc
HARECACHE="$PWD/.cache/ui-tests" hare test -j 1 -lraylib .
