#!/usr/bin/env bash
# Wrap plain Basic for both embedded documents and private test libraries.
set -euo pipefail
name=$(basename "$1" .bas)
printf '%s\n' '<?xml version="1.0" encoding="UTF-8"?>' \
    '<!DOCTYPE script:module PUBLIC "-//OpenOffice.org//DTD OfficeDocument 1.0//EN" "module.dtd">' \
    "<script:module xmlns:script=\"http://openoffice.org/2000/script\" script:name=\"$name\" script:language=\"StarBasic\">"
sed -e 's/\&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' "$1"
echo '</script:module>'
