#!/bin/bash
set -euo pipefail

[[ $(uname -s) == Darwin && ${CI:-} != true ]] || { echo 'Maccy settings require a local macOS session.' >&2; exit 2; }
DOMAIN=org.p0deje.Maccy
if [[ ! -d /Applications/Maccy.app && ! -d "$HOME/Applications/Maccy.app" ]]; then
  echo 'Maccy is not installed. Run brew install --cask maccy.' >&2
  exit 1
fi

# Quit first; an active process can write old preferences back on termination.
if pgrep -x -u "$(id -u)" Maccy >/dev/null; then
  /usr/bin/osascript -e 'tell application id "org.p0deje.Maccy" to quit'
  for ((i=0; i<50; i++)); do
    pgrep -x -u "$(id -u)" Maccy >/dev/null || break
    sleep 0.1
  done
  if pgrep -x -u "$(id -u)" Maccy >/dev/null; then
    echo 'Maccy did not quit; no settings changed.' >&2
    exit 1
  fi
fi

write() { /usr/bin/defaults write "$DOMAIN" "$@"; }

# Cmd+Shift+Space (Carbon modifiers 768, Space key code 49).
write KeyboardShortcuts_popup -string '{"carbonModifiers":768,"carbonKeyCode":49}'
write historySize -int 200
write pasteByDefault -bool true
write removeFormattingByDefault -bool false
write searchMode -string fuzzy
write clipboardCheckInterval -float 0.5

# Layout and minimal UI. Maccy stores windowSize as a JSON string.
write popupPosition -string center
write popupScreen -int 0
write windowSize -string '[500,600]'
for key in showInStatusBar showRecentCopyInMenuBar showApplicationIcons showTitle showFooter openPreviewAutomatically showSpecialSymbols; do
  write "$key" -bool false
done
write showSearch -bool true
write searchVisibility -string always

/usr/bin/open -a Maccy
printf '%s\n' 'Maccy: settings applied. Accessibility and Launch at Login are configured manually.'
