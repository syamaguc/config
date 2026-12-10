# EDIT HERE: Arch-specific requirements. Do not launch desktop services in CI.
REQUIRED_COMMANDS=(alacritty i3 i3-msg polybar picom conky dunst dunstctl rofi feh notify-send nm-applet fcitx5 scrot i3lock xss-lock xclip xset xrdb xmodmap xrandr xprop pavucontrol checkupdates paccache pacdiff xdg-open)
run_platform_checks() {
    section 'Arch Linux'
    check 'i3 configuration' i3 -C -c "$HOME/.config/i3/config"
    check 'System Python i3ipc' /usr/bin/python3 -c 'import i3ipc'
    check 'Autotiling CLI' "$HOME/bin/autotiling" --help
    check 'Polybar version' polybar --version
    check 'Alacritty version' alacritty --version
    check 'tmux-256color terminfo' infocmp tmux-256color
    skip 'X11 desktop startup, audio, Bluetooth, i3lock and systemd user services require an actual desktop session.'
}
