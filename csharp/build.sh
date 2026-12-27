#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
command -v dotnet >/dev/null || { echo "Install the .NET 10 SDK." >&2; exit 1; }
export HOME="$PWD/.cache" DOTNET_CLI_HOME="$PWD/.cache" DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_PROCESSOR_COUNT=2
export XDG_RUNTIME_DIR="$HOME/run" XDG_DATA_HOME="$HOME/share" XDG_CACHE_HOME="$HOME/cache" XDG_CONFIG_HOME="$HOME/config"
export DOTNET_GENERATE_ASPNET_CERTIFICATE=false
mkdir -p -m700 "$XDG_RUNTIME_DIR"
dotnet restore Desktop/Desk.csproj --disable-parallel --locked-mode
dotnet publish Desktop/Desk.csproj --no-restore -c Release --no-self-contained -o "$PWD/bin" -m:2
test -x bin/calc-gui
printf '%s\n' "$PWD/bin/calc-gui"
