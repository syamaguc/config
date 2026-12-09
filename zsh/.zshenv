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
