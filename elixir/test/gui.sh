#!/bin/bash
# Exercise the packaged launcher at wxGTK's default X11 scale.
set -euo pipefail
cd "$(dirname "$0")/.."
test -x bin/calc-gui || { echo "Run ./build.sh first" >&2; exit 1; }

unset DISPLAY XAUTHORITY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS
export GDK_BACKEND=x11 GDK_SCALE=1 GDK_DPI_SCALE=1 NO_AT_BRIDGE=1
profile=$(mktemp -d /tmp/ledger-elixir-XXXXXXXX)
export HOME=$profile XDG_RUNTIME_DIR=$profile XDG_CONFIG_HOME=$profile/config XDG_CACHE_HOME=$profile/cache
app=
server=
cleanup() {
  if [[ -n ${app:-} ]]; then
    cat "$profile/app.log" >&2
    kill "$app" 2>/dev/null || true
    wait "$app" || true
  fi
  if [[ -n ${server:-} ]]; then
    kill "$server" 2>/dev/null || true
    wait "$server" || true
  fi
  rm -rf -- "$profile"
}
trap cleanup EXIT
Xvfb -displayfd 3 -screen 0 1280x900x24 -nolisten tcp 3>"$profile/display" 2>"$profile/xserver.log" &
server=$!
for _ in {1..100}; do
  kill -0 "$server" || { cat "$profile/xserver.log" >&2; exit 1; }
  [[ -s $profile/display ]] && break
  sleep .05
done
number=$(cat "$profile/display")
[[ $number =~ ^[0-9]+$ ]]
export DISPLAY=:$number
xdpyinfo | grep '^name of display'
kill -0 "$server"

./bin/calc-gui >"$profile/app.log" 2>&1 &
app=$!
id=$(timeout 10 xdotool search --sync --onlyvisible --all --pid "$app" --name '^Ledger')
[[ $id =~ ^[0-9]+$ ]]
xdotool windowfocus --sync "$id"
key() { xdotool key --window "$id" --delay 15 "$@"; }
click() { xdotool mousemove --window "$id" "$1" "$2" click 1; }
expect() {
  for _ in {1..60}; do
    title=$(xdotool getwindowname "$id")
    if [[ $title == *"$1"* ]]; then echo "$title"; return; fi
    sleep .05
  done
  echo "Expected $1 in $title" >&2
  exit 1
}

expect 'DEG · Enter an expression'
xdotool key --window "$id" --delay 1 2 plus 2 Return a n s asterisk 3 Return
expect 'Receipt #02 12'
xdotool type --window "$id" 'sqrt(-1)'
key Return
expect 'Square root requires'
click 190 186  # recall the first receipt
expect 'Receipt #01 4'
click 563 405  # multiply
click 384 456  # 2
click 689 509  # equals
expect 'Receipt #03 8'
key Escape
click 601 197  # square root
xdotool type --window "$id" -- '-9)'
key Return
expect 'Square root requires'
key Left Left BackSpace Return
expect 'Receipt #04 3'
click 672 34   # radians
expect 'RAD · Receipt #04 3'
xdotool type --window "$id" 'cos(pi)'
key Return
expect 'Receipt #05 -1'
xdotool keydown --window "$id" ctrl+q
for _ in {1..100}; do
  if ! kill -0 "$app" 2>/dev/null; then
    wait "$app"
    app=
    echo 'Ledger exited cleanly.'
    exit 0
  fi
  sleep .05
done
echo 'Ledger failed to exit.' >&2
exit 1
