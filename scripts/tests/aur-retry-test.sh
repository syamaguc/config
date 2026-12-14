#!/usr/bin/env bash
# Test the real AUR wrapper with mock executables, no network or package writes.
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/home"
export HOME="$tmp/home" PATH="$tmp/bin:$PATH" TEST_DIR="$tmp"
cat > "$tmp/bin/id" <<'MOCK'
#!/bin/bash
printf '1000\n'
MOCK
cat > "$tmp/bin/pacman" <<'MOCK'
#!/bin/bash
[[ $1 == -Q && $2 == -- && -f $TEST_DIR/installed/$3 ]]
MOCK
cat > "$tmp/bin/sleep" <<'MOCK'
#!/bin/bash
printf '%s\n' "$1" >> "$TEST_DIR/sleeps"
MOCK
cat > "$tmp/bin/paru" <<'MOCK'
#!/bin/bash
set -eu
[[ $1 != --version ]] || exit 0
printf '%s\n' "$*" >> "$TEST_DIR/calls"
count=$(wc -l < "$TEST_DIR/calls")
case $TEST_MODE in
  transient) [[ $count -ge 2 ]] || { echo 'error: error sending request for url (https://aur.archlinux.org/rpc): SSL routines::unexpected eof while reading' >&2; exit 7; } ;;
  permanent) echo 'error: error sending request for url (https://aur.archlinux.org/rpc): connection reset' >&2; exit 7 ;;
  build) echo 'error: package build failed' >&2; exit 8 ;;
  certificate) echo 'error: error sending request for url (https://aur.archlinux.org/rpc): certificate verify failed' >&2; exit 9 ;;
  incomplete) exit 0 ;;
  success) ;;
  *) exit 99 ;;
esac
while [[ $1 != -- ]]; do shift; done
shift
for pkg in "$@"; do touch "$TEST_DIR/installed/$pkg"; done
MOCK
chmod +x "$tmp/bin/"*
run_case() {
  local mode=$1 isolated=$2 expected=$3 count=$4 delays=$5 rc=0
  rm -rf "$tmp/installed"
  mkdir "$tmp/installed"
  : > "$tmp/calls"; : > "$tmp/sleeps"
  CI=true DOTFILES_CI_ISOLATED="$isolated" TEST_MODE="$mode" bash "$ROOT/scripts/aur.sh" install > "$tmp/output" 2>&1 || rc=$?
  if [[ $rc != "$expected" || $(wc -l < "$tmp/calls" | tr -d ' ') != "$count" || $(paste -sd, "$tmp/sleeps") != "$delays" ]]; then
    cat "$tmp/output" >&2
    printf 'Unexpected result: mode=%s rc=%s calls=%s delays=%s\n' "$mode" "$rc" "$(cat "$tmp/calls")" "$(cat "$tmp/sleeps")" >&2
    exit 1
  fi
  if [[ $isolated == 1 ]]; then
    grep -q -- '--noconfirm --skipreview' "$tmp/calls"
  else
    grep -q -- '--review' "$tmp/calls"
    ! grep -q -- '--skipreview' "$tmp/calls"
  fi
  printf '[PASS] AUR %s (isolated=%s, calls=%s, exit=%s)\n' "$mode" "$isolated" "$count" "$rc"
}
run_case success 1 0 1 ''
run_case transient 1 0 2 10
run_case permanent 1 7 3 10,20
run_case build 1 8 1 ''
run_case certificate 1 9 1 ''
run_case transient 0 7 1 ''
run_case incomplete 1 1 1 ''
