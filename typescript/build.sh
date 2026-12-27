#!/usr/bin/env bash
set -eo pipefail
cd -- "$(dirname -- "$0")"
nvm_script="${NVM_DIR:-$HOME/.nvm}/nvm.sh"
if [[ ! -r "$nvm_script" ]]; then
  printf 'Cannot read nvm at %s\n' "$nvm_script" >&2
  exit 1
fi
source "$nvm_script" --no-use
nvm use --silent
set -u
export GOMAXPROCS=2
npm ci --include=dev --prefer-offline --no-fund --no-audit >&2
node_modules/.bin/install-electron >&2
npm run check >&2
cp -a --reflink=auto node_modules/electron/dist/. bin/
app=bin/resources/app
mkdir -p "$app"
printf '%s\n' '{"name":"precision-console","productName":"Precision","version":"1.0.0","main":"main.cjs"}' >"$app/package.json"
node_modules/.bin/esbuild src/main.ts --bundle --format=cjs --platform=node --external:electron --outfile="$app/main.cjs"
node_modules/.bin/esbuild src/renderer.ts --bundle --platform=browser --outfile="$app/renderer.js"
cp src/index.html src/style.css "$app/"
mv -f bin/electron bin/calc-gui
test -x bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
