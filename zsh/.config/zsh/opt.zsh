setopt autocd extendedglob nomatch menucomplete interactive_comments
if [[ -t 0 ]]; then
    stty -ixon 2>/dev/null || true
fi
zle_highlight=('paste:none')
unsetopt BEEP
autoload -Uz colors && colors

# History options
setopt extended_history
setopt share_history
setopt hist_ignore_all_dups
setopt hist_expire_dups_first
setopt hist_save_no_dups
setopt hist_verify
setopt hist_reduce_blanks
setopt hist_no_store
setopt hist_expand

unsetopt inc_append_history
unsetopt inc_append_history_time
