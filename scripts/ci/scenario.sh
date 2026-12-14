#!/usr/bin/env bash
# Shared integration scenario. Run only in a disposable CI HOME/repository.
set -euo pipefail
[[ ${CI:-} == true && ${DOTFILES_CI_ISOLATED:-} == 1 && $# == 1 ]] || {
  echo 'Refusing to run scenario outside isolated CI.' >&2
  exit 2
}
# ThinkPad exercises real hostname detection, not an explicit override.
scenario=$1
case $scenario in
  default) profile=default ;;
  thinkpad)
    [[ $(uname -s) == Linux && $(hostname) == ThinkPad-E14-Gen3 ]] || {
      echo 'ThinkPad scenario requires the matching Linux hostname.' >&2; exit 2;
    }
    profile=auto ;;
  *) echo 'Unknown CI scenario.' >&2; exit 2 ;;
esac
[[ -d $HOME && ! -e $HOME/.gitconfig && ! -L $HOME/.gitconfig ]] || {
  echo 'Expected empty dotfiles HOME' >&2
  exit 2
}
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_DATA_HOME="$HOME/.local/share"
export XDG_CACHE_HOME="$HOME/.cache"
export XDG_STATE_HOME="$HOME/.local/state"
export UV_TOOL_BIN_DIR="$HOME/.local/bin"
export PATH="$HOME/.local/bin:$HOME/bin:$PATH"
# Prevent inherited runner/project context from influencing setup.
unset ZDOTDIR VIRTUAL_ENV TMUX MISE_GLOBAL_CONFIG_FILE MISE_CONFIG_DIR MISE_DATA_DIR MISE_CACHE_DIR MISE_STATE_DIR || true
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
run() {
  printf '\n::group::%s\n' "$*"
  local rc=0
  "$@" || rc=$?
  printf '::endgroup::\n'
  return "$rc"
}
assert_arch_profile() {
  [[ $(uname -s) == Linux ]] || return 0
  local expected=main
  if [[ $scenario == thinkpad ]]; then
    expected=thinkpad
    [[ -L $HOME/.Xmodmap && $HOME/.Xmodmap -ef $PWD/thinkpad/.Xmodmap ]]
  else
    [[ ! -e $HOME/.Xmodmap && ! -L $HOME/.Xmodmap ]]
  fi
  [[ $(bash "$HOME/.config/polybar/launch.sh" --profile) == "$expected" ]]
  [[ -f $HOME/.config/i3/gaps/$expected.conf ]]
  printf '[PASS] %s hostname, Xmodmap and desktop profile (%s)\n' "$scenario" "$expected"
}
run make show PROFILE="$profile"
run make bootstrap PROFILE="$profile"
assert_arch_profile
if [[ $(uname -s) == Linux ]]; then
  # Verify fresh SKK settings and preservation of a local edit on update.
  for file in config profile conf/classicui.conf conf/skk.conf; do
    cmp "$HOME/.config/fcitx5/$file" "fcitx5/templates/$file"
  done
  printf '\n# CI local setting sentinel\n' >> "$HOME/.config/fcitx5/profile"
fi
# Simulate a missing link, and confirm updating never removes unrelated files.
[[ -L $HOME/.gitconfig ]]
rm "$HOME/.gitconfig"
printf 'keep me\n' >"$HOME/ci-unmanaged-sentinel"
run make update PROFILE="$profile"
[[ -L $HOME/.gitconfig && $(cat "$HOME/ci-unmanaged-sentinel") == 'keep me' ]]
assert_arch_profile
if [[ $(uname -s) == Linux ]]; then
  grep -Fx '# CI local setting sentinel' "$HOME/.config/fcitx5/profile"
fi
# A real file must not be replaced, even by the update preflight.
rm "$HOME/.gitconfig"
printf 'private local file\n' >"$HOME/.gitconfig"
if make plan-update PROFILE="$profile"; then
  echo 'Conflict was not detected' >&2
  exit 1
fi
[[ $(cat "$HOME/.gitconfig") == 'private local file' ]]
rm "$HOME/.gitconfig"
run make relink PROFILE="$profile"
[[ -L $HOME/.gitconfig ]]
# A profile is additive; when switching, unlink the old profile explicitly.
if [[ $scenario == thinkpad ]]; then
  run make unlink PROFILE="$profile"
  [[ ! -L $HOME/.Xmodmap && ! -L $HOME/.gitconfig ]]
elif [[ $(uname -s) == Linux ]]; then
  run make plan PROFILE=thinkpad
  run make link PROFILE=thinkpad
  [[ -L $HOME/.Xmodmap ]]
  run make check PROFILE=thinkpad
  run make unlink PROFILE=thinkpad
  [[ ! -L $HOME/.Xmodmap && ! -L $HOME/.gitconfig ]]
else
  if make show PROFILE=thinkpad; then
    echo 'ThinkPad profile unexpectedly accepted on macOS' >&2
    exit 1
  fi
  run make unlink PROFILE="$profile"
  [[ ! -L $HOME/.gitconfig ]]
fi
[[ $(cat "$HOME/ci-unmanaged-sentinel") == 'keep me' ]]
run make link PROFILE="$profile"
assert_arch_profile
run make check PROFILE="$profile"
# Neovim executable, providers, runtimes and Lua/JSON syntax are covered by
# make check. Networked plugin diagnostics are deliberately opt-in.
# Neither bootstrap nor tests may modify tracked configuration.
# Ensure bootstrap/tests did not modify the repository.
if [[ -n $(git status --porcelain --untracked-files=all) ]]; then
  git status --short --untracked-files=all
  echo 'Unexpected repository modifications' >&2
  exit 1
fi

echo '[PASS] Repository remains clean'
printf '%s\n' '[PASS] Bootstrap, existing update, repair, conflict, profile, unlink and relink integration scenario'
