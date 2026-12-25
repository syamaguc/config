#!/usr/bin/env bash
# No user tmux server, remote host, model or project commands are needed.
set -euo pipefail
trap 'echo "IDE test failed at line $LINENO" >&2' ERR
unset TMUX TMUX_PANE
root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d /tmp/ide-test.XXXXXXXX)
export TMUX_TMPDIR="$tmp" HOME="$tmp/home" XDG_CACHE_HOME="$tmp/cache" SHELL=/bin/bash
cleanup() {
  tmux kill-server 2>/dev/null || true
  # Login shells can still be flushing history when the server exits.
  sleep .3
  rm -rf "$tmp"
}
trap cleanup EXIT
mkdir -p "$HOME/bin" "$HOME/ghq"
export PATH="$HOME/bin:$PATH" HISTFILE=/dev/null
export ZDOTDIR="$HOME/.config/zsh" FZF_DEFAULT_OPTS='--height=45% --color=light'
mkdir -p "$ZDOTDIR"
cp "$root/zsh/.config/zsh/fzf-theme" "$ZDOTDIR/"
for name in org/app other/app "org/my site" org/wall config github.com/syamaguc/keiba-analysis; do
  path="$HOME/ghq/$name"
  [[ $name != config ]] || path="$HOME/$name"
  git init -q "$path"
done
git -C "$HOME/ghq/github.com/syamaguc/keiba-analysis" remote add origin git@github.com:syamaguc/keiba-analysis.git
printf 'comfy-run:\n\texit 1\n' > "$HOME/ghq/org/wall/Makefile"
printf '[layout]\npanes = ["shell", "preview"]\n' > "$HOME/ghq/org/my site/.ide.toml"
cat > "$HOME/bin/ghq" <<'SH'
#!/bin/sh
find "$HOME/ghq" -name .git -type d -printf '%h\n'
SH
cat > "$HOME/bin/fzf" <<'SH'
#!/bin/sh
case "$*" in
  *--border=rounded*--color=bg:#1a1b26,gutter:#1a1b26,bg+:#292e42*border:#414868*) ;;
  *) exit 4 ;;
esac
case "$FZF_DEFAULT_OPTS" in
  *--height*|*--color=light*) exit 2 ;;
  *hl:#7aa2f7*) ;;
  *) exit 3 ;;
esac
grep -Fx "${CHOICE:-ghq/org/app}"
SH
chmod +x "$HOME/bin/"*
printf 'set -g base-index 1\nset -g renumber-windows on\n' > "$HOME/.tmux.conf"
ide="$root/bin/bin/ide.sh"
pick() { CHOICE="$1" python3 "$root/bin/bin/ide-project.py" pick; }
current() { tmux display-message -p -t ide: '#W #{window_panes}'; }
scan() { python3 "$root/bin/bin/ide-ports.py" scan; }
[[ $(bash "$ide" --prepare) == ide ]]
[[ $(current) == 'Work 1' ]]
# Launch the real IDE client in a C locale, as can happen over SSH.
export IDE_TEST="$ide"
tmux send-keys -t ide: 'echo 日本語' Enter
for mode in local remote; do
  export IDE_MODE="$mode"
  # shellcheck disable=SC2016
  {
    for _ in {1..60}; do
      [[ $(tmux list-clients -t ide -F '#{client_utf8}') == 1 ]] && break
      sleep .1
    done
    tmux list-clients -t ide -F '#{client_utf8}' > "$tmp/utf8"
    sleep .2
    tmux detach-client -s ide
  } | LC_ALL=C LANG=C TERM=xterm-256color timeout 12 script -qec '
    stty cols 120 rows 40
    if [ "$IDE_MODE" = remote ]; then
      exec bash "$IDE_TEST" --remote
    fi
    exec bash "$IDE_TEST"
  ' "$tmp/display" >/dev/null
  grep -qx 1 "$tmp/utf8"
  grep -aFq '日本語' "$tmp/display"
done
# Exercise the actual picker binding on the runner's tmux without desktop plugins.
sed -n '/^bind f if-shell/,/^bind Space /p' "$root/tmux/.tmux.conf" > "$tmp/bind.conf"
grep -q 'display-popup -B ' "$tmp/bind.conf"
tmux source-file "$tmp/bind.conf"
tmux list-keys -T prefix f | grep 'ide-project.py'
# Drive the prefix binding inside a real client, with deterministic picker input.
cp "$root/bin/bin/ide-project.py" "$HOME/bin/"
{
  sleep .5
  printf '\002f'
  for _ in {1..40}; do
    [[ $(current) == 'app 3' ]] && break
    sleep .1
  done
  tmux detach-client -s ide
} | TERM=xterm-256color timeout 12 script -qec 'stty cols 120 rows 40; tmux attach -t ide' "$tmp/client" >/dev/null
if [[ $(current) != 'app 3' ]]; then
  tail -c 1400 "$tmp/client"
  exit 1
fi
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
pick ghq/github.com/syamaguc/keiba-analysis
[[ $(tmux show-options -wqv -t ide: @ide-root) == "$HOME/ghq/github.com/syamaguc/keiba-analysis" ]]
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

# Exercise the Mac connection manager locally without dialing a real host.
cat > "$HOME/bin/ssh" <<'PY'
#!/usr/bin/env python3
import sys
import time
from pathlib import Path
args = sys.argv[1:]
socket = Path(args[args.index("-S") + 1])
home = Path.home()
if "-M" in args:
    assert "-N" in args
    socket.touch()
    time.sleep(20)
elif "-t" in args:
    assert "--remote" in args[-1]
    for _ in range(100):
        if (home / "cancelled").exists():
            sys.exit(0)
        time.sleep(.1)
    sys.exit(1)
elif "-O" in args:
    op = args[args.index("-O") + 1]
    spec = args[args.index("-L") + 1]
    with (home / "actions").open("a") as f:
        print(op, spec, file=f)
    if op == "cancel":
        (home / "cancelled").touch()
    if ":8888:" in spec:
        sys.exit(1)
else:
    assert "-T" in args and "watch" in args[-1]
    print('{"8888":4,"4321":4}', flush=True)
    time.sleep(.2)
    print('{"4321":4}', flush=True)
    time.sleep(.2)
    print('{}', flush=True)
    time.sleep(.5)
PY
chmod +x "$HOME/bin/ssh"
python3 "$root/bin/bin/ide-ports.py" connect
diff -u - "$HOME/actions" <<'EXPECTED'
forward 127.0.0.1:8888:127.0.0.1:8888
forward 127.0.0.1:4321:127.0.0.1:4321
cancel 127.0.0.1:4321:127.0.0.1:4321
EXPECTED
