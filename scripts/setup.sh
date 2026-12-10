#!/usr/bin/env bash
set -euo pipefail
[[ $# == 2 ]] || { echo 'Usage: setup.sh setup|update|runtimes /absolute/path/to/mise' >&2; exit 2; }
action=$1 mise=$2
[[ $mise == /* ]] || { echo 'MISE must be an absolute path' >&2; exit 2; }
cd "$HOME"
config="${XDG_CONFIG_HOME:-$HOME/.config}/mise/config.toml"
install_mise() (
    # Stage in the same filesystem; do not overwrite a package-manager symlink.
    [[ ! -L $mise ]] || { echo "mise is a symlink: $mise; update it via its package manager" >&2; exit 1; }
    mkdir -p "$(dirname "$mise")"
    tmp=$(mktemp -d "$(dirname "$mise")/.mise-install.XXXXXX")
    trap 'rm -rf -- "$tmp"' EXIT
    curl --fail --silent --show-error --location --retry 4 --connect-timeout 20 https://mise.run -o "$tmp/install.sh"
    MISE_INSTALL_PATH="$tmp/mise" sh "$tmp/install.sh"
    test -x "$tmp/mise"
    "$tmp/mise" --version
    # Preserve a rollback copy only after the replacement passed its version check.
    if [[ -f $mise ]]; then cp -p -- "$mise" "$mise.bak"; fi
    mv -f -- "$tmp/mise" "$mise"
)
case $action in
    update) install_mise ;;
    setup)
        [[ -r $config ]] || { echo 'Link mise config first (make link).' >&2; exit 1; }
        [[ -x $mise ]] || install_mise
        "$mise" --version
        "$mise" install
        "$mise" run common
        "$mise" reshim
        # Explicit install: no network access during ordinary Zsh startup.
        CI=true ZDOTDIR="$HOME/.config/zsh" ZSH_SKIP_MISE=1 ZSH_SKIP_PLUGINS=1 ZSH_AUTO_VENV=0 ZSH_TMUX_PROMPT=0 \
            zsh -ic 'zsh-plugins-install' </dev/null
        ;;
    runtimes)
        [[ -r $config && -x $mise ]] || { echo 'Run make setup first.' >&2; exit 1; }
        "$mise" upgrade --no-prune
        "$mise" run common
        "$mise" reshim
        ;;
    *) echo "Unknown setup operation: $action" >&2; exit 2 ;;
esac
