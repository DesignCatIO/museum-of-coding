#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
exec octave --no-gui -qfH --eval 'f = phase_console (); waitfor (f);'
