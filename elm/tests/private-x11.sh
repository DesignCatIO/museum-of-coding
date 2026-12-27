#!/usr/bin/env bash
set -euo pipefail
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS AT_SPI_BUS_ADDRESS
unset XDG_CONFIG_HOME XDG_DATA_HOME XDG_CACHE_HOME
export GDK_BACKEND=x11 XDG_SESSION_TYPE=x11
home=$(mktemp -d /tmp/elm-step.XXXXXXXX)
export HOME="$home" XDG_RUNTIME_DIR="$home" XAUTHORITY="$home/auth"
trap 'if [[ -n ${server:-} ]]; then kill "$server" || :; wait "$server" || :; fi; rm -rf -- "$home"' EXIT
touch "$XAUTHORITY"
cookie=$(mcookie)
xauth add :0 . "$cookie"
Xvfb -displayfd 3 -screen 0 1024x900x24 -nolisten tcp -auth "$XAUTHORITY" 3>"$home/display" 2>"$home/Xvfb.log" &
server=$!
for ((i=0; i<100; i++)); do
    [[ -s "$home/display" ]] && break
    sleep 0.05
done
read -r number < "$home/display" || { tail "$home/Xvfb.log" >&2; exit 1; }
[[ "$number" =~ ^[0-9]+$ ]]
export DISPLAY=":$number"
xauth add "$DISPLAY" . "$cookie"
kill -0 "$server"
xdpyinfo >/dev/null
export NW_PRE_ARGS="--ozone-platform=x11 --disable-gpu --proxy-server=127.0.0.1:1 --disable-background-networking"

smoke() {
    set -euo pipefail
    flags=$(pkg-config --cflags --libs gtk+-3.0 x11)
    read -r -a options <<< "$flags"
    cc -Wall -Wextra -o "$HOME/x11" "$2/x11.c" "${options[@]}"
    "$1" &
    pid=$!
    trap 'kill "$pid" 2>/dev/null || :; wait "$pid" || :' EXIT
    window=$(timeout 15 xdotool search --sync --onlyvisible --name '^Step · Elm$')
    [[ $window =~ ^[0-9]+$ ]]
    xdotool windowfocus --sync "$window"
    sleep 0.5

    keys() {
        [[ $(xdotool getwindowfocus) == "$window" ]]
        xdotool key --delay 45 "$@"
        sleep .1
    }
    click() {
        xdotool mousemove --window "$window" "$1" "$2" click 1
        sleep .1
    }
    expectField() {
        keys ctrl+a ctrl+c
        local copied
        copied=$("$HOME/x11")
        [[ "$copied" == "$1" ]] || { echo "Expected [$1], copied [$copied]" >&2; exit 1; }
        echo "Field matched [$copied]"
    }
    xdotool getwindowgeometry "$window" | grep '580x740'
    keys 1 plus 2 Return
    expectField "1+2"
    keys Right Tab
    expectField 3
    keys shift+Tab End ctrl+z BackSpace 4 Return ctrl+y
    expectField "1+4"
    keys Right Tab
    expectField 5
    keys shift+Tab End slash 0 Return Tab
    expectField "Division by zero"
    keys shift+Tab End BackSpace 2 Return Tab
    expectField 2.5

    # Launch size, first science row and bottom right evaluation key.
    keys Escape
    click 65 352
    keys 3 0 parenright
    click 460 689
    expectField "sin(30)"
    keys Right Tab
    expectField 0.5
    click 532 40
    keys Escape c o s parenleft p i parenright Return Tab
    expectField -1

    xdotool windowsize --sync "$window" 480 610
    sleep .3
    xdotool getwindowgeometry "$window" | grep '480x610'
    # Tab backwards from the expression to the RAD and DEG buttons.
    keys shift+Tab shift+Tab shift+Tab Return Tab Tab Escape
    click 53 299
    keys 3 0 parenright Return Tab
    expectField 0.5
    keys Escape
    click 61 536
    click 331 536
    click 153 536
    click 376 577
    expectField "1+2"
    keys Right Tab
    expectField 3

    # From result to Undo, five timeline buttons, then sin. Enter once
    # and type from the focused button to exercise the global subscription.
    keys Escape Tab Tab Tab Tab Tab Tab Tab Return 3 0 parenright Return
    expectField "sin(30)"
    keys Right Tab
    expectField 0.5

    "$HOME/x11" "$window"
    timeout 8 tail --pid="$pid" -f /dev/null
    wait "$pid"
    trap - EXIT
    echo "Closed Step"
}
export -f smoke
launcher=${1:-"$(dirname -- "$0")/../bin/calc-gui"}
dbus-run-session -- bash -c 'smoke "$1" "$2"' _ "$launcher" "$(dirname -- "$0")"
