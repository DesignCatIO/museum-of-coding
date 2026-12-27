#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname -- "$0")"
for tool in ruby bundle pkg-config; do
  command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
pkg-config --print-errors --exists 'gtk4 >= 4.12' gobject-introspection-1.0
export BUNDLE_GEMFILE="$PWD/Gemfile" BUNDLE_PATH="$PWD/vendor/bundle"
export BUNDLE_FROZEN=true BUNDLE_USER_HOME="$PWD/.bundle"
bundle check >/dev/null || bundle install --jobs=2 >&2
for file in main.rb lib/*.rb; do ruby -c "$file" >/dev/null; done
mkdir -p bin
cat > bin/calc-gui <<'LAUNCH'
#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname -- "$0")/.."
export BUNDLE_GEMFILE="$PWD/Gemfile" BUNDLE_PATH="$PWD/vendor/bundle"
export BUNDLE_FROZEN=true BUNDLE_USER_HOME="$PWD/.bundle"
exec ruby -rbundler/setup main.rb
LAUNCH
chmod +x bin/calc-gui
printf '%s\n' "$PWD/bin/calc-gui"
