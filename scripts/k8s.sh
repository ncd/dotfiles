#!/usr/bin/env bash
# Optional: kubectl, kubectx, helm, k9s. Enable shell helpers in ~/.zshrc.local:
#   source "$ZCONF/extras/k8s.zsh"
set -euo pipefail
. "$(dirname "$0")/../lib/common.sh"
export PATH="$HOME/.local/bin:$PATH"

if [ "$PKG" = brew ]; then
  load_brew; run brew bundle --file="$DOTFILES/packages/Brewfile.k8s" --no-upgrade
else
  # mise ships prebuilt binaries for all of these on Linux
  for t in kubectl kubectx helm k9s; do has "$t" || run mise use -g -y "$t"; done
fi
grep -q 'extras/k8s.zsh' "$HOME/.zshrc.local" 2>/dev/null || \
  run sh -c "echo 'source \"\$ZCONF/extras/k8s.zsh\"' >> '$HOME/.zshrc.local'"
ok "k8s done"
