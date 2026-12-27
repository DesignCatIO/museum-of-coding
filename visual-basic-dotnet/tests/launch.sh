#!/usr/bin/env bash
# Run only via private-display.sh. Scope every event to the newly launched app.
set -euo pipefail
[[ ${FORMCALC_PRIVATE_DISPLAY:-} = 1 ]] || { echo "Use private-display.sh" >&2; exit 1; }
export G_DEBUG=fatal-warnings LC_ALL=en_US.UTF-8
"$1" &
pid=$!
window=$(xdotool search --sync --onlyvisible --pid "$pid" --name '^FormCalc')
xdotool windowfocus --sync "$window"
xdotool key --window "$window" 1 period 5 plus 2 period 2 5 Return
xdotool key --window "$window" Escape 9 slash 0 Return Delete 3 Return
# Ctrl+Q destroys the window on key-down. Keep the release on this private display.
[[ $(xdotool getwindowfocus) = "$window" ]]
xdotool key ctrl+q
wait "$pid"
echo 'Packaged launcher accepted input and closed cleanly'
