#!/usr/bin/env bash

set -euo pipefail

# Keep the former layout shortcuts available without launching remote sessions.
case "${1:-}" in
  "") ;;
  1|2|42) exec bash "$(dirname "$0")/ide-layout.sh" "$@" ;;
  -h|--help)
    printf '%s\n' 'Usage: ide.sh [1|2|42]' 'No arguments: open the development session.' '1/2/42: legacy layout shortcut (see ide-layout.sh).'
    exit 0
    ;;
  *)
    printf '%s\n' 'Unknown argument. Run ide.sh --help.' >&2
    exit 2
    ;;
esac

SESSION="ide"
LEGACY_SESSION="keiba"

# Existing IDE sessions are reused without starting more SSH connections.
attach() {
  if [[ -n "${TMUX:-}" ]]; then
    tmux switch-client -t "=$SESSION"
  else
    tmux attach-session -t "=$SESSION"
  fi
}

has_window() {
  tmux list-windows -t "=$SESSION" -F '#{window_name}' | grep -Fxq "$1"
}

new_window() {
  local name="$1"
  shift
  tmux new-window -d -P -F '#{pane_id}' -t "$SESSION:" -n "$name" -c "$HOME" "$@"
}

# Pass the command to tmux as process arguments, rather than typing into a
# potentially uninitialized interactive shell. Keep a local prompt on exit.
pane_command() {
  printf '%s\n' \
    'trap ":" INT' \
    "$1" \
    'status=$?' \
    'trap - INT' \
    'printf "\nSSH exited (status %s); returning to local shell.\n" "$status"' \
    'exec "${SHELL:-/bin/bash}" -l'
}

fixed_name() {
  tmux set-option -w -t "$SESSION:$1" automatic-rename off
  tmux set-option -w -t "$SESSION:$1" allow-rename off
}

pane_labels() {
  tmux set-option -w -t "$SESSION:$1" pane-border-status top
  tmux set-option -w -t "$SESSION:$1" pane-border-format '#{?@ide-role,#{@ide-role},#{pane_title}}'
}

label() {
  tmux set-option -p -t "$1" @ide-role "$2"
}

JUPYTER_TUNNEL='ssh -o ExitOnForwardFailure=yes -NT jupyterlab'
BLOG_TUNNEL='ssh -o ExitOnForwardFailure=yes -NT blog'

# Run the project shell on Linux, not in a separate local Mac folder.
JUPYTER_SHELL='ssh -t linux '\''cd "$HOME/keiba/analysis" && exec "${SHELL:-/bin/bash}" -l'\'''
BLOG_SHELL='ssh -t linux '\''cd "$HOME/ghq/github.com/syamaguc/keiba-science" && exec "${SHELL:-/bin/bash}" -l'\'''
# Prefer the usual ghq directory; also support extracting the original ZIP in HOME.
WALLPAPER_REMOTE='for dir in "$HOME/ghq/github.com/syamaguc/wallpaper-lab" "$HOME/wallpaper-lab"; do if [ -f "$dir/Makefile" ]; then cd "$dir" || exit 1; break; fi; done; if [ ! -f Makefile ]; then printf "%s\\n" "Wallpaper Lab directory not found; cd to its checkout manually."; fi; exec "${SHELL:-/bin/bash}" -l'
WALLPAPER_SHELL="ssh -t linux '$WALLPAPER_REMOTE'"
# Localhost-only forwarding: no change to service bind addresses or ssh config.
WALLPAPER_FORWARD="ssh -o ExitOnForwardFailure=yes -t -L 127.0.0.1:7860:127.0.0.1:7860 -L 127.0.0.1:8188:127.0.0.1:8188 linux '$WALLPAPER_REMOTE'"

tunnel_window() {
  local name="$1" tunnel="$2" shell="$3" left right
  if has_window "$name"; then
    left=$(tmux list-panes -t "$SESSION:$name" -F '#{pane_id}')
    # Preserve a legacy window if the user has already split it.
    if [[ "$left" == *$'\n'* ]]; then
      fixed_name "$name"
      return
    fi
  else
    left=$(new_window "$name" /bin/bash -c "$(pane_command "$tunnel")")
  fi

  fixed_name "$name"
  right=$(tmux split-window -h -d -P -F '#{pane_id}' -t "$left" -c "$HOME" /bin/bash -c "$(pane_command "$shell")")
  pane_labels "$name"
  label "$left" "SSH tunnel"
  label "$right" "Linux / shell"
  tmux select-pane -t "$right"
}

shell_window() {
  local name="$1" command="${2:-}" pane
  if ! has_window "$name"; then
    if [[ -n "$command" ]]; then
      pane=$(new_window "$name" /bin/bash -c "$(pane_command "$command")")
    else
      pane=$(new_window "$name")
    fi
  fi
  fixed_name "$name"
}

wallpaper_window() {
  local run comfy shell
  if has_window Wallpaper; then
    return
  fi
  # Open project shells only. Start/stop the GPU services by hand as needed.
  run=$(new_window Wallpaper /bin/bash -c "$(pane_command "$WALLPAPER_FORWARD")")
  shell=$(tmux split-window -v -d -p 45 -P -F '#{pane_id}' -t "$run" -c "$HOME" /bin/bash -c "$(pane_command "$WALLPAPER_SHELL")")
  comfy=$(tmux split-window -h -d -P -F '#{pane_id}' -t "$run" -c "$HOME" /bin/bash -c "$(pane_command "$WALLPAPER_SHELL")")
  fixed_name Wallpaper
  pane_labels Wallpaper
  label "$run" "make run / SSH forwarding"
  label "$comfy" "make comfy-run"
  label "$shell" "Linux / shell"

  tmux select-pane -t "$shell"
}

if tmux has-session -t "=$SESSION" 2>/dev/null; then
  attach
  exit
fi

# Rename the old session in place so existing tunnels and work are not killed.
if tmux has-session -t "=$LEGACY_SESSION" 2>/dev/null; then
  tmux rename-session -t "=$LEGACY_SESSION" "$SESSION"
else
  tmux new-session -d -s "$SESSION" -n Jupyter -c "$HOME" -x 120 -y 40 \
    /bin/bash -c "$(pane_command "$JUPYTER_TUNNEL")"
fi

tunnel_window Jupyter "$JUPYTER_TUNNEL" "$JUPYTER_SHELL"
tunnel_window Blog "$BLOG_TUNNEL" "$BLOG_SHELL"
shell_window Linux 'ssh linux'
shell_window Mac
shell_window Windows 'ssh windows'
wallpaper_window

tmux select-window -t "$SESSION:Mac"
attach
