#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"

for tool in java javac sbt; do
  command -v "$tool" >/dev/null || { echo "Missing required tool $tool" >&2; exit 1; }
done

cache=${WORKSHEET_CACHE:-"$PWD/.build"}
mkdir -p "$cache"
cache=$(cd "$cache" && pwd)
export HOME="$cache" COURSIER_CACHE="$cache/cache"
export JAVA_TOOL_OPTIONS="${JAVA_TOOL_OPTIONS:-} -Duser.home='$cache'"
sbt -batch -J-XX:ActiveProcessorCount=2 -Dsbt.task.cpus=2 -Dsbt.coursier.parallel-downloads=2 \
  -Dsbt.global.base="$cache/sbt" -Dsbt.boot.directory="$cache/boot" -Dsbt.ivy.home="$cache/ivy" \
  -Dsbt.server.autostart=false -Dsbt.repository.config="$PWD/project/repositories" \
  -Dsbt.override.build.repos=true test stage Test/packageBin >&2

cat >bin/calc-gui <<'LAUNCH'
#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
exec java -cp 'lib/*' worksheet.Worksheet
LAUNCH
chmod +x bin/calc-gui
printf '%s\n' "$PWD/bin/calc-gui"
