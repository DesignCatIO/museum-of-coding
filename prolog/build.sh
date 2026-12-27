#!/bin/sh
set -eu
cd "$(dirname "$0")"
command -v swipl >/dev/null || { echo "SWI-Prolog is required" >&2; exit 1; }
swipl -q -f none --on-error=halt -s tests.pl -g \
  "absolute_file_name(library(pce),_,[file_type(prolog),access(read)]),run_tests" -t halt
mkdir -p bin
cp engine.pl gui.pl bin/
cat >bin/calc-gui <<'LAUNCH'
#!/bin/sh
set -eu
cd "$(dirname "$0")"
exec swipl -q -f none --on-error=halt -s gui.pl -g gui:main -t halt
LAUNCH
chmod +x bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
