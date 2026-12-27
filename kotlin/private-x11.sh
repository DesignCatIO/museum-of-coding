#!/usr/bin/env bash
# Create a private, authenticated X11 session for desktop tests.
set -euo pipefail
unset WAYLAND_DISPLAY WAYLAND_SOCKET DISPLAY XAUTHORITY DBUS_SESSION_BUS_ADDRESS
export XDG_SESSION_TYPE=x11 GDK_BACKEND=x11
export XDG_RUNTIME_DIR
XDG_RUNTIME_DIR=$(mktemp -d /tmp/kotlin-arc-XXXXXX)
export XDG_CONFIG_HOME="$XDG_RUNTIME_DIR/config" XDG_CACHE_HOME="$XDG_RUNTIME_DIR/cache"
export XDG_DATA_HOME="$XDG_RUNTIME_DIR/data"
export XAUTHORITY="$XDG_RUNTIME_DIR/xauth"
export JAVA_TOOL_OPTIONS="-Duser.home=$XDG_RUNTIME_DIR -Dawt.toolkit.name=XToolkit -Dskiko.renderApi=SOFTWARE -XX:ActiveProcessorCount=2"
touch "$XAUTHORITY"
# The server reads the cookie before it assigns its display number.
cookie=$(mcookie)
xauth add :0 MIT-MAGIC-COOKIE-1 "$cookie"
Xvfb -displayfd 3 -auth "$XAUTHORITY" -nolisten tcp -screen 0 1360x900x24 3>"$XDG_RUNTIME_DIR/display" 2>"$XDG_RUNTIME_DIR/server.log" &
server=$!
trap 'kill "$server" 2>/dev/null || true; wait "$server" || true; rm -rf "$XDG_RUNTIME_DIR"' EXIT
for attempt in {1..80}; do
    if ! kill -0 "$server"; then tail "$XDG_RUNTIME_DIR/server.log"; exit 1; fi
    [[ -s $XDG_RUNTIME_DIR/display ]] && break
    sleep 0.05
done
read -r number < "$XDG_RUNTIME_DIR/display"
[[ $number =~ ^[0-9]+$ ]]
export DISPLAY=":$number"
xauth add "$DISPLAY" MIT-MAGIC-COOKIE-1 "$cookie"
kill -0 "$server"
xdpyinfo >/dev/null
# Keep D-Bus clients local and avoid activating desktop portal services.
cat > "$XDG_RUNTIME_DIR/bus.conf" <<'BUS'
<busconfig>
  <type>session</type>
  <listen>unix:tmpdir=/tmp</listen>
  <policy context="default">
    <allow send_destination="*"/>
    <allow receive_sender="*"/>
    <allow own="*"/>
  </policy>
</busconfig>
BUS
dbus-run-session --config-file="$XDG_RUNTIME_DIR/bus.conf" -- "$@"
