#!/usr/bin/env bash
# Native GitHub-hosted macOS runner, separate dotfiles HOME and checkout.
# Homebrew/casks are installed into the ephemeral runner, not a user's machine.
set -euo pipefail
[[ ${GITHUB_ACTIONS:-} == true && ${RUNNER_OS:-} == macOS && -n ${RUNNER_TEMP:-} && $# == 1 ]] || { echo 'Refusing outside GitHub-hosted macOS CI' >&2; exit 2; }
source_repo=$1
runner_home=$HOME
# Host may have preinstalled tools; the dotfiles/runtimes HOME starts empty.
tmp=$(mktemp -d "$RUNNER_TEMP/dotfiles.XXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
mkdir "$tmp/home"
GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null git clone --local --no-hardlinks "$source_repo" "$tmp/repo"
cd "$tmp/repo"
git checkout --detach "$(git -C "$source_repo" rev-parse HEAD)"
export HOME="$tmp/home" DOTFILES_CI_BREW_HOME="$runner_home" DOTFILES_CI_ISOLATED=1 CI=true
export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_CLEANUP=1 HOMEBREW_NO_ANALYTICS=1
# Avoid using a preconfigured developer runtime from the runner environment.
export PATH="$HOME/.local/bin:/opt/homebrew/bin:/opt/homebrew/sbin:/usr/local/bin:/usr/local/sbin:/usr/bin:/bin:/usr/sbin:/sbin"
bash scripts/ci/scenario.sh default
