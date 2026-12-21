#!/usr/bin/env bash
# Serialize setup only. Never hold the lock while attached.
if [[ ${1:-} != --prepare ]]; then
  cache=${XDG_CACHE_HOME:-$HOME/.cache}/ide
  mkdir -p "$cache"
  session=$(flock -o "$cache/setup.lock" bash "$0" --prepare)
  attach_ide "$session" "${1:-}"
  exit
fi

session=ide
for session in ide ide-shared; do
  if ! ide_exists "$session"; then
    continue
  fi
  if [[ $(tmux show-options -qv -t "$session:" @ide-shared) == 1 ]]; then
    python3 "$dir/ide-project.py" migrate "$session"
    printf '%s\n' "$session"
    exit
  fi
done
session=ide
if ide_exists ide; then
  session=ide-shared
fi
if ide_exists "$session"; then
  echo 'ide と ide-shared は使用中です。既存セッションを確認してください。' >&2
  exit 1
fi

tmux new-session -d -s "$session" -n Work -x 160 -y 48 -c "$HOME"
tmux set-option -t "$session:" renumber-windows off
tmux set-option -w -t "$session:" automatic-rename off
tmux set-option -w -t "$session:" allow-rename off
tmux set-option -t "$session:" @ide-shared 1
tmux set-option -t "$session:" @ide-dynamic 1
printf '%s\n' "$session"
