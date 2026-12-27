#!/usr/bin/env bash
# This script is only run by test-gui.sh after X11 isolation and bus setup.
set -euo pipefail
[[ $HOME = /tmp/common-lisp-test.* && $DISPLAY = ":$(cat "$HOME/display")" ]]
[[ -n $DBUS_SESSION_BUS_ADDRESS && -z ${WAYLAND_DISPLAY-} && -z ${WAYLAND_SOCKET-} ]]
log=$HOME/views
LAMBDA_STACK_TEST=1 "$1" >"$log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true; tail -40 "$log"' ERR

expect() {
    for i in {1..250}; do
        [[ $(tail -n 1 "$log") = "VIEW 840 640 $1" ]] && return 0
        kill -0 "$pid" || break
        sleep .05
    done
    echo "Expected view $1" >&2
    return 1
}

keys() {
    [[ $(xdotool getwindowfocus) = "$wid" ]]
    xdotool key --delay 55 "$@"
}
click() {
    xdotool mousemove --window "$wid" "$1" "$2" click 1
}

expect 'DEG "" NIL NIL'
wid=$(xdotool search --onlyvisible --name '^Lambda Stack$')
[[ $wid =~ ^[0-9]+$ ]]
xprop -id "$wid" WM_NORMAL_HINTS > "$HOME/hints"
grep -q 'minimum size: 840 by 670' "$HOME/hints"
xdotool windowfocus --sync "$wid"
keys 2 Return 3 asciicircum
expect 'DEG "" ("8") NIL'
click 392 320  # Most recent output presentation
expect 'DEG "" ("8" "8") NIL'
keys plus
expect 'DEG "" ("16") NIL'
click 795 320  # Stack presentation
expect 'DEG "" ("16" "16") NIL'
keys Escape 3 9 BackSpace 0
expect 'DEG "30" NIL NIL'
click 466 548
expect 'DEG "" ("0.5") NIL'
click 787 60
expect 'RAD "" ("0.5") NIL'
keys Escape 7 Return 0 slash
expect 'RAD "0" ("7") Cannot divide by zero'
keys BackSpace 2 slash
expect 'RAD "" ("3.5") NIL'
click 80 15   # Angle menu
sleep .2
click 97 48   # Degrees
expect 'DEG "" ("3.5") NIL'
keys Escape Num_Lock KP_2 KP_Enter KP_3 KP_Add
expect 'DEG "" ("5") NIL'
keys Escape 1 7 0 exclam
expect 'DEG "" ("7.25741561531e+306") NIL'
keys ctrl+q
for i in {1..100}; do
    kill -0 "$pid" 2>/dev/null || break
    sleep .05
done
if kill -0 "$pid" 2>/dev/null; then echo 'Quit timed out' >&2; false; fi
wait "$pid"
echo 'McCLIM geometry, focus, keycaps, keyboard, presentations, menu, recovery and close passed.'
