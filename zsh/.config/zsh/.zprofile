# macOS path_helper may reorder PATH after .zshenv.
if [[ $OSTYPE == darwin* ]]; then
    source "$ZDOTDIR/.zshenv"
fi
# Optional system information: ZSH_SHOW_FASTFETCH=1 before starting shell.
if [[ -o interactive && -t 1 && ${ZSH_SHOW_FASTFETCH:-0} == 1 ]] && (( $+commands[fastfetch] )); then
    fastfetch
fi
