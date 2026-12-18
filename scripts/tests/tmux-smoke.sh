#!/usr/bin/env bash
# No real sessions or plugins are touched. Requires tmux 3.3+.
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
command -v tmux >/dev/null || {
  echo 'Missing tmux' >&2
  exit 1
}
TMP=$(mktemp -d /tmp/tmux-smoke.XXXXXX)
SOCKET="$TMP/socket"
cleanup() {
  tmux -S "$SOCKET" kill-server >/dev/null 2>&1 || true
  rm -rf -- "$TMP"
}
trap cleanup EXIT
unset TMUX
export HOME="$TMP/home"
mkdir -p "$HOME"
cp "$ROOT/tmux/.tmux.conf" "$HOME/.tmux.conf"
t() { tmux -S "$SOCKET" "$@"; }
t -f /dev/null new-session -d -s smoke 'sleep 120'
# Simulate stale bindings from the previous configuration.
t bind-key -n C-h select-pane -L
t bind-key -n C-j select-pane -D
t bind-key -n C-k select-pane -U
t bind-key -n C-l select-pane -R
t set -s copy-command pbcopy
for round in 1 2; do
  t source-file "$HOME/.tmux.conf"
  [[ $(t show-options -gv prefix) == C-a ]]
  [[ $(t show-options -sv set-clipboard) == external ]]
  [[ $(t show-options -sv 'terminal-features[102]') == 'xterm-ghostty:RGB:clipboard' ]]
  [[ $(t show-options -gv allow-passthrough) == on ]]
  [[ $(t show-options -sv input-buffer-size) == 104857600 ]]
  [[ $(t show-options -gv 'update-environment[100]') == TERM ]]
  [[ $(t show-options -gv 'update-environment[101]') == TERM_PROGRAM ]]
  [[ -z $(t show-options -sv copy-command) ]]
  [[ $(t show-options -gv base-index) == 1 ]]
  [[ $(t show-options -gwv mode-keys) == vi ]]
  [[ $(t show-options -gv status-position) == bottom ]]
  # Check actual root bindings instead of searching command arguments.
  for key in C-h C-j C-k C-l; do
    if binding=$(t list-keys -T root "$key" 2>&1); then
      printf 'Stale Ctrl navigation binding: %s\n' "$key" >&2
      printf '%s\n' "$binding" >&2
      exit 1
    elif [[ "$binding" != "unknown key: $key" ]]; then
      printf 'Unexpected tmux error: %s\n' "$binding" >&2
      exit 1
    fi
  done
  t list-keys -T prefix >"$TMP/prefix"
  grep -Eq '[[:space:]]C-a[[:space:]]+send-prefix' "$TMP/prefix"
  grep -Eq '[[:space:]]h[[:space:]]+select-pane -L' "$TMP/prefix"
  t list-keys -T copy-mode-vi >"$TMP/copy"
  grep -Eq '[[:space:]]y[[:space:]]+send-keys -X copy-selection-and-cancel' "$TMP/copy"
  echo "[PASS] tmux config load $round/2"
done
printf '%s\n' 'Note: actual TTY rendering and system clipboard require manual testing.'
