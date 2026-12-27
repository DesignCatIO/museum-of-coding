#!/usr/bin/env bash
# Run exactly one command with a fresh, authenticated X server and session bus.
set -euo pipefail
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS
sandbox=$(mktemp -d /tmp/lua-moondrop.XXXXXXXX)
server=
# Invoked by the exit trap.
# shellcheck disable=SC2329
cleanup_lua_test() {
    if [[ -n $server ]]; then
        kill "$server" 2>/dev/null || true
        wait "$server" || true
    fi
    rm -r -- "$sandbox"
}
trap cleanup_lua_test EXIT
export HOME=$sandbox XDG_RUNTIME_DIR=$sandbox XAUTHORITY=$sandbox/auth
export XDG_DATA_HOME=$sandbox/data XDG_CACHE_HOME=$sandbox/cache XDG_CONFIG_HOME=$sandbox/config
export SDL_VIDEODRIVER=x11 SDL_IM_MODULE=none LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=1
# No service directories, so SDL's bus queries cannot activate desktop helpers.
cat >"$sandbox/bus.conf" <<'EOF'
<busconfig>
    <type>session</type>
    <listen>unix:runtime=yes</listen>
    <policy context="default">
        <allow user="*"/>
        <allow send_destination="*"/>
        <allow receive_sender="*"/>
        <allow own="*"/>
    </policy>
</busconfig>
EOF
number=$((1000 + RANDOM))
export DISPLAY=:$number
touch "$XAUTHORITY"
cookie=$(mcookie)
xauth add "$DISPLAY" . "$cookie"
Xvfb "$DISPLAY" -auth "$XAUTHORITY" -screen 0 1280x1024x24 -nolisten tcp &
server=$!
for _ in {1..100}; do
    kill -0 "$server" || break
    if [[ -f /tmp/.X$number-lock ]] && [[ $(tr -d " " <"/tmp/.X$number-lock") == "$server" ]] &&
        xdpyinfo >/dev/null 2>&1; then
        dbus-run-session --config-file="$sandbox/bus.conf" -- timeout 30 "$@"
        exit 0
    fi
    sleep 0.05
done
echo "Private Xvfb unavailable, launch skipped" >&2
exit 1
