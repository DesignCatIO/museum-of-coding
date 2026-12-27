#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS
export XDG_SESSION_TYPE=x11 GDK_BACKEND=x11
runtime=$(mktemp -d /tmp/moc-r.XXXXXXXX)
export XDG_RUNTIME_DIR=$runtime XAUTHORITY=$runtime/auth

cleanup() {
    if [[ -n ${server:-} ]]; then
        kill "$server" 2>/dev/null || true
        wait "$server" || true
    fi
    rm -f "$runtime"/{auth,number,coordinates,xlog}
    rmdir "$runtime/dbus-1/services" "$runtime/dbus-1" 2>/dev/null || true
    rmdir "$runtime"
}
trap cleanup EXIT
touch "$XAUTHORITY"
cookie=$(mcookie)
xauth add :0 MIT-MAGIC-COOKIE-1 "$cookie"
Xvfb -displayfd 3 -auth "$XAUTHORITY" -nolisten tcp -screen 0 1200x900x24 \
    3>"$runtime/number" 2>"$runtime/xlog" &
server=$!
for ((i=0; i<100; i++)); do
    [[ -s $runtime/number ]] && break
    sleep .05
done
if ! kill -0 "$server" || ! grep -Eq '^[0-9]+$' "$runtime/number"; then
    tail -n 5 "$runtime/xlog" >&2
    exit 1
fi
export DISPLAY=:$(cat "$runtime/number")
export R_TEST_DISPLAY=$DISPLAY
xauth add "$DISPLAY" MIT-MAGIC-COOKIE-1 "$cookie"
xdpyinfo -display "$DISPLAY" >/dev/null
kill -0 "$server"
dbus-run-session -- timeout 20 bash -eu -o pipefail -s "$root" <<'CHECK'
root=$1
(cd "$root/bin" && Rscript --vanilla ../tests/window.R)
read -r rx ry bx by ax ay < "$XDG_RUNTIME_DIR/coordinates"
"$root/bin/calc-gui" &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
id=$(xdotool search --sync --onlyvisible --name '^Sample desk')
xdotool windowfocus --sync "$id"
click() { xdotool mousemove --window "$id" "$1" "$2" click 1; }
click "$rx" "$ry"
xdotool type --window "$id" 'cos(pi)/0'
xdotool key --window "$id" Return
click "$bx" "$by"
xdotool key --window "$id" 2 Return
click "$ax" "$ay"
xdotool keydown --window "$id" ctrl+q
wait "$pid"
trap - EXIT
echo 'Packaged launcher closed normally'
CHECK
