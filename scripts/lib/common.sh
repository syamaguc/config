#!/usr/bin/env bash
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
read_package_list() {
    awk '
        { sub(/#.*/, ""); gsub(/^[[:space:]]+|[[:space:]]+$/, "") }
        NF {
            if ($0 !~ /^[[:alnum:]@._+][[:alnum:]@._+:-]*$/) {
                printf "%s:%d: invalid package name: %s\n", FILENAME, FNR, $0 > "/dev/stderr"
                exit 1
            }
            if (!seen[$0]++) print
        }
    ' "$1"
}
package_manifest() {
    case "$1" in
        arch) printf '%s\n' "$ROOT/pkg/package.pacman.txt" ;;
        *) echo "No text package manifest for $1" >&2; return 1 ;;
    esac
}
aur_manifest() {
    case "$1" in
        required) printf '%s\n' "$ROOT/pkg/package.aur.txt" ;;
        optional) printf '%s\n' "$ROOT/pkg/package.aur.optional.txt" ;;
        *) echo "Unknown AUR manifest: $1" >&2; return 1 ;;
    esac
}
# On GitHub-hosted macOS only, install casks in the disposable runner's actual
# HOME while testing dotfiles in a separate, empty HOME. Normal users never need this.
brew_call() {
    if [[ ${CI:-} == true && -n ${DOTFILES_CI_BREW_HOME:-} ]]; then
        HOME="$DOTFILES_CI_BREW_HOME" brew "$@"
    else
        brew "$@"
    fi
}
font_list() {
    if [[ ${CI:-} == true && -n ${DOTFILES_CI_BREW_HOME:-} ]]; then
        HOME="$DOTFILES_CI_BREW_HOME" fc-list -f '%{family}\n'
    else
        fc-list -f '%{family}\n'
    fi
}
