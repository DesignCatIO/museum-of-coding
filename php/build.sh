#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
command -v php >/dev/null || { echo "PHP CLI required" >&2; exit 1; }
php -n -d extension=ffi -d ffi.enable=true -r '
    if (PHP_VERSION_ID < 80400) { throw new RuntimeException("PHP 8.4 or newer required"); }
    require "src/Gtk.php";
    new Summa\Gtk();
'
for source in src/*.php; do
    php -n -l "$source" >/dev/null
done
php -n tests/run.php >&2
mkdir -p bin/runtime
cp src/*.php src/gtk.h src/summa.css bin/runtime/
cat > bin/calc-gui <<'LAUNCH'
#!/usr/bin/env bash
set -euo pipefail
exec php -n -d extension=ffi -d ffi.enable=true "$(dirname -- "$0")/runtime/Summa.php"
LAUNCH
chmod +x bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
