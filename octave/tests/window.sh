#!/usr/bin/env bash
# Run the packaged application only on our private, dynamically allocated X server.
set -euo pipefail
cd -- "$(dirname -- "$0")/.."
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS
profile=$(mktemp -d /tmp/octave-phase.XXXXXXXX)
export HOME="$profile" XDG_RUNTIME_DIR="$profile" QT_QPA_PLATFORM=xcb QT_SCALE_FACTOR=1
export XAUTHORITY="$profile/authority"
export XDG_CONFIG_HOME="$profile/config" XDG_CACHE_HOME="$profile/cache"
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1
cleanup() {
  if [[ -n ${app:-} ]]; then kill "$app" 2>/dev/null || true; fi
  if [[ -n ${server:-} ]]; then kill "$server" 2>/dev/null || true; fi
  rm -rf -- "$profile"
}
trap cleanup EXIT
cookie=$(mcookie)
touch "$XAUTHORITY"
xauth add :0 . "$cookie"
Xvfb -displayfd 3 -auth "$XAUTHORITY" -nolisten tcp -screen 0 1024x768x24 \
  3>"$profile/number" 2>"$profile/xvfb.log" &
server=$!
for _ in {1..100}; do
  [[ -s "$profile/number" ]] && break
  sleep .1
done
read -r number <"$profile/number" || { cat "$profile/xvfb.log" >&2; exit 1; }
[[ "$number" =~ ^[0-9]+$ ]]
kill -0 "$server"
export DISPLAY=":$number"
xauth add "$DISPLAY" . "$cookie"
octave --no-gui -qfH --path bin:tests --eval 'test_figure'
./bin/calc-gui &
app=$!
window=$(timeout 30 xdotool search --sync --onlyvisible --name '^Phase ')
[[ "$window" =~ ^[0-9]+$ ]]
xdotool windowfocus --sync "$window"

expect() {
  for _ in {1..60}; do
    title=$(xdotool getwindowname "$window")
    [[ "$title" == "Phase  |  $1  |  $2" ]] && return 0
    sleep .1
  done
  echo "Expected $1 $2 and got $title" >&2
  exit 1
}
type_text() {
  [[ $(xdotool getwindowfocus) == "$window" ]]
  xdotool type --delay 80 "$1"
}
press() {
  [[ $(xdotool getwindowfocus) == "$window" ]]
  xdotool key --delay 100 "$@"
}
tap() {
  xdotool mousemove --window "$window" "$1" "$2" click 1
  sleep .18
}
expect DEG 0
sleep .5
type_text 'cos(60)'
press Return
expect DEG 0.5
type_text '*8'
press Return
expect DEG 4
type_text '34'
press Return
expect DEG 34
tap 588 36
expect RAD 34
# Click cos, pi, divide, 3, close paren and equals.
tap 129 396
tap 279 396
tap 511 396
tap 511 549
tap 129 600
tap 586 564
expect RAD 0.5
press Escape
type_text '1/0'
press Return
expect RAD 'Division by zero'
press BackSpace 4 Return
expect RAD 0.25
press Escape
type_text '987'
press Escape 2 Return
expect RAD 2
press ctrl+q
timeout 10 tail --pid="$app" -f /dev/null
wait "$app"
app=
echo "Window interaction tests passed"
