#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
MISE_BIN=${MISE_BIN:-$HOME/.local/bin/mise}
cd "$ROOT"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
# Static shell syntax on all tracked + nonignored new configuration files.
git ls-files -z --cached --others --exclude-standard >"$tmp/files"
while IFS= read -r -d '' file; do
  [[ -f $file ]] || continue
  case "$file" in
  *.zsh | */.zshrc | */.zshenv | */.zprofile) zsh -n "$file" ;;
  *.sh | *.bash | */sketchybarrc | */yabairc) bash -n "$file" ;;
  esac
done <"$tmp/files"
echo '[PASS] Shell syntax'
# Explicit pinned test-only Python dependency; use managed Python, no project env.
(cd "$HOME" && "$MISE_BIN" exec -- uv run --no-project --with 'PyYAML==6.0.3' python "$ROOT/scripts/tests/static.py" "$ROOT")
nvim --headless -u NONE -i NONE -l "$ROOT/scripts/tests/lua-check.lua" "$ROOT/nvim/.config/nvim"
git config --file "$ROOT/git/.gitconfig" --list >/dev/null
# These tests create their own temporary directories. Avoid inherited git settings.
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null

PASSED=0
FAILED=0

run_test() {
  local name=$1
  shift

  printf '\n=== %s ===\n' "$name"

  if "$@"; then
    printf '[PASS] %s\n' "$name"
    PASSED=$((PASSED + 1))
  else
    printf '[FAIL] %s\n' "$name"
    FAILED=$((FAILED + 1))
  fi
}

run_test 'Stow' bash "$ROOT/scripts/tests/stow-smoke.sh"
run_test 'Zsh' bash "$ROOT/scripts/tests/zsh-smoke.sh"
run_test 'Ghostty and Yazi config (offline)' python3 "$ROOT/scripts/tests/ghostty-config-test.py"
run_test 'tmux' bash "$ROOT/scripts/tests/tmux-smoke.sh"
run_test 'CLI tools' bash "$ROOT/scripts/tests/cli-tools-smoke.sh"
run_test 'Alacritty installer (offline)' python3 "$ROOT/scripts/tests/alacritty-install-test.py"
run_test 'Fcitx5 settings (offline)' python3 "$ROOT/scripts/tests/fcitx5-test.py"

printf '\n=== Smoke test summary ===\n'
printf 'Passed: %d\n' "$PASSED"
printf 'Failed: %d\n' "$FAILED"

if ((FAILED > 0)); then
  exit 1
fi

echo '[PASS] Common test suite'
