#!/usr/bin/env bash
set -euo pipefail
dir=$(cd -- "$(dirname -- "$0")" && pwd)
exec emacs -Q --no-splash -T "Lambda · Scientific RPN" \
  -bg '#171923' -fg '#ffffff' -L "$dir" -l lambda-rpn-mode \
  -f lambda-rpn-launch "$@"
