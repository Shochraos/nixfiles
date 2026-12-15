#!/usr/bin/env bash
set -euo pipefail

readonly max_look=2000
readonly look_step=50
readonly look_pause=0.008
readonly max_hold_ms=10000
readonly hold_poll_ms=200
readonly int_pattern='^-?(0|[1-9][0-9]{0,8})$'
readonly address_pattern='^0x[0-9a-f]+$'
readonly key_pattern='^([A-Za-z]+\+)*[A-Za-z0-9]+$'

state_dir="${XDG_RUNTIME_DIR:?XDG_RUNTIME_DIR is not set}/game-input"
export DOTOOL_PIPE="${DOTOOL_PIPE:-$XDG_RUNTIME_DIR/dotool-pipe}"

usage() {
  cat >&2 <<'EOF'
usage: game-input status
       game-input focus <address>
       game-input click-at <x> <y> [--window <address> --image <W>x<H>] [--button left|right|middle]
       game-input look <dx> <dy>
       game-input key <key>
       game-input hold <key> <seconds>
       game-input release-all
EOF
  exit 64
}

refuse() {
  printf 'refused: %s\n' "$*" >&2
  exit 2
}

fail() {
  printf 'game-input: %s\n' "$*" >&2
  exit 1
}

send() {
  printf '%s\n' "$@" | dotoolc || fail "dotoold is not reading $DOTOOL_PIPE"
}

judge_window() {
  local json=$1 entry
  local -a environ
  window_class=""
  window_pid=""
  verdict=no
  if ! window_class=$(jq -r '.class | strings' <<<"$json" 2>/dev/null) ||
    ! window_pid=$(jq -r '.pid | numbers' <<<"$json" 2>/dev/null); then
    reason="cannot parse the window description"
    return
  fi
  if [[ -z $window_class && -z $window_pid ]]; then
    reason="no focused window"
    return
  fi
  if [[ $window_class == steam ]]; then
    verdict=yes
    reason="Steam client"
    return
  fi
  if [[ ! $window_pid =~ ^[1-9][0-9]*$ ]]; then
    reason="window has no process id"
    return
  fi
  if ! mapfile -d '' -t environ 2>/dev/null <"/proc/$window_pid/environ"; then
    reason="cannot read /proc/$window_pid/environ"
    return
  fi
  for entry in "${environ[@]}"; do
    case $entry in
    SteamAppId=?* | SteamGameId=?*)
      verdict=yes
      reason="Steam game ($entry)"
      return
      ;;
    esac
  done
  reason="neither the Steam client nor a process with SteamAppId or SteamGameId"
}

judge_focused_window() {
  local json
  if ! json=$(hyprctl -j activewindow 2>/dev/null); then
    window_class=""
    window_pid=""
    verdict=no
    reason="cannot query the focused window"
    focused_json=""
    return
  fi
  focused_json=$json
  judge_window "$json"
}

guard() {
  judge_focused_window
  [[ $verdict == yes ]] || refuse "$reason"
}

window_by_address() {
  local clients
  clients=$(hyprctl -j clients 2>/dev/null) || return 1
  jq -ce --arg address "$1" 'map(select(.address == $address)) | first' <<<"$clients" 2>/dev/null
}

require_allowed_window() {
  local address=$1
  target_json=$(window_by_address "$address") || refuse "no window with address $address"
  judge_window "$target_json"
  [[ $verdict == yes ]] || refuse "$reason"
}

read_geometry() {
  local geometry
  geometry=$(jq -r '"\(.at[0]) \(.at[1]) \(.size[0]) \(.size[1])"' <<<"$1" 2>/dev/null) ||
    refuse "cannot read the window geometry"
  read -r window_x window_y window_w window_h <<<"$geometry"
  local value
  for value in "$window_x" "$window_y" "$window_w" "$window_h"; do
    [[ $value =~ $int_pattern ]] || refuse "cannot read the window geometry"
  done
  ((window_w > 0 && window_h > 0)) || refuse "the window has no area"
}

validate_key() {
  [[ $1 =~ $key_pattern ]] || usage
  local part
  local -a parts
  IFS=+ read -ra parts <<<"${1,,}"
  for part in "${parts[@]}"; do
    case $part in
    super | leftmeta | rightmeta) refuse "super and meta keys reach desktop shortcuts" ;;
    esac
  done
}

