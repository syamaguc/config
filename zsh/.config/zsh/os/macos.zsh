alias ls='/bin/ls -G'
alias copy='pbcopy'
alias paste='pbpaste'
alias brew-update='brew update && brew upgrade'
alias brew-list='brew leaves'
alias brew-casks='brew list --cask'
alias psmem='ps -axo pid,%mem,comm | sort -nr -k2,2 | head -10'
alias pscpu='ps -axo pid,%cpu,comm | sort -nr -k2,2 | head -10'

# Tailscale CLI
if [[ -x /Applications/Tailscale.app/Contents/MacOS/Tailscale ]]; then
    alias tailscale="/Applications/Tailscale.app/Contents/MacOS/Tailscale"
fi
