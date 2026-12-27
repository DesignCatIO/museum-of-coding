#!/bin/sh
set -eu
cd "$(dirname "$0")"
perl -MTk=804.036 -e 'use v5.36'
perl -Ilib -c desk-tape.pl
prove -l t/parser.t t/session.t >&2
mkdir -p bin/lib/DeskTape
for file in Parser Session Window; do
    install -m 644 "lib/DeskTape/$file.pm" bin/lib/DeskTape/
done
install -m 755 desk-tape.pl bin/calc-gui
printf '%s/bin/calc-gui\n' "$(pwd -P)"
