#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
work=$(mktemp -d "${TMPDIR:-/tmp}/logo.tests.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
cat engine.lg tests.lg > "$work/check.lg"
cd "$work"
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS
export HOME="$work" XDG_RUNTIME_DIR="$work" GDK_BACKEND=x11 XDG_SESSION_TYPE=x11
timeout 15 xvfb-run -a ucblogo check.lg
cat report
grep -qx PASS report
