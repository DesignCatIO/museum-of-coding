#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/.."
test -x bin/calc-gui || { echo "Run build.sh first" >&2; exit 1; }

work=$(mktemp -d "${TMPDIR:-/tmp}/gambas-gui.XXXXXXXX")
cleanup() {
    if [[ -n ${server:-} ]]; then
        kill "$server" 2>/dev/null || true
        wait "$server" 2>/dev/null || true
    fi
    rm -rf -- "$work"
}
trap cleanup EXIT
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS XAUTHORITY
export HOME="$work" XDG_RUNTIME_DIR="$work" QT_QPA_PLATFORM=xcb QT_SCALE_FACTOR=1
export QT_STYLE_OVERRIDE=Fusion GDK_BACKEND=x11

# A fresh server chooses the number and signals readiness through a private file.
Xvfb -displayfd 3 -screen 0 1280x1024x24 -nolisten tcp 3>"$work/display" 2>"$work/server.log" &
server=$!
for ((i=0; i<100; i++)); do
    if [[ -s "$work/display" ]] || ! kill -0 "$server" 2>/dev/null; then break; fi
    sleep .05
done
if ! read -r number < "$work/display" || ! [[ $number =~ ^[0-9]+$ ]]; then
    tail "$work/server.log" >&2
    exit 1
fi
export DISPLAY=":$number"
kill -0 "$server"
[[ $(xdotool getdisplaygeometry) == "1280 1024" ]]

# No activation of unrelated desktop services on the private bus.
cat > "$work/bus.conf" <<'BUS'
<busconfig>
  <type>session</type>
  <listen>unix:tmpdir=/tmp</listen>
  <auth>EXTERNAL</auth>
  <policy context="default">
    <allow send_destination="*"/>
    <allow receive_sender="*"/>
    <allow own="*"/>
  </policy>
</busconfig>
BUS
timeout 20 dbus-run-session --config-file="$work/bus.conf" -- ./bin/calc-gui &
app=$!
window=$(timeout 8 xdotool search --sync --onlyvisible --limit 1 --name '^Meridian  ·')
xdotool windowfocus --sync "$window"
geometry=$(xdotool getwindowgeometry --shell "$window")
width=$(sed -n 's/^WIDTH=//p' <<<"$geometry")
height=$(sed -n 's/^HEIGHT=//p' <<<"$geometry")
echo "Meridian form ${width}x${height}"
(( width >= 780 && width * 71 == height * 130 ))

# Use the form's scaled coordinates and only the ID of this session's form.
move() { xdotool mousemove --window "$window" "$((width*$1/130))" "$((height*$2/71))"; }
click() { move "$1" "$2"; xdotool click 1; }
keys() { xdotool key --window "$window" "$@"; }
expect() {
    local title
    for ((i=0; i<20; i++)); do
        title=$(xdotool getwindowname "$window")
        if [[ $title == "Meridian  ·  $1  ·  $2" ]]; then echo "$title"; return; fi
        sleep .05
    done
    echo "Expected $1 $2, got $title" >&2
    exit 1
}

expect DEG 0
keys 1 shift+Tab shift+Tab space
expect DEG 10
keys Escape
click 60 39  # 8
click 80 53  # +
click 70 39  # 9
expect DEG 9
click 60 32  # CE
click 60 53  # 2
click 80 60  # =
expect DEG 10
keys Escape
move 94 18
xdotool click --repeat 2 --delay 65 1
expect DEG 10
click 37 46  # square
expect DEG 100
keys 2 plus 3 asterisk 4 Return
expect DEG 20
click 32 32  # RAD
click 7 60   # π
click 17 39  # cos
expect RAD -1
click 21 32  # DEG
keys 3 0
click 7 39   # sin
expect DEG 0.5
keys 8 slash 0 Return
expect DEG "0  ·  Cannot divide by zero"
keys Delete 2 Return
expect DEG 4
keys 1 2 BackSpace 5 F9
expect DEG -15
click 119 5  # Close
wait "$app"
echo "Gambas GUI checks passed"
