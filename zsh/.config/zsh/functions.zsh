zsh_add_file() {
    [[ ! -r "$ZDOTDIR/$1" ]] || source "$ZDOTDIR/$1"
}

editor() {
    if (( $+commands[nvim] )); then command nvim "$@"
    elif (( $+commands[vim] )); then command \vim "$@"
    else command vi "$@"
    fi
}

# ghq + fzf. Keep the built-in cd, including cd -, cd ~ and cd with no args.
gl() {
    local repo root
    local -a picker=(fzf)
    if [[ -n ${TMUX:-} ]] && (( $+commands[fzf-tmux] )); then
        picker=(fzf-tmux --height 40% --)
    fi
    command -v ghq >/dev/null && command -v fzf >/dev/null || return 127
    repo=$(ghq list | "${picker[@]}" --reverse --no-multi) || return 0
    [[ -n $repo ]] || return 0
    root=$(ghq root) || return
    builtin cd -- "$root/$repo"
}

fim() {
    local file
    local -a picker=(fzf)
    if [[ -n ${TMUX:-} ]] && (( $+commands[fzf-tmux] )); then
        picker=(fzf-tmux --height 40% --)
    fi
    file=$("${picker[@]}" --reverse --border --no-multi --preview 'bat --color=always -- {}') || return 0
    [[ -z $file ]] || editor -- "$file"
}

ghq-update() { ghq list | ghq get --update --parallel; }

# Explicit shell reload: do not shadow the zsh executable.
zsh-reload() { exec zsh; }
