#!/usr/bin/env bash

set -euo pipefail
export LC_ALL=C

SINK="@DEFAULT_AUDIO_SINK@"
STEP="5%"

case "${1:-status}" in
status)
  if ! output="$(wpctl get-volume "$SINK" 2>/dev/null)"; then
    echo "󰖁 N/A"
    exit 0
  fi

  volume=$(awk '{printf "%.0f", $2 * 100}' <<<"$output")

  if [[ "$output" == *"[MUTED]"* ]]; then
    echo "󰝟 ${volume}%"
  elif ((volume == 0)); then
    echo "󰕿 ${volume}%"
  elif ((volume < 50)); then
    echo "󰖀 ${volume}%"
  else
    echo "󰕾 ${volume}%"
  fi
  ;;

up)
  wpctl set-volume "$SINK" "${STEP}+" --limit 1.0
  ;;

down)
  wpctl set-volume "$SINK" "${STEP}-"
  ;;

mute)
  wpctl set-mute "$SINK" toggle
  ;;

*)
  echo "Usage: $0 [status|up|down|mute]"
  exit 1
  ;;
esac
