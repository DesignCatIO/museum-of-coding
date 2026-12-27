#!/usr/bin/env bash
set -euo pipefail
unset WAYLAND_DISPLAY WAYLAND_SOCKET DISPLAY
export XDG_SESSION_TYPE=x11 LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2
XDG_RUNTIME_DIR=$(mktemp -d /tmp/odin-sc26-XXXXXXXX)
export XDG_RUNTIME_DIR XDG_CACHE_HOME="$XDG_RUNTIME_DIR/cache"
trap 'rm -rf -- "$XDG_RUNTIME_DIR"' EXIT
xvfb-run -d -w 0.3 -s "-screen 0 1720x1640x24 -dpi 192" bash -euo pipefail -s "$(dirname -- "$0")/bin/calc-gui" <<'X'
[[ $DISPLAY =~ ^:[0-9]+$ && -f $XAUTHORITY ]]
xdpyinfo -display "$DISPLAY" | grep resolution
"$1" &
pid=$!
window=$(timeout 10 xdotool search --sync --all --onlyvisible --pid "$pid" --name "Odin SC-26" | head -1)
xdotool windowfocus --sync "$window"
[[ $(xdotool getwindowpid "$window") == "$pid" ]]
title() {
    for i in {1..30}; do
        name=$(xdotool getwindowname "$window")
        if [[ $name == "Odin SC-26 | $1"* ]]; then echo "$name"; return; fi
        sleep .1
    done
    echo "Expected $1, found $name" >&2
    exit 1
}
keys() { xdotool key --window "$window" --delay 100 "$@"; }
drag() {
    xdotool mousemove --window "$window" "$1" "$2" sleep .20 mousedown 1 sleep .35 \
        mousemove --window "$window" "$3" "$4" sleep .25 mouseup 1 sleep .25
}
title 'DEG | 0 |'
keys 6 0
title 'DEG | 60 |'
drag 184 345 184 345
title 'DEG | 0.5 | cos(60°)'
drag 548 141 608 141
title 'RAD | 0.5 |'
drag 80 609 80 609
drag 184 345 184 345
title 'RAD | -1 |'
drag 600 345 500 345
title 'RAD | -1 |'
keys r Escape 9 slash 0 Return
title 'DEG | 0 | Division by zero'
keys 3 Return
title 'DEG | 3 |'
keys 2 plus 3 asterisk 4 Return
title 'DEG | 20 |'
xdotool windowsize --sync "$window" 1360 1488
sleep .75
drag 1200 690 1200 690
title 'DEG | 0 |'
drag 368 690 368 690
title 'DEG | 1 |'
xdotool windowsize --sync "$window" 544 596
sleep .75
drag 480 276 480 276
title 'DEG | 0 |'
xdotool keydown --window "$window" q
timeout 6 tail --pid="$pid" -f /dev/null
wait "$pid"
X
