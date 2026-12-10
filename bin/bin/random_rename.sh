#!/usr/bin/env bash

set -euo pipefail

# =============================================================================
# SETTINGS
# =============================================================================

WALLPAPER_DIR="${WALLPAPER_DIR:-$HOME/wallpaper}"
MODE="${1:---dry-run}"

# =============================================================================
# ENGINE
# =============================================================================

case "$MODE" in
--dry-run | --apply) ;;
*)
  echo "Usage: $0 [--dry-run|--apply]"
  exit 1
  ;;
esac

while IFS= read -r -d '' file; do
  dir="$(dirname "$file")"
  filename="$(basename "$file")"
  ext="${filename##*.}"
  stem="${filename%.*}"

  # Skip already renamed files
  if [[ "$stem" =~ ^[0-9a-f]{8}$ ]]; then
    continue
  fi

  # Generate a unique random filename
  while true; do
    uuid="$(cat /proc/sys/kernel/random/uuid)"
    new="${dir}/${uuid:0:8}.${ext}"

    [[ ! -e "$new" && ! -L "$new" ]] && break
  done

  printf '%s -> %s\n' "$file" "$new"

  if [[ "$MODE" == "--apply" ]]; then
    mv -n -- "$file" "$new"
  fi

done < <(
  find "$WALLPAPER_DIR" \
    -type d -name '.git' -prune -o \
    -type f \
    \( -iname '*.png' -o \
    -iname '*.jpg' -o \
    -iname '*.jpeg' \) \
    -print0
)
