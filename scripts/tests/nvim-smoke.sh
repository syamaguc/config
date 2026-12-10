#!/usr/bin/env bash
# Networked test; use a copied config, isolated HOME/data/cache, no Copilot auth.
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
MISE_BIN=${MISE_BIN:-$HOME/.local/bin/mise}
tmp=$(mktemp -d)
# Preserve the test result, even if cleanup also fails. Never ignore a real
# cleanup error. Retry boundedly for filesystem/background-process races.
cleanup() {
  local rc=$? attempt
  trap - EXIT
  for ((attempt=1; attempt<=10; attempt++)); do
    if rm -rf -- "$tmp" && [[ ! -e $tmp ]]; then
      exit "$rc"
    fi
    sleep 1
  done
  echo "[FAIL] Could not remove Neovim test directory: $tmp" >&2
  if ((rc == 0)); then rc=1; fi
  exit "$rc"
}
trap cleanup EXIT
real_home=$HOME
mkdir -p "$tmp/home" "$tmp/config/nvim" "$tmp/data" "$tmp/cache" "$tmp/state"
cp -R "$ROOT/nvim/.config/nvim/." "$tmp/config/nvim/"
cp "$tmp/config/nvim/lazy-lock.json" "$tmp/original-lock.json"
# Bootstrap lazy.nvim at the recorded lock commit rather than the moving stable branch.
sha=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["lazy.nvim"]["commit"])' "$tmp/config/nvim/lazy-lock.json")

lazy="$tmp/data/nvim/lazy/lazy.nvim"
mkdir -p "$(dirname "$lazy")"

# Clone normally to preserve remote branch metadata.
GIT_CONFIG_GLOBAL=/dev/null git clone \
  --filter=blob:none \
  --no-checkout \
  https://github.com/folke/lazy.nvim.git \
  "$lazy"

# Restore the exact commit recorded in lazy-lock.json.
GIT_CONFIG_GLOBAL=/dev/null git -C "$lazy" \
  checkout -q --detach "$sha"

# Verify branch metadata and the locked commit.
git -C "$lazy" symbolic-ref refs/remotes/origin/HEAD >/dev/null
[[ $(git -C "$lazy" rev-parse HEAD) == "$sha" ]]

# mise resolves tools before HOME changes; providers use actual absolute executable paths.
cd "$real_home"
run() {
  "$MISE_BIN" exec -- env -u LAZY -u NVIM_APPNAME -u VIRTUAL_ENV -u NVIM \
    -u GH_TOKEN -u GITHUB_TOKEN -u COPILOT_GITHUB_TOKEN -u SSH_AUTH_SOCK -u GIT_ASKPASS -u SSH_ASKPASS \
    HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/config" XDG_DATA_HOME="$tmp/data" \
    XDG_STATE_HOME="$tmp/state" XDG_CACHE_HOME="$tmp/cache" DENO_DIR="$tmp/cache/deno" DOTFILES_TEST_LOCK="$tmp/original-lock.json" \
    GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0 CI=true \
    python3 "$ROOT/scripts/tests/nvim-process.py" nvim --headless -i NONE "$@"
}
run '+Lazy! restore' '+qa!' >"$tmp/install.log" 2>&1 || {
  cat "$tmp/install.log"
  exit 1
}
if grep -E 'Error detected while processing|E[0-9]{3,}:|Failed to (load|run|setup)' "$tmp/install.log"; then
  cat "$tmp/install.log"
  exit 1
fi
# Run real config a second time, allowing asynchronous Denops initialization.
run "+lua vim.api.nvim_create_autocmd('VimEnter',{once=true,callback=function() vim.schedule(function() dofile([[$ROOT/scripts/tests/nvim-assert.lua]]); vim.cmd('qa!') end) end})" >"$tmp/start.log" 2>&1 || {
  cat "$tmp/start.log"
  exit 1
}
if grep -E 'Error detected while processing|E[0-9]{3,}:|Failed to (load|run|setup)' "$tmp/start.log"; then
  cat "$tmp/start.log"
  exit 1
fi
cat "$tmp/start.log"
grep -F '[PASS] Neovim startup' "$tmp/start.log" >/dev/null
