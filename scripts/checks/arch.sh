#!/usr/bin/env bash
# =============================================================================
# EDIT HERE: Arch-specific functional checks
# Packages and Stow links are already checked automatically by check.sh.
# Add only executable, font or runtime requirements worth testing separately.
# Comment out an entry to disable that individual check.
# =============================================================================

REQUIRED_COMMANDS=(
    # Core / development
    git
    zsh
    stow
    curl
    jq
    nvim
    tmux
    fzf
    rg
    fd
    bat

    # Desktop
    alacritty
    i3
    i3-msg
    polybar
    picom
    conky
    dunst
    dunstctl
    rofi
    feh
    notify-send
    nm-applet
    fcitx5
    scrot
    i3lock
    xss-lock
    xclip
    xset
    xrdb
    xmodmap
    xrandr
    xprop
    autorandr
    pavucontrol

    # Maintenance
    checkupdates
    paccache
    pacdiff

    # Optional / AUR (not installed by the current bootstrap)
    # greenclip
    # gyazo
    # google-chrome-stable
)

REQUIRED_FONTS=(
    'Hack Nerd Font'
    'JetBrainsMono Nerd Font'
    'Noto Sans CJK JP'
)

# Add checks as: check "description" command arg1 arg2 ...
# Do not start long-running GUI apps in this headless check.
run_platform_checks() {
    section 'Configuration syntax'
    check 'i3 configuration' i3 -C -c "$HOME/.config/i3/config"

    section 'Runtime dependencies'
    check 'System Python i3ipc' /usr/bin/python3 -c 'import i3ipc'
    check 'Autotiling CLI' "$HOME/bin/autotiling" --help
    check 'Neovim' nvim --version
    check 'Polybar' polybar --version
    check 'Alacritty' alacritty --version
    check 'mise' "$MISE_BIN" --version
    check 'mise Python' "$MISE_BIN" exec -- python --version
    check 'mise Node.js' "$MISE_BIN" exec -- node --version

    # Example:
    # check 'btop' btop --version
}
