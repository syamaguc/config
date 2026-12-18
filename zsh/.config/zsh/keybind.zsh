# Common keyboard behavior. Native vi command mode remains intact.
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search history-search-end
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
zle -N history-beginning-search-backward-end history-search-end
zle -N history-beginning-search-forward-end history-search-end

bindkey -M viins '^A' beginning-of-line
bindkey -M viins '^E' end-of-line
bindkey -M viins '^B' backward-char
bindkey -M viins '^F' forward-char
bindkey -M viins '^H' backward-delete-char
bindkey -M viins '^?' backward-delete-char
bindkey -M viins '^L' clear-screen
bindkey -M viins '^P' history-beginning-search-backward-end
bindkey -M viins '^N' history-beginning-search-forward-end
bindkey -M viins '^K' up-line-or-beginning-search
# Ctrl-J and Ctrl-M keep normal Enter behavior, including HHKB/terminal.
bindkey -M viins '^J' accept-line
bindkey -M viins '^M' accept-line
bindkey -M viins '^[[A' up-line-or-beginning-search
bindkey -M viins '^[[B' down-line-or-beginning-search
bindkey -M viins '^[b' backward-word
bindkey -M viins '^[f' forward-word

# Completion menu: Ctrl+H/J/K/L navigation.
bindkey -M menuselect '^H' vi-backward-char
bindkey -M menuselect '^J' vi-down-line-or-history
bindkey -M menuselect '^K' vi-up-line-or-history
bindkey -M menuselect '^L' vi-forward-char

## Ranger without replacing a partially typed command.
#_zsh_open_ranger() {
#    zle -I
#    command ranger </dev/tty >/dev/tty
#    zle reset-prompt
#}
#if (( $+commands[ranger] )); then
#    zle -N _zsh_open_ranger
#    bindkey -M viins '^O' _zsh_open_ranger
#fi

# Yazi without replacing a partially typed command.
_zsh_open_yazi() {
    zle -I
    command yazi </dev/tty >/dev/tty
    zle reset-prompt
}
if (( $+commands[yazi] )); then
    zle -N _zsh_open_yazi
    bindkey -M viins '^O' _zsh_open_yazi
fi
