#!/bin/bash
source "$(dirname "$0")/common.sh"
case "${SELECTED:-false}" in
  true|on) selected=on;;
  *) selected=off;;
esac
sketchybar --set "$NAME" icon.highlight="$selected" background.drawing="$selected"
