#!/bin/sh
set -eu
cd "$(dirname "$0")"
./build.sh
mkdir -p build/tests
javac --release 17 -encoding UTF-8 -Xlint:all -cp bin/desk.jar -d build/tests test/*.java
classpath=bin/desk.jar:build/tests
java -ea -cp "$classpath" ExpressionTest
java -ea -cp "$classpath" SessionTest

if [ "${1:-}" = --gui ]; then
    unset WAYLAND_DISPLAY WAYLAND_SOCKET DISPLAY
    export XDG_SESSION_TYPE=x11
    display_file=$(mktemp build/display.XXXXXXXX)
    Xvfb -displayfd 3 -nolisten tcp -screen 0 1200x900x24 3>"$display_file" &
    server=$!
    trap 'kill "$server" 2>/dev/null || :; rm -f "$display_file"' EXIT
    for i in $(seq 1 100); do
        [ ! -s "$display_file" ] || break
        kill -0 "$server"
        sleep .05
    done
    read -r number < "$display_file"
    case "$number" in ''|*[!0-9]*) exit 1 ;; esac
    kill -0 "$server"
    DISPLAY=":$number" timeout 30 java -ea -cp "$classpath" DeskTest
fi
