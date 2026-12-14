# Directory colors (including SSH sessions)
if (( $+commands[dircolors] )); then
    eval "$(TERM=xterm-256color dircolors -b)"
fi

alias ls='ls --color=auto'
alias ls='ls --color=auto'
alias free='free -m'
if (( $+commands[xclip] )); then
    alias copy='xclip -selection clipboard'
    alias paste='xclip -selection clipboard -o'
fi
alias psmem='ps -axo pid,%mem,comm | sort -nr -k2,2 | head -10'
alias pscpu='ps -axo pid,%cpu,comm | sort -nr -k2,2 | head -10'
if (( $+commands[systemctl] )); then
    alias systemctl-list='systemctl list-unit-files --state=enabled'
fi
if (( $+commands[pacman] )); then
    alias pacman-list='pacman -Qqen'
    alias paru-list='pacman -Qqem'
    alias yay-list='pacman -Qqem'
    alias mirror='sudo reflector --country Japan --age 12 --protocol https --sort rate --save /etc/pacman.d/mirrorlist'
    [[ ! -r /usr/share/doc/pkgfile/command-not-found.zsh ]] || source /usr/share/doc/pkgfile/command-not-found.zsh
fi
if (( $+commands[scrot] )); then
    alias scrot='scrot -s ~/Pictures/Screenshot/%b%d-%H%M%S.png'
fi
