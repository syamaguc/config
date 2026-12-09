#!/usr/bin/env bash

set -euo pipefail

# =============================================================================
# EDIT HERE
# =============================================================================

CONFIG="$HOME/.config/conky/conky.conf"
LOG="$HOME/.cache/conky.log"

# =============================================================================
# ENGINE
# =============================================================================

# Do nothing if Conky is already running.
if pgrep -u "$(id -u)" -x conky >/dev/null; then
  exit 0
fi

mkdir -p "$(dirname "$LOG")"

conky -d -c "$CONFIG" >"$LOG" 2>&1
