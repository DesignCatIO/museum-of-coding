#!/usr/bin/env bash
# Extract only the Quicklisp archives needed by McCLIM's TrueType X11 backend.
set -euo pipefail
cd -- "$(dirname -- "$0")"
mkdir -p .build/{archives,source,cache}
while read -r digest url; do
    file=".build/archives/${url##*/}"
    if [[ ! -f $file ]]; then
        curl --fail --location --silent --show-error --retry 2 "$url" -o "$file.part"
        mv "$file.part" "$file"
    fi
    echo "$digest  $file" | sha256sum --check --quiet
    tar -xzf "$file" -C .build/source --no-same-owner
done < dependencies.lock
