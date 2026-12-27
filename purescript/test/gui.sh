#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/.."
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS XAUTHORITY
export GDK_BACKEND=x11 GSK_RENDERER=cairo GTK_A11Y=none GDK_DEBUG=no-portals
export GSETTINGS_BACKEND=memory
tmp=$(mktemp -d /tmp/purescript-arc-display.XXXXXXXX)
trap 'rm -rf "$tmp"' EXIT
export XDG_RUNTIME_DIR="$tmp" XDG_CONFIG_HOME="$tmp/config"
export XDG_CACHE_HOME="$tmp/cache" XDG_DATA_HOME="$tmp/data"
xvfb-run -a -n "$((1000 + RANDOM % 2000))" -e /dev/stderr \
  -s "-screen 0 1200x1000x24 -nolisten tcp" \
  dbus-run-session -- timeout 30s bash -ec '
    [[ $DISPLAY == :* && -n $DBUS_SESSION_BUS_ADDRESS ]]
    xdpyinfo -display "$DISPLAY" >/dev/null
    export ARC_TEST_DISPLAY="$DISPLAY"
    ./bin/calc-gui &
    pid=$!
    id=$(xdotool search --all --sync --onlyvisible --pid "$pid" --name "^Arc$")
    xdotool windowfocus --sync "$id" key --delay 40 6 slash 0 Return BackSpace 2 Return ctrl+q
    wait "$pid"
    echo "Packaged launcher closed cleanly"
    gjs -m test/widgets.mjs
  '
