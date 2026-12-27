#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
command -v dotnet >/dev/null || { echo 'Missing .NET 10 SDK' >&2; exit 1; }
pkg-config --atleast-version=3.24 gtk+-3.0 || { echo 'GTK 3.24 and pkgconf required' >&2; exit 1; }
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_CLI_HOME="$PWD/obj/cli-home"
export DOTNET_GENERATE_ASPNET_CERTIFICATE=false DOTNET_PROCESSOR_COUNT=2
dotnet publish Desk.vbproj --configuration Release --output bin --disable-build-servers -m:1 >&2
test -x bin/calc-gui
test -r bin/desk.css
printf '%s\n' "$PWD/bin/calc-gui"
