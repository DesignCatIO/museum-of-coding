#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
work=$(mktemp -d "${TMPDIR:-/tmp}/fortran-test.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
for test in test_engine test_session; do
    gfortran -std=f2018 -Wall -Wextra -Wno-compare-reals -fcheck=all -J"$work" \
        engine.f90 session.f90 "$test.f90" -o "$work/$test"
    "$work/$test"
done
