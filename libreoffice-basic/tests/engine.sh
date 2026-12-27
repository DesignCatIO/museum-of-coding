#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d /tmp/libreoffice-basic.engine.XXXXXXXX)
trap 'rm -rf "$work"' EXIT
export RESULT_FILE="$work/result.txt"
lo=(libreoffice "-env:UserInstallation=file://$work/profile" --headless --norestore)
timeout 30 "${lo[@]}" --terminate_after_init
lib="$work/profile/user/basic/Standard"
for src in src/Engine.bas tests/Checks.bas; do
    module=$(basename "$src" .bas)
    bash module.sh "$src" > "$lib/$module.xba"
    sed -i "/<\/library:library>/i <library:element library:name=\"$module\"/>" "$lib/script.xlb"
done
timeout 30 "${lo[@]}" macro:///Standard.Checks.Run
cat "$RESULT_FILE"
grep -qx PASS "$RESULT_FILE"
