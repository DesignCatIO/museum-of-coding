#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/.."
work=$(mktemp -d /tmp/groovy-widget-test.XXXXXXXX)
trap 'rm -rf -- "$work"' EXIT
groovyc --encoding=UTF-8 -d "$work/classes" tests/WidgetTest.groovy
echo 'Premain-Class: WidgetTest' >"$work/manifest"
jar cfm "$work/test.jar" "$work/manifest" -C "$work/classes" .
./tests/private-x11.sh env JAVA_TOOL_OPTIONS="-javaagent:$work/test.jar" \
    timeout 60 ./bin/calc-gui
