#!/usr/bin/env bash
# Check every .wren file in a Bialet app without running it.
#
#   bash scripts/check.sh [app-dir]      # default: .
#
# For each file it runs `bialet -t <file> <app-dir>`, which compiles the Wren
# (including local imports) and parses every backtick SQL literal with SQLite.
# Nothing is executed and no migration is recorded. `_tests/` is skipped: test
# files need the runner's prelude, so `bialet -t` rejects them by design.
#
# Exit codes: 0 all files pass, 1 at least one file fails, 2 bad usage or a
# missing binary/directory.

set -uo pipefail

app=${1:-.}

if ! command -v bialet >/dev/null 2>&1; then
  echo "bialet is not on PATH. Install it first: https://bialet.dev/installation.html" >&2
  exit 2
fi

if [ ! -d "$app" ]; then
  echo "not a directory: $app" >&2
  exit 2
fi

checked=0
failed=0
list=$(mktemp "${TMPDIR:-/tmp}/bialet-check.XXXXXX") || exit 2
trap 'rm -f "$list"' EXIT

find "$app" \( -name .git -o -name _tests -o -name node_modules \) -prune \
  -o -name '*.wren' -type f -print | sort >"$list"

while IFS= read -r file; do
  [ -n "$file" ] || continue
  checked=$((checked + 1))
  if output=$(bialet -t "$file" "$app" 2>&1); then
    continue
  fi
  failed=$((failed + 1))
  printf '\nFAIL %s\n' "$file" >&2
  printf '%s\n' "$output" | sed 's/^/  /' >&2
done <"$list"

if [ "$checked" -eq 0 ]; then
  echo "no .wren files under $app" >&2
  exit 1
fi

if [ "$failed" -ne 0 ]; then
  echo "" >&2
  echo "$failed of $checked files failed." >&2
  exit 1
fi

echo "ok: $checked files checked"
