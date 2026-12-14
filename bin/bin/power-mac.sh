#!/bin/bash
set -euo pipefail
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

menu() { "$HOME/bin/choose-menu" "$@"; }
choice=$(printf '%s\n' Lock Sleep Logout Restart Shutdown | menu -n 5 -p Power) || exit 0

case "$choice" in
  Lock) exec skhd -k 'ctrl + cmd - q' ;;
  Sleep) exec /usr/bin/pmset sleepnow ;;
  Logout|Restart|Shutdown) ;;
  *) exit 0 ;;
esac

# Default to Cancel. Only a known, confirmed operation reaches System Events.
confirm=$(printf 'Cancel\nYes\n' | menu -n 2 -p "Confirm $choice") || exit 0
[[ "$confirm" == Yes ]] || exit 0
case "$choice" in
  Logout) exec /usr/bin/osascript -e 'tell application "System Events" to log out' ;;
  Restart) exec /usr/bin/osascript -e 'tell application "System Events" to restart' ;;
  Shutdown) exec /usr/bin/osascript -e 'tell application "System Events" to shut down' ;;
esac
