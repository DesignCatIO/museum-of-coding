#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
command -v emacs >/dev/null || { echo 'Missing GNU Emacs' >&2; exit 1; }
emacs -Q --batch --eval '
(unless (and (version<= "29.1" emacs-version) (fboundp (quote x-create-frame)))
  (error "GNU Emacs 29.1+ with X support required"))'
mkdir -p bin
cp lambda-rpn.el lambda-rpn-mode.el bin/
(
  cd bin
  emacs -Q --batch -L . --eval '(setq byte-compile-error-on-warn t)' \
    -f batch-byte-compile lambda-rpn.el lambda-rpn-mode.el
)
install -m 755 launch.sh bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
