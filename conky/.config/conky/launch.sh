#!/usr/bin/env bash

# Stop existing Conky instances
pkill -u "$(id -u)" -x conky || true

# Wait for termination
for ((i = 0; i < 30; i++)); do
  pgrep -u "$(id -u)" -x conky >/dev/null || break
  sleep 0.1
done

# Prevent duplicate instances
pgrep -u "$(id -u)" -x conky >/dev/null && exit 1

# Wait for wallpaper rendering
sleep 0.5

# Start Conky
mkdir -p "$HOME/.cache"

conky -d -c "$HOME/.config/conky/conky.conf" \
  >"$HOME/.cache/conky.log" 2>&1
