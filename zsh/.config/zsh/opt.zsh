setopt autocd extendedglob nomatch menucomplete interactive_comments
if [[ -t 0 ]]; then
    stty -ixon 2>/dev/null || true
fi
zle_highlight=('paste:none')
unsetopt BEEP
setopt hist_ignore_all_dups hist_verify hist_reduce_blanks
setopt hist_save_no_dups hist_no_store hist_expand inc_append_history
autoload -Uz colors && colors
