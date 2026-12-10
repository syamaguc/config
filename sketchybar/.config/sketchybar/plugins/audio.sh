#!/bin/bash
source "$(dirname "$0")/common.sh"
settings() { open 'x-apple.systempreferences:com.apple.Sound-Settings.extension'; }
if ! command -v SwitchAudioSource >/dev/null 2>&1; then
  [[ "${SENDER:-}" != mouse.clicked ]] || settings
  sketchybar --set audio label='Sound' icon='󰓃'
  exit 0
fi
if [[ "${SENDER:-}" == mouse.clicked ]]; then
  if [[ "${BUTTON:-left}" == right ]]; then settings; exit 0; fi
  # Cycle through available output devices (not Bluetooth pairing).
  SwitchAudioSource -t output -n >/dev/null 2>&1 || settings
fi
output="$(SwitchAudioSource -t output -c 2>/dev/null)"
case "$output" in
  *XM5*|*Headphone*|*AirPods*|*headphone*) icon='󰋋';;
  *Display*|*HDMI*|*Monitor*) icon='󰍹';;
  *) icon='󰓃';;
esac
sketchybar --set audio label="${output:-Sound}" icon="$icon"
