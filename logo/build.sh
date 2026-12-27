#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
command -v ucblogo >/dev/null || { echo 'Install ucblogo with wxWidgets first.' >&2; exit 1; }
mkdir -p bin
cp verify.lg bin/
cat engine.lg canvas.lg app.lg >bin/turtle.lg
cat >bin/calc-gui <<'RUN'
#!/usr/bin/env bash
set -euo pipefail
here=$(cd -- "$(dirname -- "$0")" && pwd)
if [[ ${1:-} == --verify-canvas ]]; then
  exec ucblogo "$here/verify.lg" "$here/turtle.lg"
fi
exec ucblogo "$here/turtle.lg"
RUN
chmod +x bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
