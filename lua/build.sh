#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
for tool in love luajit install; do
    command -v "$tool" >/dev/null || { echo "Missing tool: $tool" >&2; exit 1; }
done
[[ $(love --version) == "LOVE 11.5 "* ]] || { echo "Expected LÖVE 11.5" >&2; exit 1; }
files=(conf.lua main.lua calculator.lua panel.lua view.lua tests/gui.lua)
luajit -e 'for i = 1, #arg do assert(loadfile(arg[i])) end' /dev/null "${files[@]}"
for file in "${files[@]}"; do
    install -Dm644 "$file" "bin/moondrop/$file"
done
cat >bin/calc-gui <<'LAUNCH'
#!/usr/bin/env bash
set -euo pipefail
exec love "$(dirname -- "$0")/moondrop" "$@"
LAUNCH
chmod +x bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
