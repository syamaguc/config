#!/usr/bin/env bash
# ENGINE: generic check runner. Edit scripts/checks/arch.sh for app checks.
# Exit 0: all checks passed. Exit 1: a check failed. Exit 2: invalid usage.
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

platform=${1:-}
[[ $platform == arch && $# -gt 1 ]] || {
    echo 'Usage: make check [PROFILE=auto|default|thinkpad] (Arch only)' >&2
    exit 2
}
shift
MISE_BIN=${MISE_BIN:-$HOME/.local/bin/mise}
PASSED=0 FAILED=0
GREEN='' RED='' RESET=''
if [[ -t 1 && -z ${NO_COLOR+x} ]]; then
    GREEN=$'\033[32m' RED=$'\033[31m' RESET=$'\033[0m'
fi

section() { printf '\n=== %s ===\n\n' "$1"; }

check() {
    local name=$1 output
    shift
    if output=$("$@" 2>&1); then
        printf '%s[PASS]%s %s\n' "$GREEN" "$RESET" "$name"
        ((PASSED += 1))
    else
        printf '%s[FAIL]%s %s\n' "$RED" "$RESET" "$name"
        [[ -z $output ]] || printf '%s\n' "$output"
        ((FAILED += 1))
    fi
}

check_font() {
    fc-list : family | grep -F -- "$1" >/dev/null
}

check_packages() {
    local manifest raw pkg
    local -a packages
    manifest=$(package_manifest "$platform") || return 1
    raw=$(read_package_list "$manifest") || return 1
    [[ -n $raw ]] || { echo "Empty package manifest: $manifest"; return 1; }
    mapfile -t packages <<< "$raw"
    local failed=0
    for pkg in "${packages[@]}"; do
        if ! pacman -Q -- "$pkg" >/dev/null 2>&1; then
            printf 'Missing package: %s\n' "$pkg"
            failed=1
        fi
    done
    return "$failed"
}

# Use Stow itself to generate the expected file links in a temporary HOME.
# This respects Stow ignore rules without reimplementing them in Bash.
# Compare resolved paths so directory-folded and individual links both work.
check_stow_links() (
    local tmp expected link relative actual want count=0 failed=0
    tmp=$(mktemp -d) || return 1
    trap 'rm -rf -- "$tmp"' EXIT
    expected="$tmp/target"
    mkdir "$expected" || return 1
    stow --dir="$ROOT" --target="$expected" --no-folding "$@" || return 1
    find "$expected" -type l -print0 > "$tmp/links" || return 1
    while IFS= read -r -d '' link; do
        relative=${link#"$expected"/}
        ((count += 1))
        if ! want=$(realpath -e -- "$link") ||
           ! actual=$(realpath -e -- "$HOME/$relative") ||
           [[ "$actual" != "$want" ]]; then
            printf 'Missing or incorrect link: ~/%s\n' "$relative"
            failed=1
        fi
    done < "$tmp/links"
    if ((count == 0)); then
        echo 'No Stow links generated; check the package selection.'
        return 1
    fi
    return "$failed"
)

check_shell_files() {
    local file
    local paths
    # Tracked and new non-ignored files, not ignored plugin/cache directories.
    paths=$(mktemp) || { check 'Create file list' false; return; }
    if ! git -C "$ROOT" ls-files -z --cached --others --exclude-standard -- bin scripts zsh > "$paths"; then
        rm -f -- "$paths"
        check 'List repository shell files' false
        return
    fi
    while IFS= read -r -d '' file; do
        case "$file" in
            *.sh) check "Bash: $file" bash -n "$ROOT/$file" ;;
            *.zsh|*/.zshrc|*/.zshenv|*/.zprofile)
                check "Zsh: $file" zsh -n "$ROOT/$file" ;;
        esac
    done < "$paths"
    rm -f -- "$paths"
}

source "$ROOT/scripts/checks/$platform.sh" || exit 2

section 'Installed packages'
check 'All packages from manifest' check_packages

section 'Required commands'
for cmd in "${REQUIRED_COMMANDS[@]}"; do
    check "$cmd" command -v "$cmd"
done

section 'Fonts'
for font in "${REQUIRED_FONTS[@]}"; do
    check "$font" check_font "$font"
done

section 'Stow links'
check 'All selected Stow packages' check_stow_links "$@"

section 'Shell syntax'
check_shell_files
run_platform_checks

printf '\n================================\nPassed: %d\nFailed: %d\n================================\n' "$PASSED" "$FAILED"
((FAILED == 0))
