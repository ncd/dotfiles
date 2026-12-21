#!/usr/bin/env bash
# Remote access: Tailscale (private network, no router port-forwarding) + `remote` helper.
# On the machine you want to reach (e.g. home PC) also run:  remote host
set -euo pipefail
. "$(dirname "$0")/../lib/common.sh"
export PATH="$HOME/.local/bin:$PATH"
load_brew || true

if ! has tailscale && [ ! -d /Applications/Tailscale.app ]; then
  info "installing Tailscale"
  case "$PKG" in
    brew) run brew install --cask tailscale-app || run brew install --cask tailscale ;;
    *)    run sh -c "curl -fsSL https://tailscale.com/install.sh | sh" ;;
  esac
fi
has rsync || pkg_install rsync || true
has jq || pkg_install jq || true

link_file "$DOTFILES/bin/remote" "$HOME/.local/bin/remote"
run mkdir -p "$HOME/.ssh/config.d" && run chmod 700 "$HOME/.ssh" "$HOME/.ssh/config.d"

case "$OS" in
  macos) info "next: open the Tailscale app and sign in (menu bar icon)" ;;
  linux) has tailscale && ! tailscale status >/dev/null 2>&1 && info "next: sudo tailscale up" ;;
esac
info "then: on the home machine run 'remote host', on this laptop run 'remote setup'"
ok "remote done"
