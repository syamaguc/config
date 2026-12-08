#!/usr/bin/env bash
set -euo pipefail

chosen=$(printf '%s\n' \
  "Lock" \
  "Logout" \
  "Suspend" \
  "Hibernate" \
  "Hybrid-sleep" \
  "Reboot" \
  "Shutdown" |
  rofi -dmenu -i -p "Power") || exit 0

case "$chosen" in
Lock)
  loginctl lock-session
  exit 0
  ;;
Logout | Suspend | Hibernate | Hybrid-sleep | Reboot | Shutdown) ;;
*)
  exit 0
  ;;
esac

confirm=$(printf 'No\nYes\n' |
  rofi -dmenu -p "$chosen?") || exit 0

[[ "$confirm" == "Yes" ]] || exit 0

case "$chosen" in
Logout) i3-msg exit ;;
Suspend) systemctl suspend ;;
Hibernate) systemctl hibernate ;;
Hybrid-sleep) systemctl hybrid-sleep ;;
Reboot) systemctl reboot ;;
Shutdown) systemctl poweroff ;;
esac
