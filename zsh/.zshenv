export ZDOTDIR=$HOME/.config/zsh

# Interactive shell only
[[ ! -o interactive ]] && return

# NOTE: 
# If not running interactively, don't do anything
[ -z "$PS1" ] && return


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

# for mac
typeset -U path

path=(
    "$HOME/.local/bin"
    "$HOME/bin"
    $path
)

# Homebrew
if [[ "$OSTYPE" == darwin* ]]; then
    if [[ -x /opt/homebrew/bin/brew ]]; then
        eval "$(/opt/homebrew/bin/brew shellenv)"
    elif [[ -x /usr/local/bin/brew ]]; then
        eval "$(/usr/local/bin/brew shellenv)"
    fi
fi
