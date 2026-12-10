#!/usr/bin/env bash
set -euo pipefail
[[ $# -ge 4 ]] || { echo 'Usage: stow.sh ROOT HOME plan|plan-update|link|relink|unlink PACKAGES...' >&2; exit 2; }
root=$1 target=$2 action=$3; shift 3
[[ -d $root && -d $target ]] || exit 2
command -v stow >/dev/null || { echo 'Install GNU Stow first (make install).' >&2; exit 1; }
# Never use --adopt or --override. Avoid creating new directory-folded links.
# Ignore known generated files, even if they still exist in older checkouts.
flags=(--dir="$root" --target="$target" --no-folding --verbose
  '--ignore=(^|/)\.config/lazygit/state\.yml$'
  '--ignore=(^|/)\.config/zsh/(plugins|completion)(/|$)'
  '--ignore=(^|/)(\.zcompdump[^/]*|\.zcompcache|\.zsh_history|\.zsh_sessions|\.DS_Store|__pycache__)(/|$)')
# Do not import ~/.stowrc or a working-directory .stowrc (e.g. --adopt).
# Stow's default ignore list still applies; per-package .stow-local-ignore works.
neutral=$(mktemp -d)
trap 'rm -rf -- "$neutral"' EXIT
cd "$neutral"
export HOME="$neutral"
# A plan is a required guard before any mutation, also when called standalone.
case $action in
  plan) stow "${flags[@]}" --simulate --stow "$@" ;;
  plan-update) stow "${flags[@]}" --simulate --restow "$@" ;;
  link) stow "${flags[@]}" --simulate --stow "$@"; stow "${flags[@]}" --stow "$@" ;;
  relink) stow "${flags[@]}" --simulate --restow "$@"; stow "${flags[@]}" --restow "$@" ;;
  unlink) stow "${flags[@]}" --simulate --delete "$@"; stow "${flags[@]}" --delete "$@" ;;
  *) echo "Unknown Stow operation: $action" >&2; exit 2 ;;
esac
