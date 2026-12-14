#!/usr/bin/env bash
# ENGINE: common validation; per-platform additions are in scripts/checks/.
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"
platform=${1:-}
[[ $# -gt 1 && ( $platform == arch || $platform == macos ) ]] || { echo 'Usage: check.sh arch|macos PACKAGES...' >&2; exit 2; }
shift
MISE_BIN=${MISE_BIN:-$HOME/.local/bin/mise}
export MISE_BIN
PASSED=0 FAILED=0 SKIPPED=0
section() { printf '\n=== %s ===\n' "$1"; }
check() {
    local name=$1 output
    shift
    if output=$("$@" 2>&1); then
        printf '[PASS] %s\n' "$name"; ((PASSED += 1))
    else
        printf '[FAIL] %s\n' "$name"; [[ -z $output ]] || printf '%s\n' "$output"; ((FAILED += 1))
    fi
    return 0
}
check_log() {
    local name=$1
    shift
    if "$@"; then printf '[PASS] %s\n' "$name"; ((PASSED += 1))
    else printf '[FAIL] %s\n' "$name"; ((FAILED += 1)); fi
    return 0
}
skip() { printf '[SKIP] %s\n' "$*"; ((SKIPPED += 1)); return 0; }
check_font() { font_list | tr ',' '\n' | grep -Fx -- "$1" >/dev/null; }
check_packages() {
    local manifest raw pkg failed=0
    if [[ $platform == macos ]]; then
        brew_call bundle check --no-upgrade --file="$ROOT/pkg/Brewfile"
        return $?
    fi
    for manifest in "$(package_manifest "$platform")" "$(aur_manifest required)"; do
        raw=$(read_package_list "$manifest") || return 1
        [[ -n $raw ]] || return 1
        while IFS= read -r pkg; do
            if ! pacman -Q -- "$pkg" >/dev/null 2>&1; then
                printf 'Missing package: %s\n' "$pkg"; failed=1
            fi
        done <<< "$raw"
    done
    return "$failed"
}
# Use Stow itself to compute expected links, and Python's realpath to support BSD
# and GNU environments. Accept existing directory-folded links as well.
check_stow_links() (
    local tmp
    tmp=$(mktemp -d) || exit 1
    trap 'rm -rf -- "$tmp"' EXIT
    mkdir "$tmp/target" || exit 1
    bash "$ROOT/scripts/stow.sh" "$ROOT" "$tmp/target" link "$@" || exit 1
    python3 - "$tmp/target" "$HOME" <<'PY'
import os, sys
from pathlib import Path
expected, home = map(Path, sys.argv[1:])
count = failures = 0
for p in expected.rglob('*'):
    if not p.is_symlink(): continue
    count += 1
    actual = home / p.relative_to(expected)
    try:
        ok = actual.resolve(strict=True) == p.resolve(strict=True)
    except (OSError, RuntimeError):
        ok = False
    if not ok:
        print('Missing or incorrect link:', actual)
        failures += 1
print(f'Checked {count} links; {failures} errors')
raise SystemExit(int(not count or bool(failures)))
PY
)
check_runtime() { (cd "$HOME" && "$MISE_BIN" exec -- "$@"); }
check_pynvim() { check_runtime sh -c 'command -v pynvim-python && pynvim-python -c "import pynvim; print(pynvim.__file__)"'; }
check_mise_missing() (
    cd "$HOME" || exit 1
    local_result=$("$MISE_BIN" ls --missing --json) || exit 1
    if ! printf '%s\n' "$local_result" | jq -e 'type == "object" and ([.[] | .[]] | length == 0)' >/dev/null; then
        printf '%s\n' "$local_result"; exit 1
    fi
)
check_nvim_minimum() { nvim --headless -u NONE -i NONE '+lua if vim.fn.has("nvim-0.12")==0 then vim.cmd("cquit 1") end' +qa; }
check_zsh_plugins() {
    CI=true ZDOTDIR="$HOME/.config/zsh" ZSH_SKIP_MISE=1 ZSH_SKIP_PLUGINS=1 ZSH_AUTO_VENV=0 ZSH_TMUX_PROMPT=0 \
        zsh -ic 'for repo in "${ZSH_PLUGINS[@]}"; do d=$(_zsh_plugin_dir "$repo"); [[ -d "$d/.git" ]] || { print -u2 -- "Missing $repo"; exit 1; }; done' </dev/null
}
source "$ROOT/scripts/checks/common.sh" || exit 2
source "$ROOT/scripts/checks/$platform.sh" || exit 2
section 'Packages'
check 'Installed manifest packages' check_packages
section 'Commands'
for cmd in "${COMMON_COMMANDS[@]}" "${REQUIRED_COMMANDS[@]}"; do check "$cmd" command -v "$cmd"; done
section 'Fonts'
for font in "${REQUIRED_FONTS[@]}"; do check "$font" check_font "$font"; done
section 'Links'
check 'All expected Stow links' check_stow_links "$@"
section 'Development runtimes'
check 'Neovim >= 0.12 (refactoring Extra)' check_nvim_minimum
check 'Tree-sitter CLI' tree-sitter --version
check 'mise executable' "$MISE_BIN" --version
check 'All requested mise tools installed' check_mise_missing
check 'mise Python' check_runtime python --version
check 'mise uv' check_runtime uv --version
check 'mise Node.js' check_runtime node --version
check 'mise Bun' check_runtime bun --version
check 'mise pnpm' check_runtime pnpm --version
check 'mise Go' check_runtime go version
check 'mise Deno' check_runtime deno --version
check 'Neovim Node provider executable' check_runtime sh -c 'command -v neovim-node-host'
check 'Neovim Python provider' check_pynvim
check 'TPM checkout' test -d "$HOME/.tmux/plugins/tpm/.git"
check 'Zsh plugin checkouts' check_zsh_plugins
section 'Isolated smoke tests'
check_log 'Common static and smoke tests' bash "$ROOT/scripts/tests/run.sh"
run_platform_checks
printf '\nPassed: %d | Failed: %d | Skipped: %d\n' "$PASSED" "$FAILED" "$SKIPPED"
((FAILED == 0))
