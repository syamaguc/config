# EDIT HERE: Arch-specific requirements. Do not launch desktop services in CI.
REQUIRED_COMMANDS=(alacritty ghostty i3 i3-msg polybar picom conky dunst dunstctl rofi feh notify-send nm-applet fcitx5 scrot i3lock greenclip paru xss-lock xclip xset xrdb xmodmap xrandr xprop pavucontrol checkupdates paccache pacdiff xdg-open bluetoothctl blueman-manager wpctl pactl)
REQUIRED_FONTS+=('Source Han Sans JP' 'Liberation Sans' 'Noto Color Emoji')
run_platform_checks() {
    section 'Arch Linux'
    check 'paru executable works' paru --version
    check 'i3lock-color installed' pacman -Q i3lock-color
    check 'rofi-greenclip installed' pacman -Q rofi-greenclip
    check 'i3 configuration' i3 -C -c "$HOME/.config/i3/config"
    check 'System Python i3ipc' /usr/bin/python3 -c 'import i3ipc'
    check 'Autotiling CLI' "$HOME/bin/autotiling" --help
    check 'Polybar version' polybar --version
    check_log 'Polybar host profiles' bash "$ROOT/scripts/tests/polybar-profile-test.sh"
    check 'SKK dictionary package' pacman -Q skk-jisyo
    check 'StickyShift rule' test -f "$HOME/.config/libskk/rules/StickyShift/metadata.json"
    check 'Fcitx5 settings (drift is informational)' /usr/bin/python3 "$ROOT/fcitx5/manage.py" status
    check 'Alacritty version' alacritty --version
    check 'Ghostty version' ghostty +version
    check 'Ghostty configuration' ghostty +validate-config --config-file="$HOME/.config/ghostty/config.ghostty"
    check 'xterm-ghostty terminfo' infocmp xterm-ghostty
    check 'tmux-256color terminfo' infocmp tmux-256color
    skip 'X11 desktop startup, audio, Bluetooth, i3lock and systemd user services require an actual desktop session.'
}
