#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
for tool in node npm; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
export ELM_HOME="$PWD/.elm-home" GHCRTS=-N2
runtime=node_modules/nw/nwjs-v0.123.0-linux-x64/nw
if [[ ! -x $runtime || ! -x node_modules/.bin/elm || ! -x node_modules/.bin/elm-test ]] ||
    ! cmp -s package-lock.json node_modules/.built-lock ||
    ! cmp -s package.json node_modules/.built-package; then
    npm ci --foreground-scripts --no-audit --no-fund >&2
    [[ -x $runtime ]] || { echo "NW.js download failed" >&2; exit 1; }
    cp package-lock.json node_modules/.built-lock
    cp package.json node_modules/.built-package
fi
mkdir -p bin
node_modules/.bin/elm make src/Main.elm --optimize --output=bin/step.js >&2
cp app/{package.json,index.html,step.css} bin/
install -m755 app/launch bin/calc-gui
echo "$PWD/bin/calc-gui"
