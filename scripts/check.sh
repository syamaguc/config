#!/usr/bin/env bash

set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

FAILED=0
PASSED=0

GREEN='\033[32m'
RED='\033[31m'
RESET='\033[0m'

check() {
  local name="$1"
  shift

  local output

  if output=$("$@" 2>&1); then
    printf "${GREEN}[PASS]${RESET} %s\n" "$name"
    ((PASSED += 1))
  else
    printf "${RED}[FAIL]${RESET} %s\n" "$name"
    printf '%s\n' "$output"
    ((FAILED += 1))
  fi
}

check_link() {
  local target="$1"
  local source="$2"

  [[ -e "$target" ]] &&
    [[ "$(realpath "$target")" == "$(realpath "$source")" ]]
}

echo
echo "=== Required Commands ==="
echo

COMMANDS=(
  git
  zsh
  nvim
  tmux
  stow
  alacritty
  i3
  polybar
  picom
  conky
  dunst
  rofi
  fzf
  rg
  bat
)

for cmd in "${COMMANDS[@]}"; do
  check "$cmd" command -v "$cmd"
done

echo
echo "=== Symbolic Links ==="
echo

for app in i3 polybar picom conky dunst rofi nvim alacritty; do
  check "$app config" \
    check_link \
    "$HOME/.config/$app" \
    "$ROOT/$app/.config/$app"
done

check "zshenv" check_link \
  "$HOME/.zshenv" \
  "$ROOT/zsh/.zshenv"

check "gitconfig" check_link \
  "$HOME/.gitconfig" \
  "$ROOT/git/.gitconfig"

check "tmux config" check_link \
  "$HOME/.tmux.conf" \
  "$ROOT/tmux/.tmux.conf"

echo
echo "=== Configuration Syntax ==="
echo

check "i3 configuration" \
  i3 -C -c "$HOME/.config/i3/config"

check "zsh configuration" \
  zsh -n "$HOME/.config/zsh/.zshrc"

check "zshenv configuration" \
  zsh -n "$HOME/.zshenv"

while IFS= read -r -d '' file; do
  check "Shell: ${file#"$ROOT"/}" bash -n "$file"
done < <(
  find "$ROOT/bin" "$ROOT/scripts" \
    -type f -name '*.sh' -print0
)

echo
echo "=== Runtime Dependencies ==="
echo

check "Python i3ipc" \
  /usr/bin/python3 -c "import i3ipc"

check "Neovim" nvim --version
check "Polybar" polybar --version
check "Alacritty" alacritty --version

check "mise" "$HOME/.local/bin/mise" --version

check "mise Python" \
  "$HOME/.local/bin/mise" exec -- python --version

check "mise Node.js" \
  "$HOME/.local/bin/mise" exec -- node --version

echo
echo "================================"
printf "Passed: %d\n" "$PASSED"
printf "Failed: %d\n" "$FAILED"
echo "================================"

if ((FAILED > 0)); then
  exit 1
fi

exit 0
