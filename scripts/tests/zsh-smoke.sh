#!/usr/bin/env bash
# Run on Linux or macOS, using a disposable HOME. No plugin downloads.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
command -v zsh >/dev/null || {
  echo 'Missing zsh' >&2
  exit 1
}
command -v python3 >/dev/null || {
  echo 'Missing python3 (venv test)' >&2
  exit 1
}
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
SRC="$ROOT/zsh/.config/zsh"
TEST_HOME="$TMP/home"
CONF="$TEST_HOME/.config/zsh"
mkdir -p "$CONF" "$TEST_HOME/bin" "$TEST_HOME/project one/subdir" "$TEST_HOME/project two/subdir" "$TEST_HOME/outside"
cp "$ROOT/zsh/.zshenv" "$TEST_HOME/.zshenv"
cp "$SRC/fzf-theme" "$SRC/.zshenv" "$SRC/.zprofile" "$SRC/.zshrc" "$SRC/"*.zsh "$CONF/"
cp -R "$SRC/os" "$CONF/"
if [[ -d "$SRC/.zsh_functions" ]]; then cp -R "$SRC/.zsh_functions" "$CONF/"; fi
for f in "$TEST_HOME/.zshenv" "$CONF/.zshenv" "$CONF/.zprofile" "$CONF/.zshrc" "$CONF/"*.zsh "$CONF/os/"*.zsh; do
  zsh -n "$f"
done
echo '[PASS] Zsh syntax'
# Create two real venvs without network or pip installation.
python3 -m venv --without-pip "$TEST_HOME/project one/.venv"
python3 -m venv --without-pip "$TEST_HOME/project two/venv"
unset ZDOTDIR VIRTUAL_ENV VIRTUAL_ENV_PROMPT _OLD_VIRTUAL_PATH _OLD_VIRTUAL_PS1 TMUX
export HOME="$TEST_HOME" XDG_CACHE_HOME="$TMP/cache" XDG_DATA_HOME="$TMP/data"
export CI=true ZSH_SKIP_PLUGINS=1 ZSH_SKIP_MISE=1 ZSH_TMUX_PROMPT=0 ZSH_AUTO_VENV=1
cd "$HOME/outside"
# First shell starts without ZDOTDIR; children inherit it.
out="$(zsh -c '[[ $ZDOTDIR == "$HOME/.config/zsh" ]] && [[ :$PATH: == *":$HOME/bin:"* ]] && print -r -- OK')"
[[ "$out" == OK ]]
export ZDOTDIR="$CONF"
out="$(zsh -c '[[ :$PATH: == *":$HOME/bin:"* ]] && print -r -- OK')"
[[ "$out" == OK ]]
echo '[PASS] Noninteractive startup and inherited ZDOTDIR'
# Interactive login and non-login shells without a TTY.
for mode in -ic -lic; do
  zsh "$mode" '
        [[ $(whence -w cd) == "cd: builtin" ]] || exit 11
        [[ $(whence -w gl) == "gl: function" ]] || exit 12
        [[ $(whence -w zsh) != "zsh: alias" ]] || exit 13
        [[ :$PATH: == *":$HOME/bin:"* ]] || exit 14
        case $OSTYPE in
            darwin*) [[ ${aliases[copy]} == pbcopy && -z ${aliases[pacman-list]:-} ]] || exit 15 ;;
            linux*) [[ -z ${aliases[brew-update]:-} ]] || exit 16 ;;
        esac
        [[ $(bindkey -M viins "^J") == *accept-line ]] || exit 17
        [[ $(bindkey -M viins "^?") == *backward-delete-char ]] || exit 18
        print -r -- OK
    ' </dev/null >"$TMP/stdout" 2>"$TMP/stderr" || {
    cat "$TMP/stdout" "$TMP/stderr"
    exit 1
  }
  [[ $(cat "$TMP/stdout") == OK ]] || {
    cat "$TMP/stdout"
    exit 1
  }
  [[ ! -s "$TMP/stderr" ]] || {
    cat "$TMP/stderr"
    exit 1
  }
done
echo '[PASS] Interactive startup, OS aliases, vi bindings'
zsh -ic '
    [[ -z ${VIRTUAL_ENV:-} ]] || exit 20
    cd "$HOME/project one/subdir" || exit 21
    [[ $VIRTUAL_ENV == "$HOME/project one/.venv" ]] || exit 22
    [[ $(command -v python) == "$VIRTUAL_ENV/bin/python" ]] || exit 23
    cd .. || exit 24
    [[ $VIRTUAL_ENV == "$HOME/project one/.venv" ]] || exit 25
    cd "$HOME/project two/subdir" || exit 26
    [[ $VIRTUAL_ENV == "$HOME/project two/venv" ]] || exit 27
    cd "$HOME/outside" || exit 28
    [[ -z ${VIRTUAL_ENV:-} ]] || exit 29
    source "$HOME/project one/.venv/bin/activate" || exit 30
    cd "$HOME/project two" || exit 31
    [[ $VIRTUAL_ENV == "$HOME/project one/.venv" ]] || exit 32
    deactivate
    cd "$HOME/outside" || exit 33
    ZSH_AUTO_VENV=0
    cd "$HOME/project two" || exit 34
    [[ -z ${VIRTUAL_ENV:-} ]] || exit 35
' </dev/null
echo '[PASS] Real venvs: activation, nesting, switching, deactivation, manual override, opt-out'
# =============================================================================
# Interactive terminal / fzf integration
# =============================================================================

python3 - <<'PY'
import errno
import os
import pty
import select
import signal
import time

os.environ["TERM"] = "xterm-256color"

checks = r"""
[[ -o zle ]] || exit 40
[[ -t 0 && -t 1 ]] || exit 41

[[ $(bindkey -M viins '^R') == *fzf-history-widget ]] || exit 42
[[ $(bindkey -M viins '^T') == *fzf-file-widget ]] || exit 43
[[ $(bindkey -M viins '\ec') == *fzf-cd-widget ]] || exit 44

[[ $FZF_DEFAULT_OPTS == *'hl:#7aa2f7'* ]] || exit 45
print -r -- '[PASS] PTY and fzf keybindings'
"""

pid, fd = pty.fork()

if pid == 0:
    os.execlp("zsh", "zsh", "-ic", checks)

output = bytearray()
deadline = time.monotonic() + 60

try:
    while True:
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            raise TimeoutError("Zsh PTY test timed out")

        ready, _, _ = select.select([fd], [], [], remaining)
        if not ready:
            raise TimeoutError("Zsh PTY test timed out")

        try:
            data = os.read(fd, 4096)
        except OSError as exc:
            if exc.errno == errno.EIO:
                break
            raise

        if not data:
            break

        output.extend(data)
except BaseException:
    os.kill(pid, signal.SIGKILL)
    os.waitpid(pid, 0)
    raise
finally:
    os.close(fd)

_, status = os.waitpid(pid, 0)
result = output.decode(errors="replace")
print(result)

assert os.waitstatus_to_exitcode(status) == 0
assert "can't change option: zle" not in result
assert "[PASS] PTY and fzf keybindings" in result
PY
echo 'Zsh smoke tests passed.'
