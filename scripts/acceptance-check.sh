#!/bin/sh
set -eu

# Resolve the repository root relative to this script's location.
script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd)
readme="$repo_root/README.md"

if [ ! -f "$readme" ]; then
    printf 'acceptance-check: README.md not found at %s\n' "$readme" >&2
    exit 1
fi

if ! grep -q 'HoldemAI' "$readme"; then
    printf 'acceptance-check: README.md does not contain HoldemAI\n' >&2
    exit 1
fi

printf 'acceptance-check: OK\n'
exit 0