#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/.."
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_CLI_HOME="$PWD/obj/cli-home"
export DOTNET_GENERATE_ASPNET_CERTIFICATE=false DOTNET_PROCESSOR_COUNT=2
./build.sh
dotnet run --project tests/EngineTests.vbproj --disable-build-servers
dotnet build tests/gui/Widgets.vbproj --disable-build-servers -m:1
tests/private-display.sh timeout 20 env G_DEBUG=fatal-warnings LC_ALL=en_US.UTF-8 tests/gui/bin/Debug/net10.0/Widgets
tests/private-display.sh timeout 15 tests/launch.sh ./bin/calc-gui
