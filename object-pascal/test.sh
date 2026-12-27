#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
mkdir -p build/tests
fpc -B -Cr -Co -Fu. -FUbuild/tests -FEbuild/tests tests/driver.pas
build/tests/driver
