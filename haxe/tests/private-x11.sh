#!/usr/bin/env bash
# Start a dedicated, authenticated server and never fall back to an existing session.
set -eu
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS SESSION_MANAGER
export SDL_VIDEODRIVER=x11 SDL_AUDIODRIVER=dummy GDK_BACKEND=x11 XDG_SESSION_TYPE=x11
export ALSOFT_DRIVERS=null LIBGL_ALWAYS_SOFTWARE=1
private=$(mktemp -d /tmp/haxe-x11.XXXXXXXX)
export HOME=$private XDG_RUNTIME_DIR=$private XAUTHORITY=$private/auth
export XDG_CONFIG_HOME=$private/config XDG_CACHE_HOME=$private/cache XDG_DATA_HOME=$private/data
cleanup() {
    if [[ -n ${server:-} ]]; then
        kill "$server" 2>/dev/null || true
        wait "$server" || true
    fi
    rm -rf -- "$private"
}
trap cleanup EXIT
touch "$XAUTHORITY"
cookie=$(mcookie)
xauth add :0 . "$cookie"
Xvfb -displayfd 3 -nolisten tcp -auth "$XAUTHORITY" -screen 0 1400x1100x24 3>"$private/number" 2>"$private/server.log" &
server=$!
for ((attempt=0; attempt<100; ++attempt)); do
    kill -0 "$server" || { tail "$private/server.log" >&2; exit 1; }
    [[ -s $private/number ]] && break
    sleep .05
done
read -r number < "$private/number"
[[ $number =~ ^[0-9]+$ ]]
export DISPLAY=:$number
xauth add "$DISPLAY" . "$cookie"
xdpyinfo >/dev/null
kill -0 "$server"
dbus-run-session -- "$@"
