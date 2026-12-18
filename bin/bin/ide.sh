#!/usr/bin/env bash
set -euo pipefail
dir=$(cd "$(dirname "$0")" && pwd)
case ${1:-} in
  -h|--help)
    echo 'Usage: ide [mac]  (mac: local macOS session)'
    exit 0 ;;
  ""|mac|--remote|--prepare) ;;
  *) echo 'Run ide --help for usage.' >&2; exit 2 ;;
esac
# shellcheck source=bin/bin/ide-common.sh
source "$dir/ide-common.sh"
case "$(uname -s):${1:-}" in
  Darwin:|Darwin:mac)
    # shellcheck source=bin/bin/ide-macos.sh
    source "$dir/ide-macos.sh" ;;
  Linux:|Linux:--remote|Linux:--prepare)
    # shellcheck source=bin/bin/ide-linux.sh
    source "$dir/ide-linux.sh" ;;
  *) echo 'Unsupported platform or IDE mode.' >&2; exit 2 ;;
esac
