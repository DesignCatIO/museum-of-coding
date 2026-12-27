#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET
private=$(mktemp -d /tmp/tangent.XXXXXXXX)
trap 'rm -rf "$private"' EXIT
export XDG_RUNTIME_DIR="$private" HOME="$private" XDG_SESSION_TYPE=x11
xvfb-run --auto-display -s "-screen 0 1024x768x24 -nolisten tcp" sh -eu -c '
    case "$DISPLAY" in :[0-9]*) ;; *) exit 1 ;; esac
    ./bin/calc-gui &
    app=$!
    trap "kill $app 2>/dev/null || :" EXIT
    timeout 20 tclsh8.6 tests/gui.tcl "$app"
    wait "$app"
    trap - EXIT
'
