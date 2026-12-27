#!/bin/bash
# Test a freshly built launcher without using an existing desktop or bus.
set -euo pipefail
cd "$(dirname "$0")"
test -x bin/calc-gui || { echo 'Run build.sh first' >&2; exit 1; }
work=$(mktemp -d "${TMPDIR:-/tmp}/fortran-x11.XXXXXXXX")
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS XAUTHORITY
export HOME=$work XDG_RUNTIME_DIR=$work XDG_CONFIG_HOME=$work/config XDG_CACHE_HOME=$work/cache
export GDK_BACKEND=x11 GDK_SCALE=1 GDK_DPI_SCALE=1 GTK_THEME=Adwaita
export GTK_A11Y=none GSK_RENDERER=cairo GSETTINGS_BACKEND=memory
Xvfb -displayfd 3 -screen 0 1440x1000x24 -nolisten tcp 3>"$work/display" 2>"$work/log" &
server=$!
cleanup() {
    kill "$server" 2>/dev/null || true
    wait "$server" || true
    rm -rf -- "$work"
}
trap cleanup EXIT
for _ in {1..100}; do
    if [ -s "$work/display" ]; then break; fi
    sleep .05
done
if ! kill -0 "$server" || ! grep -Eq '^[0-9]+$' "$work/display"; then
    cat "$work/log" >&2
    exit 1
fi
export DISPLAY
DISPLAY=:$(cat "$work/display")

timeout 30 dbus-run-session -- bash -eu -o pipefail <<'TEST'
./bin/calc-gui &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
id=$(timeout 8 xdotool search --sync --onlyvisible --all --pid "$pid" --name '^F / 64')
xdotool windowfocus --sync "$id"
sleep .3
press() { xdotool key --window "$id" --delay 45 "$@"; }
enter() { xdotool type --window "$id" --delay 18 -- "$1"; press Return; }
hit() { xdotool mousemove --window "$id" "$1" "$2" click 1; }
expect() {
    for _ in {1..20}; do
        title=$(xdotool getwindowname "$id")
        if [[ "$title" == "F / 64  |  $1  |  $2" ]]; then return; fi
        sleep .05
    done
    echo "Expected $1 $2, got $title" >&2
    exit 1
}

expect DEG +0
enter '1.25D+03/5'
expect DEG +250
enter '5D-3*200'
expect DEG +1
enter '/0'
expect DEG 'Division by zero'
press BackSpace 2 Return
expect DEG +0.5
hit 170 250 # RAD
expect RAD +0.5
enter 'cos(pi)'
expect RAD -1
hit 595 250 # SCI
expect RAD -1.000000000D+000
enter '1D-210'
expect RAD +1.000000000D-210
hit 110 250 # DEG
hit 528 250 # AUTO
expect DEG +1.000000000D-210
# Enter sin(30) entirely with the pointer.
hit 56 307
hit 516 482
hit 397 539
hit 133 537
hit 592 521
expect DEG +0.5
press Escape
enter 'sqrt(-1)'
expect DEG 'Square root needs a nonnegative value'
press Home Right Right Right Right Right Delete Return
expect DEG +1
press 8 plus
xdotool keydown --window "$id" ctrl+q
wait "$pid"
trap - EXIT
echo 'GTK tests passed'
TEST
