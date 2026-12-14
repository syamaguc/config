#!/usr/bin/env bash
# Static tests that work on macOS and Arch without GUI sessions.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
r="$root/ranger/.config/ranger"
bash -n "$r/scope.sh"
python3 - "$r/commands.py" <<'PY'
import ast, sys
with open(sys.argv[1], encoding='utf-8') as f: ast.parse(f.read())
PY
printf 'hello\n' > "$tmp/file with spaces.txt"
code=0
bash "$r/scope.sh" "$tmp/file with spaces.txt" 80 20 "$tmp/cache" False > "$tmp/preview" || code=$?
[[ $code == 2 || $code == 5 ]]
git init -q "$tmp/repo"
cd "$tmp/repo"
for path in uv.lock mise.lock Cargo.lock pnpm-lock.yaml .env.example; do
  if git -c core.excludesFile="$root/git/.gitignore_global" check-ignore -q -- "$path"; then echo "Unexpected ignore: $path" >&2; exit 1; fi
done
for path in .env .env.local .venv/bin/python node_modules/package/index.js; do
  git -c core.excludesFile="$root/git/.gitignore_global" check-ignore -q -- "$path"
done
python3 "$root/scripts/tests/keybinds-test.py"
bash "$root/scripts/tests/choose-menu-test.sh"
printf 'CLI tools smoke checks passed.\n'
