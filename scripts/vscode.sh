#!/usr/bin/env bash
# VS Code: install app, link settings/keybindings, install extensions.
set -euo pipefail
. "$(dirname "$0")/../lib/common.sh"

case "$OS" in
  macos) USER_DIR="$HOME/Library/Application Support/Code/User" ;;
  *)     USER_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/Code/User" ;;
esac

install_vscode() {
  has code && return 0
  if [ "$IS_WSL" = 1 ]; then
    warn "WSL: install VS Code on Windows (install.ps1) and use the Remote-WSL extension"
    return 1
  fi
  info "installing VS Code"
  case "$PKG" in
    brew) load_brew; run brew install --cask visual-studio-code ;;
    apt)
      run sh -c "curl -fsSL https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor | $SUDO tee /usr/share/keyrings/microsoft.gpg >/dev/null"
      run sh -c "echo 'deb [arch=amd64,arm64 signed-by=/usr/share/keyrings/microsoft.gpg] https://packages.microsoft.com/repos/code stable main' | $SUDO tee /etc/apt/sources.list.d/vscode.list >/dev/null"
      _apt_updated=0; pkg_install code ;;
    dnf)
      run $SUDO rpm --import https://packages.microsoft.com/keys/microsoft.asc
      run sh -c "printf '[code]\nname=Visual Studio Code\nbaseurl=https://packages.microsoft.com/yumrepos/vscode\nenabled=1\ngpgcheck=1\ngpgkey=https://packages.microsoft.com/keys/microsoft.asc\n' | $SUDO tee /etc/yum.repos.d/vscode.repo >/dev/null"
      pkg_install code ;;
    *) warn "install VS Code manually (Arch: AUR visual-studio-code-bin)"; return 1 ;;
  esac
}

install_vscode || true

# On WSL settings live on the Windows side; only extensions are needed remotely.
if [ "$IS_WSL" != 1 ]; then
  link_file "$DOTFILES/vscode/settings.json"    "$USER_DIR/settings.json"
  link_file "$DOTFILES/vscode/keybindings.json" "$USER_DIR/keybindings.json"
fi

if has code; then
  installed="$(code --list-extensions 2>/dev/null | tr 'A-Z' 'a-z')"
  for ext in $(read_pkg_list "$DOTFILES/vscode/extensions.txt"); do
    lower="$(echo "$ext" | tr 'A-Z' 'a-z')"
    grep -qx "$lower" <<<"$installed" && continue
    run code --install-extension "$ext" --force >/dev/null && ok "ext $ext" || warn "failed: $ext"
  done
  # one profile per onboarded company (own extensions, shared settings)
  link_file "$DOTFILES/bin/code-profile" "$HOME/.local/bin/code-profile"
  reg="${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/companies.tsv"
  if [ -s "$reg" ] && [ "${DRY_RUN:-0}" != 1 ]; then
    while IFS=$'\t' read -r name dir _; do
      [ -n "$name" ] && "$DOTFILES/bin/code-profile" ensure "$name" "$dir" </dev/null || true
    done < "$reg"
  fi
else
  warn "'code' CLI not on PATH — open VS Code > Command Palette > 'Shell Command: Install code in PATH', then rerun: ./install.sh vscode"
fi
ok "vscode done"
