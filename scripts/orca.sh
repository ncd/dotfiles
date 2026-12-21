#!/usr/bin/env bash
# Orca (https://github.com/stablyai/orca) — desktop app for running coding agents.
# Installs the latest GitHub release for this OS/arch. Orca writes its own hooks
# and statusLine into Claude settings; scripts/claude.sh preserves them.
set -euo pipefail
. "$(dirname "$0")/../lib/common.sh"
REPO="stablyai/orca"

# side-by-side instances (personal / work): bin/orca-profile
link_file "$DOTFILES/bin/orca-profile" "$HOME/.local/bin/orca-profile"

if [ "$OS" = macos ] && [ -d /Applications/Orca.app ]; then ok "Orca already installed (auto-updates itself)"; exit 0; fi
if [ "$OS" = linux ] && { [ -x /opt/Orca/orca ] || [ -x "$HOME/.local/share/orca/Orca.AppImage" ]; }; then ok "Orca already installed"; exit 0; fi
if [ "$IS_WSL" = 1 ]; then warn "WSL: install Orca on Windows (install.ps1 -Modules orca)"; exit 0; fi
if [ "$OS" = linux ] && [ -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then warn "no desktop session; skipping Orca"; exit 0; fi

# Release metadata (authenticated if possible to avoid API rate limits)
if has gh && GH_HOST=github.com gh auth status >/dev/null 2>&1; then
  release=$(GH_HOST=github.com gh api "repos/$REPO/releases/latest")
else
  release=$(curl -fsSL ${GITHUB_TOKEN:+-H "Authorization: Bearer $GITHUB_TOKEN"} "https://api.github.com/repos/$REPO/releases/latest")
fi
assets=$(jq -r '.assets[].browser_download_url' <<<"$release")

arch=$(uname -m)
case "$arch" in arm64|aarch64) a_re='(arm64|aarch64)' ;; *) a_re='(x64|x86_64|amd64)' ;; esac
pick() { grep -Ei "$1" <<<"$assets" | grep -Eiv 'blockmap|\.sha|\.yml' | head -1; }

case "$OS" in
  macos)
    url=$(pick "${a_re}.*\.dmg$"); [ -z "$url" ] && url=$(pick '(universal)?.*\.dmg$')
    [ -n "$url" ] || die "no macOS asset found in latest $REPO release"
    tmp=$(mktemp -d); run curl -fsSL -o "$tmp/orca.dmg" "$url"
    if [ "$DRY_RUN" != 1 ]; then
      mnt=$(hdiutil attach -nobrowse -quiet "$tmp/orca.dmg" | awk -F'\t' 'END{print $NF}')
      cp -R "$mnt/Orca.app" /Applications/ && hdiutil detach -quiet "$mnt"
    fi
    rm -rf "$tmp" ;;
  linux)
    if [ "$PKG" = apt ] && url=$(pick "${a_re}.*\.deb$") && [ -n "$url" ]; then
      tmp=$(mktemp -d); run curl -fsSL -o "$tmp/orca.deb" "$url"; run $SUDO apt-get install -y "$tmp/orca.deb"; rm -rf "$tmp"
    else
      url=$(pick "${a_re}.*\.AppImage$"); [ -z "$url" ] && url=$(pick '\.AppImage$')
      [ -n "$url" ] || die "no Linux asset found in latest $REPO release"
      # not ~/.local/bin/orca: that name belongs to Orca's own CLI
      run mkdir -p "$HOME/.local/share/orca"
      run curl -fsSL -o "$HOME/.local/share/orca/Orca.AppImage" "$url"; run chmod +x "$HOME/.local/share/orca/Orca.AppImage"
    fi ;;
esac
ok "Orca installed — open it and sign in; it picks up Claude Code from PATH"
