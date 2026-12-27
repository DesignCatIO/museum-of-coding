#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
for tool in sbcl curl sha256sum tar; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
./dependencies.sh
export XDG_CACHE_HOME="$PWD/.build/cache"
if ! sbcl --noinform --no-sysinit --no-userinit --non-interactive --load backend.lisp \
        --eval '(asdf:load-system "lambda-stack")' >.build/compile.log 2>&1; then
    cat .build/compile.log >&2
    exit 1
fi
mkdir -p bin
cat > bin/calc-gui <<'LAUNCH'
#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/.."
export XDG_CACHE_HOME="$PWD/.build/cache"
exec sbcl --script start.lisp
LAUNCH
chmod +x bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
