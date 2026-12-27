#!/bin/bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
for tool in gleam erl erlc mix rebar3 curl sha256sum install; do
    command -v "$tool" >/dev/null || { echo "Arcdesk requires $tool" >&2; exit 1; }
done
export XDG_CACHE_HOME="$PWD/.cache" ERL_FLAGS="+S 2:2"
mkdir -p .cache bin
export MIX_HOME="$PWD/.cache/mix" HEX_HOME="$PWD/.cache/hex"
if [[ ! -d $MIX_HOME/archives/hex-2.8.0 ]]; then
    mix local.hex 2.8.0 --force >&2
fi
digest=c9b151faaf2848160d4a9ee9a0313a11d22bb348c32c882e66febc23a872e22e
if ! echo "$digest  .cache/plushie-renderer" | sha256sum -c --status 2>/dev/null; then
    curl --fail --location --retry 3 --output .cache/renderer.part \
        https://github.com/plushie-ui/plushie-rust/releases/download/v0.5.1/plushie-renderer-linux-x86_64
    echo "$digest  .cache/renderer.part" | sha256sum -c >&2
    mv .cache/renderer.part .cache/plushie-renderer
fi
gleam export erlang-shipment >&2
install -m755 .cache/plushie-renderer bin/plushie-renderer
cp -R build/erlang-shipment/. bin/
install -m755 launcher bin/calc-gui
printf '%s/bin/calc-gui\n' "$PWD"
