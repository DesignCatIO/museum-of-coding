#!/bin/bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS
runtime=$(mktemp -d /tmp/gleam-arcdesk.XXXXXXXX)
trap 'rm -rf "$runtime"' EXIT
export WINIT_UNIX_BACKEND=x11 XDG_SESSION_TYPE=x11 XDG_RUNTIME_DIR=$runtime
export XDG_CACHE_HOME=$runtime XDG_CONFIG_HOME=$runtime XDG_DATA_HOME=$runtime HOME=$runtime
export WGPU_BACKEND=gl LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2
# A private bus with no desktop service activation directories.
cat > "$runtime/bus.conf" <<XML
<busconfig><type>session</type><listen>unix:tmpdir=$runtime</listen>
<policy context="default"><allow send_destination="*"/><allow own="*"/><allow receive_sender="*"/></policy></busconfig>
XML
timeout 45 xvfb-run -a -s '-screen 0 1280x1024x24 -nolisten tcp' \
    dbus-run-session --config-file="$runtime/bus.conf" -- bash -euo pipefail <<'TEST'
xdpyinfo >/dev/null
[[ $DBUS_SESSION_BUS_ADDRESS == *"$XDG_RUNTIME_DIR"* ]]
cp ./bin/calc-gui "$XDG_RUNTIME_DIR/calc-gui"
if "$XDG_RUNTIME_DIR/calc-gui" 2>"$XDG_RUNTIME_DIR/error"; then exit 1; fi
grep -F "Missing executable $XDG_RUNTIME_DIR/plushie-renderer" "$XDG_RUNTIME_DIR/error"
start_calculator() {
    ./bin/calc-gui &
    owner=$!
    window=$(timeout 10 xdotool search --sync --onlyvisible --name '^Arcdesk')
    [[ $window =~ ^[0-9]+$ ]]
    renderer=$(xdotool getwindowpid "$window")
    [[ $(readlink "/proc/$renderer/exe") == "$PWD/bin/plushie-renderer" ]]
    xdotool windowfocus --sync "$window"
    sleep 0.6
}
click_key() {
    xdotool mousemove --window "$window" "$1" "$2" click 1
}
send_keys() {
    [[ $(xdotool getwindowfocus) == "$window" ]]
    xdotool key --delay 30 "$@"
}
expect_value() {
    local actual
    for _ in {1..40}; do
        actual=$(xdotool getwindowname "$window")
        if [[ $actual == "Arcdesk   ·   $1   ·   $2" ]]; then
            echo "$actual"
            return
        fi
        sleep .05
    done
    echo "Expected $1 $2, got $actual" >&2
    exit 1
}
start_calculator
xdotool getwindowgeometry "$window" | grep -F '512x720'
xprop -id "$window" WM_NORMAL_HINTS | grep -F 'minimum size: 480 by 700'
send_keys 2 plus 2 Return
expect_value DEG 4
send_keys a n s asciicircum 3 Return
expect_value DEG 64
send_keys Escape
expect_value DEG 0
click_key 125 44  # RAD
click_key 55 235  # sin(
send_keys 3 0 parenright
expect_value RAD -0.988031624093
click_key 54 44   # DEG
expect_value DEG 0.5
send_keys Escape 7 slash 0 Return
expect_value DEG —
send_keys BackSpace 2
expect_value DEG 3.5
send_keys Escape 1 slash 0 BackSpace 4
sleep .3
expect_value DEG 0.25
send_keys Escape
for xy in '150 495' '348 545' '150 495' '445 545'; do
    read -r x y <<<"$xy"
    click_key "$x" "$y"
done
expect_value DEG 4
xdotool windowsize --sync "$window" 480 700
sleep .2
click_key 192 625  # second result
expect_value DEG 64
send_keys ctrl+q
wait "$owner"
sleep .3
if kill -0 "$renderer" 2>/dev/null; then echo "Renderer survived quit" >&2; exit 1; fi
start_calculator
kill -TERM "$renderer"
if wait "$owner"; then echo "Renderer failure went unreported" >&2; exit 1; fi
sleep .3
if xdotool search --onlyvisible --name '^Arcdesk'; then exit 1; fi
echo 'Arcdesk passed private X11 checks'
TEST
