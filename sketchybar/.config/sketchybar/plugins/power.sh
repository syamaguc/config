#!/bin/bash
source "$(dirname "$0")/common.sh"
case "${SENDER:-}:${NAME:-}" in
  mouse.exited.global:power) sketchybar --set power popup.drawing=off;;
  mouse.clicked:power) sketchybar --set volume popup.drawing=off --set power popup.drawing=toggle;;
  mouse.clicked:power.lock)
    sketchybar --set power popup.drawing=off
    if command -v skhd >/dev/null; then skhd -k 'ctrl + cmd - q'
    else osascript -e 'tell application "System Events" to keystroke "q" using {control down, command down}'; fi;;
  mouse.clicked:power.sleep)
    sketchybar --set power popup.drawing=off; pmset sleepnow;;
  mouse.clicked:power.restart|mouse.clicked:power.shutdown)
    sketchybar --set power popup.drawing=off
    if [[ "$NAME" == power.restart ]]; then action=restart; title=Restart
    else action='shut down'; title=Shutdown; fi
    # Explicit confirmation; no sudo, no force shutdown.
    osascript -e "display dialog "$title this Mac?" buttons {"Cancel", "$title"} default button "Cancel" cancel button "Cancel"" >/dev/null 2>&1 || exit 0
    osascript -e "tell application "System Events" to $action";;
esac
