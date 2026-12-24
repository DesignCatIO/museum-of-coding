#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

# Use the Linux distribution's Tk build for desktop font support.
mkdir -p .build
uv run --frozen --python "${PYCALC_PYTHON:-/usr/bin/python3}" \
    python -m PyInstaller --noconfirm --clean --log-level WARN \
    --onefile --windowed --hidden-import PIL._tkinter_finder --name calc-gui --specpath .build \
    --workpath .build/work --distpath bin pycalc.py
printf 'Built %s/bin/calc-gui\n' "$PWD"
