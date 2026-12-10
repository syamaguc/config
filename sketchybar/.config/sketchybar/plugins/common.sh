#!/bin/bash
# Shared helper for scripts started by the GUI service.
export PATH="$PATH:/opt/homebrew/bin:/usr/local/bin"
CONFIG_DIR="${CONFIG_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "$CONFIG_DIR/colors.sh"
