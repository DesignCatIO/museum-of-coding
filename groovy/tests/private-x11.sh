#!/usr/bin/env bash
# Run the supplied test process only against our own authenticated Xvfb.
set -euo pipefail
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS SESSION_MANAGER
XDG_RUNTIME_DIR=$(mktemp -d /tmp/groovy-x11.XXXXXXXX)
export XDG_RUNTIME_DIR
export HOME="$XDG_RUNTIME_DIR" XAUTHORITY="$XDG_RUNTIME_DIR/auth" XDG_SESSION_TYPE=x11
export XDG_CONFIG_HOME="$HOME/config" XDG_CACHE_HOME="$HOME/cache"
export _JAVA_OPTIONS="-Duser.home=$HOME -Dawt.toolkit.name=XToolkit -XX:ActiveProcessorCount=2"
cleanup() {
    if [[ -n ${server:-} ]]; then
        kill "$server" 2>/dev/null || true
        wait "$server" || true
    fi
    rm -rf -- "$XDG_RUNTIME_DIR"
}
server=
trap cleanup EXIT
touch "$XAUTHORITY"
cookie=$(mcookie)
xauth add :99 . "$cookie"
Xvfb -displayfd 3 -auth "$XAUTHORITY" -nolisten tcp -screen 0 1280x900x24 3>"$HOME/number" 2>"$HOME/xvfb.log" &
server=$!
for attempt in {1..100}; do
    kill -0 "$server" || { tail "$HOME/xvfb.log" >&2; exit 1; }
    [[ -s "$HOME/number" ]] && break
    sleep 0.05
done
read -r number <"$HOME/number"
[[ $number =~ ^[0-9]+$ ]]
export DISPLAY=":$number"
xauth add "$DISPLAY" . "$cookie"
kill -0 "$server"
xdpyinfo >/dev/null
dbus-run-session -- "$@"
