#!/bin/sh
set -eu
cd "$(dirname "$0")"
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS
runtime=$(mktemp -d /tmp/fold-window.XXXXXXXX)
trap 'rm -rf -- "$runtime"' EXIT
export XDG_RUNTIME_DIR="$runtime" XDG_CONFIG_HOME="$runtime/config" XDG_CACHE_HOME="$runtime/cache"
export XDG_SESSION_TYPE=x11
unshare --user --map-current-user --net xvfb-run -a -s '-screen 0 1280x960x24 -nolisten tcp' \
  timeout 30 ./node_modules/electron/dist/electron --ozone-platform=x11 ./window-check.cjs
