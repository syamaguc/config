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
  if ! tmux has-session -t "=$session" 2>/dev/null; then
    continue
  fi
  if [[ $(tmux show-options -qv -t "=$session" @ide-shared) == 1 ]]; then
    printf '%s\n' "$session"
    exit
  fi
done
session=ide
if tmux has-session -t '=ide' 2>/dev/null; then
  session=ide-shared
fi
if tmux has-session -t "=$session" 2>/dev/null; then
  echo 'ide と ide-shared は使用中です。既存セッションを確認してください。' >&2
  exit 1
fi

root=$HOME/ghq/github.com/syamaguc
project() {
  local path
  for path in "$@"; do
    if [[ -d $path ]]; then printf '%s\n' "$path"; return; fi
  done
  printf '%s が見つからないので HOME で開きます。\n' "$1" >&2
  printf '%s\n' "$HOME"
}

window() {
  local target="$session:$1"
  tmux new-window -d -t "$target" -n "$2" -c "$3" "${@:4}"
  tmux set-option -w -t "$target" automatic-rename off
  tmux set-option -w -t "$target" allow-rename off
}

label() {
  tmux set-option -p -t "$1" @ide-role "$2"
}

# Keep the original shell as the working pane. GPU services start manually.
layout() {
  local target="$session:$1" work top right
  work=$(tmux display-message -p -t "$target" '#{pane_id}')
  local args=()
  if [[ $1 == 1 ]]; then
  # shellcheck disable=SC2016
    args=(/bin/bash -c 'journalctl --user -fu jupyterlab; exec "${SHELL:-/bin/bash}" -l')
  fi
  top=$(tmux split-window -d -b "$2" -P -F '#{pane_id}' -t "$work" -c '#{pane_current_path}' "${args[@]}")
  label "$work" shell
  label "$top" "$3"
  if [[ -n ${4:-} ]]; then
    right=$(tmux split-window -d -h -P -F '#{pane_id}' -t "$top" -c '#{pane_current_path}')
    label "$right" "$4"
  fi
  tmux set-option -w -t "$target" pane-border-status top
  tmux set-option -w -t "$target" pane-border-format '#{?@ide-role,#{@ide-role},#{pane_title}}'
  tmux select-pane -t "$work"
}

tmux new-session -d -s "$session" -n Work -x 160 -y 48 -c "$HOME"
tmux set-option -t "=$session" renumber-windows off
tmux move-window -s "$session:" -t "$session:9"
tmux set-option -w -t "$session:9" automatic-rename off
tmux set-option -w -t "$session:9" allow-rename off
window 1 Jupyter "$(project "$HOME/keiba/analysis" "$root/keiba-analysis")"
layout 1 -h 'journalctl --user -fu jupyterlab'
window 2 Blog "$(project "$root/keiba-science" "$root/keiba-blog")"
layout 2 -h 'make preview'
window 3 Linux "$HOME"
# 4 is reserved for local Mac work.
if ssh -G windows 2>/dev/null | awk '$1 == "hostname" && $2 != "windows" { found=1 } END { exit !found }'; then
  # shellcheck disable=SC2016
  window 5 Windows "$HOME" /bin/bash -c 'ssh windows; exec "${SHELL:-/bin/bash}" -l'
else
  window 5 Windows "$HOME"
fi
tmux set-option -w -t "$session:5" pane-border-status top
tmux set-option -w -t "$session:5" pane-border-format 'ssh windows'
window 6 Wallpaper "$(project "$root/wallpaper-lab" "$HOME/wallpaper-lab")"
layout 6 -v 'make run' 'make comfy-run'
window 7 Manga "$(project "$root/manga-lab")"
layout 7 -v 'make api' 'make web'
window 8 Config "$(project "$HOME/config" "$root/config")"
tmux select-window -t "$session:3"
tmux set-option -t "=$session" @ide-shared 1
printf '%s\n' "$session"
