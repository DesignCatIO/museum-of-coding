#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
for tool in haxe haxelib neko; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
mkdir -p .haxelib build/home bin
# Keep both the Haxelib repository and Lime's generated configuration local.
export HOME=$PWD/build/home
while read -r name version; do
    if [[ ! -e ".haxelib/$name/${version//./,}/haxelib.json" ]]; then
        echo "Installing $name $version" >&2
        haxelib --always install "$name" "$version" --skip-dependencies >build/install.log 2>&1 ||
            { tail -c 1000 build/install.log >&2; exit 1; }
    fi
    if [[ $(cat ".haxelib/$name/.current" 2>/dev/null || true) != "$version" ]]; then
        haxelib set "$name" "$version" >&2
    fi
done < dependencies.txt
haxelib run lime build project.xml neko >&2
install -m755 build/neko/bin/Pip35 bin/Pip35
install -m644 build/neko/bin/{lime.ndll,icon.png} bin/
cat >bin/calc-gui <<'LAUNCH'
#!/usr/bin/env bash
set -eu
cd -- "$(dirname -- "$0")"
exec ./Pip35
LAUNCH
chmod +x bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
