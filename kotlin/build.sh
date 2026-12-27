#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
for tool in java javac curl unzip sha256sum; do
    command -v "$tool" >/dev/null || { echo "Missing tool: $tool" >&2; exit 1; }
done
export GRADLE_USER_HOME="$PWD/.tools/gradle"
gradle=.tools/gradle-9.9.4
if [[ ! -x $gradle/bin/gradle ]]; then
    mkdir -p .tools
    curl --retry 3 -fLSs https://services.gradle.org/distributions/gradle-9.9.4-bin.zip -o .tools/gradle.zip
    echo 'b2e9488498a2495d12f499d55c9a16fc48b1961ef051d384e13276e333de9f9b  .tools/gradle.zip' | sha256sum -c -
    unzip -qo .tools/gradle.zip -d .tools
fi
"$gradle/bin/gradle" test installArc
mkdir -p bin
cat > bin/calc-gui <<'LAUNCH'
#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
exec java --enable-native-access=ALL-UNNAMED -cp "lib/*" MainKt
LAUNCH
chmod +x bin/calc-gui
echo "$PWD/bin/calc-gui"
