#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS SESSION_MANAGER
work=$(mktemp -d /tmp/fsharp-pad.XXXXXXXX)
export HOME="$work" XDG_RUNTIME_DIR="$work" XDG_CONFIG_HOME="$work/config" XDG_CACHE_HOME="$work/cache"
export XDG_SESSION_TYPE=x11 XAUTHORITY="$work/auth" AVALONIA_SCREEN_SCALE_FACTORS=1
touch "$XAUTHORITY"
cookie=$(mcookie)
xauth add :0 . "$cookie"
cat > "$work/bus.conf" <<'BUS'
<busconfig>
  <type>session</type>
  <listen>unix:tmpdir=/tmp</listen>
  <policy context="default">
    <allow send_destination="*"/>
    <allow receive_sender="*"/>
    <allow own="*"/>
  </policy>
</busconfig>
BUS
Xvfb -displayfd 3 -auth "$XAUTHORITY" -screen 0 1280x900x24 -nolisten tcp 3>"$work/display" 2>"$work/xvfb.log" &
server=$!
trap 'kill "$server" 2>/dev/null || true; wait "$server" || true; rm -rf -- "$work"' EXIT
for _ in {1..80}; do
    [[ -s "$work/display" ]] && break
    sleep .05
done
read -r number < "$work/display" || { tail "$work/xvfb.log" >&2; exit 1; }
[[ "$number" =~ ^[0-9]+$ ]]
export DISPLAY=":$number"
xauth add "$DISPLAY" . "$cookie"
kill -0 "$server"
xdpyinfo >/dev/null
dbus-run-session --config-file="$work/bus.conf" -- timeout 45 bash -s <<'TEST'
set -euo pipefail
export FSHARP_GUI_TEST=private DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 DOTNET_PROCESSOR_COUNT=2
export DOTNET_CLI_HOME="$HOME" LD_LIBRARY_PATH="$PWD/bin/pad"
report="$HOME/properties"
key() { [[ $(xdotool getwindowfocus) = "$win" ]]; xdotool key --delay 45 "$@"; }
type_text() { [[ $(xdotool getwindowfocus) = "$win" ]]; xdotool type --delay 35 -- "$1"; }
click() { xdotool mousemove --window "$win" "$1" "$2" click 1; }
check() {
    if [[ $target = widgets ]]; then
        sleep .08
        key F12
        for _ in {1..60}; do
            [[ $(wc -l < "$report") -gt $count ]] && break
            sleep .05
        done
        count=$((count + 1))
        actual=$(tail -1 "$report")
        echo "$actual"
        [[ $(wc -l < "$report") -eq $count && $actual = "$1"* ]] || { echo "Expected $1" >&2; exit 1; }
    fi
}
for target in launcher widgets; do
    count=0
    if [[ $target = launcher ]]; then
        ./bin/calc-gui &
    else
        dotnet fsi GuiTests.fsx > "$report" &
    fi
    pid=$!
    win=$(timeout 12 xdotool search --sync --onlyvisible --name "Equation pad" | head -1)
    xdotool windowfocus --sync "$win"
    sleep .4
    check "690x620|entry|DEG||0|Ans   —|Ready"
    key Tab
    check "690x620|DEG|DEG"
    key shift+Tab
    type_text '2+3'
    key Return
    check "690x620|entry|DEG|2+3|5|Ans   5|Saved"
    type_text 'sin(30)'
    check "690x620|entry|DEG|sin(30)|0.5|Ans   5|Preview"
    click 640 34
    check "690x620|entry|RAD|sin(30)|-0.988031624092862|Ans   5|Preview"
    click 570 34
    check "690x620|entry|DEG|sin(30)|0.5|Ans   5|Preview"
    key BackSpace Return
    check "690x620|entry|DEG|sin(30|—|Ans   5|Check"
    click 155 575
    click 580 570
    check "690x620|entry|DEG|sin(30)|0.5|Ans   0.5|Saved"
    type_text '*10'
    key Return
    check "690x620|entry|DEG|Ans*10|5|Ans   5|Saved"
    type_text '1/0'
    key Return
    check "690x620|entry|DEG|1/0|—|Ans   5|Check   ·   Division by zero"
    key BackSpace 2 Return
    check "690x620|entry|DEG|1/2|0.5|Ans   0.5|Saved"
    key Escape
    click 62 285
    check "690x620|entry|DEG|sin(|—|Ans   0.5|Check"
    key Escape
    type_text '123'
    key Left 4
    check "690x620|entry|DEG|1243|1243|Ans   0.5|Preview"
    key Escape
    xdotool windowsize --sync "$win" 600 560
    type_text '1.23456789012345e200'
    key Return
    check "600x560|entry|DEG|1.23456789012345e200|1.23456789012345E+200|Ans   1.23456789012345E+200|Saved"
    key ctrl+q
    wait "$pid"
    echo "$target checks completed"
done
TEST
