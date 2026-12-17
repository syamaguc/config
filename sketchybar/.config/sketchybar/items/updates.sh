# The shared helper returns immediately; network checks run detached.
sketchybar --add item updates right --set updates icon='󰏔' label='?' \
  icon.color="$MUTED" label.color="$MUTED" update_freq=60 \
  script="PATH=/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin \"$HOME/bin/package-updates\" sketchybar" \
  --subscribe updates system_woke
