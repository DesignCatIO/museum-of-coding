#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
for tool in node npm tar curl sha256sum ldd; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
node -e '
  if (process.platform !== "linux" || process.arch !== "x64" || Number(process.versions.modules) < 137) {
    throw Error("Use nvm Node 24 or newer on Linux x86-64")
  }
'
# Use the distribution Qt libraries. Avoid the upstream install scripts which
# otherwise fetch a second Qt and can trigger a large native source build.
npm ci --ignore-scripts --no-fund --no-audit --prefer-offline >&2
mkdir -p .downloads bin
install_release() {
    local archive=".downloads/${1##*/}" digest="$2" dest="node_modules/@nodegui/$3"
    if [[ ! -f "$archive" ]]; then
        curl --fail --silent --show-error --location --retry 2 "$1" -o "$archive.part"
        mv "$archive.part" "$archive"
    fi
    echo "$digest  $archive" | sha256sum --check --status || {
        echo "Bad checksum for $archive. Remove the cached file and rebuild." >&2
        exit 1
    }
    mkdir -p "$dest"
    tar -xzf "$archive" -C "$dest" "./$4"
    local libraries
    libraries=$(ldd "$dest/$4")
    if grep -F 'not found' <<<"$libraries" >&2; then exit 1; fi
}
install_release https://github.com/nodegui/qodejs/releases/download/v24.12.0-rc19-qode/v24.12.0-rc19-qode-linux-x64.tar.gz \
    13e6d6bf6d37c6f2792c672ead8eb1e98b2301a35b2ee72c5c858a07573a1bb0 qode/binaries qode
install_release https://github.com/nodegui/nodegui/releases/download/v0.74.2/nodegui-binary-v0.74.2-linux-x64.tar.gz \
    de01d9d1f5bd970951e5347b734e656181de79f7fd4fea28322a46c4e4785856 nodegui/build/Release nodegui_core.node

node_modules/.bin/coffee -co bin src
cat >bin/calc-gui <<'LAUNCHER'
#!/usr/bin/env bash
set -euo pipefail
here=$(cd -- "$(dirname -- "$0")" && pwd)
exec "$here/../node_modules/@nodegui/qode/binaries/qode" "$here/main.js"
LAUNCHER
chmod +x bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
