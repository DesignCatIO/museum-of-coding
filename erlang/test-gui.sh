#!/bin/bash
# Keep all input on our own server, addressed to the launcher's X window.
set -euo pipefail
cd "$(dirname "$0")"
./build.sh >/dev/null
work=$(mktemp -d "${TMPDIR:-/tmp}/erlang-register-x.XXXXXXXX")
cleanup() {
    if [[ -n ${app:-} ]]; then kill "$app" 2>/dev/null || true; fi
    if [[ -n ${server:-} ]]; then kill "$server" 2>/dev/null || true; fi
    wait || true
    rm -rf "$work"
}
trap cleanup EXIT
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS XAUTHORITY
export HOME="$work" XDG_RUNTIME_DIR="$work" GDK_BACKEND=x11 NO_AT_BRIDGE=1 GSETTINGS_BACKEND=memory
Xvfb -displayfd 3 -screen 0 1280x1024x24 -nolisten tcp 3>"$work/display" 2>"$work/log" &
server=$!
for _ in {1..100}; do
    [[ -s $work/display ]] && break
    sleep 0.05
done
if [[ ! -s $work/display ]] || ! kill -0 "$server"; then
    cat "$work/log" >&2
    exit 1
fi
read -r number < "$work/display"
[[ $number =~ ^[0-9]+$ ]]
export DISPLAY=":$number"
./bin/calc-gui &
app=$!
window=$(timeout 10 xdotool search --sync --onlyvisible --all --pid "$app" --name '^BEAM 32')
[[ $(xdotool getwindowpid "$window") == "$app" ]]
xdotool windowfocus --sync "$window"

expect() {
    local title
    for _ in {1..50}; do
        title=$(xdotool getwindowname "$window")
        [[ $title == "BEAM 32  |  $1  ·  $2" ]] && return
        sleep 0.05
    done
    echo "Expected $1 in $2, got $title" >&2
    exit 1
}
press() { xdotool key --window "$window" --delay 40 "$@"; }
click() { xdotool mousemove --window "$window" "$1" "$2" click 1; }

expect 0 DEG
press 2 plus 3 asterisk 4 Return
expect 20 DEG
press 2 asciicircum 3 Return
expect 8 DEG
press 7 asterisk 8 Return
expect 56 DEG
click 404 273  # MS
press slash 0 Return
expect "Division by zero" DEG
press Delete
expect 0 DEG
click 320 273  # MR
expect 56 DEG
press Return
expect 1 DEG
click 142 272  # RAD
expect 1 RAD
press Escape p
click 145 344  # cos
expect -1 RAD
press d 3 0
click 61 344   # sin
expect 0.5 DEG
press 5 BackSpace 2
expect 2 DEG
press plus
xdotool keydown --window "$window" Control_L q
timeout 5 tail --pid="$app" -f /dev/null
wait "$app"
app=
echo "Private wx test passed."
