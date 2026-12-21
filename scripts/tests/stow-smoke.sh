#!/usr/bin/env bash
# Real GNU Stow, isolated source and target; never touch the actual HOME.
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
repo="$tmp/source with spaces"
home="$tmp/target with spaces"
mkdir -p "$repo/app/.config/example" "$repo/app/.config/lazygit" "$repo/app/.config/zsh/plugins" "$home"
printf 'v1\n' >"$repo/app/.config/example/settings"
printf 'local state\n' >"$repo/app/.config/lazygit/state.yml"
printf 'cache\n' >"$repo/app/.config/zsh/plugins/ignored"
printf 'keep\n' >"$home/unrelated"
run() { bash "$ROOT/scripts/stow.sh" "$repo" "$home" "$@" app; }
run plan
[[ ! -e $home/.config ]]
run link
[[ -L $home/.config/example/settings && ! -L $home/.config/example ]]
[[ ! -e $home/.config/lazygit/state.yml && ! -e $home/.config/zsh/plugins/ignored ]]
run link
printf 'v2\n' >"$repo/app/.config/example/settings"
printf 'new\n' >"$repo/app/.config/example/added"
rm "$home/.config/example/settings"
run relink
[[ $(cat "$home/.config/example/settings") == v2 && -L $home/.config/example/added ]]
# A removed source file must not leave a broken symlink after restow.
rm "$repo/app/.config/example/added"
run relink
[[ ! -L $home/.config/example/added ]]
# Conflict must not overwrite target/source or partially link unrelated files.
rm "$home/.config/example/settings"
printf 'private\n' >"$home/.config/example/settings"
printf 'new\n' >"$repo/app/.config/example/added"
if run plan-update; then
  echo 'Conflict unexpectedly passed' >&2
  exit 1
fi
if run relink; then
  echo 'Conflict unexpectedly overwritten' >&2
  exit 1
fi
[[ $(cat "$home/.config/example/settings") == private && $(cat "$repo/app/.config/example/settings") == v2 ]]
[[ ! -e $home/.config/example/added ]]
rm "$home/.config/example/settings"
run relink
run unlink
[[ ! -L $home/.config/example/settings && ! -L $home/.config/example/added && $(cat "$home/unrelated") == keep ]]
run link
[[ -L $home/.config/example/settings ]]
echo '[PASS] Real Stow: plan, link, repeated link, repair, add/remove, conflict, unlink, relink and preservation'

# =============================================================================
# Legacy directory-folded Stow migration
# =============================================================================

legacy_repo="$tmp/legacy-repo"
legacy_home="$tmp/legacy-home"

mkdir -p \
  "$legacy_repo/app/.config/example" \
  "$legacy_home/.config"

printf 'legacy config\n' \
  >"$legacy_repo/app/.config/example/settings"

# Create links using the previous Stow behavior.
(
  cd "$tmp"
  HOME="$legacy_home" stow \
    --dir="$legacy_repo" \
    --target="$legacy_home" \
    --stow app
)

# Verify directory folding was used.
[[ -L "$legacy_home/.config/example" ]]

# Simulate application-generated user data.
printf 'user data\n' \
  >"$legacy_home/.config/example/local-data"

# Migrate using the new wrapper.
bash "$ROOT/scripts/stow.sh" \
  "$legacy_repo" \
  "$legacy_home" \
  relink app

# Verify directory-to-file link migration.
[[ ! -L "$legacy_home/.config/example" ]]
[[ -L "$legacy_home/.config/example/settings" ]]

# Verify that no data was lost.
[[ $(cat "$legacy_home/.config/example/settings") == 'legacy config' ]]
[[ $(cat "$legacy_home/.config/example/local-data") == 'user data' ]]

echo '[PASS] Legacy Stow migration'

# Codex shares only its instructions. Runtime data must stay in the real HOME.
codex_home="$tmp/codex home"
mkdir -p "$codex_home/.codex"
printf 'local\n' > "$codex_home/.codex/config.toml"
for action in link relink unlink; do
  bash "$ROOT/scripts/stow.sh" "$ROOT" "$codex_home" "$action" codex
  [[ ! -L "$codex_home/.codex" && $(cat "$codex_home/.codex/config.toml") == local ]]
  guide="$codex_home/.codex/AGENTS.md"
  if [[ $action == unlink ]]; then
    [[ ! -e $guide && ! -L $guide ]]
  else
    [[ -L $guide && $guide -ef "$ROOT/codex/.codex/AGENTS.md" ]]
  fi
done
printf 'private\n' > "$guide"
if bash "$ROOT/scripts/stow.sh" "$ROOT" "$codex_home" link codex; then
  echo 'Existing Codex instructions unexpectedly replaced' >&2
  exit 1
fi
[[ $(cat "$guide") == private ]]
echo '[PASS] Shared Codex instructions and private settings'
