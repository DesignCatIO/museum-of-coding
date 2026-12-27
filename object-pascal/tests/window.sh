#!/usr/bin/env bash
set -euo pipefail
exe=$(dirname -- "$0")/../bin/calc-gui
[[ -x $exe ]] || { echo "Run build.sh first" >&2; exit 1; }

unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS
runtime=$(mktemp -d /tmp/object-pascal-test.XXXXXXXX)
export HOME=$runtime XDG_RUNTIME_DIR=$runtime XAUTHORITY=$runtime/auth
export XDG_CONFIG_HOME=$runtime/config XDG_CACHE_HOME=$runtime/cache
export XDG_SESSION_TYPE=x11 QT_QPA_PLATFORM=xcb QT_FONT_DPI=96 QT_SCALE_FACTOR=1
app=
server=
cleanup() {
  if [[ -n ${app:-} ]]; then kill "$app" 2>/dev/null || true; fi
  if [[ -n ${server:-} ]]; then kill "$server" 2>/dev/null || true; fi
  wait || true
  rm -rf -- "$runtime"
}
trap cleanup EXIT

# Seed the private server's authorization file before it selects a display.
touch "$XAUTHORITY"
cookie=$(mcookie)
xauth add :65534 . "$cookie"
Xvfb -nolisten tcp -screen 0 1024x768x24 -dpi 96 -auth "$XAUTHORITY" \
  -displayfd 3 3>"$runtime/display" 2>"$runtime/xlog" &
server=$!
for _ in {1..150}; do
  [[ ! -s $runtime/display ]] || break
  sleep .05
done
display=$(cat "$runtime/display")
if ! [[ $display =~ ^[0-9]+$ && -S /tmp/.X11-unix/X$display ]] || ! kill -0 "$server"; then
  cat "$runtime/xlog" >&2
  exit 1
fi
export DISPLAY=:$display
xauth add "$DISPLAY" . "$cookie"
"$exe" &
app=$!
window=$(timeout 10 xdotool search --sync --onlyvisible --pid "$app" --name '^Meridian ')
[[ $window =~ ^[0-9]+$ ]]
xdotool windowfocus --sync "$window"
click() { xdotool mousemove --window "$window" "$1" "$2" click 1; }
keys() { xdotool key --window "$window" --delay 35 "$@"; }
expect() {
  local title
  for _ in {1..40}; do
    title=$(xdotool getwindowname "$window")
    if [[ $title == "Meridian   /   $1   /   $2" ]]; then
      echo "$title"
      return
    fi
    sleep .05
  done
  echo "Expected $1 $2, got $title" >&2
  exit 1
}

expect DEG 0
click 166 185 # RAD
expect RAD 0
click 305 300 # 7
click 467 190 # M+
click 467 190
click 390 245 # CE
expect RAD 0
click 387 188 # MR
expect RAD 14
click 551 243 # divide
click 386 402 # 2
click 542 455 # equals
expect RAD 7

keys F2 Escape k 7 m m Delete r
expect DEG 14
keys slash 2 Return
expect DEG 7
keys Right Escape 2 plus 3 asterisk 4 Return
expect RAD 20
keys Escape 2 asciicircum 3 Return
expect RAD 8
keys Escape 8 slash 0 Return
expect RAD Error
keys Delete 2 Return
expect RAD 4
keys F2 Escape 3 0
click 50 246 # sine
expect DEG 0.5
keys Escape 0 period 5 F9
expect DEG -0.5
xdotool windowsize --sync "$window" 560 458
keys Escape 5 5 BackSpace
expect DEG 5
xdotool keydown --window "$window" ctrl+q
timeout 5 tail --pid="$app" -f /dev/null
wait "$app"
app=
echo "Window checks passed"
