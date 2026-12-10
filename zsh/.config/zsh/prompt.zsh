# Original prompt appearance retained.
autoload -Uz vcs_info colors add-zsh-hook
colors
zstyle ':vcs_info:*' enable git
precmd_vcs_info() { vcs_info }
add-zsh-hook precmd precmd_vcs_info
setopt prompt_subst
zstyle ':vcs_info:git*+set-message:*' hooks git-untracked
+vi-git-untracked() {
    if [[ $(git rev-parse --is-inside-work-tree 2>/dev/null) == true ]] &&
        git status --porcelain | grep '??' >/dev/null 2>&1; then
        hook_com[staged]+='❗'
    fi
}
zstyle ':vcs_info:*' check-for-changes true
zstyle ':vcs_info:git:*' stagedstr '✅ '
zstyle ':vcs_info:git:*' unstagedstr '❓ '
zstyle ':vcs_info:git:*' formats " %{$fg[blue]%}(%{$fg[red]%}%m%u%c%{$fg[yellow]%} 🧛 %{$fg[magenta]%} %b%{$fg[blue]%})"
PROMPT="%B%{$fg[blue]%}[%{$fg[white]%}%n%{$fg[red]%}@%{$fg[white]%}%m%{$fg[blue]%}] %(?:%{$fg_bold[green]%}👉 :%{$fg_bold[red]%}👉 )%{$fg[cyan]%}%c%{$reset_color%}"
PROMPT+="\$vcs_info_msg_0_ "
