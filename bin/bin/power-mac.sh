#!/bin/bash
set -euo pipefail

MENU="$HOME/bin/choose-menu"

choice=$(
  printf '%s\n' \
    "Lock" \
    "Sleep" \
    "Logout" \
    "Restart" \
    "Shutdown" |
    "$MENU" -n 5 -p "Power"
) || exit 0

case "$choice" in
Lock)
  /opt/homebrew/bin/skhd -k "ctrl + cmd - q"
  ;;
Sleep)
  /usr/bin/pmset sleepnow
  ;;
Logout | Restart | Shutdown)
  confirm=$(
    printf 'Cancel\nYes\n' |
      "$MENU" -n 2 -p "Confirm $choice"
  ) || exit 0

  [[ "$confirm" == "Yes" ]] || exit 0

  case "$choice" in
  Logout)
    osascript -e 'tell application "System Events" to log out'
    ;;
  Restart)
    osascript -e 'tell application "System Events" to restart'
    ;;
  Shutdown)
    osascript -e 'tell application "System Events" to shut down'
    ;;
  esac
  ;;
esac
