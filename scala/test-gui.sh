#!/usr/bin/env bash
set -euo pipefail
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS SESSION_MANAGER
runtime=$(mktemp -d /tmp/scala-x11.XXXXXXXX)
export XDG_RUNTIME_DIR="$runtime" XDG_SESSION_TYPE=x11 HOME="$runtime" XAUTHORITY="$runtime/auth"
export GDK_BACKEND=x11 AWT_TOOLKIT=XToolkit
export JAVA_TOOL_OPTIONS="-Duser.home=$runtime -Dawt.toolkit=sun.awt.X11.XToolkit -Djava.awt.headless=false -XX:ActiveProcessorCount=2"
server=
cleanup() {
  if [[ -n "$server" ]]; then
    kill "$server" 2>/dev/null || :
    wait "$server" || :
  fi
  rm -rf -- "$runtime"
}
trap cleanup EXIT
touch "$XAUTHORITY"
cookie=$(mcookie)
xauth add :99 . "$cookie"
Xvfb -displayfd 3 -auth "$XAUTHORITY" -nolisten tcp -screen 0 1200x900x24 3>"$runtime/display" 2>"$runtime/xvfb.log" &
server=$!
for i in {1..100}; do
  kill -0 "$server" || { tail -n 10 "$runtime/xvfb.log" >&2; exit 1; }
  [[ -s "$runtime/display" ]] && break
  sleep 0.05
done
read -r number <"$runtime/display"
[[ "$number" =~ ^[0-9]+$ ]]
export DISPLAY=":$number"
xauth add "$DISPLAY" . "$cookie"
kill -0 "$server"
xdpyinfo >/dev/null
root=$(cd -- "$(dirname -- "$0")" && pwd)
export JAVA_TOOL_OPTIONS="$JAVA_TOOL_OPTIONS '-javaagent:$root/target/swing-checks.jar'"
dbus-run-session -- timeout 45 "$root/bin/calc-gui"
