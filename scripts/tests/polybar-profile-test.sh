#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
launcher="$ROOT/polybar/.config/polybar/launch.sh"
config="$ROOT/polybar/.config/polybar/config.ini"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/bin"
cat > "$tmp/bin/hostname" <<'EOF'
#!/bin/sh
printf '%s\n' "$TEST_HOST"
EOF
chmod +x "$tmp/bin/hostname"
# A query must not start or stop Polybar, or require an X server.
for cmd in pkill pgrep polybar; do
    printf '#!/bin/sh\nexit 99\n' > "$tmp/bin/$cmd"
    chmod +x "$tmp/bin/$cmd"
done
for host in ThinkPad-E14-Gen3 desktop other-host; do
    expected=main
    [[ $host != ThinkPad-E14-Gen3 ]] || expected=thinkpad
    actual=$(TEST_HOST="$host" PATH="$tmp/bin:$PATH" bash "$launcher" --profile)
    [[ $actual == "$expected" ]]
    gaps="$ROOT/i3/.config/i3/gaps/$actual.conf"
    height=$(awk -v section="[bar/$actual]" '
        /^\[/ { active = ($0 == section) }
        active && $1 == "height" && $2 == "=" { print $3 }
    ' "$config")
    bottom=$(awk '$1 == "gaps" && $2 == "bottom" { print $3 }' "$gaps")
    [[ $height =~ ^[0-9]+$ && $bottom =~ ^[0-9]+$ && $bottom -ge $height ]]
    printf '[PASS] %s -> %s (%spx bar, %spx bottom gap)\n' "$host" "$actual" "$height" "$bottom"
done
