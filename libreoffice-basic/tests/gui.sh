#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd -P)
work=$(mktemp -d /tmp/libreoffice-basic.gui.XXXXXXXX)
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET XAUTHORITY DBUS_SESSION_BUS_ADDRESS
export HOME="$work" XDG_CONFIG_HOME="$work/.config" XDG_RUNTIME_DIR="$work/runtime"
export GDK_BACKEND=x11 SAL_USE_VCLPLUGIN=gen LC_ALL=C.UTF-8
mkdir -m700 "$XDG_RUNTIME_DIR"

cleanup() {
    if [[ -n ${xpid:-} ]]; then
        kill "$xpid" 2>/dev/null || true
        wait "$xpid" || true
    fi
    rm -rf "$work"
}
trap cleanup EXIT
id=$((10000+RANDOM))
export DISPLAY=":$id" XAUTHORITY="$work/authority"
touch "$XAUTHORITY"
xauth add "$DISPLAY" . "$(mcookie)"
Xvfb "$DISPLAY" -nolisten tcp -auth "$XAUTHORITY" -screen 0 1440x960x24 &
xpid=$!
for i in {1..50}; do
    [[ -s /tmp/.X$id-lock ]] && break
    sleep .1
done
# Fail closed on a busy display or a server startup failure.
kill -0 "$xpid"
test "$(tr -d ' ' < "/tmp/.X$id-lock")" = "$xpid"
timeout 30 libreoffice --headless --terminate_after_init
user="$XDG_CONFIG_HOME/libreoffice/4/user"
# Only the new profile trusts the local build. XML-escape the path.
trusted=$(printf %s "$root/bin" | sed 's/%/%25/g;s/ /%20/g;s/\&/%26/g;s/</%3C/g;s/>/%3E/g;s/#/%23/g;s/?/%3F/g')
sed -i '/<\/oor:items>/d' "$user/registrymodifications.xcu"
cat >> "$user/registrymodifications.xcu" <<XML
<item oor:path="/org.openoffice.Office.Common/Security/Scripting"><prop oor:name="SecureURL" oor:op="fuse"><value><it>file://$trusted</it></value></prop></item>
<item oor:path="/org.openoffice.Office.Common/Misc"><prop oor:name="ShowTipOfTheDay" oor:op="fuse"><value>false</value></prop></item>
</oor:items>
XML
bash "$root/module.sh" "$root/tests/Tape.bas" > "$user/basic/Standard/Tape.xba"
sed -i '/<\/library:library>/i <library:element library:name="Tape"/>' "$user/basic/Standard/script.xlb"

wait_window() {
    timeout 20 xdotool search --limit 1 --sync --onlyvisible --name "$1"
}
focus_panel() {
    panel=$(wait_window 'Fieldbook.*Scientific')
    xdotool windowfocus --sync "$panel"
    geometry=$(xdotool getwindowgeometry --shell "$panel")
    width=$(sed -n 's/^WIDTH=//p' <<< "$geometry")
    height=$(sed -n 's/^HEIGHT=//p' <<< "$geometry")
    echo "Calculator on private Xvfb $DISPLAY at ${width}x${height}"
}
tap() {
    # Dialog coordinates, scaled to the system font.
    xdotool mousemove --window "$panel" "$((width*$1/319))" "$((height*$2/251))" click 1
}
keys() {
    xdotool windowfocus --sync "$panel" key --delay 60 "$@"
}
inspect_tape() {
    timeout 10 libreoffice macro:///Standard.Tape.Inspect
    for i in {1..50}; do
        [[ -s "$work/test-$1" ]] && break
        sleep .1
    done
    cat "$work/test-$1"
    grep -qx PASS "$work/test-$1"
}

"$root/bin/calc-gui" &
pid=$!
focus_panel
keys 3 0
tap 30 99    # sine
tap 203 230  # append
tap 199 99   # radians
keys c 8 slash 0 Return
tap 203 230  # error must not append
keys Delete 3 BackSpace 2 Return
tap 203 230
tap 290 230  # close

sleep 1
welcome=$(xdotool search --onlyvisible --name "^Welcome to LibreOffice" || true)
if [[ $welcome ]]; then
    xdotool windowfocus "$welcome" key Escape
    sleep .4
fi
sheet=$(wait_window "LibreOffice Calc")
inspect_tape 1
read -r x y < "$work/test-1"
xdotool windowfocus "$sheet" mousemove "$x" "$y" click 1
focus_panel
keys 2 plus 3 asterisk 4 Return
tap 203 230
keys 5 5 Escape  # cancel with an unwritten entry
sleep .3
inspect_tape 2
xdotool windowfocus "$sheet" key ctrl+q
wait "$pid"
echo "Passed keyboard, button, mode, recovery, tape and reopen checks"
