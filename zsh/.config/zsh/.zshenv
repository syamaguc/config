# All shells: no output, interaction or network access.
export ZDOTDIR="${ZDOTDIR:-$HOME/.config/zsh}"
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"

typeset -U path fpath

if [[ $OSTYPE == darwin* ]]; then
    _zsh_brew=''
    if [[ -x /opt/homebrew/bin/brew ]]; then
        _zsh_brew=/opt/homebrew/bin/brew
    elif [[ -x /usr/local/bin/brew ]]; then
        _zsh_brew=/usr/local/bin/brew
    fi
    if [[ -n $_zsh_brew ]]; then
        if [[ ${HOMEBREW_PREFIX:-} != ${_zsh_brew:h:h} ]]; then
            eval "$("$_zsh_brew" shellenv)"
        fi
        path=("${_zsh_brew:h}" "${_zsh_brew:h:h}/sbin" "${path[@]}")
        fpath=("${_zsh_brew:h:h}/share/zsh/site-functions" "${fpath[@]}")
    fi
    unset _zsh_brew
fi

path=(
    "${XDG_DATA_HOME:-$HOME/.local/share}/mise/shims"
    "$HOME/.local/bin"
    "$HOME/bin"
    "${CARGO_HOME:-$HOME/.cargo}/bin"
    "${GOBIN:-${GOPATH:-$HOME/go}/bin}"
    "$HOME/.yarn/bin"
    "${path[@]}"
)
if [[ $OSTYPE == linux* ]]; then
    [[ ! -d /snap/bin ]] || path+=(/snap/bin)
    [[ ! -d "$HOME/snap/bin" ]] || path+=("$HOME/snap/bin")
    # Keep a valid forwarded or local agent; use systemd socket as fallback.
    if [[ -n ${XDG_RUNTIME_DIR:-} && -S "$XDG_RUNTIME_DIR/ssh-agent.socket" && ! -S ${SSH_AUTH_SOCK:-} ]]; then
        export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/ssh-agent.socket"
    fi
fi
if [[ -n ${VIRTUAL_ENV:-} && -d "$VIRTUAL_ENV/bin" ]]; then
    path=("$VIRTUAL_ENV/bin" "${path[@]}")
fi
export PATH
if (( $+commands[nvim] )); then
    export EDITOR=nvim VISUAL=nvim
else
    export EDITOR=vi VISUAL=vi
fi
