#!/usr/bin/env bash
# Linux only. Isolate tmux, home, project paths and all outbound connections.
set -euo pipefail
trap 'echo "IDE test failed at line $LINENO" >&2' ERR
unset TMUX TMUX_PANE
root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d /tmp/ide-test.XXXXXXXX)
export TMUX_TMPDIR="$tmp" HOME="$tmp/home" XDG_CACHE_HOME="$tmp/cache" SHELL=/bin/bash
trap 'tmux kill-server 2>/dev/null || true; rm -rf "$tmp"' EXIT
mkdir -p "$HOME"/{bin,config,keiba/analysis,ghq/github.com/syamaguc/{keiba-science,wallpaper-lab,manga-lab}}
export PATH="$HOME/bin:$PATH"
printf '#!/bin/sh\nexit 1\n' > "$HOME/bin/ssh"
chmod +x "$HOME/bin/"*
printf 'set -g base-index 1\nset -g renumber-windows on\n' > "$HOME/.tmux.conf"
ide="$root/bin/bin/ide.sh"
[[ $(bash "$ide" --prepare) == ide ]]
expected=$'1 Jupyter 2\n2 Blog 2\n3 Linux 1\n5 Windows 1\n6 Wallpaper 3\n7 Manga 3\n8 Config 1\n9 Work 1'
[[ $(tmux list-windows -t ide -F '#I #W #{window_panes}') == "$expected" ]]
for index in 1 2 6 7; do
  roles=$(tmux list-panes -t "ide:$index" -F '#{@ide-role}')
  grep -q '^make run' <<<"$roles"
  [[ $roles != *journalctl* ]]
done
[[ $(tmux list-panes -t ide:6 -F '#{@ide-role}') == *'make comfy-run'* ]]
before=$(tmux list-panes -s -t ide -F '#{pane_id}')
tmux select-window -t ide:7
[[ $(bash "$ide" --prepare) == ide ]]
[[ $(tmux display-message -p -t ide: '#I') == 7 ]]
[[ $(tmux list-panes -s -t ide -F '#{pane_id}') == "$before" ]]
tmux kill-window -t ide:2
[[ $(tmux display-message -p -t ide:7 '#W') == Manga ]]
tmux set-option -u -t ide: @ide-shared
[[ $(bash "$ide" --prepare) == ide-shared ]]
tmux has-session -t ide
echo 'PASS: IDE layout, reconnect, numbering and legacy session preservation'
