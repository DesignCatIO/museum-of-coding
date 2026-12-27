#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
printf 'Premain-Class: DesktopProbeKt\n' > build/probe.mf
jar cfm build/probe.jar build/probe.mf -C build/classes/kotlin/test .
exec ./private-x11.sh timeout 45 env JDK_JAVA_OPTIONS="-javaagent:\"$PWD/build/probe.jar\"" ./bin/calc-gui
