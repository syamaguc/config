#!/bin/bash
source "$(dirname "$0")/common.sh"
state="$(pmset -g batt 2>/dev/null)"
value="$(printf '%s\n' "$state" | grep -Eo '[0-9]+%' | head -n 1 | tr -d '%')"
if ! [[ "$value" =~ ^[0-9]+$ ]]; then
  sketchybar --set "$NAME" drawing=off; exit 0
fi
color="$GREEN"
if [[ "$state" == *'AC Power'* ]]; then icon=''
elif ((value >= 90)); then icon=''
elif ((value >= 60)); then icon=''
elif ((value >= 30)); then icon=''
elif ((value >= 15)); then icon=''; color="$YELLOW"
else icon=''; color="$RED"; fi
sketchybar --set "$NAME" drawing=on icon="$icon" icon.color="$color" label="$value%"
