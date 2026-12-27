#!/bin/sh
set -eu
cd "$(dirname "$0")"
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET XAUTHORITY
XDG_RUNTIME_DIR=$(mktemp -d /tmp/desk-tape.XXXXXXXX)
export XDG_RUNTIME_DIR
trap 'rmdir "$XDG_RUNTIME_DIR"' EXIT
xvfb-run -d -w 1 sh -ec '
    test -n "${DISPLAY#:}"
    test -f "$XAUTHORITY"
    xdpyinfo >/dev/null
    export DESKTAPE_XVFB="$DISPLAY"
    prove -l t/window.t
'
