#!/usr/bin/env bash

log="$HOME/.local/share/Steam/logs/remote_connections.txt"
headset_event='\(frame\) (connected via direct connection|disconnected:)'
disconnect_grace=30
connect_timeout=180
poll_interval=10

idle_limit=$connect_timeout
off_at=""

set_radio() {
  nmcli radio wifi "$1"
  printf 'Wi-Fi radio %s\n' "$1"
}

wifi_is() {
  local devices
  devices=$(LC_ALL=C nmcli -t -f TYPE,STATE device) || return 1
  grep -qE "^wifi:$1" <<<"$devices"
}

follow_headset() {
  tail -n 0 -F "$log" | grep --line-buffered -aoE "$headset_event"
}

last_headset_event() {
  grep -aoE "$headset_event" "$log" | tail -n 1
}

allow_idle_for() {
  idle_limit=$1
  off_at=$((SECONDS + idle_limit))
}

connect_headset() {
  set_radio on
  allow_idle_for "$connect_timeout"
}

exec {headset}< <(follow_headset)

if wifi_is 'connected$'; then
  allow_idle_for "$connect_timeout"
elif [[ $(last_headset_event) == *" connected via direct connection" ]]; then
  connect_headset
else
  set_radio off
fi

while true; do
  event=""
  read_status=0
  if [[ -n $off_at ]]; then
    read -r -t "$poll_interval" -u "$headset" event || read_status=$?
  else
    read -r -u "$headset" event || read_status=$?
  fi
  if ((read_status > 0 && read_status <= 128)); then
    printf 'Stopped following %s\n' "$log" >&2
    exit 1
  fi

  case $event in
  *" connected via direct connection")
    connect_headset
    ;;
  *" disconnected:")
    allow_idle_for "$disconnect_grace"
    ;;
  esac

  if [[ -z $off_at ]]; then
    continue
  fi
  if wifi_is 'connected$'; then
    allow_idle_for "$idle_limit"
  elif ((SECONDS >= off_at)) && ! wifi_is 'connect(ed|ing)'; then
    set_radio off
    off_at=""
  fi
done
