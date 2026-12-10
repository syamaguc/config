sketchybar --add item volume right --set volume icon='󰕾' icon.color="$GREEN" \
  update_freq=10 script="$PLUGIN_DIR/volume.sh" popup.align=right \
  popup.background.color="$SURFACE" popup.background.corner_radius=9 \
  popup.background.border_width=1 popup.background.border_color="$BORDER" \
  popup.height=35 popup.drawing=off \
  --subscribe volume volume_change mouse.clicked system_woke mouse.exited.global

sketchybar --add slider volume.slider popup.volume 160 \
  --set volume.slider icon.drawing=off label.drawing=off \
  slider.highlight_color="$GREEN" slider.background.height=5 \
  slider.background.corner_radius=3 slider.background.color="$BORDER" \
  slider.knob='●' slider.knob.color="$FOREGROUND" slider.knob.font="$FONT:Regular:12.0" \
  slider.knob.drawing=on script="$PLUGIN_DIR/volume.sh" \
  --subscribe volume.slider mouse.clicked
