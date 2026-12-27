#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
for program in libreoffice zip unzip sed; do
    command -v "$program" >/dev/null || { echo "Missing $program" >&2; exit 1; }
done
export LC_ALL=C TZ=UTC
unset ZIPOPT UNZIP UNZIPOPT
mkdir -p bin
work=$(mktemp -d "$PWD/bin/.build.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
cp -R package "$work/book"
for source in src/*.bas; do
    bash module.sh "$source" > "$work/book/Basic/Standard/$(basename "$source" .bas).xml"
done
(
    cd "$work/book"
    find . -type f -exec chmod 644 {} + -exec touch -t 200001010000 {} +
    zip -qX0 ../Fieldbook.ods mimetype
    zip -qX9 ../Fieldbook.ods META-INF/*.xml *.xml Basic/*.xml Basic/Standard/*.xml Dialogs/*.xml Dialogs/Standard/*.xml
    zip -Tq ../Fieldbook.ods
    unzip -tq ../Fieldbook.ods >/dev/null
)
mv "$work/Fieldbook.ods" bin/
install -m755 calc-gui bin/calc-gui
echo "$PWD/bin/calc-gui"
