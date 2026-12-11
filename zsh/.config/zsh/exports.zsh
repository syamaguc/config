# History
ZSH_STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/zsh"

mkdir -p "$ZSH_STATE_DIR"

export HISTFILE="$ZSH_STATE_DIR/history"
export HISTSIZE=1100000
export SAVEHIST=1000000
