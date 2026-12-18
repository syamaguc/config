# General
alias path='print -l -- $path'
alias ll='ls -alF'
alias la='ls -la'
alias l='ls -CF'
alias cp='cp -i'
alias mv='mv -i'
alias rm='rm -i'
alias mkdir='mkdir -p'
alias df='df -h'
alias less='less -NM'
alias grep='grep --color=auto'
alias egrep='egrep --color=auto'
alias fgrep='fgrep --color=auto'
alias ..='cd ..'
alias ...='cd ../../'
back() { local root; root=$(git rev-parse --show-toplevel) && builtin cd -- "$root"; }
alias vim='editor'

# tmux
alias tls='tmux ls'
alias tkill='tmux kill-session -t'
alias ta='tmux a -t'
alias tnew='tmux new -s'
alias ide='bash $HOME/bin/ide.sh'
alias ide-layout='bash $HOME/bin/ide-layout.sh'

# Git
alias gs='git status'
alias gd='git diff'
alias ga='git add'
alias gc='git commit'
alias gca='git commit -a'
alias gcam='git commit --amend --no-edit'
alias gb='git branch'
alias gba='git branch -a'
alias gco='git checkout'
alias gcb='git checkout -b'
alias gt='git tree'
alias gls='git log --stat'
alias glo='git log --oneline'
alias glp='git log -p'
alias glog="git log --date=short --pretty=format:'%Cgreen%h %cd %Cblue%cn%x09%Creset%s' | tail -1 && echo '' && git status -s -b"
# Re-index after .gitignore edits, but let the user review before committing.
gri() { git rm -r --cached . && git add -A && git status --short; }

# Docker (explicit commands; no changes on shell startup)
dstop() { local -a ids; ids=( ${(f)"$(docker ps -q)"} ); (( ${#ids} )) && docker stop "${ids[@]}"; }
drm() { local -a ids; ids=( ${(f)"$(docker ps -aq)"} ); (( ${#ids} )) && docker rm -f "${ids[@]}"; }
drmi() { local -a ids; ids=( ${(f)"$(docker images -aq)"} ); (( ${#ids} )) && docker rmi -f "${ids[@]}"; }
dup() { docker compose up -d "$@"; }
dupr() { docker compose restart "$@"; }
ddown() { docker compose down "$@"; }
dclean() { docker system prune -a --volumes && docker builder prune; }
alias dl='docker ps -l -q'
alias cl='clang++ -Wall -Werror -Wextra'
alias leaks='valgrind --leak-check=full'
