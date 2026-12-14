ZSH_PROMPT_TWO_LINE=0
# Tokyo Night: use the terminal's ANSI palette on both macOS and Linux.
autoload -Uz add-zsh-hook
setopt prompt_subst

# A single prompt owns the venv indicator, including manual activation.
export VIRTUAL_ENV_DISABLE_PROMPT=1

typeset -g _dot_prompt_git='' _dot_prompt_venv='' _dot_prompt_ssh=''

_dot_prompt_git_status() {
    local data line branch='' oid='' xy ab
    local -i staged=0 modified=0 untracked=0 conflicts=0 ahead=0 behind=0
    _dot_prompt_git=''
    (( $+commands[git] )) || return 0

    # One Git invocation; do not write the index merely to draw a prompt.
    data=$(GIT_OPTIONAL_LOCKS=0 LC_ALL=C command git status \
        --porcelain=v2 --branch --untracked-files=normal 2>/dev/null) || return 0

    while IFS= read -r line; do
        case $line in
            '# branch.head '*) branch=${line#'# branch.head '} ;;
            '# branch.oid '*) oid=${line#'# branch.oid '} ;;
            '# branch.ab '*)
                ab=${line#'# branch.ab '}
                ahead=${ab%% *}
                behind=${ab##* }
                ahead=${ahead#+}
                behind=${behind#-}
                ;;
            '1 '*|'2 '*)
                xy=${line[3,4]}
                [[ ${xy[1]} == '.' ]] || (( ++staged ))
                [[ ${xy[2]} == '.' ]] || (( ++modified ))
                ;;
            'u '*) (( ++conflicts )) ;;
            '? '*) (( ++untracked )) ;;
        esac
    done <<< "$data"

    [[ -n $branch ]] || return 0
    [[ $branch != '(detached)' ]] || branch="@${oid[1,7]}"
    # A literal percent in a Git ref must not become a prompt escape.
    branch=${branch//\%/%%}
    _dot_prompt_git=" %F{magenta}[%Bgit:${branch}%b"
    (( staged ))    && _dot_prompt_git+=" %F{green}+${staged}%f"
    (( modified ))  && _dot_prompt_git+=" %F{yellow}~${modified}%f"
    (( untracked )) && _dot_prompt_git+=" %F{blue}?${untracked}%f"
    (( conflicts )) && _dot_prompt_git+=" %F{red}!${conflicts}%f"
    (( ahead ))     && _dot_prompt_git+=" %F{green}↑${ahead}%f"
    (( behind ))    && _dot_prompt_git+=" %F{red}↓${behind}%f"
    _dot_prompt_git+="%F{magenta}]%f"
    return 0
}

_dot_prompt_precmd() {
    _dot_prompt_ssh=''
    _dot_prompt_venv=''
    if [[ -n ${SSH_CONNECTION:-} || -n ${SSH_TTY:-} ]]; then
        _dot_prompt_ssh='%B%F{yellow}[SSH]%f%b '
    fi
    if [[ -n ${VIRTUAL_ENV:-} ]]; then
        _dot_prompt_venv=' %B%F{green}[venv]%f%b'
    fi
    _dot_prompt_git_status
    return 0
}

# Re-sourcing must not register the old or new hook more than once.
add-zsh-hook -d precmd precmd_vcs_info 2>/dev/null || true
add-zsh-hook precmd _dot_prompt_precmd

# Use the configured ANSI palette. Bright white and bold make labels readable.
# Keep input separate from context; use one line with ZSH_PROMPT_TWO_LINE=0.
_dot_prompt_context='${_dot_prompt_ssh}%F{blue}[%B%F{15}%n%F{red}@%F{15}%m%b%F{blue}]%f %B%F{cyan}%2~%f%b${_dot_prompt_git}${_dot_prompt_venv}'
_dot_prompt_input='%(?..%B%F{red}[exit %?]%f%b )%B%(?.%F{green}.%F{red})❯%f%b '
if [[ ${ZSH_PROMPT_TWO_LINE:-1} == 0 ]]; then
    PROMPT="${_dot_prompt_context} ${_dot_prompt_input}"
else
    PROMPT="${_dot_prompt_context}"$'\n'"${_dot_prompt_input}"
fi
RPROMPT=''
