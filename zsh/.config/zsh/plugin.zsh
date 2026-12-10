# Custom, dependency-free plugin manager. Installation/update is explicit.
typeset -ga ZSH_PLUGINS=(
    hlissner/zsh-autopair
    zsh-users/zsh-autosuggestions
    zsh-users/zsh-syntax-highlighting
)
ZSH_PLUGIN_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/zsh/plugins"

_zsh_plugin_dir() {
    local name=${1:t}
    if [[ -d "$ZSH_PLUGIN_HOME/$name" ]]; then
        print -r -- "$ZSH_PLUGIN_HOME/$name"
    elif [[ -d "$ZDOTDIR/plugins/$name" ]]; then
        print -r -- "$ZDOTDIR/plugins/$name"
    else
        print -r -- "$ZSH_PLUGIN_HOME/$name"
    fi
}

zsh-plugins-install() {
    local repo dest failed=0
    command mkdir -p -- "$ZSH_PLUGIN_HOME" || return
    for repo in "${ZSH_PLUGINS[@]}"; do
        dest=$(_zsh_plugin_dir "$repo")
        if [[ -d "$dest/.git" ]]; then
            continue
        elif [[ -e $dest || -L $dest ]]; then
            print -u2 -- "Not a Git checkout: $dest"
            failed=1
        else
            git clone -- "https://github.com/$repo.git" "$dest" || failed=1
        fi
    done
    return $failed
}

zsh-update-plugins() {
    local repo dest failed=0
    for repo in "${ZSH_PLUGINS[@]}"; do
        dest=$(_zsh_plugin_dir "$repo")
        [[ -d "$dest/.git" ]] || continue
        git -C "$dest" pull --ff-only || failed=1
    done
    return $failed
}

_zsh_load_plugins() {
    local repo dir name file
    for repo in "${ZSH_PLUGINS[@]}"; do
        name=${repo:t}
        dir=$(_zsh_plugin_dir "$repo")
        for file in "$dir/$name.plugin.zsh" "$dir/$name.zsh"; do
            if [[ -r $file ]]; then
                source "$file"
                break
            fi
        done
    done
}
if [[ ${ZSH_SKIP_PLUGINS:-0} != 1 ]]; then
    # Existing plugins still load from their old directory. No network on startup.
    _zsh_load_plugins
fi
