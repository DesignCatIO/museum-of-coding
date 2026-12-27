#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"

for tool in odin clang; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done

binding="$(odin root)/vendor/raylib"
library=/usr/lib/libraylib.so.620
for file in "$binding/raylib.odin" "$library" /usr/share/fonts/TTF/DejaVuSans-Bold.ttf; do
    [[ -r "$file" ]] || { echo "Missing $file" >&2; exit 1; }
done

# Arch's Odin package ships LFS pointers in vendor/raylib/linux. Overlay
# just this collection, preserving the compiler's bindings byte for byte.
mkdir -p bin .build/vendor/raylib/linux
cp "$binding"/*.odin .build/vendor/raylib/
ln -sf "$library" .build/vendor/raylib/linux/
odin build . -thread-count:2 -collection:vendor="$PWD/.build/vendor" \
    -define:RAYLIB_SHARED=true -out:bin/calc-gui
printf '%s\n' "$PWD/bin/calc-gui"
