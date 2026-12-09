
typeset -U path
path=(
  $HOME/.local/share/mise/shims(N-/)
  $HOME/.local/bin(N-/)
  $HOME/bin(N-/)
  $HOME/snap/bin(N-/)
  $HOME/.yarn/bin(N-/)
  /snap/bin(N-/)
  $path
)

##############################
#    Load setting files
##############################
source $ZDOTDIR/functions.zsh

zsh_add_file "opt.zsh"
zsh_add_file "exports.zsh"
zsh_add_file "aliases.zsh"
zsh_add_file "plugin.zsh"
zsh_add_file "prompt.zsh"
zsh_add_file "fzf.zsh"
zsh_add_file "completions.zsh"
zsh_add_file "vim.zsh"
zsh_add_file "tmux.zsh"
zsh_add_file "keybind.zsh"

##############################
#   Tools insert path
##############################

# for mise
[ -f ~/.local/bin/mise ] && eval "$(~/.local/bin/mise activate zsh)"

# bun completions
[ -s "/Users/syamaguc/.bun/_bun" ] && source "/Users/syamaguc/.bun/_bun"


# fzf
[ -f /usr/share/fzf/completion.zsh ] && source /usr/share/fzf/completion.zsh
[ -f /usr/share/fzf/key-bindings.zsh ] && source /usr/share/fzf/key-bindings.zsh
[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh
[ -f $ZDOTDIR/completion/_fnm ] && fpath+="$ZDOTDIR/completion/"

# pacman 
[ -f /usr/share/doc/pkgfile/command-not-found.zsh ] && source /usr/share/doc/pkgfile/command-not-found.zsh

# alacritty
fpath+=${ZDOTDIR:-~}/.zsh_functions

# SSH authentication agent
if [[ "$OSTYPE" == linux* && -n "$XDG_RUNTIME_DIR" ]]; then
    if [[ -z "$SSH_CONNECTION" || ! -S "$SSH_AUTH_SOCK" ]]; then
        export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/ssh-agent.socket"
    fi
fi
