#!/usr/bin/env bash
# Exercise the actual startup script with fake sketchybar/yabai. No GUI actions.
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/home"
export SKETCHYBAR_TEST_LOG="$tmp/log"
cat > "$tmp/bin/sketchybar" <<'MOCK'
#!/bin/bash
printf '%s\n' "$*" >> "$SKETCHYBAR_TEST_LOG"
MOCK
cat > "$tmp/bin/yabai" <<'MOCK'
#!/bin/bash
[[ "$*" == '-m query --spaces' ]] || exit 1
printf '%s\n' '[{"index":1,"is-native-fullscreen":false},{"index":2,"is-native-fullscreen":false},{"index":9,"is-native-fullscreen":true}]'
MOCK
cat > "$tmp/bin/aerospace" <<'MOCK'
#!/bin/bash
[[ ${TEST_AEROSPACE:-0} == 1 ]] || exit 1
case "$*" in
  'list-workspaces --focused') printf '2\n' ;;
  'list-workspaces --all') printf '1\n2\n3\n' ;;
  *) exit 1 ;;
esac
MOCK
chmod +x "$tmp/bin/"*
export PATH="$tmp/bin:$PATH" HOME="$tmp/home"
export CONFIG_DIR="$ROOT/sketchybar/.config/sketchybar"
bash "$CONFIG_DIR/sketchybarrc"
grep -F -- '--bar position=bottom' "$SKETCHYBAR_TEST_LOG" >/dev/null
grep -F -- '--add space space.1' "$SKETCHYBAR_TEST_LOG" >/dev/null
grep -F -- '--add space space.2' "$SKETCHYBAR_TEST_LOG" >/dev/null
if grep -F -- '--add space space.9' "$SKETCHYBAR_TEST_LOG" >/dev/null; then exit 1; fi
grep -F -- '--add slider volume.slider' "$SKETCHYBAR_TEST_LOG" >/dev/null
grep -Fx -- '--update' "$SKETCHYBAR_TEST_LOG" >/dev/null
# Validate executable plugin files referenced by the mock command log.
while IFS= read -r script; do
    [[ -x $script ]] || { echo "Non-executable plugin: $script" >&2; exit 1; }
done < <(python3 - "$SKETCHYBAR_TEST_LOG" "$CONFIG_DIR" <<'PY'
import sys
from pathlib import Path
log = Path(sys.argv[1]).read_text()
for p in (Path(sys.argv[2]) / 'plugins').glob('*.sh'):
    if f'script={p}' in log: print(p)
PY
)
echo '[PASS] SketchyBar mock: startup, actual spaces, slider and plugin executability'

: > "$SKETCHYBAR_TEST_LOG"
TEST_AEROSPACE=1 bash "$CONFIG_DIR/sketchybarrc"
grep -F -- '--add event aerospace_workspace_change' "$SKETCHYBAR_TEST_LOG" >/dev/null
grep -F -- '--add item space.2' "$SKETCHYBAR_TEST_LOG" | grep -F 'icon.highlight=on' >/dev/null
if grep -F -- '--add space space.' "$SKETCHYBAR_TEST_LOG" >/dev/null; then exit 1; fi
[[ -x "$CONFIG_DIR/plugins/aerospace-space.sh" ]]
NAME=space.3 FOCUSED=3 bash "$CONFIG_DIR/plugins/aerospace-space.sh"
grep -F -- '--set space.3 icon.highlight=on background.drawing=on' "$SKETCHYBAR_TEST_LOG" >/dev/null
NAME=space.2 FOCUSED=3 bash "$CONFIG_DIR/plugins/aerospace-space.sh"
grep -F -- '--set space.2 icon.highlight=off background.drawing=off' "$SKETCHYBAR_TEST_LOG" >/dev/null
echo '[PASS] SketchyBar mock: AeroSpace virtual workspaces and focus event'
