#!/bin/sh
set -eu
cd -- "$(dirname -- "$0")"
mkdir -p bin
flags="-std=c17 -O2 -Wall -Wextra -Wpedantic"
gcc $flags test.c calc.c -lm -o bin/test
./bin/test
if [ "${1:-}" = "--gui" ]; then
    gtk_flags=$(pkg-config --cflags --libs 'gtk4 >= 4.24')
    gcc $flags test-ui.c calc.c $gtk_flags -lm -o bin/test-ui
    unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS
    profile=$(mktemp -d /tmp/tangent-tests.XXXXXXXX)
    export HOME="$profile"
    trap 'rm -rf -- "$profile"' EXIT
    export XDG_CONFIG_HOME="$HOME/config" XDG_DATA_HOME="$HOME/data"
    export XDG_CACHE_HOME="$HOME/cache" XDG_RUNTIME_DIR="$HOME/run"
    mkdir -m 700 "$XDG_RUNTIME_DIR"
    export GTK_A11Y=none GDK_BACKEND=x11 GSK_RENDERER=cairo GSETTINGS_BACKEND=memory
    export GDK_DISABLE=gl,vulkan GDK_DEBUG=no-portals
    xvfb-run -a -s "-screen 0 1024x900x24" dbus-run-session -- ./bin/test-ui
fi
