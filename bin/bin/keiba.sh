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

  # KEIBA SCIENCE preview: reuse only the new site, not the old blog on :4200.
  # curl exit 7 means no connection; other errors must not start a second server.
  tmux send-keys -t "$SESSION:Blog" \
    'if ssh linux "page=\$(curl -fsS --max-time 5 http://127.0.0.1:4200/) || exit \$?; case \"\$page\" in *\"KEIBA SCIENCE\"*) exit 0;; *) exit 2;; esac"; then echo "KEIBA SCIENCE preview already running; opening tunnel."; ssh -o ExitOnForwardFailure=yes -NT blog; else case $? in 7) ssh -o ExitOnForwardFailure=yes -t blog "cd ~/ghq/github.com/syamaguc/keiba-science && make preview";; 2) echo "Port 4200 serves a different site. Stop the old preview first.";; *) echo "Preview check failed; verify SSH and port 4200.";; esac; fi' C-m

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
