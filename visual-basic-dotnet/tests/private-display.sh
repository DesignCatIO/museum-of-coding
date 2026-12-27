#!/usr/bin/env bash
# Give GTK a fresh, authenticated X server, session bus and settings.
set -euo pipefail
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS SESSION_MANAGER
unset XDG_CONFIG_HOME XDG_DATA_HOME XDG_CACHE_HOME
sandbox=$(mktemp -d /tmp/visual-basic-dotnet.XXXXXXXX)
export HOME="$sandbox" XDG_RUNTIME_DIR="$sandbox" XAUTHORITY="$sandbox/auth"
export GDK_BACKEND=x11 NO_AT_BRIDGE=1 GSETTINGS_BACKEND=memory
export FORMCALC_PRIVATE_DISPLAY=1
cleanup() {
    if [[ -n ${server:-} ]]; then
        kill "$server" 2>/dev/null || true
        wait "$server" || true
    fi
    rm -rf -- "$sandbox"
}
trap cleanup EXIT
touch "$XAUTHORITY"
cookie=$(mcookie)
xauth add :0 . "$cookie"
Xvfb -displayfd 1 -auth "$XAUTHORITY" -nolisten tcp -screen 0 1280x960x24 >"$sandbox/display" 2>"$sandbox/server.log" &
server=$!
for attempt in {1..100}; do
    kill -0 "$server" || { tail -6 "$sandbox/server.log" >&2; exit 1; }
    if [[ -s "$sandbox/display" ]] && read -r number <"$sandbox/display" && [[ $number =~ ^[0-9]+$ ]]; then
        export DISPLAY=":$number"
        xauth add "$DISPLAY" . "$cookie"
        xdpyinfo >/dev/null
        kill -0 "$server"
        dbus-run-session -- "$@"
        exit
    fi
    sleep 0.05
done
echo 'Private Xvfb did not become ready' >&2
exit 1
