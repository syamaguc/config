#!/bin/bash
set -euo pipefail

DOMAIN="org.p0deje.Maccy"

osascript -e 'tell application "Maccy" to quit' \
  2>/dev/null || true

# Hotkey: Cmd + Shift + Space
defaults write "$DOMAIN" KeyboardShortcuts_popup \
  -string '{"carbonModifiers":768,"carbonKeyCode":49}'

# Behavior
defaults write "$DOMAIN" historySize -int 200
defaults write "$DOMAIN" pasteByDefault -bool true
defaults write "$DOMAIN" removeFormattingByDefault -bool false
defaults write "$DOMAIN" searchMode -string "fuzzy"
defaults write "$DOMAIN" clipboardCheckInterval -float 0.5

# Layout
defaults write "$DOMAIN" popupPosition -string "center"
defaults write "$DOMAIN" popupScreen -int 0
defaults write "$DOMAIN" windowSize -string '[500,600]'

# Minimal UI
defaults write "$DOMAIN" showInStatusBar -bool false
defaults write "$DOMAIN" showRecentCopyInMenuBar -bool false
defaults write "$DOMAIN" showApplicationIcons -bool false
defaults write "$DOMAIN" showTitle -bool false
defaults write "$DOMAIN" showFooter -bool false
defaults write "$DOMAIN" showSearch -bool true
defaults write "$DOMAIN" searchVisibility -string "always"
defaults write "$DOMAIN" openPreviewAutomatically -bool false
defaults write "$DOMAIN" showSpecialSymbols -bool false

# Launch
open -a Maccy

echo "Maccy: settings applied"
