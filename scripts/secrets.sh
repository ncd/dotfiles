#!/usr/bin/env bash
# Bitwarden CLI (`bw`) + the `bwx` wrapper. Guide: docs/GUIDE.md#bitwarden
set -euo pipefail
. "$(dirname "$0")/../lib/common.sh"
export PATH="$HOME/.local/bin:$PATH"
load_brew || true
has mise && eval "$(mise activate bash --shims)"

if ! has bw; then
  info "installing Bitwarden CLI"
  case "$PKG" in
    brew)   run brew install bitwarden-cli ;;
    pacman) pkg_install bitwarden-cli ;;
    *)      # apt/dnf have no package; npm build works on x64 + arm64
            has mise || die "mise required (./install.sh runtimes)"
            run mise use -g -y npm:@bitwarden/cli ;;
  esac
fi

# clipboard helper on Linux desktops
if [ "$OS" = linux ] && [ "$IS_WSL" = 0 ] && [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] && ! has xclip && ! has wl-copy; then
  if [ -n "${WAYLAND_DISPLAY:-}" ]; then pkg_install wl-clipboard || true; else pkg_install xclip || true; fi
fi

link_file "$DOTFILES/bin/bwx" "$HOME/.local/bin/bwx"
has bw && ok "bw $(bw --version 2>/dev/null)"
info "next: bwx login   (EU account: bwx login --eu)"
ok "secrets done"
