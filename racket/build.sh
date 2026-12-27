#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
for tool in racket raco; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
raco make main.rkt
mkdir -p bin
cat > bin/calc-gui <<'LAUNCH'
#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/.."
exec racket main.rkt
LAUNCH
chmod +x bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
