sketchybar --add item power right --set power icon='' icon.color="$MUTED" \
  label.drawing=off popup.align=right popup.height=32 popup.drawing=off \
  popup.background.color="$SURFACE" popup.background.corner_radius=9 \
  popup.background.border_color="$BORDER" popup.background.border_width=1 \
  script="$PLUGIN_DIR/power.sh" --subscribe power mouse.clicked mouse.exited.global
for action in lock sleep restart shutdown; do
  case "$action" in
    lock) title=Lock; icon=''; color="$BLUE";;
    sleep) title=Sleep; icon='󰒲'; color="$PURPLE";;
    restart) title=Restart; icon='󰜉'; color="$YELLOW";;
    shutdown) title=Shutdown; icon=''; color="$RED";;
  esac
  sketchybar --add item "power.$action" popup.power --set "power.$action" \
    icon="$icon" icon.color="$color" label="$title" label.width=100 \
    script="$PLUGIN_DIR/power.sh" --subscribe "power.$action" mouse.clicked
done
