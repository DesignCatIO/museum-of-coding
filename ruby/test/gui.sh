#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname -- "$0")/.."
test/private-x11.sh timeout 40 bash -euo pipefail <<'TEST'
export BUNDLE_GEMFILE="$PWD/Gemfile" BUNDLE_PATH="$PWD/vendor/bundle"
export BUNDLE_FROZEN=true BUNDLE_USER_HOME="$PWD/.bundle"
ruby -rbundler/setup test/window_test.rb

./bin/calc-gui &
pid=$!
id=$(xdotool search --all --sync --onlyvisible --pid "$pid" --limit 1 --name '^Ruby Receipt$')
xdotool windowfocus --sync "$id" key --delay 40 2 plus 3 Return slash 0 Return BackSpace 5 Return Escape
xdotool windowfocus --sync "$id" key ctrl+q
wait "$pid"
echo "Packaged launcher opened and closed cleanly"
TEST
