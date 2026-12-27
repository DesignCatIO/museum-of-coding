#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
for tool in groovyc java; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
lib=${GROOVY_HOME:-/usr/share/groovy}/lib
for module in groovy groovy-swing; do
    compgen -G "$lib/$module-[0-9]*.jar" >/dev/null ||
        { echo "Missing $module in $lib" >&2; exit 1; }
done
mkdir -p bin
work=$(mktemp -d bin/.build.XXXXXXXX)
trap 'rm -rf -- "$work"' EXIT
groovyc --encoding=UTF-8 -d "$work/classes" src/*.groovy
cat >"$work/calc-gui" <<'LAUNCH'
#!/usr/bin/env bash
set -euo pipefail
here=$(cd -- "$(dirname -- "$0")" && pwd)
exec java -cp "$here/classes:${GROOVY_HOME:-/usr/share/groovy}/lib/*" ledger.Desk
LAUNCH
chmod +x "$work/calc-gui"
rm -rf -- bin/classes
mv "$work/classes" bin/classes
mv "$work/calc-gui" bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
