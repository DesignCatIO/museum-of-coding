#!/usr/bin/env bash
set -euo pipefail
unset WAYLAND_DISPLAY WAYLAND_SOCKET DISPLAY DBUS_SESSION_BUS_ADDRESS
export XDG_SESSION_TYPE=x11 GLFW_PLATFORM=x11 LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2
runtime=$(mktemp -d /tmp/mojo-x11.XXXXXXXX)
export XDG_RUNTIME_DIR=$runtime HOME=$runtime XAUTHORITY=$runtime/authority
cleanup() {
    if [[ -n ${server:-} ]]; then
        kill "$server" 2>/dev/null || true
        wait "$server" || true
    fi
    rm -rf -- "$runtime"
}
trap cleanup EXIT
touch "$XAUTHORITY"
cookie=$(mcookie)
xauth add :0 . "$cookie"
Xvfb -displayfd 3 -screen 0 1024x768x24 -nolisten tcp -auth "$XAUTHORITY" 3>"$runtime/id" &
server=$!
for ((i=0; i<100; ++i)); do
    [[ ! -s "$runtime/id" ]] || break
    sleep .05
done
read -r number < "$runtime/id"
[[ $number =~ ^[0-9]+$ ]]
export DISPLAY=:$number
xauth add "$DISPLAY" . "$cookie"
kill -0 "$server"
xdpyinfo -display "$DISPLAY" >/dev/null
dbus-run-session -- "$@"
