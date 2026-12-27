#!/usr/bin/env bash
# Exercise only our own Xvfb. Never inherit a desktop display.
set -euo pipefail
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET
export XDG_SESSION_TYPE=x11
runtime=$(mktemp -d /tmp/museum-assembly.XXXXXXXX)
export XDG_RUNTIME_DIR="$runtime" XAUTHORITY="$runtime/auth"
cleanup() {
    if [[ ${app:-} ]]; then kill "$app" 2>/dev/null || true; fi
    if [[ ${server:-} ]]; then
        kill "$server" 2>/dev/null || true
        wait "$server" || true
    fi
    rm -f -- "$runtime/auth" "$runtime/number" "$runtime/log"
    rmdir "$runtime"
}
trap cleanup EXIT
touch "$XAUTHORITY"
cookie=$(mcookie)
xauth add :0 . "$cookie"
Xvfb -displayfd 3 -screen 0 960x900x24 -nolisten tcp -auth "$XAUTHORITY" \
    3>"$runtime/number" 2>"$runtime/log" &
server=$!
for ((i=0;i<100;i++)); do
    if [[ -s "$runtime/number" ]]; then break; fi
    sleep .05
done
number=$(cat "$runtime/number")
if [[ ! $number =~ ^[0-9]+$ ]] || ! kill -0 "$server"; then
    head "$runtime/log"
    exit 1
fi
export DISPLAY=":$number"
xauth add "$DISPLAY" . "$cookie"
xdpyinfo -display "$DISPLAY" >/dev/null
launch() {
    "$(dirname -- "$0")/bin/calc-gui" &
    app=$!
    id=$(timeout 8 xdotool search --sync --onlyvisible --name '^Register 04' | head -1)
    xdotool windowfocus --sync "$id"
}
send() { xdotool key --window "$id" --delay 18 "$@"; }
click() { xdotool mousemove --window "$id" "$1" "$2" click 1; }
expect() {
    for ((i=0;i<50;i++)); do
        actual=$(xdotool getwindowname "$id")
        if [[ "$actual" == "Register 04  |  $1  |  X = $2  |  $3" ]]; then return; fi
        sleep .04
    done
    echo "Expected $* but saw $actual" >&2
    exit 1
}
launch
expect DEG 0 Ready
send 8 Return 2 slash
expect DEG 4 Ready
send 2 w minus
expect DEG -2 Ready
send plus
expect DEG -2 'Need two operands'
send 0 slash
expect DEG 0 'Division by zero'
send BackSpace 2 slash
expect DEG -1 Ready
send Escape 3 0
click 60 328
expect DEG 0.5 Ready
click 504 39
expect RAD 0.5 Ready
send p o
expect RAD -1 Ready
xdotool windowunmap --sync "$id" windowmap --sync "$id" windowfocus --sync "$id"
xdotool windowsize "$id" 596 768 windowsize "$id" 568 742
expect RAD -1 Ready
send k
expect RAD 0.5 Ready
send Escape 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6
expect RAD 123456789012345 'Entry limit reached'
click 449 568
expect RAD 12345678901234 Entry
click 470 645
expect RAD 12345678901234 Ready
xdotool keydown --window "$id" ctrl+q
wait "$app"
app=
launch
expect DEG 0 Ready
xdotool windowclose "$id"
wait "$app"
app=
echo 'X11 interaction tests passed'