now_ms() {
  local micros=${EPOCHREALTIME//[!0-9]/}
  now=$((10#$micros / 1000))
}

pause_ms() {
  sleep "$(printf '%d.%03d' $(($1 / 1000)) $(($1 % 1000)))" &
  sleep_pid=$!
  wait "$sleep_pid"
  sleep_pid=""
}

cmd_status() {
  (($# == 0)) || usage
  local daemon=inactive
  judge_focused_window
  if systemctl --user is-active --quiet dotoold.service 2>/dev/null; then
    daemon=active
  fi
  printf 'window=%s pid=%s allowed=%s reason=%s\n' "${window_class:-none}" "${window_pid:-none}" "$verdict" "$reason"
  printf 'daemon=%s\n' "$daemon"
}

cmd_focus() {
  (($# == 1)) || usage
  local address=$1 focused
  [[ $address =~ $address_pattern ]] || usage
  require_allowed_window "$address"
  hyprctl dispatch "hl.dsp.focus({ window = 'address:$address' })" >/dev/null 2>&1 ||
    fail "hyprctl dispatch failed"
  focused=$(hyprctl -j activewindow 2>/dev/null | jq -r '.address // empty' 2>/dev/null) ||
    fail "cannot query the focused window after focusing"
  [[ $focused == "$address" ]] || fail "focus did not move to $address"
}

cmd_click_at() {
  (($# >= 2)) || usage
  local x=$1 y=$2 address="" image="" button=left
  shift 2
  while (($# > 0)); do
    (($# >= 2)) || usage
    case $1 in
    --window) address=$2 ;;
    --image) image=$2 ;;
    --button) button=$2 ;;
    *) usage ;;
    esac
    shift 2
  done
  [[ $x =~ $int_pattern && $y =~ $int_pattern ]] || usage
  case $button in left | right | middle) ;; *) usage ;; esac
  local image_w=0 image_h=0
  if [[ -n $address || -n $image ]]; then
    [[ $address =~ $address_pattern ]] || usage
    [[ $image =~ ^([1-9][0-9]{0,4})x([1-9][0-9]{0,4})$ ]] || usage
    image_w=${BASH_REMATCH[1]}
    image_h=${BASH_REMATCH[2]}
  fi

  guard
  local rect_json=$focused_json gx=$x gy=$y
  if [[ -n $address ]]; then
    ((x >= 0 && x < image_w && y >= 0 && y < image_h)) || refuse "($x, $y) lies outside the ${image}"
    require_allowed_window "$address"
    rect_json=$target_json
    read_geometry "$rect_json"
    gx=$((window_x + x * window_w / image_w))
    gy=$((window_y + y * window_h / image_h))
  else
    read_geometry "$rect_json"
  fi
  ((gx >= window_x && gx < window_x + window_w && gy >= window_y && gy < window_y + window_h)) ||
    refuse "($gx, $gy) lies outside the window"

  hyprctl dispatch "hl.dsp.cursor.move({ x = $gx, y = $gy })" >/dev/null 2>&1 ||
    fail "hyprctl dispatch failed"
  local position
  position=$(hyprctl -j cursorpos 2>/dev/null | jq -r '"\(.x) \(.y)"' 2>/dev/null) ||
    fail "cannot read the cursor position"
  [[ $position == "$gx $gy" ]] || fail "cursor is at $position, not at $gx $gy"
  guard
  send "click $button"
}

cmd_look() {
  (($# == 2)) || usage
  local dx=$1 dy=$2
  [[ $dx =~ $int_pattern && $dy =~ $int_pattern ]] || usage
  local ax=${dx#-} ay=${dy#-}
  ((ax <= max_look && ay <= max_look)) || refuse "look is limited to $max_look units per axis"
  guard
  local longest=$((ax > ay ? ax : ay))
  local steps=$(((longest + look_step - 1) / look_step)) i
  for ((i = 1; i <= steps; i++)); do
    send "mousemove $((dx * i / steps - dx * (i - 1) / steps)) $((dy * i / steps - dy * (i - 1) / steps))"
    ((i == steps)) || sleep "$look_pause"
  done
}

cmd_key() {
  (($# == 1)) || usage
  validate_key "$1"
  guard
  send "key $1"
}

release_held() {
  if [[ -n ${sleep_pid-} ]]; then
    kill "$sleep_pid" 2>/dev/null || true
  fi
  printf 'keyup %s\n' "$held_key" | dotoolc >/dev/null 2>&1 || true
  rm -f -- "$hold_record"
}

cmd_hold() {
  (($# == 2)) || usage
  validate_key "$1"
  [[ $2 =~ ^([0-9]{1,6})(\.([0-9]{1,3}))?$ ]] || usage
  local fraction="${BASH_REMATCH[3]}000"
  local duration_ms=$((10#${BASH_REMATCH[1]} * 1000 + 10#${fraction:0:3}))
  ((duration_ms > 0)) || usage
  ((duration_ms <= max_hold_ms)) || refuse "hold is limited to $((max_hold_ms / 1000)) seconds"
  guard

  held_key=$1
  hold_record="$state_dir/hold-$$"
  sleep_pid=""
  mkdir -p -- "$state_dir"
  chmod 700 -- "$state_dir"
  trap release_held EXIT
  trap 'exit 129' HUP
  trap 'exit 130' INT
  trap 'exit 143' TERM
  printf '%s\n' "$held_key" >"$hold_record"
  send "keydown $held_key"

  local deadline left
  now_ms
  deadline=$((now + duration_ms))
  while now_ms && left=$((deadline - now)) && ((left > 0)); do
    pause_ms $((left < hold_poll_ms ? left : hold_poll_ms))
    judge_focused_window
    [[ $verdict == yes ]] || refuse "focus left the game during the hold: $reason"
  done
}

cmd_release_all() {
  (($# == 0)) || usage
  local record pid key
  local -a lines=()
  shopt -s nullglob
  for record in "$state_dir"/hold-*; do
    pid=${record##*/hold-}
    if [[ $pid =~ ^[1-9][0-9]*$ ]] && [[ $(tr '\0' ' ' <"/proc/$pid/cmdline" 2>/dev/null) == *game-input* ]]; then
      kill -TERM "$pid" 2>/dev/null || true
    fi
    if read -r key <"$record" 2>/dev/null && [[ $key =~ $key_pattern ]]; then
      lines+=("keyup $key")
    fi
    rm -f -- "$record"
  done
  shopt -u nullglob
  lines+=("buttonup left" "buttonup right" "buttonup middle")
  send "${lines[@]}"
}

main() {
  (($# >= 1)) || usage
  local command=$1
  shift
  case $command in
  status) cmd_status "$@" ;;
  focus) cmd_focus "$@" ;;
  click-at) cmd_click_at "$@" ;;
  look) cmd_look "$@" ;;
  key) cmd_key "$@" ;;
  hold) cmd_hold "$@" ;;
  release-all) cmd_release_all "$@" ;;
  *) usage ;;
  esac
}

main "$@"
