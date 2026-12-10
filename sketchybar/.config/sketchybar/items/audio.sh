sketchybar --add item audio right --set audio icon='󰓃' icon.color="$BLUE" \
  label.max_chars=15 update_freq="$AUDIO_INTERVAL" script="$PLUGIN_DIR/audio.sh" \
  --subscribe audio mouse.clicked volume_change system_woke
