#!/usr/bin/env bash

set -euo pipefail

SESSION="keiba"

# 既存セッションがあれば再利用
if ! tmux has-session -t "$SESSION" 2>/dev/null; then

  # ウィンドウ作成
  tmux new-session -d -s "$SESSION" -n Jupyter
  tmux new-window -d -t "$SESSION:" -n Blog
  tmux new-window -d -t "$SESSION:" -n Windows
  tmux new-window -d -t "$SESSION:" -n Linux
  tmux new-window -d -t "$SESSION:" -n Mac -c "$HOME"

  # ウィンドウ名を固定
  for name in Jupyter Blog Windows Linux Mac; do
    tmux set-option -w -t "$SESSION:$name" automatic-rename off
    tmux set-option -w -t "$SESSION:$name" allow-rename off
  done

  # JupyterLab
  tmux send-keys -t "$SESSION:Jupyter" \
    "ssh -NT jupyterlab" C-m

  # Quarto Blog Preview
  tmux send-keys -t "$SESSION:Blog" \
    'if ssh linux "curl -fsS --max-time 5 http://127.0.0.1:4200/ >/dev/null"; then ssh -NT blog; else ssh -t blog "cd ~/ghq/github.com/syamaguc/keiba-blog && make preview"; fi' C-m

  # Windows
  tmux send-keys -t "$SESSION:Windows" \
    "ssh windows" C-m

  # Linux
  tmux send-keys -t "$SESSION:Linux" \
    "ssh linux" C-m

  # 起動時にLinuxウィンドウを選択
  tmux select-window -t "$SESSION:Linux"

fi

# tmux内外で処理を切り替え
if [[ -n "${TMUX:-}" ]]; then
  tmux switch-client -t "$SESSION"
else
  tmux attach-session -t "$SESSION"
fi
