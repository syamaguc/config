#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cat > "$tmp/choose" <<'MOCK'
#!/bin/bash
printf '%s\n' "$@"
MOCK
cat > "$tmp/fc-list" <<'MOCK'
#!/bin/bash
[[ $# == 2 && $1 == -f && $2 == '%{postscriptname}\n' ]] || exit 1
printf '%s\n' "${TEST_FONT:-other-font}"
MOCK
chmod +x "$tmp/choose" "$tmp/fc-list"
export PATH="$tmp:$PATH"
actual=$(bash "$root/bin/bin/choose-menu" -n 5 -p Power)
[[ "$actual" == *Menlo* && "$actual" == *Power* ]]
actual=$(TEST_FONT=JetBrainsMonoNFM-Regular bash "$root/bin/bin/choose-menu")
[[ "$actual" == *JetBrainsMonoNFM-Regular* ]]
echo 'choose-menu font fallback checks passed.'
