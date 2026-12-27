#!/usr/bin/env bash
set -euo pipefail
# Start and verify a private server before running any SDL or X11 client.
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS
export SDL_VIDEODRIVER=x11 SDL_VIDEO_DRIVER=x11 XDG_SESSION_TYPE=x11
runtime=$(mktemp -d /tmp/pony-relay.XXXXXXXX)
export XDG_RUNTIME_DIR="$runtime" XAUTHORITY="$runtime/authority"
cleanup() {
    if [[ -n ${app:-} ]]; then kill "$app" 2>/dev/null || true; fi
    if [[ -n ${server:-} ]]; then kill "$server" 2>/dev/null || true; fi
    rm -rf -- "$runtime"
}
trap cleanup EXIT
touch "$XAUTHORITY"
cookie=$(mcookie)
xauth add :0 . "$cookie"
Xvfb -displayfd 3 -auth "$XAUTHORITY" -nolisten tcp -screen 0 1024x768x24 3>"$runtime/number" 2>"$runtime/server.log" &
server=$!
for _ in {1..100}; do
    [[ ! -s "$runtime/number" ]] || break
    sleep .05
done
number=$(cat "$runtime/number")
[[ $number =~ ^[0-9]+$ ]] || { cat "$runtime/server.log" >&2; exit 1; }
kill -0 "$server"
export DISPLAY=":$number"
xauth add "$DISPLAY" . "$cookie"
xdpyinfo >/dev/null
kill -0 "$server"

"${1:-$(dirname -- "$0")/../bin/calc-gui}" &
app=$!
window=$(timeout 6 xdotool search --sync --onlyvisible --all --pid "$app" --name '^Relay')
xdotool windowfocus --sync "$window"
keys() { xdotool key --window "$window" --delay 10 "$@"; }
click() { xdotool mousemove --window "$window" "$1" "$2" click 1; }
expect() {
    local actual=''
    for _ in {1..40}; do
        actual=$(xdotool getwindowname "$window")
        [[ $actual != "Relay  /  $1  /  $2" ]] || return 0
        sleep .025
    done
    echo "Expected $1 $2, found $actual" >&2
    exit 1
}
expect DEG 0
xdotool key --window "$window" --delay 1 1 2 plus 3 equal
expect DEG 15
xdotool key --window "$window" --delay 1 asterisk 2 Return Escape
sleep .3
expect DEG 0
keys 9 slash 0 Return
expect DEG 'Cannot divide by zero'
keys Delete 3 Return
expect DEG 3
click 819 35
expect RAD 3
click 370 556
click 459 232
expect RAD -1
keys Escape d 3 9 BackSpace 0
click 370 232
expect DEG 0.5
keys Escape 1 7 0
click 459 490
expect DEG '7.25741561531e+306'
keys Escape 3 0 s plus 2 x 8 Return
expect DEG 20
keys Escape 2
click 459 426
keys 3 Return
expect DEG 8
keys F9
click 459 490
expect DEG "Use a whole number ≥ 0"
keys Escape 9 0 t
expect DEG "Tangent undefined"
keys Escape 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6 F9
expect DEG "-1234567890123456"
keys Escape 1 0 plus 2 0 plus 3 0 plus 4 0 plus 5 0 plus 6 0 Return
expect DEG 210
keys ctrl+q
timeout 5 tail --pid="$app" -f /dev/null
wait "$app"
app=
echo 'Relay GUI checks passed'
