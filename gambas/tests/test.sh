#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
work=$(mktemp -d "${TMPDIR:-/tmp}/gambas-tests.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/.src"
cp ../.src/Engine.module Checks.module "$work/.src/"
printf '%s\n' '# Gambas Project File 3.0' 'Startup=Checks' 'Version=1.0.0' > "$work/.project"
gbc3 -a -p -w -j 1 "$work"
gbx3 "$work"
