#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
command -v godot >/dev/null || { echo "Install the Arch godot package" >&2; exit 1; }
version=$(godot --version)
case "$version" in
    4.[89].*|4.[1-9][0-9].*) ;;
    *) echo "Expected Godot 4.8 or later in the 4.x series, found $version" >&2; exit 1 ;;
esac

work=$(mktemp -d /tmp/gdscript-build.XXXXXXXX)
trap 'rm -rf -- "$work"' EXIT
export HOME="$work" XDG_RUNTIME_DIR="$work" XDG_DATA_HOME="$work/data"
export XDG_CACHE_HOME="$work/cache" XDG_CONFIG_HOME="$work/config"
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS
mkdir "$work/project"
cp project.godot console.tscn calculator.gd console.gd keycap.gd matrix.gd "$work/project/"
for suite in model gui; do
    timeout 45 godot --headless --path "$work/project" --script "$PWD/tests/$suite.gd" 2>&1 |
        tee "$work/log" >&2
    if grep -q 'ERROR:' "$work/log" || ! grep -q 'checks, 0 failures' "$work/log"; then
        echo "Godot test failed in $suite" >&2
        exit 1
    fi
done

mkdir -p bin/project
cp "$work"/project/{project.godot,console.tscn,*.gd} bin/project/
cat > bin/calc-gui <<'LAUNCHER'
#!/usr/bin/env bash
set -eu
exec godot --path "$(dirname -- "$0")/project" --audio-driver Dummy "$@"
LAUNCHER
chmod +x bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
