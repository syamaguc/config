sketchybar --add item battery right --set battery icon='' icon.color="$GREEN" \
  update_freq="$BATTERY_INTERVAL" script="$PLUGIN_DIR/battery.sh" \
  --subscribe battery system_woke power_source_change
