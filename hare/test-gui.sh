#!/usr/bin/env bash
set -euo pipefail
program="$(cd -- "$(dirname -- "$0")" && pwd)/bin/calc-gui"
[[ -x $program ]] || { echo "Run build.sh first" >&2; exit 1; }

# Only the X server that returned the display number may be used here.
unset WAYLAND_DISPLAY WAYLAND_SOCKET DISPLAY XAUTHORITY
scratch=$(mktemp -d /tmp/hare-xvfb.XXXXXXXX)
export XDG_RUNTIME_DIR="$scratch" XDG_CACHE_HOME="$scratch/cache"
export XDG_SESSION_TYPE=x11 LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=1
cleanup() {
    if [[ -n ${app:-} ]]; then kill "$app" 2>/dev/null || true; fi
    if [[ -n ${server:-} ]]; then
        kill "$server" 2>/dev/null || true
        wait "$server" 2>/dev/null || true
    fi
    rm -rf -- "$scratch"
}
trap cleanup EXIT
export XAUTHORITY="$scratch/auth"
touch "$XAUTHORITY"
cookie=$(mcookie)
xauth add :0 . "$cookie"
Xvfb -displayfd 3 -nolisten tcp -auth "$XAUTHORITY" -screen 0 1280x1024x24 3>"$scratch/display" 2>"$scratch/xvfb.log" &
server=$!
for ((i=0; i<100; i++)); do
    kill -0 "$server" || { cat "$scratch/xvfb.log" >&2; exit 1; }
    [[ -s $scratch/display ]] && break
    sleep 0.05
done
read -r number <"$scratch/display"
[[ $number =~ ^[0-9]+$ ]]
export DISPLAY=":$number"
xauth add "$DISPLAY" . "$cookie"
kill -0 "$server"
[[ $(xdotool getdisplaygeometry) == '1280 1024' ]]
"$program" &
app=$!
win=$(timeout 10 xdotool search --sync --onlyvisible --name '^Hare 24')
[[ $win =~ ^[0-9]+$ ]]
xdotool windowfocus --sync "$win"
sleep 0.5
keys() { xdotool key --window "$win" --delay 80 "$@"; }
click() { xdotool mousemove --window "$win" "$1" "$2" mousedown 1 sleep 0.1 mouseup 1 sleep 0.05; }
expect() {
    local title
    for ((i=0; i<50; i++)); do
        title=$(xdotool getwindowname "$win")
        if [[ $title == "Hare 24  |  $1"* ]]; then
            printf 'OK %s\n' "$title"
            return
        fi
        sleep 0.05
    done
    echo "Expected $1, got $title" >&2
    exit 1
}
xdotool keydown --window "$win" 7
sleep 1.1
expect '7 DEG'
xdotool keyup --window "$win" 7
keys m Escape 4 n x
expect '7 DEG  |  M -4'
keys x
expect '-4 DEG  |  M 7'
keys Escape 2 plus 3 asterisk 4 Return
expect '20 DEG'
keys Escape 3 0
click 65 215 # sin
expect '0.5 DEG'
keys d p c
expect '-1 RAD'
keys d Escape 8
xdotool windowsize --sync "$win" 380 536
sleep 0.25
click 366 354 # divide near right edge
keys 0 Return
expect '0 DEG  |  M 7  Cannot divide by zero'
keys Delete 2 Return
expect '4 DEG'
click 366 498 # add near right edge
keys 3 Return
expect '7 DEG'
xdotool windowsize --sync "$win" 640 800
sleep 0.25
click 23 529 # power near left edge
keys 2 Return
expect '49 DEG'
keys Escape 1 Right space
expect '12 DEG'
xdotool keydown --window "$win" q
wait "$app"
app=
