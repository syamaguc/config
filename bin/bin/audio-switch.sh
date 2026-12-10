#!/usr/bin/env bash

set -euo pipefail

# =============================================================================
# SETTINGS
# =============================================================================

# Replace with your display sink name
DISPLAY_SINK="alsa_output.pci-0000_01_00.1.pro-output-3"

BT_MAC="80:99:E7:ED:93:08"
BT_PREFIX="bluez_output.${BT_MAC//:/_}."

# Nerd Font icons
ICON_DISPLAY="󰍹"
ICON_HEADPHONE="󰋋"

# =============================================================================
# FUNCTIONS
# =============================================================================

get_headphone_sink() {
  pactl list sinks short | awk -v prefix="$BT_PREFIX" '
        index($2, prefix) == 1 && !found {
            print $2
            found = 1
        }
    '
}

get_current_sink() {
  pactl get-default-sink
}

notify() {
  notify-send -a "Audio" "$1" "$2" || true
}

switch_sink() {
  local target="$1"

  pactl set-default-sink "$target"

  # Move existing playback streams
  while read -r stream _; do
    [[ -n "$stream" ]] || continue
    pactl move-sink-input "$stream" "$target" || true
  done < <(pactl list sink-inputs short)
}

connect_headphone() {
  bluetoothctl power on >/dev/null

  if [[ -z "$(get_headphone_sink)" ]]; then
    bluetoothctl --timeout 15 connect "$BT_MAC" \
      >/dev/null || true
  fi

  # Wait until PipeWire recognizes the headphones
  for ((i = 0; i < 30; i++)); do
    if [[ -n "$(get_headphone_sink)" ]]; then
      return 0
    fi
    sleep 0.5
  done

  notify "Bluetooth" "WH-1000XM5 connection failed"
  return 1
}

use_headphone() {
  connect_headphone || return 1

  local sink
  sink="$(get_headphone_sink)"

  switch_sink "$sink"
  notify "Audio output" "WH-1000XM5"
}

use_display() {
  switch_sink "$DISPLAY_SINK"
  notify "Audio output" "Display"
}

# =============================================================================
# MAIN
# =============================================================================

case "${1:-toggle}" in
toggle)
  if [[ "$(get_current_sink)" == "$BT_PREFIX"* ]]; then
    use_display
  else
    use_headphone
  fi
  ;;

headphone)
  use_headphone
  ;;

display)
  use_display
  ;;

disconnect)
  use_display
  bluetoothctl disconnect "$BT_MAC"
  ;;

status)
  case "$(get_current_sink)" in
  "$BT_PREFIX"*)
    echo "$ICON_HEADPHONE XM5"
    ;;
  "$DISPLAY_SINK")
    echo "$ICON_DISPLAY Display"
    ;;
  *)
    echo "󰕾 Other"
    ;;
  esac
  ;;

*)
  echo "Usage: $0 [toggle|headphone|display|disconnect|status]"
  exit 1
  ;;
esac
