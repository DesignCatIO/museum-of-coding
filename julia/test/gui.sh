#!/bin/sh
# Exercise GTK allocations and signals on a fresh X server with a private profile.
set -eu
cd "$(dirname -- "$0")/.."
export JULIA_DEPOT_PATH="$PWD/.depot:"
export OPENBLAS_NUM_THREADS=1
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS GTK_IM_MODULE
work=$(mktemp -d)
export XDG_RUNTIME_DIR="$work" XDG_CACHE_HOME="$work/cache"
export XDG_CONFIG_HOME="$work/config" XDG_DATA_HOME="$work/data"
export GDK_BACKEND=x11 GSK_RENDERER=cairo GDK_DISABLE=gl,vulkan GTK_A11Y=none

Xvfb -displayfd 1 -screen 0 1234x937x24 -nolisten tcp > "$work/display" 2>"$work/log" &
server=$!
cleanup() {
    kill "$server" 2>/dev/null || true
    wait "$server" 2>/dev/null || true
    rm -rf "$work"
}
trap cleanup EXIT
for _ in $(seq 1 100); do
    [ ! -s "$work/display" ] || break
    kill -0 "$server" 2>/dev/null || { tail "$work/log" >&2; exit 1; }
    sleep 0.05
done
number=$(cat "$work/display")
case "$number" in
    ''|*[!0-9]*) echo 'Xvfb did not return a display number' >&2; exit 1 ;;
esac
export DISPLAY=":$number"
xdpyinfo -display "$DISPLAY" | grep '1234x937 pixels'
kill -0 "$server"
timeout 60 julia --startup-file=no --threads=1 --project=. test/gui.jl
