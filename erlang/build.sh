#!/bin/sh
set -eu
cd "$(dirname "$0")"
for tool in erl erlc; do
    command -v "$tool" >/dev/null || { echo "Missing $tool (Erlang/OTP)" >&2; exit 1; }
done
erl +S 2:2 -noshell -eval '
    case code:which(wx) of
        non_existing -> io:format(standard_error, "Missing Erlang/OTP wx~n", []), halt(1);
        _ -> halt(0)
    end.'
mkdir -p bin/ebin
ERL_FLAGS="+S 2:2" erlc -Werror -o bin/ebin src/*.erl
cat > bin/calc-gui <<'LAUNCH'
#!/bin/sh
set -eu
cd "$(dirname "$0")"
exec erl +S 2:2 -noshell -pa "$PWD/ebin" -s beam32 main
LAUNCH
chmod +x bin/calc-gui
printf '%s\n' "$PWD/bin/calc-gui"
