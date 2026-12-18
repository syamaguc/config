#!/usr/bin/env bash
if [[ ${1:-} == mac ]]; then
  if ! tmux has-session -t '=ide-mac' 2>/dev/null; then
    tmux new-session -d -s ide-mac -n Mac -c "$HOME"
  fi
  attach_ide ide-mac
  exit
fi
if [[ -n ${TMUX:-} ]]; then
  echo 'Mac の tmux を Ctrl+a d で抜け、通常のターミナルで ide を実行してください。' >&2
  exit 1
fi

# Each forward lives exactly as long as this client, even with ControlPersist.
args=(-S none -o ExitOnForwardFailure=yes -o ServerAliveInterval=30 -o ServerAliveCountMax=3)
for port in 8888 4200 7860 8188 7861 5174; do
  args+=(-L "127.0.0.1:$port:127.0.0.1:$port")
done
exec ssh "${args[@]}" -t linux 'bash "$HOME/bin/ide.sh" --remote'
