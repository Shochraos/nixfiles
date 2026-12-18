#!/usr/bin/env bash
set -euo pipefail

declared="$1"
target="$2"
dir="$(dirname -- "$target")"
merge='if length == 1 then .[0]
  elif length == 2 and ((.[0] | type) == "object" or .[0] == null) then (.[0] // {}) * .[1]
  else error("not a single JSON object") end'

mkdir -p -- "$dir"

if [[ -e $target ]]; then
  if ! merged="$(jq -S -s "$merge" -- "$target" "$declared")"; then
    echo "qtengine-config: could not read $target as a single JSON object; leaving it unchanged" >&2
    exit 0
  fi
else
  merged="$(jq -S . -- "$declared")"
fi

tmp="$(mktemp -- "$dir/.config.json.XXXXXXXX")"
trap 'rm -f -- "$tmp"' EXIT
printf '%s\n' "$merged" >"$tmp"
if [[ -f $target && ! -L $target ]] && cmp -s -- "$tmp" "$target"; then
  exit 0
fi
chmod 644 -- "$tmp"
mv -fT -- "$tmp" "$target"
trap - EXIT
