#!/usr/bin/env bash

set -euo pipefail

SESSION="keiba"

# 既存セッションがあれば再利用
if ! tmux has-session -t "$SESSION" 2>/dev/null; then

  # ウィンドウ作成
  tmux new-session -d -s "$SESSION" -n Jupyter
  tmux new-window -d -t "$SESSION:" -n Blog
  tmux new-window -d -t "$SESSION:" -n Linux
  tmux new-window -d -t "$SESSION:" -n Mac -c "$HOME"
  tmux new-window -d -t "$SESSION:" -n Windows

  # ウィンドウ名を固定
  for name in Jupyter Blog Windows Linux Mac; do
    tmux set-option -w -t "$SESSION:$name" automatic-rename off
    tmux set-option -w -t "$SESSION:$name" allow-rename off
  done
  # JupyterLab
  tmux send-keys -t "$SESSION:Jupyter" \
    "ssh -NT jupyterlab" C-m

  # KEIBA SCIENCE
  tmux send-keys -t "$SESSION:Blog" \
    "ssh -NT blog" C-m
  # Linux
  tmux send-keys -t "$SESSION:Linux" \
    "ssh linux" C-m

  # Mac
  tmux select-window -t "$SESSION:Mac"

  # Windows
  tmux send-keys -t "$SESSION:Windows" \
    "ssh windows" C-m

fi

# tmux内外で処理を切り替え
if [[ -n "${TMUX:-}" ]]; then
  tmux switch-client -t "$SESSION"
else
  tmux attach-session -t "$SESSION"
fi
