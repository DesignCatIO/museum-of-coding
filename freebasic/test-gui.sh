#!/usr/bin/env bash
# Verify the actual window title, populated by the same code as the display.
set -euo pipefail
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET XAUTHORITY
export XDG_SESSION_TYPE=x11
dir=$(mktemp -d /tmp/freebasic-gui.XXXXXXXX)
export XDG_RUNTIME_DIR=$dir XAUTHORITY=$dir/auth
pid=""
server=""
# shellcheck disable=SC2329 # Invoked by the EXIT trap.
cleanup() {
    if [[ -n ${pid:-} ]]; then kill "$pid" 2>/dev/null || :; fi
    if [[ -n ${server:-} ]]; then kill "$server" 2>/dev/null || :; fi
    wait || :
    rm -f "$dir/display" "$dir/auth" "$dir/close"
    rmdir "$dir"
}
trap cleanup EXIT
fbc -w all "$(dirname "$0")/test-close.bas" -x "$dir/close"
# Xvfb reads the cookie independently of the final display number.
cookie=$(mcookie)
touch "$XAUTHORITY"
xauth add :0 . "$cookie"
Xvfb -displayfd 3 -screen 0 1440x1040x24 -nolisten tcp -auth "$XAUTHORITY" 3>"$dir/display" &
server=$!
for _ in {1..100}; do
    [[ -s "$dir/display" ]] && break
    sleep .05
done
read -r number < "$dir/display"
[[ "$number" =~ ^[0-9]+$ && $(cat "/proc/$server/comm") == Xvfb ]]
export DISPLAY=:$number
xauth add "$DISPLAY" . "$cookie"
"$(dirname "$0")/bin/calc-gui" &
pid=$!
id=$(timeout 10 xdotool search --sync --onlyvisible --name '^Vector 86  ')
[[ "$id" =~ ^[0-9]+$ ]]
xdotool windowfocus --sync "$id" getwindowgeometry "$id"
zoom=2
if [[ ${VECTOR_SCALE:-} == 3 ]]; then zoom=3; fi
expect() {
    local actual
    for _ in {1..40}; do
        actual=$(xdotool getwindowname "$id")
        if [[ "$actual" == "Vector 86  |  $1" ]]; then
            printf '%s\n' "$actual"
            return
        fi
        sleep .04
    done
    printf 'Expected %s, got %s\n' "$1" "$actual" >&2
    exit 1
}
move() {
    xdotool mousemove --window "$id" "$(($1 * zoom))" "$(($2 * zoom))"
}
tap() {
    move "$1" "$2"
    xdotool click 1
}
keys() {
    xdotool key --window "$id" --delay 45 "$@"
}
expect 'DEG  |  0'
tap 276 278
tap 333 278
tap 276 204
expect 'DEG  |  0.5'
tap 40 130
expect 'DEG  |  0.5  2ND'
tap 40 167
expect 'DEG  |  30'
tap 40 167
expect 'DEG  |  0.5'
keys Escape
move 219 167
xdotool mousedown 1
move 100 38
xdotool mouseup 1
sleep .15
expect 'DEG  |  0'
keys 2 plus 3 asterisk 4 Return
expect 'DEG  |  20'
keys F2
expect 'RAD  |  20'
tap 40 278
tap 97 167
expect 'RAD  |  -1'
keys F2 7 slash 0 Return
expect 'DEG  |  7  /  DIVIDE BY ZERO'
keys 2 Return
expect 'DEG  |  3.5'
keys 6 plus 2 Delete 4 1 BackSpace Return
expect 'DEG  |  10'
keys 2 asciicircum 3 Return F9
expect 'DEG  |  -8'
keys Escape 3 0 F1 F1 Down space
expect 'DEG  |  0.5'
"$dir/close" "$id"
for _ in {1..100}; do
    if ! kill -0 "$pid" 2>/dev/null; then
        wait "$pid"
        unset pid
        echo 'Window closed cleanly'
        exit 0
    fi
    sleep .05
done
echo 'Window did not close' >&2
exit 1
