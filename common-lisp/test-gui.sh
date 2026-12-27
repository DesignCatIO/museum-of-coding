#!/usr/bin/env bash
# Run from any directory. The private Xvfb picks an unused display via -displayfd.
set -euo pipefail
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS
sandbox=$(mktemp -d /tmp/common-lisp-test.XXXXXXXX)
export HOME=$sandbox XDG_RUNTIME_DIR=$sandbox GDK_BACKEND=x11 XAUTHORITY=$sandbox/auth
touch "$XAUTHORITY"
cookie=$(mcookie)
xauth add :0 . "$cookie"
Xvfb -displayfd 3 -auth "$XAUTHORITY" -screen 0 1152x864x24 -nolisten tcp \
    3>"$sandbox/display" >"$sandbox/x.log" 2>&1 &
xpid=$!
cleanup() {
    kill "$xpid" 2>/dev/null || true
    wait "$xpid" || true
    rm -rf -- "$sandbox"
}
trap cleanup EXIT
for i in {1..100}; do
    kill -0 "$xpid" || { tail "$sandbox/x.log"; exit 1; }
    [[ -s "$sandbox/display" ]] && break
    sleep .05
done
read -r number < "$sandbox/display"
[[ $number =~ ^[0-9]+$ ]]
export DISPLAY=:$number
xauth add "$DISPLAY" . "$cookie"
xdpyinfo > "$sandbox/properties"
grep -q "1152x864 pixels" "$sandbox/properties"
kill -0 "$xpid"
dbus-run-session -- bash "$(dirname "$0")/exercise.sh" "$(dirname "$0")/bin/calc-gui"
