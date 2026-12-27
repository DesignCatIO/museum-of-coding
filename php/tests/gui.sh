#!/usr/bin/env bash
# Integration test for the packaged program. All events target a private X server.
set -euo pipefail
cd -- "$(dirname -- "$0")/.."
[[ -x bin/calc-gui ]] || { echo 'Run build.sh first.' >&2; exit 1; }
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET XAUTHORITY DBUS_SESSION_BUS_ADDRESS
profile=$(mktemp -d /tmp/summa-php.XXXXXXXX)
export HOME=$profile XDG_RUNTIME_DIR=$profile GDK_BACKEND=x11 GSETTINGS_BACKEND=memory
export XDG_CACHE_HOME=$profile/cache XDG_CONFIG_HOME=$profile/config XDG_DATA_HOME=$profile/data
export NO_AT_BRIDGE=1 GTK_THEME=Adwaita GDK_SCALE=1 GDK_DPI_SCALE=1
Xvfb -displayfd 3 -screen 0 1440x960x24 -nolisten tcp 3>"$profile/number" 2>"$profile/server.log" &
server=$!
cleanup() {
    if [[ -n ${app:-} ]]; then kill "$app" 2>/dev/null || true; fi
    kill "$server" 2>/dev/null || true
    wait "$server" || true
    rm -rf -- "$profile"
}
trap cleanup EXIT
for ((i=0; i<100; ++i)); do
    if [[ -s "$profile/number" ]]; then break; fi
    sleep .05
done
number=$(cat "$profile/number")
if ! [[ "$number" =~ ^[0-9]+$ ]] || ! kill -0 "$server"; then
    cat "$profile/server.log" >&2
    exit 1
fi
export DISPLAY=:$number

start() {
    ./bin/calc-gui >"$profile/log" 2>&1 &
    app=$!
    window=$(timeout 10 xdotool search --sync --onlyvisible --pid "$app" --name '^Summa$') ||
        { cat "$profile/log" >&2; exit 1; }
    xdotool windowfocus --sync "$window"
}
close_window() {
    xdotool keydown --window "$window" ctrl+q
    wait "$app"
    unset app
    if [[ -s "$profile/log" ]]; then cat "$profile/log" >&2; exit 1; fi
}
key() { xdotool key --window "$window" --delay 45 "$@"; }
enter_text() { xdotool type --window "$window" --delay 25 -- "$1"; }
click() { xdotool mousemove --window "$window" "$1" "$2" click 1; }
expect_clipboard() {
    sleep .1
    # These are PHP variables.
    # shellcheck disable=SC2016
    actual=$(php -n -d extension=ffi -d ffi.enable=true -r '
        $g = FFI::cdef("void gtk_init(int *, char ***); void *gdk_atom_intern(const char *, int);
            void *gtk_clipboard_get(void *); const char *gtk_clipboard_wait_for_text(void *);", "libgtk-3.so.0");
        $g->gtk_init(null, null);
        echo $g->gtk_clipboard_wait_for_text($g->gtk_clipboard_get($g->gdk_atom_intern("CLIPBOARD", 0)));
    ')
    [[ "$actual" = "$1" ]] || { echo "Expected $1, got $actual" >&2; exit 1; }
}
expect_result() { key ctrl+shift+c; expect_clipboard "$1"; }
expect_source() { key ctrl+a ctrl+c Right; expect_clipboard "$1"; }

start
enter_text '3-3'; key Return; expect_result 0
enter_text '+7'; key Return; expect_result 7
enter_text '2'; key Return; enter_text '*3'; expect_source 'Ans*3'; key Return; expect_result 6
key Escape Escape; click 60 280; enter_text '30)'; click 555 520; expect_result 0.5
click 88 30; key Escape; enter_text 'cos(pi)'; key Return; expect_result -1
for i in 1 2; do
    key Escape; click 730 155; expect_source 'cos(pi)'
done
enter_text '+1'; key Return; expect_result 0
click 730 225; expect_source 'cos(pi)'
key Escape; enter_text '8/0'; key Return; expect_source '8/0'
click 570 220; enter_text '2'; key Return; expect_result 4
enter_text 'phpinfo();'; key ctrl+a ctrl+c Escape ctrl+v Return
expect_source 'phpinfo();'
key Escape; enter_text 'Ans+1'; key Return; expect_result 5
xdotool windowsize --sync "$window" 844 540
key Escape; enter_text '1e308'; key Return; expect_result '1.0e+308'
close_window
start
key Escape Escape; enter_text '5!'; key Return; expect_result 120
close_window
echo 'GTK integration checks passed.'
