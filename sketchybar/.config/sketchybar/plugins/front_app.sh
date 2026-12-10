#!/bin/bash
source "$(dirname "$0")/common.sh"
if [[ "${SENDER:-}" == front_app_switched && -n "${INFO:-}" ]]; then
  label="$INFO"
else
  label="$(yabai -m query --windows --window 2>/dev/null | jq -r '.app // empty' 2>/dev/null)"
fi
sketchybar --set "$NAME" label="${label:-}"
