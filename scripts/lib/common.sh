#!/usr/bin/env bash
# ENGINE: shared parsing and paths. No app-specific settings here.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

# One literal package name per line; whitespace, blank lines and # comments allowed.
read_package_list() {
    awk '
        { sub(/#.*/, ""); gsub(/^[[:space:]]+|[[:space:]]+$/, "") }
        NF {
            if ($0 !~ /^[[:alnum:]@._+][[:alnum:]@._+:-]*$/) {
                printf "%s:%d: invalid package name: %s\n", FILENAME, FNR, $0 > "/dev/stderr"
                exit 1
            }
            if (!seen[$0]++) print
        }
    ' "$1"
}

package_manifest() {
    case "$1" in
        arch)   printf '%s\n' "$ROOT/pkg/package.pacman.txt" ;;
        ubuntu) printf '%s\n' "$ROOT/pkg/package.apt.txt" ;;
        *)      printf 'No text package manifest for %s\n' "$1" >&2; return 1 ;;
    esac
}
