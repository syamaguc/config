# AeroSpace uses virtual workspaces, not native macOS space components.
# Select the backend by querying the running server, not just installation status.
focused=""
if command -v aerospace >/dev/null; then
  focused="$(aerospace list-workspaces --focused 2>/dev/null)" || focused=""
fi
if [[ -n "$focused" ]]; then
  indices="$(aerospace list-workspaces --all 2>/dev/null)" || indices=""
  [[ -n "$indices" ]] || indices="1 2 3 4 5 6 7 8 9"
  sketchybar --add event aerospace_workspace_change
  for sid in $indices; do
    [[ "$sid" =~ ^[0-9]+$ ]] || continue
    selected=off
    [[ "$sid" != "$focused" ]] || selected=on
    sketchybar --add item "space.$sid" left --set "space.$sid" \
      icon="$sid" icon.color="$MUTED" icon.highlight_color="$BLUE" \
      icon.padding_left=9 icon.padding_right=9 label.drawing=off \
      icon.highlight="$selected" background.color="$SURFACE" background.corner_radius=7 \
      background.height=25 background.drawing="$selected" \
      script="$PLUGIN_DIR/aerospace-space.sh" click_script="aerospace workspace $sid" \
      --subscribe "space.$sid" aerospace_workspace_change
  done
else
  # Native space components only draw on their associated display.
  # Query actual Mission Control indices at startup; reload after adding/removing spaces.
  indices=""
  if command -v yabai >/dev/null && command -v jq >/dev/null; then
    indices="$(yabai -m query --spaces 2>/dev/null | jq -r '.[] | select(."is-native-fullscreen" != true) | .index' 2>/dev/null)" || indices=""
  fi
  if [[ -z "$indices" ]]; then
    for ((sid=1; sid<=SPACE_FALLBACK_COUNT; sid++)); do indices="$indices $sid"; done
  fi
  for sid in $indices; do
    [[ "$sid" =~ ^[0-9]+$ ]] || continue
    sketchybar --add space "space.$sid" left --set "space.$sid" \
      space="$sid" icon="$sid" icon.color="$MUTED" icon.highlight_color="$BLUE" \
      icon.padding_left=9 icon.padding_right=9 label.drawing=off \
      background.color="$SURFACE" background.corner_radius=7 background.height=25 \
      background.drawing=off script="$PLUGIN_DIR/space.sh" \
      click_script="yabai -m space --focus $sid"
  done
fi
