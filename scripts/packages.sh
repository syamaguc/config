#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"
[[ $# == 2 && ($1 == install || $1 == upgrade || $1 == optional) ]] || {
  echo 'Usage: packages.sh install|upgrade|optional arch|macos' >&2
  exit 2
}
action=$1 platform=$2
case "$platform" in
macos)
  [[ $action != optional ]] || { echo "Optional AUR packages require Arch Linux." >&2; exit 2; }
  command -v brew >/dev/null || {
    echo 'Install Homebrew and Xcode Command Line Tools first: https://brew.sh/' >&2
    exit 1
  }
  flags=(bundle install --file="$ROOT/pkg/Brewfile")
  [[ $action != install ]] || flags+=(--no-upgrade)
  # Avoid parallel build race in SketchyBar's Makefile.
  HOMEBREW_MAKE_JOBS=1 brew_call "${flags[@]}"
  ;;
arch)
  [[ $(id -u) != 0 ]] || { echo "Run AUR installation as a regular user." >&2; exit 2; }
  manifest=$(package_manifest "$platform")
  raw=$(read_package_list "$manifest")
  [[ -n $raw ]] || {
    echo "Empty package manifest: $manifest" >&2
    exit 1
  }
  packages=()
  while IFS= read -r pkg; do packages+=("$pkg"); done <<<"$raw"
  flags=(-Syu --needed)
  [[ ${CI:-false} != true ]] || flags+=(--noconfirm)
  sudo pacman "${flags[@]}" -- "${packages[@]}"
  bash "$ROOT/scripts/aur.sh" "$action"
  ;;
*)
  echo "Unsupported platform: $platform" >&2
  exit 2
  ;;
esac
