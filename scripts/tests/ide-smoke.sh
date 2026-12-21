#!/usr/bin/env bash
# No user tmux server, remote host, model or project commands are needed.
set -euo pipefail
trap 'echo "IDE test failed at line $LINENO" >&2' ERR
unset TMUX TMUX_PANE
root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d /tmp/ide-test.XXXXXXXX)
export TMUX_TMPDIR="$tmp" HOME="$tmp/home" XDG_CACHE_HOME="$tmp/cache" SHELL=/bin/bash
trap 'tmux kill-server 2>/dev/null || true; rm -rf "$tmp"' EXIT
mkdir -p "$HOME/bin" "$HOME/ghq"
export PATH="$HOME/bin:$PATH" IDE_SESSION=ide
for name in org/app other/app "org/my site" org/wall config keiba/analysis; do
  path="$HOME/ghq/$name"
  [[ $name != config && $name != keiba/analysis ]] || path="$HOME/$name"
  git init -q "$path"
done
git -C "$HOME/keiba/analysis" remote add origin git@github.com:syamaguc/keiba-analysis.git
printf 'comfy-run:\n\texit 1\n' > "$HOME/ghq/org/wall/Makefile"
printf '[layout]\npanes = ["shell", "preview"]\n' > "$HOME/ghq/org/my site/.ide.toml"
cat > "$HOME/bin/ghq" <<'SH'
#!/bin/sh
find "$HOME/ghq" -name .git -type d -printf '%h\n'
SH
cat > "$HOME/bin/fzf" <<'SH'
#!/bin/sh
grep -Fx "$CHOICE"
SH
chmod +x "$HOME/bin/"*
printf 'set -g base-index 1\nset -g renumber-windows on\n' > "$HOME/.tmux.conf"
ide="$root/bin/bin/ide.sh"
pick() { CHOICE="$1" python3 "$root/bin/bin/ide-project.py" pick; }
current() { tmux display-message -p -t ide: '#W #{window_panes}'; }
scan() { python3 "$root/bin/bin/ide-ports.py" scan; }
[[ $(bash "$ide" --prepare) == ide ]]
[[ $(current) == 'Work 1' ]]
# Exercise the actual picker binding on the runner's tmux without desktop plugins.
sed -n '/^bind f if-shell/,/^bind Space /p' "$root/tmux/.tmux.conf" > "$tmp/bind.conf"
tmux source-file "$tmp/bind.conf"
tmux list-keys -T prefix f | grep 'ide-project.py'
pick ghq/org/app
[[ $(current) == 'app 3' ]]
before=$(tmux display-message -p -t ide: '#{window_id}')
pick ghq/other/app
[[ $(current) == 'other/app 3' ]]
pick ghq/org/app
[[ $(current) == 'org/app 3' ]]
[[ $(tmux display-message -p -t ide: '#{window_id}') == "$before" ]]
pick "ghq/org/my site"
[[ $(current) == 'my site 2' ]]
pick ghq/org/wall
[[ $(current) == 'wall 4' ]]
pick keiba/analysis
[[ $(current) == 'keiba-analysis 3' ]]
[[ $(bash "$ide" --prepare) == ide ]]
[[ $(current) == 'keiba-analysis 3' ]]
# Distinguish listeners in the server pane from listeners in a regular shell.
cat > "$tmp/listen.py" <<'PY'
import socket, sys, time
s = socket.socket()
s.bind(("127.0.0.1", 0))
s.listen()
with open(sys.argv[1], "w") as f:
    f.write(str(s.getsockname()[1]))
time.sleep(90)
PY
for role in shell run; do
  pane=$(tmux list-panes -t ide: -F '#{pane_id} #{@ide-role}' | awk -v r="$role" '$NF == r { print $1 }')
  tmux send-keys -t "$pane" "python3 $tmp/listen.py $tmp/$role" Enter
done
for _ in {1..50}; do
  [[ -s $tmp/run && -s $tmp/shell ]] && break
  sleep .1
done
[[ -s $tmp/shell && -s $tmp/run ]]
[[ $(scan) == "{\"$(cat "$tmp/run")\": 4}" ]]
tmux send-keys -t "$pane" C-c
for _ in {1..20}; do
  [[ $(scan) == '{}' ]] && break
  sleep .1
done
[[ $(scan) == '{}' ]]
tmux set-option -u -t ide: @ide-dynamic
tmux new-window -t ide: -n Config -c "$HOME/config"
[[ $(bash "$ide" --prepare) == ide ]]
pick config
[[ $(current) == 'config 1' ]]
tmux set-option -u -t ide: @ide-shared
[[ $(bash "$ide" --prepare) == ide-shared ]]
tmux has-session -t ide
echo 'PASS: dynamic projects, repository names, listener lifecycle and migration'
