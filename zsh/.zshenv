export ZDOTDIR=$HOME/.config/zsh

# SSH authentication agent
if [[ "$(uname -s)" == "Linux" \
      && -n "$XDG_RUNTIME_DIR" ]]; then
    if [[ -z "$SSH_CONNECTION" || -z "$SSH_AUTH_SOCK" ]]; then
        export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/ssh-agent.socket"
    fi
fi

# Interactive shell only
[[ ! -o interactive ]] && return

# NOTE: 
# If not running interactively, don't do anything
[ -z "$PS1" ] && return


#typeset -U path
#path=(
#  $HOME/.local/share/mise/shims(N-/)
#  $HOME/.local/bin(N-/)
#  $HOME/bin(N-/)
#  $HOME/snap/bin(N-/)
#  $HOME/.yarn/bin(N-/)
#  /snap/bin(N-/)
#  $path
#)

# OS specific settings
case "$(uname -s)" in
Darwin)
  eval "$(/opt/homebrew/bin/brew shellenv)"
	;;

Linux)
	;;

CYGWIN* | MINGW32* | MSYS* | MINGW*) ;;

*) ;;

esac

[ -f ~/.cargo/env ] && . "$HOME/.cargo/env"
