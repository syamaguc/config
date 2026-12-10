bindkey -v
# 100 ms for escape sequences, including SSH/tmux.
KEYTIMEOUT=10

# Cursor shape, no escape sequences when stdout is redirected.
_zsh_cursor() {
    [[ -t 1 && ${TERM:-dumb} != dumb ]] || return 0
    case $1 in
        block) printf '\e[1 q' ;;
        beam)  printf '\e[5 q' ;;
    esac
}
zle-keymap-select() {
    case $KEYMAP in
        vicmd) _zsh_cursor block ;;
        *) _zsh_cursor beam ;;
    esac
}
zle-line-init() { zle -K viins; _zsh_cursor beam; }
_zsh_cursor_preexec() { _zsh_cursor beam; }
zle -N zle-keymap-select
zle -N zle-line-init
autoload -Uz add-zsh-hook
add-zsh-hook preexec _zsh_cursor_preexec
_zsh_cursor beam
