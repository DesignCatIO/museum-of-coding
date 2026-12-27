#!/bin/sh
set -eu
cd "$(dirname "$0")"
export CGO_ENABLED=1
mkdir -p bin
go build -p 2 -mod=readonly -buildvcs=false -trimpath -o bin/calc-gui .
printf '%s/bin/calc-gui\n' "$PWD"
