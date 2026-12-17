#!/bin/bash
source "$(dirname "$0")/common.sh"
focused=${FOCUSED:-}
if [[ -z "$focused" ]]; then
  focused=$(aerospace list-workspaces --focused 2>/dev/null) || exit 0
fi
selected=off
[[ "${NAME#space.}" != "$focused" ]] || selected=on
sketchybar --set "$NAME" icon.highlight="$selected" background.drawing="$selected"
