# Common initialization order (both macOS and Linux).
source "$ZDOTDIR/functions.zsh"
zsh_add_file opt.zsh
zsh_add_file exports.zsh
zsh_add_file aliases.zsh
case $OSTYPE in
    darwin*) zsh_add_file os/macos.zsh ;;
    linux*)  zsh_add_file os/linux.zsh ;;
esac

# Register completions before compinit.
typeset -U fpath
[[ ! -d "$ZDOTDIR/.zsh_functions" ]] || fpath=("$ZDOTDIR/.zsh_functions" "${fpath[@]}")
[[ ! -d "$ZDOTDIR/completion" ]] || fpath=("$ZDOTDIR/completion" "${fpath[@]}")
zsh_add_file completions.zsh

zsh_add_file prompt.zsh
zsh_add_file vim.zsh
zsh_add_file fzf.zsh
zsh_add_file keybind.zsh

if [[ ${ZSH_SKIP_MISE:-0} != 1 ]]; then
    if [[ -x "$HOME/.local/bin/mise" ]]; then
        eval "$("$HOME/.local/bin/mise" activate zsh)"
    elif (( $+commands[mise] )); then
        eval "$(mise activate zsh)"
    fi
fi
[[ ! -s "$HOME/.bun/_bun" ]] || source "$HOME/.bun/_bun"

# Activate project venv after mise. Never replace the cd builtin.
zsh_add_file venv.zsh
zsh_add_file plugin.zsh
# Prompt for tmux only when reading interactively from a terminal.
zsh_add_file tmux.zsh
