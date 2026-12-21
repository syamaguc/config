#!/usr/bin/env bash
if [[ ${1:-} == mac ]]; then
  if ! ide_exists ide-mac; then
    tmux new-session -d -s ide-mac -n Mac -c "$HOME"
  fi
  attach_ide ide-mac
  exit
fi
if [[ -n ${TMUX:-} ]]; then
  echo 'Mac の tmux を Ctrl+a d で抜け、通常のターミナルで ide を実行してください。' >&2
  exit 1
fi

exec python3 "$dir/ide-ports.py" connect
