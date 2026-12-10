# Bootstrap for shells started without ZDOTDIR.
export ZDOTDIR="$HOME/.config/zsh"
[[ ! -r "$ZDOTDIR/.zshenv" ]] || source "$ZDOTDIR/.zshenv"
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
