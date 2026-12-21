#!/usr/bin/env bash

log="$HOME/.local/share/Steam/logs/remote_connections.txt"
disconnect_grace=30
connect_timeout=180
poll_interval=10

idle_limit=$connect_timeout
off_at=""

set_radio() {
  nmcli radio wifi "$1"
  printf 'Wi-Fi radio %s\n' "$1"
}

wifi_connected() {
  local devices
  devices=$(LC_ALL=C nmcli -t -f TYPE,STATE device) || return 1
  grep -qx 'wifi:connected' <<<"$devices"
}

headset_events() {
  tail -n 0 -F "$log" |
    grep --line-buffered -aoE '\(frame\) (connected via direct connection|disconnected:)'
}

allow_idle_for() {
  idle_limit=$1
  off_at=$((SECONDS + idle_limit))
}

if wifi_connected; then
  allow_idle_for "$connect_timeout"
else
  set_radio off
fi

while true; do
  event=""
  read_status=0
  if [[ -n $off_at ]]; then
    read -r -t "$poll_interval" event || read_status=$?
  else
    read -r event || read_status=$?
  fi
  if ((read_status > 0 && read_status <= 128)); then
    printf 'Stopped following %s\n' "$log" >&2
    exit 1
  fi

  case $event in
  *" connected via direct connection")
    set_radio on
    allow_idle_for "$connect_timeout"
    ;;
  *" disconnected:")
    allow_idle_for "$disconnect_grace"
    ;;
  esac

  if [[ -z $off_at ]]; then
    continue
  fi
  if wifi_connected; then
    allow_idle_for "$idle_limit"
  elif ((SECONDS >= off_at)); then
    set_radio off
    off_at=""
  fi
done < <(headset_events)
