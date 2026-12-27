#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
for tool in racket xvfb-run xdotool xdpyinfo xauth timeout; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
[[ -x bin/calc-gui ]] || { echo "Run ./build.sh first" >&2; exit 1; }
profile=$(mktemp -d /tmp/racket-museum.XXXXXXXX)
trap 'rm -rf -- "$profile"' EXIT
unset WAYLAND_DISPLAY WAYLAND_SOCKET DISPLAY DBUS_SESSION_BUS_ADDRESS
export HOME="$profile" XDG_RUNTIME_DIR="$profile" GDK_BACKEND=x11 XDG_SESSION_TYPE=x11
export XDG_CONFIG_HOME="$profile/config" XDG_CACHE_HOME="$profile/cache"
timeout 45 xvfb-run -a -n 436 -s "-screen 0 1280x800x24 -nolisten tcp" bash -c '
    set -eu
    [[ $DISPLAY =~ ^:[0-9]+$ && -f $XAUTHORITY ]]
    xdpyinfo -display "$DISPLAY" >/dev/null
    exec racket gui-smoke.rkt
'
