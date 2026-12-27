#!/usr/bin/env bash
set -euo pipefail
here=$(cd -- "$(dirname -- "$0")" && pwd)
launcher="${1:-$here/../bin/calc-gui}"
[[ -x "$launcher" ]] || { echo "Run build.sh first" >&2; exit 1; }
profile=$(mktemp -d /tmp/gdscript-x11.XXXXXXXX)
trap 'rm -rf -- "$profile"' EXIT
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS SESSION_MANAGER
export HOME="$profile" XDG_RUNTIME_DIR="$profile" XDG_DATA_HOME="$profile/data"
export XDG_CACHE_HOME="$profile/cache" XDG_CONFIG_HOME="$profile/config"
export XDG_SESSION_TYPE=x11 LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2

timeout 100 dbus-run-session -- xvfb-run -a -s '-screen 0 1280x1024x24 -nolisten tcp' \
    bash -eu -o pipefail -c '
    [[ "$DISPLAY" == :* && -n "$DBUS_SESSION_BUS_ADDRESS" && -f "$XAUTHORITY" ]]
    xdpyinfo -display "$DISPLAY" >/dev/null

    "$1" --display-driver x11 >"$HOME/launch.log" 2>&1 &
    pid=$!
    trap "kill $pid 2>/dev/null || true" EXIT
    echo "Waiting for window $pid"
    window=$(timeout 35 xdotool search --sync --onlyvisible --all --pid "$pid" --name "Pulse 42")
    echo "Matched window $window"
    sleep 4
    xdotool windowfocus --sync "$window" key --window "$window" ctrl+q
    echo "Requested close"
    timeout 12 tail --pid="$pid" -f /dev/null
    wait "$pid"
    trap - EXIT
    cat "$HOME/launch.log"
    if grep -q "ERROR:" "$HOME/launch.log"; then exit 1; fi
    echo "Packaged window opened and closed normally"

    "$1" --display-driver x11 --script "$2/gui.gd" 2>&1 | tee "$HOME/gui.log"
    if grep -q "ERROR:" "$HOME/gui.log"; then exit 1; fi
    grep -q "checks, 0 failures" "$HOME/gui.log"
' bash "$launcher" "$here"
