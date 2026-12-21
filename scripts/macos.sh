#!/usr/bin/env bash
# Optional: sensible macOS defaults. Review before running.
set -euo pipefail
. "$(dirname "$0")/../lib/common.sh"
[ "$OS" = macos ] || { warn "not macOS, skipping"; exit 0; }

run defaults write NSGlobalDomain KeyRepeat -int 2
run defaults write NSGlobalDomain InitialKeyRepeat -int 15
run defaults write NSGlobalDomain ApplePressAndHoldEnabled -bool false
run defaults write NSGlobalDomain AppleShowAllExtensions -bool true
run defaults write com.apple.finder ShowPathbar -bool true
run defaults write com.apple.finder AppleShowAllFiles -bool true
run defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true
run defaults write com.apple.screencapture location -string "$HOME/Downloads"
run killall Finder >/dev/null 2>&1 || true
ok "macOS defaults applied (some need logout)"
