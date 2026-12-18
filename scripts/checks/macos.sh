# EDIT HERE: macOS-specific requirements.
REQUIRED_COMMANDS=(brew yabai skhd aerospace sketchybar SwitchAudioSource pbcopy pbpaste choose)
alacritty_path() {
    if command -v alacritty >/dev/null 2>&1; then command -v alacritty
    elif [[ -x /Applications/Alacritty.app/Contents/MacOS/alacritty ]]; then printf '%s\n' /Applications/Alacritty.app/Contents/MacOS/alacritty
    elif [[ -x "$HOME/Applications/Alacritty.app/Contents/MacOS/alacritty" ]]; then printf '%s\n' "$HOME/Applications/Alacritty.app/Contents/MacOS/alacritty"
    else return 1; fi
}
ghostty_path() {
    if command -v ghostty >/dev/null 2>&1; then command -v ghostty
    elif [[ -x /Applications/Ghostty.app/Contents/MacOS/ghostty ]]; then printf '%s\n' /Applications/Ghostty.app/Contents/MacOS/ghostty
    elif [[ -x "$HOME/Applications/Ghostty.app/Contents/MacOS/ghostty" ]]; then printf '%s\n' "$HOME/Applications/Ghostty.app/Contents/MacOS/ghostty"
    else return 1; fi
}
check_macos_ghostty() { local exe; exe=$(ghostty_path) || return 1; "$exe" "$@"; }
check_macos_alacritty() { local exe; exe=$(alacritty_path) || return 1; "$exe" --version; }
check_macos_firefox() {
    local app_home=$HOME
    if [[ ${CI:-} == true && -n ${DOTFILES_CI_BREW_HOME:-} ]]; then app_home=$DOTFILES_CI_BREW_HOME; fi
    [[ -d /Applications/Firefox.app || -d "$app_home/Applications/Firefox.app" ]]
}
run_platform_checks() {
    section 'macOS'
    check 'Brewfile Ruby syntax' ruby -c "$ROOT/pkg/Brewfile"
    check 'yabai version' yabai --version
    check 'skhd version' skhd --version
    check 'AeroSpace version' aerospace --version
    check 'SketchyBar version' sketchybar --version
    check_log 'SketchyBar mock startup' bash "$ROOT/scripts/tests/sketchybar-smoke.sh"
    check 'tmux-256color terminfo' infocmp tmux-256color
    check 'Firefox application' check_macos_firefox
    check 'Ghostty version' check_macos_ghostty +version
    check 'Ghostty configuration' check_macos_ghostty +validate-config --config-file="$HOME/.config/ghostty/config.ghostty"
    if alacritty_path >/dev/null 2>&1; then
        check 'Alacritty version' check_macos_alacritty
    elif [[ ${CI:-} == true && ${DOTFILES_CI_ISOLATED:-0} == 1 && ${STRICT_DESKTOP:-0} != 1 ]]; then
        skip 'Alacritty installation is intentionally excluded from isolated CI.'
    else
        check 'Alacritty installed (run make install-alacritty)' check_macos_alacritty
    fi
    skip 'Maccy preferences and GUI launch are manual (make macos-desktop).'
    skip 'SIP, Accessibility, hotkeys, AquaSKK, SketchyBar rendering, clipboard and sound require a logged-in desktop.'
}
