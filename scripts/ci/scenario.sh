#!/usr/bin/env bash
# Shared integration scenario. Run only in a disposable CI HOME/repository.
set -euo pipefail
[[ ${CI:-} == true && ${DOTFILES_CI_ISOLATED:-} == 1 && $# == 1 ]] || {
  echo 'Refusing to run scenario outside isolated CI.' >&2
  exit 2
}
profile=$1
[[ $profile == default ]] || {
  echo 'Scenario requires default base profile.' >&2
  exit 2
}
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
run make show PROFILE="$profile"
run make bootstrap PROFILE="$profile"
# Simulate a missing link, and confirm updating never removes unrelated files.
[[ -L $HOME/.gitconfig ]]
rm "$HOME/.gitconfig"
printf 'keep me\n' >"$HOME/ci-unmanaged-sentinel"
run make update PROFILE="$profile"
[[ -L $HOME/.gitconfig && $(cat "$HOME/ci-unmanaged-sentinel") == 'keep me' ]]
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
if [[ $(uname -s) == Linux ]]; then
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
