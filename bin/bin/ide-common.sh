#!/usr/bin/env bash
# Sourced by ide.sh on both hosts.
# Ghostty supports UTF-8 even when a noninteractive SSH login supplies the C locale.
attach_ide() {
  if [[ -n ${TMUX:-} ]]; then
    tmux switch-client -t "$1"
  elif [[ ${2:-} == --remote ]]; then
    # Do not replace the desktop's DISPLAY / SSH_AUTH_SOCK on remote attach.
    exec tmux -u attach-session -E -t "$1"
  else
    exec tmux -u attach-session -t "$1"
  fi
}

ide_exists() {
  tmux list-sessions -F '#{session_name}' 2>/dev/null | grep -Fx "$1" >/dev/null
}
