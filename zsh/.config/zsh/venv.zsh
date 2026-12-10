# Auto venv: opt out with ZSH_AUTO_VENV=0 before opening a shell.
# Only environments activated by this hook are automatically deactivated.
autoload -Uz add-zsh-hook
typeset -g _ZSH_AUTO_ENV=${_ZSH_AUTO_ENV:-}
typeset -g _ZSH_AUTO_TARGET=${_ZSH_AUTO_TARGET:-}

_zsh_find_venv() {
    local dir=$PWD
    while [[ $dir != / && $dir != "$HOME" ]]; do
        if [[ -r "$dir/.venv/bin/activate" ]]; then
            print -r -- "$dir/.venv"
            return 0
        elif [[ -r "$dir/venv/bin/activate" ]]; then
            print -r -- "$dir/venv"
            return 0
        fi
        dir=${dir:h}
    done
    return 1
}

_zsh_auto_venv() {
    local target=''
    [[ ${ZSH_AUTO_VENV:-1} == 1 ]] || return 0
    # An explicitly activated or inherited environment wins.
    if [[ -n ${VIRTUAL_ENV:-} && ${VIRTUAL_ENV:-} != $_ZSH_AUTO_ENV ]]; then
        _ZSH_AUTO_ENV=''
        _ZSH_AUTO_TARGET=''
        return 0
    fi
    target=$(_zsh_find_venv) || target=''
    if [[ -n $_ZSH_AUTO_ENV && ${VIRTUAL_ENV:-} == $_ZSH_AUTO_ENV ]]; then
        [[ $target != $_ZSH_AUTO_TARGET ]] || return 0
        if (( $+functions[deactivate] )); then
            deactivate || return 0
        else
            return 0
        fi
    fi
    _ZSH_AUTO_ENV=''
    _ZSH_AUTO_TARGET=''
    if [[ -n $target && -z ${VIRTUAL_ENV:-} ]]; then
        # Preserve the original prompt appearance.
        local -x VIRTUAL_ENV_DISABLE_PROMPT=1
        if source "$target/bin/activate" && [[ -n ${VIRTUAL_ENV:-} ]]; then
            _ZSH_AUTO_ENV=$VIRTUAL_ENV
            _ZSH_AUTO_TARGET=$target
        fi
    fi
    return 0
}
add-zsh-hook chpwd _zsh_auto_venv
_zsh_auto_venv
