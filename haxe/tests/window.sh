#!/usr/bin/env bash
set -euo pipefail
# Only gui.sh supplies the authenticated private display and temporary HOME.
[[ $HOME == /tmp/haxe-x11.* && $HOME == "$XDG_RUNTIME_DIR" && $DISPLAY == ":$(cat "$HOME/number")" ]]
log=$HOME/events
PIP_VERIFY_WINDOW=1 "$1" >"$log" 2>&1 &
app=$!
finish() {
    if [[ $? != 0 ]]; then tail -20 "$log" >&2; fi
    kill "$app" 2>/dev/null || true
}
trap finish EXIT
window=$(timeout 10 xdotool search --sync --onlyvisible --name '^Pip 35$')
xdotool windowfocus --sync "$window"
expect() {
    for ((attempt=0; attempt<100; attempt++)); do
        if [[ $(tail -1 "$log") == "$1" ]]; then return; fi
        kill -0 "$app"
        sleep .03
    done
    echo "Expected $1" >&2
    exit 1
}
click() { xdotool mousemove --window "$window" "$1" "$2" click 1; }
send() {
    [[ $(xdotool getwindowfocus) == "$window" ]]
    xdotool key --delay 65 "$@"
}
expect '480/680|DEG|sin|0|||_|-1'
send Tab
expect '480/680|DEG|sin|0|||INV|-1'
send space
expect '480/680|DEG|asin|0|||INV|-1'
send Escape
click 156 414
expect '480/680|DEG|sin|8|||8|-1'
click 72 542
expect '480/680|DEG|sin|81|||1|-1'
click 156 282
expect '480/680|DEG|sin|9|||√x|-1'
xdotool mousemove --window "$window" 156 414 mousedown 1
expect '480/680|DEG|sin|9|||8|16'
xdotool mousemove --window "$window" 200 120 mouseup 1
expect '480/680|DEG|sin|9|||8|-1'
send 2 plus 3 asterisk 4 Return
expect '480/680|DEG|sin|20|||=|-1'
send slash 0 Return
expect '480/680|DEG|sin|0||Division by zero|=|-1'
send 5 Return
expect '480/680|DEG|sin|4|||=|-1'
send 8 2 BackSpace 1 r
expect '480/680|DEG|sin|9|||√x|-1'
xdotool windowsize --sync "$window" 840 680
expect '840/680|DEG|sin|9|||√x|-1'
click 252 218
expect '840/680|DEG|asin|9|||INV|-1'
send period 5 s
expect '840/680|DEG|asin|30|||asin|-1'
send plus 2
expect '840/680|DEG|asin|2|30 +||2|-1'
click 588 606
expect '840/680|DEG|asin|32|||=|-1'
xdotool windowsize --sync "$window" 360 820
expect '360/820|DEG|asin|32|||=|-1'
click 54 319
expect '360/820|DEG|sin|32|||INV|-1'
click 306 319
expect '360/820|RAD|sin|32|||D/R|-1'
send p c
expect '360/820|RAD|sin|−1|||cos|-1'
send plus 3
click 306 610
expect '360/820|RAD|sin|2|||=|-1'
xdotool windowsize --sync "$window" 360 510
expect '360/510|RAD|sin|2|||=|-1'
send 1 0 asciicircum 1 0 0 minus 1 Return
expect '360/510|RAD|sin|1e100|||=|-1'
xdotool keydown 7
expect '360/510|RAD|sin|7|||7|15'
root=$(xwininfo -root | awk '/Window id/ {print $4}')
xdotool windowfocus --sync "$root"
expect '360/510|RAD|sin|7|||_|-1'
xdotool keyup 7 windowfocus --sync "$window"
send 7
expect '360/510|RAD|sin|77|||7|-1'
send ctrl+q
wait "$app"
echo "Pip 35 window checks passed at launch, wide, tall and minimum dimensions"
