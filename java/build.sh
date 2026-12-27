#!/bin/sh
set -eu
cd "$(dirname "$0")"
for tool in java javac jar; do
    command -v "$tool" >/dev/null || { echo "Missing JDK tool: $tool" >&2; exit 1; }
done
mkdir -p build bin
classes=$(mktemp -d build/classes.XXXXXXXX)
trap 'rm -rf "$classes"' EXIT
javac --release 17 -encoding UTF-8 -Xlint:all -d "$classes" src/*.java
jar --create --file bin/desk.jar --main-class Desk -C "$classes" .
cat > bin/calc-gui <<'LAUNCH'
#!/bin/sh
set -eu
exec java -jar "$(dirname "$0")/desk.jar"
LAUNCH
chmod +x bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
