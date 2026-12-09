#!/usr/bin/env bash

set -euo pipefail

# =============================================================================
# THEME - Tokyo Night
# =============================================================================

BACKGROUND="1a1b26ff"
FOREGROUND="c0caf5ff"
MUTED="565f89ff"
BORDER="414868ff"

BLUE="7aa2f7ff"
PURPLE="bb9af7ff"
GREEN="9ece6aff"
RED="f7768eff"

TRANSPARENT="00000000"

FONT="JetBrainsMono Nerd Font"

# =============================================================================
# LOCK SCREEN
# =============================================================================

exec i3lock \
  --nofork \
  --ignore-empty-password \
  --color="$BACKGROUND" \
  --clock \
  --force-clock \
  --indicator \
  --radius=65 \
  --ring-width=3 \
  \
  --inside-color="$BACKGROUND" \
  --insidever-color="$BACKGROUND" \
  --insidewrong-color="$BACKGROUND" \
  \
  --ring-color="$BORDER" \
  --ringver-color="$BLUE" \
  --ringwrong-color="$RED" \
  --line-color="$TRANSPARENT" \
  --separator-color="$TRANSPARENT" \
  --keyhl-color="$GREEN" \
  --bshl-color="$RED" \
  \
  --time-color="$FOREGROUND" \
  --time-font="$FONT" \
  --time-size=80 \
  --time-str="%H:%M" \
  --time-pos="x+w/2:y+h/2-180" \
  \
  --date-color="$BLUE" \
  --date-font="$FONT" \
  --date-size=18 \
  --date-str="%A, %B %d" \
  --date-pos="x+w/2:y+h/2-120" \
  \
  --ind-pos="x+w/2:y+h/2+40" \
  \
  --verif-color="$BLUE" \
  --verif-font="$FONT" \
  --verif-size=14 \
  --verif-text="VERIFYING" \
  \
  --wrong-color="$RED" \
  --wrong-font="$FONT" \
  --wrong-size=14 \
  --wrong-text="DENIED" \
  --noinput-text="" \
  \
  --greeter-text="ARCH LINUX / i3" \
  --greeter-color="$MUTED" \
  --greeter-font="$FONT" \
  --greeter-size=14 \
  --greeter-pos="x+w/2:y+h-60"
