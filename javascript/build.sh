#!/bin/sh
set -eu
cd "$(dirname "$0")"
for tool in node npm; do
  command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
npm ci --no-fund --no-audit --prefer-offline >&2
node node_modules/electron/install.js >&2
if ! test -x node_modules/electron/dist/electron; then
  echo 'Local Electron executable missing' >&2
  exit 1
fi
for file in main.cjs engine.js scratchpad.js renderer.js; do
  node --check "$file"
done
test -s index.html && test -s style.css || { echo 'Missing window resources' >&2; exit 1; }
mkdir -p bin
cat > bin/calc-gui <<'LAUNCHER'
#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
set --
if [ "${XDG_SESSION_TYPE:-}" = x11 ]; then
  set -- --ozone-platform=x11
fi
exec ./node_modules/electron/dist/electron "$@" "$PWD"
LAUNCHER
chmod +x bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
