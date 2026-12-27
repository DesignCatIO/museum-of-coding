#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

for tool in flutter cmake ninja clang++ pkg-config; do
  command -v "$tool" >/dev/null || { echo "Missing tool: $tool" >&2; exit 1; }
done
pkg-config --print-errors --exists gtk+-3.0
if [[ "$(flutter --version --machine)" != *'"flutterVersion"'* ]]; then
  echo 'Flutter did not start. Put a writable Flutter SDK on PATH.' >&2
  exit 1
fi

get_flags=(--enforce-lockfile)
if [[ "${FOLD_OFFLINE:-0}" == 1 ]]; then
  get_flags+=(--offline)
fi
flutter pub get "${get_flags[@]}" >&2
flutter build linux --release --no-pub >&2

bundle=build/linux/x64/release/bundle
if [[ ! -x "$bundle/calc-gui" || ! -d "$bundle/data" || ! -d "$bundle/lib" ]]; then
  echo 'Missing Flutter Linux release bundle' >&2
  exit 1
fi
mkdir -p bin
cp -a "$bundle/." bin/
printf '%s/bin/calc-gui\n' "$PWD"
