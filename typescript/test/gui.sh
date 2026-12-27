#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/.."
profile=$(mktemp -d /tmp/typescript-gui.XXXXXXXX)
trap 'rm -rf -- "$profile"' EXIT
unset WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS
export XDG_RUNTIME_DIR="$profile/runtime" XDG_CONFIG_HOME="$profile/config" XDG_CACHE_HOME="$profile/cache" XDG_SESSION_TYPE=x11
mkdir -m 700 "$XDG_RUNTIME_DIR"
xvfb-run -a -s '-screen 0 1280x900x24 -nolisten tcp' bash -eu <<'TEST'
./bin/calc-gui --ozone-platform=x11 --user-data-dir="$XDG_CONFIG_HOME/precision" &
app=$!
trap 'kill "$app" 2>/dev/null || true' EXIT
window=$(timeout 15 xdotool search --sync --onlyvisible --pid "$app" --name '^Precision' | head -1)
test -n "$window"
xdotool windowfocus --sync "$window"
xdotool getwindowgeometry "$window"
expect() {
  for i in {1..30}; do
    title=$(xdotool getwindowname "$window")
    if [[ "$title" == "Precision · $1 · $2" ]]; then
      printf 'OK %s\n' "$title"
      return
    fi
    sleep .1
  done
  printf 'Expected %s and %s, got %s\n' "$1" "$2" "$title" >&2
  exit 1
}
type_text() { xdotool type --window "$window" --delay 45 "$1"; }
press() { xdotool key --window "$window" --delay 80 "$@"; }
click() { xdotool mousemove --window "$window" "$1" "$2" click 1; }
expect DEG 0
click 294 330
click 535 551
click 297 474
click 607 501
expect DEG 8
press Escape
type_text '2+3*4'
press Return
expect DEG 14
press Escape
type_text '12@3'
press Return
expect DEG Error
click 563 186
type_text '+'
press Return
expect DEG 15
press Escape
type_text '1/3'
press Return
expect DEG 0.3333333333333
click 849 451
click 829 504
type_text '*3'
press Return
expect DEG 1
click 849 147
expect RAD 1
press Escape
type_text 'cos(pi)'
press Return
expect RAD -1
xdotool windowsize --sync "$window" 810 550
press Escape
type_text '5!'
press Return
expect RAD 120
xdotool keydown --window "$window" ctrl+w
wait "$app"
trap - EXIT
TEST
