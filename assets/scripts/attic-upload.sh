#!/usr/bin/env bash

queue=$1
store=$2
deferred=$queue-deferred
max_upload_bytes=$((2 * 1024 * 1024 * 1024))
status=0
shopt -s nullglob
for entry in "$queue"/*; do
  name=${entry##*/}
  if [[ ! -L $entry || ! $name =~ ^[0123456789abcdfghijklmnpqrsvwxyz]{32}-[a-zA-Z0-9+._?=-]+$ ]]; then
    printf 'attic upload: ignoring invalid entry %s\n' "$entry" >&2
    status=1
    continue
  fi
  IFS= read -r -d '' target < <(readlink -z -- "$entry") || {
    status=1
    continue
  }
  if [[ $target != "$store/$name" ]]; then
    printf 'attic upload: ignoring invalid target for %s\n' "$entry" >&2
    status=1
    continue
  fi
  deferred_entry=$deferred/$name
  if [[ ! -L $deferred && -d $deferred_entry && ! -L $deferred_entry ]]; then
    continue
  fi
  if ! nar_size=$(nix-store --query --size "$target") || [[ ! $nar_size =~ ^[1-9][0-9]*$ ]]; then
    printf 'attic upload: cannot determine archive size for %s; keeping queued\n' "$target" >&2
    status=1
    continue
  fi
  if ((${#nar_size} > ${#max_upload_bytes})) || ((nar_size > max_upload_bytes)); then
    if [[ -L $deferred ]] || ! mkdir -p -- "$deferred" || ! mkdir -- "$deferred_entry"; then
      printf 'attic upload: cannot mark %s as deferred; keeping queued\n' "$target" >&2
      status=1
    else
      printf 'attic upload: skipped %s (%s bytes exceeds %s-byte automatic-upload limit)\n' "$target" "$nar_size" "$max_upload_bytes"
    fi
    continue
  fi
  if attic push --no-closure homelab:shared "$target"; then
    if ! rm -- "$entry"; then
      printf 'attic upload: cannot remove %s\n' "$entry" >&2
      status=1
    fi
  else
    printf 'attic upload: upload failed for %s\n' "$target" >&2
    status=1
  fi
done
exit "$status"
