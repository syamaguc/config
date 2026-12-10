autoload -Uz compinit
zmodload zsh/complist
# Ignore insecure completion directories rather than prompt or trust them.
_zsh_cache="${XDG_CACHE_HOME:-$HOME/.cache}/zsh"
if command mkdir -p -- "$_zsh_cache"; then
    compinit -i -d "$_zsh_cache/zcompdump-$ZSH_VERSION"
else
    compinit -i -D
fi
unset _zsh_cache
zstyle ':completion:*' menu select=2
zstyle ':completion:*' matcher-list '' 'm:{[:lower:]}={[:upper:]}' '+m:{[:upper:]}={[:lower:]}'
zstyle ':completion:*' format '%B%F{blue}%d%f%b'
zstyle ':completion:*' group-name ''
_comp_options+=(globdots)
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search history-search-end
