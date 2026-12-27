#!/bin/sh
set -eu
cd "$(dirname "$0")"
./build.sh >/dev/null
test_dir=$(mktemp -d "${TMPDIR:-/tmp}/erlang-register-tests.XXXXXXXX")
trap 'rm -rf "$test_dir"' EXIT
ERL_FLAGS="+S 2:2" erlc -Werror -o "$test_dir" test/*.erl
erl +S 2:2 -noshell -pa "$test_dir" "$PWD/bin/ebin" -eval '
    case eunit:test([register_tests, station_tests], [verbose]) of
        ok -> halt(0);
        _ -> halt(1)
    end.'
