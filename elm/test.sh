#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
export ELM_HOME="$PWD/.elm-home" GHCRTS=-N2 PATH="$PWD/node_modules/.bin:$PATH"
# elm-test revision17 starts one worker per CPU and has no jobs flag.
exec node -e 'const os = require("node:os"); const cpus = os.cpus().slice(0,2);
    os.cpus = () => cpus; require("./node_modules/elm-test/bin/elm-test")' elm-test
