#!/bin/bash
source "$(dirname "$0")/common.sh"
settings() { open 'x-apple.systempreferences:com.apple.Sound-Settings.extension'; }
case "${SENDER:-}:${NAME:-}" in
  mouse.exited.global:volume) sketchybar --set volume popup.drawing=off; exit 0;;
  mouse.clicked:volume)
    case "${BUTTON:-left}" in
      right) settings; exit 0;;
      other) osascript -e 'set volume output muted (not (output muted of (get volume settings)))' >/dev/null 2>&1 || settings;;
      *) sketchybar --set power popup.drawing=off --set volume popup.drawing=toggle;;
    esac;;
  mouse.clicked:volume.slider)
    value="${PERCENTAGE:-}"
    if [[ "$value" =~ ^[0-9]{1,3}$ ]] && ((10#$value <= 100)); then
      osascript -e "set volume output volume $((10#$value))" >/dev/null 2>&1 || settings
    fi;;
esac
# Read mute as well as volume. Some digital outputs expose neither control.
state="$(osascript -e 'set v to get volume settings' -e 'return (output volume of v as text) & ":" & (output muted of v as text)' 2>/dev/null)"
value="${state%%:*}"; muted="${state##*:}"
if ! [[ "$value" =~ ^[0-9]{1,3}$ ]] || ((10#$value > 100)); then
  sketchybar --set volume icon='󰖁' label='N/A' --set volume.slider drawing=off
  exit 0
fi
value=$((10#$value))
if [[ "$muted" == true ]] || ((value == 0)); then icon='󰝟'
elif ((value < 35)); then icon='󰕿'
elif ((value < 65)); then icon='󰖀'
else icon='󰕾'; fi
sketchybar --set volume icon="$icon" label="$value%" \
  --set volume.slider drawing=on slider.percentage="$value"
