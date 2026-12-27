#!/usr/bin/env bash
# Run exactly one test command against an authenticated, disposable X server.
set -euo pipefail
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS XAUTHORITY
export GDK_DEBUG=no-portals GDK_DISABLE=gl,vulkan GDK_BACKEND=x11 GSK_RENDERER=cairo GTK_A11Y=none GSETTINGS_BACKEND=memory
runtime=$(mktemp -d /tmp/ruby-receipt.XXXXXXXX)
export XDG_RUNTIME_DIR="$runtime" XDG_CONFIG_HOME="$runtime/config"
export XDG_CACHE_HOME="$runtime/cache" XDG_DATA_HOME="$runtime/data"
export XAUTHORITY="$runtime/Xauthority"
cleanup() {
    if [[ -n ${pid:-} ]]; then
        kill "$pid" 2>/dev/null || true
        wait "$pid" || true
    fi
    rm -rf -- "$runtime"
}
trap cleanup EXIT
touch "$XAUTHORITY"
cookie=$(mcookie)
# Xvfb reads the cookie before it assigns a display number.
xauth add :0 . "$cookie"
Xvfb -displayfd 3 -auth "$XAUTHORITY" -nolisten tcp -screen 0 1280x960x24 3>"$runtime/display" 2>"$runtime/server.log" &
pid=$!
for _ in {1..100}; do
    if grep -qE '^[0-9]+$' "$runtime/display"; then break; fi
    sleep 0.05
done
read -r number < "$runtime/display" || { tail "$runtime/server.log" >&2; exit 1; }
[[ $number =~ ^[0-9]+$ ]]
kill -0 "$pid"
export DISPLAY=":$number"
xauth add "$DISPLAY" . "$cookie"
xdpyinfo >/dev/null
export RUBY_RECEIPT_XVFB_PID="$pid"
dbus-run-session -- "$@"
