#!/usr/bin/env bash
set -euo pipefail

declared="$1"
target="$2"
dir="${target%/*}"
merge='if length == 1 then .[0]
  elif length == 2 and (.[0] | type) == "object" then .[0] * .[1]
  else error("not a single JSON object") end'

mkdir -p -- "$dir"

if [[ -e $target ]]; then
  if ! merged="$(jq -s "$merge" -- "$target" "$declared")"; then
    echo "qtengine-config: $target is not a single JSON object; leaving it unchanged" >&2
    exit 0
  fi
else
  merged="$(jq . -- "$declared")"
fi

tmp="$(mktemp -- "$dir/.config.json.XXXXXXXX")"
trap 'rm -f -- "$tmp"' EXIT
printf '%s\n' "$merged" >"$tmp"
chmod 644 -- "$tmp"
mv -f -- "$tmp" "$target"
trap - EXIT
