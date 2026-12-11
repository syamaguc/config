#!/usr/bin/env bash
# Run only after the official packages have been fully synchronized by pacman.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"
[[ $# == 1 && ($1 == install || $1 == upgrade || $1 == optional) ]] || {
    echo 'Usage: aur.sh install|upgrade|optional' >&2; exit 2;
}
[[ $(id -u) != 0 ]] || { echo 'Never build AUR packages as root.' >&2; exit 2; }
action=$1
required=$(read_package_list "$(aur_manifest required)")
optional=$(read_package_list "$(aur_manifest optional)")
[[ -n $required ]] || { echo 'Empty required AUR manifest' >&2; exit 1; }
ci=0
if [[ ${CI:-false} == true && ${DOTFILES_CI_ISOLATED:-0} == 1 ]]; then ci=1; fi

ensure_paru() (
    if command -v paru >/dev/null 2>&1 && paru --version >/dev/null 2>&1; then exit 0; fi
    # Also repairs a helper broken by an official libalpm upgrade.
    build=$(mktemp -d)
    trap 'rm -rf -- "$build"' EXIT
    git clone --depth 1 https://aur.archlinux.org/paru.git "$build/paru"
    cd "$build/paru"
    flags=(-si)
    if ((ci)); then
        flags+=(--noconfirm)
    else
        # Review all build files before executing the PKGBUILD.
        git ls-files
        printf 'Review AUR build files in %s (another terminal).\n' "$PWD" >&2
        cat PKGBUILD
        read -r -p 'Build and install paru? [y/N] ' answer </dev/tty
        [[ $answer == [yY] || $answer == [yY][eE][sS] ]] || exit 1
    fi
    makepkg "${flags[@]}"
    paru --version
)
ensure_paru

packages=()
while IFS= read -r pkg; do
    if [[ $action == upgrade ]] || ! pacman -Q -- "$pkg" >/dev/null 2>&1; then
        packages+=("$pkg")
    fi
done <<< "$required"
if [[ -n $optional && $action != install ]]; then
    while IFS= read -r pkg; do
        if [[ $action == optional ]]; then
            if ! pacman -Q -- "$pkg" >/dev/null 2>&1; then packages+=("$pkg"); fi
        elif pacman -Q -- "$pkg" >/dev/null 2>&1; then
            packages+=("$pkg")
        fi
    done <<< "$optional"
fi
# Explicit upgrades also update the source-built helper if managed by pacman.
if [[ $action == upgrade ]] && pacman -Q -- paru >/dev/null 2>&1; then
    packages+=(paru)
fi
if ((${#packages[@]})); then
    flags=(-S --aur --needed)
    if ((ci)); then flags+=(--noconfirm --skipreview); else flags+=(--review); fi
    paru "${flags[@]}" -- "${packages[@]}"
fi
# Catch a silently incomplete transaction rather than relying on command presence.
while IFS= read -r pkg; do pacman -Q -- "$pkg"; done <<< "$required"
if [[ $action == optional && -n $optional ]]; then
    while IFS= read -r pkg; do pacman -Q -- "$pkg"; done <<< "$optional"
fi
