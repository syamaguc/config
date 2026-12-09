#!/usr/bin/env bash

set -euo pipefail

PROCESSES=(
  i3
  polybar
  conky
  picom
  dunst
  fcitx5
  nm-applet
  xss-lock
  greenclip
  autotiling
)

GREEN='\033[32m'
RED='\033[31m'
YELLOW='\033[33m'
RESET='\033[0m'

printf "%-15s %-8s %s\n" "PROCESS" "COUNT" "STATUS"
printf '%s\n' "-----------------------------------"

for name in "${PROCESSES[@]}"; do
  if [[ "$name" == "autotiling" ]]; then
    count=$(pgrep -u "$(id -u)" -fc \
      '[p]ython3 .*autotiling' || true)
  elif [[ "$name" == "greenclip" ]]; then
    count=$(pgrep -u "$(id -u)" -fc \
      '(^|/)[g]reenclip daemon($| )' || true)
  else
    count=$(pgrep -u "$(id -u)" -xc "$name" || true)
  fi

  case "$count" in
  0)
    color="$YELLOW"
    status="STOPPED"
    ;;
  1)
    color="$GREEN"
    status="OK"
    ;;
  *)
    color="$RED"
    status="MULTIPLE"
    ;;
  esac

  printf "%-15s %-8s ${color}%s${RESET}\n" \
    "$name" "$count" "$status"
done
