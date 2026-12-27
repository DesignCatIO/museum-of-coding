#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
command -v dotnet >/dev/null || { echo 'Install the .NET 10 SDK' >&2; exit 1; }
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 DOTNET_PROCESSOR_COUNT=2
export DOTNET_CLI_HOME="${DOTNET_CLI_HOME:-$PWD/.cache/cli}"
export NUGET_PACKAGES="${NUGET_PACKAGES:-$PWD/.cache/packages}"
dotnet restore Pad.fsproj --locked-mode --disable-parallel -m:1 >&2
dotnet publish Pad.fsproj --no-restore -c Release -m:1 -o "$PWD/bin/pad" >&2
test -x bin/pad/Pad
cat > bin/calc-gui <<'LAUNCH'
#!/usr/bin/env bash
set -eu
exec "$(dirname -- "$0")/pad/Pad" "$@"
LAUNCH
chmod +x bin/calc-gui
printf '%s\n' "$PWD/bin/calc-gui"
