#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/.."
node_modules/.bin/coffee -co bin test/gui.coffee
exec test/private-x11.sh timeout 20 env 'NODE_OPTIONS=--require=./bin/gui.js' ./bin/calc-gui
