#!/bin/sh
set -eu
cd "$(dirname "$0")"
command -v Rscript >/dev/null || { echo 'Rscript is required' >&2; exit 1; }
Rscript --vanilla -e '
    if (!capabilities("tcltk") || !nzchar(system.file(package = "tcltk")))
        stop("R with tcltk is required")
'
Rscript --vanilla tests/engine.R >&2
Rscript --vanilla tests/session.R >&2
mkdir -p bin
install -m 644 engine.R session.R window.R main.R bin/
cat > bin/calc-gui <<'SH'
#!/bin/sh
set -eu
cd "$(dirname "$0")"
exec Rscript --vanilla main.R
SH
chmod +x bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
