sketchybar --add item front_app left --set front_app icon.drawing=off \
  label.max_chars=20 label.color="$FOREGROUND" script="$PLUGIN_DIR/front_app.sh" \
  --subscribe front_app front_app_switched
