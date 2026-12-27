#!/bin/sh
set -eu
cd "$(dirname "$0")"
for tool in mix elixir erl; do
  command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
export ERL_FLAGS="${ERL_FLAGS:-+S 2:2}"
elixir -e 'unless Code.ensure_loaded?(:wx), do: raise("Install erlang-wx")'
MIX_ENV=prod mix compile --warnings-as-errors >&2
mkdir -p bin
cat > bin/calc-gui <<'LAUNCH'
#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
export ERL_FLAGS="${ERL_FLAGS:-+S 2:2}"
exec elixir -pa _build/prod/lib/ledger/ebin -e 'Ledger.run()'
LAUNCH
chmod +x bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
