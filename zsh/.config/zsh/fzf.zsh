export FZF_DEFAULT_OPTS="
  --height=45% --layout=reverse --border=rounded --info=inline
  --prompt='❯ ' --pointer='❯' --marker='✓'
  $(<"$ZDOTDIR/fzf-theme")
"
if (( $+commands[rg] )); then
    export FZF_DEFAULT_COMMAND='rg --files --hidden --follow --glob "!.git/**"'
    export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
fi
export FZF_CTRL_T_OPTS="--preview 'bat --color=always --style=numbers -- {}' --bind 'ctrl-/:change-preview-window(down|hidden|)'"
export FZF_CTRL_R_OPTS="--preview 'printf \"%s\\n\" {}' --preview-window up:3:hidden:wrap --bind 'ctrl-/:toggle-preview'"
case $OSTYPE in
    darwin*)
        FZF_CTRL_R_OPTS+=" --bind 'ctrl-y:execute-silent(printf %s {2..} | pbcopy)+abort'"
        ;;
    linux*)
        if (( $+commands[xclip] )) && [[ -n ${DISPLAY:-} ]]; then
            FZF_CTRL_R_OPTS+=" --bind 'ctrl-y:execute-silent(printf %s {2..} | xclip -selection clipboard)+abort'"
        fi
        ;;
esac
# Load interactive widgets only when ZLE is available.
if [[ -o zle && -t 0 && -t 1 ]] && (( $+commands[fzf] )); then
    if _zsh_fzf_init=$(fzf --zsh 2>/dev/null); then
        eval "$_zsh_fzf_init"
    else
        # Old fzf builds, if installed. Avoid loading both variants.
        for _zsh_fzf_dir in /usr/share/fzf /usr/share/doc/fzf/examples "${HOMEBREW_PREFIX:-/opt/homebrew}/opt/fzf/shell"; do
            if [[ -r "$_zsh_fzf_dir/key-bindings.zsh" ]]; then
                [[ ! -r "$_zsh_fzf_dir/completion.zsh" ]] || source "$_zsh_fzf_dir/completion.zsh"
                source "$_zsh_fzf_dir/key-bindings.zsh"
                break
            fi
        done
    fi
    unset _zsh_fzf_init _zsh_fzf_dir
fi
