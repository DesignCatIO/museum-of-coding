#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
for tool in clojure java unzip sed; do
  command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
export CLJ_CONFIG="$PWD/.cache/config" CLJ_CACHE="$PWD/.cache/cli"
export CLJ_JVM_OPTS="-XX:ActiveProcessorCount=2"
mkdir -p bin .cache/compat/seesaw
cp=$(clojure -Srepro -Spath)
# Seesaw 1.5.0 checks whether a Swing root is an Applet. Java 26 removed
# that class. Omit only the obsolete branch in a local build overlay.
unzip -p .m2/seesaw/seesaw/1.5.0/seesaw-1.5.0.jar seesaw/core.clj |
  sed '/(instance? java\.applet\.Applet w) w/d' > .cache/compat/seesaw/core.clj
classes=bin/classes
mkdir -p "$classes"
java -XX:ActiveProcessorCount=2 -Djava.awt.headless=true -Dclojure.compile.path="$classes" \
  -cp ".cache/compat:$cp" clojure.main -e "(compile 'tape.ui)" >&2
printf '%s\n' "$classes:${cp//"$PWD/"/}" > bin/classpath
cat > bin/calc-gui <<'LAUNCHER'
#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/.."
exec java -cp "$(cat bin/classpath)" clojure.main -m tape.ui
LAUNCHER
chmod +x bin/calc-gui
printf '%s\n' "$PWD/bin/calc-gui"
