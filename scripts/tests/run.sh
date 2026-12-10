#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
MISE_BIN=${MISE_BIN:-$HOME/.local/bin/mise}
cd "$ROOT"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
# Static shell syntax on all tracked + nonignored new configuration files.
git ls-files -z --cached --others --exclude-standard > "$tmp/files"
while IFS= read -r -d '' file; do
    [[ -f $file ]] || continue
    case "$file" in
        *.zsh|*/.zshrc|*/.zshenv|*/.zprofile) zsh -n "$file" ;;
        *.sh|*.bash|*/sketchybarrc|*/yabairc) bash -n "$file" ;;
    esac
done < "$tmp/files"
echo '[PASS] Shell syntax'
# Explicit pinned test-only Python dependency; use managed Python, no project env.
(cd "$HOME" && "$MISE_BIN" exec -- uv run --no-project --with 'PyYAML==6.0.3' python "$ROOT/scripts/tests/static.py" "$ROOT")
nvim --headless -u NONE -i NONE -l "$ROOT/scripts/tests/lua-check.lua" "$ROOT/nvim/.config/nvim"
git config --file "$ROOT/git/.gitconfig" --list >/dev/null
# These tests create their own temporary directories. Avoid inherited git settings.
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
bash "$ROOT/scripts/tests/stow-smoke.sh"
bash "$ROOT/scripts/tests/zsh-smoke.sh"
bash "$ROOT/scripts/tests/tmux-smoke.sh"
bash "$ROOT/scripts/tests/cli-tools-smoke.sh"
echo '[PASS] Common test suite'
