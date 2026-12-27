#!/usr/bin/env bash
set -euo pipefail
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS SESSION_MANAGER
export QT_QPA_PLATFORM=xcb XDG_SESSION_TYPE=x11 QT_ACCESSIBILITY=0
export XDG_RUNTIME_DIR
XDG_RUNTIME_DIR=$(mktemp -d /tmp/coffeescript.XXXXXXXX)
export XAUTHORITY="$XDG_RUNTIME_DIR/auth" XDG_CONFIG_HOME="$XDG_RUNTIME_DIR/config" XDG_CACHE_HOME="$XDG_RUNTIME_DIR/cache"
cleanup() {
    if [[ -n ${server:-} ]]; then
        kill "$server" 2>/dev/null || :
        wait "$server" 2>/dev/null || :
    fi
    rm -rf -- "$XDG_RUNTIME_DIR"
}
trap cleanup EXIT
touch "$XAUTHORITY"
cookie=$(mcookie)
xauth add :0 . "$cookie"
Xvfb -displayfd 3 -nolisten tcp -auth "$XAUTHORITY" -screen 0 1280x960x24 3>"$XDG_RUNTIME_DIR/display" 2>"$XDG_RUNTIME_DIR/display.log" &
server=$!
for _ in {1..100}; do
    kill -0 "$server" || { tail "$XDG_RUNTIME_DIR/display.log" >&2; exit 1; }
    if [[ -s "$XDG_RUNTIME_DIR/display" ]] && read -r number <"$XDG_RUNTIME_DIR/display"; then break; fi
    sleep .05
done
[[ ${number:-} =~ ^[0-9]+$ ]] || { echo "No private Xvfb display" >&2; exit 1; }
export DISPLAY=":$number"
xauth add "$DISPLAY" . "$cookie"
xdpyinfo >/dev/null
kill -0 "$server"
cat >"$XDG_RUNTIME_DIR/bus.conf" <<EOF
<busconfig>
  <type>session</type>
  <listen>unix:tmpdir=$XDG_RUNTIME_DIR</listen>
  <policy context="default">
    <allow own="*"/><allow send_destination="*"/><allow receive_sender="*"/>
  </policy>
</busconfig>
EOF
dbus-run-session --config-file="$XDG_RUNTIME_DIR/bus.conf" -- "$@"
