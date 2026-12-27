#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
app="$PWD/bin/calc-gui"
test -x "$app" || { echo 'Run build.sh first.' >&2; exit 1; }
work=$(mktemp -d "${TMPDIR:-/tmp}/logo.gui.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
cd "$work"
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS
export HOME="$work" XDG_RUNTIME_DIR="$work" GDK_BACKEND=x11 XDG_SESSION_TYPE=x11
timeout 25 xvfb-run -a -s '-screen 0 1280x900x24 -nolisten tcp' bash -seu -- "$app" <<'TEST'
"$1" --verify-canvas &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
id=$(xdotool search --sync --all --onlyvisible --pid "$pid" --name '^Berkeley Logo$' | head -1)
xdotool getwindowgeometry "$id"
xdotool windowfocus "$id"
for _ in {1..100}; do
    [[ -s frames ]] && break
    sleep .05
done
test -s frames
# Ensure the first coordinate sample is inside the graphics pane.
xdotool mousemove --window "$id" 645 275 sleep .1
click() {
    xdotool mousemove --sync --window "$id" "$1" "$2" sleep .2
    xdotool mousedown 1 sleep "${3:-.07}" mouseup 1 sleep .12
}
keys() {
    xdotool key --delay 120 "$@"
}
click 648 278 .55
keys Escape 9 0
click 490 386
click 333 170
click 585 170
click 396 386
keys p slash 2 Return
click 333 170
keys c 9 slash 0 Return Delete 3 Return
keys c 4 6 BackSpace plus 1 Return q
wait "$pid"
trap - EXIT
sed 's/ *$//' frames
TEST
sed 's/ *$//' frames >actual
diff -u - actual <<'EXPECTED'
ac 0 DEG 0 90
5 5 DEG 0 90
ac 0 DEG 0 90
9 9 DEG 0 90
0 90 DEG 0 90
turn 90 DEG 90 0
sin 1 DEG 90 0
ac 0 DEG 0 90
RAD 0 RAD 0 90
pi 3.14159265359 RAD 0 90
div 3.14159265359 RAD 0 90
2 2 RAD 0 90
equals 1.57079632679 RAD 0 90
sin 1 RAD 90 0
ac 0 RAD 0 90
9 9 RAD 0 90
div 9 RAD 0 90
0 0 RAD 0 90
equals 0 RAD 0 90 Division by zero
ce 0 RAD 0 90
3 3 RAD 0 90
equals 3 RAD 0 90
ac 0 RAD 0 90
4 4 RAD 0 90
6 46 RAD 0 90
back 4 RAD 0 90
add 4 RAD 0 90
1 1 RAD 0 90
equals 5 RAD 0 90
EXPECTED
echo 'GUI PASS'
