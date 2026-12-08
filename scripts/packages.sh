#!/usr/bin/env bash
# ENGINE: installation only. Edit pkg/ manifests to change packages.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

[[ ${1:-} == install && $# == 2 ]] || { echo "Usage: $0 install arch|ubuntu|macos" >&2; exit 2; }
platform=$2

if [[ $platform == macos ]]; then
    exec brew bundle --file="$ROOT/pkg/Brewfile"
fi

manifest=$(package_manifest "$platform")
raw=$(read_package_list "$manifest")
[[ -n $raw ]] || { echo "Empty package manifest: $manifest" >&2; exit 1; }
mapfile -t packages <<< "$raw"

case "$platform" in
    arch)
        flags=(-Syu --needed)
        [[ ${CI:-false} == true ]] && flags+=(--noconfirm)
        sudo pacman "${flags[@]}" -- "${packages[@]}"
        ;;
    ubuntu)
        flags=(install)
        [[ ${CI:-false} == true ]] && flags+=(-y)
        sudo apt-get update
        sudo apt-get "${flags[@]}" -- "${packages[@]}"
        ;;
esac
