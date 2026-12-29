#!/usr/bin/env bash
# Install CLI packages with the native package manager (+ upstream fallbacks).
set -euo pipefail
. "$(dirname "$0")/../lib/common.sh"

BIN="$HOME/.local/bin"
mkdir -p "$BIN"
export PATH="$BIN:$PATH"

install_homebrew() {
  load_brew && return 0
  info "installing Homebrew"
  run env NONINTERACTIVE=1 bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  load_brew || die "Homebrew install failed"
}

# Packages that are optional per distro release: try each, ignore failures.
try_pkgs() {
  local p
  for p in "$@"; do pkg_install "$p" >/dev/null 2>&1 && ok "$p" || warn "$p not available via $PKG (will try upstream)"; done
}

install_gh_apt() {
  has gh && return 0
  info "adding GitHub CLI apt repo"
  run $SUDO mkdir -p -m 755 /etc/apt/keyrings
  run bash -c "curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | $SUDO tee /etc/apt/keyrings/githubcli-archive-keyring.gpg >/dev/null"
  run $SUDO chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg
  run bash -c "echo 'deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main' | $SUDO tee /etc/apt/sources.list.d/github-cli.list >/dev/null"
  _apt_updated=0
  pkg_install gh
}

# Upstream installers for tools that lag behind in distro repos.
upstream_fallbacks() {
  has starship || { info "starship (upstream)"; run sh -c "curl -fsSL https://starship.rs/install.sh | sh -s -- -y -b '$BIN'"; }
  has zoxide   || { info "zoxide (upstream)";   run sh -c "curl -fsSL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | sh"; }
  # tar.gz, not tar.zst: a zstd CLI/libzstd version mismatch (seen on fedora:latest) breaks the .zst extract
  has mise     || { info "mise (upstream)";     run sh -c "curl -fsSL https://mise.run | MISE_INSTALL_EXT=tar.gz sh"; }
  # eza / delta / yq: install through mise so we don't depend on distro versions
  if has mise || [ -x "$BIN/mise" ]; then
    local mise_bin; mise_bin="$(command -v mise || echo "$BIN/mise")"
    has eza   || run "$mise_bin" use -g -y eza   || warn "eza not installed"
    has delta || run "$mise_bin" use -g -y delta || warn "delta not installed"
    has yq    || run "$mise_bin" use -g -y yq    || warn "yq not installed"
  fi
}

# Debian ships fd as `fdfind` and bat as `batcat`.
debian_aliases() {
  if ! has fd && has fdfind; then run ln -sf "$(command -v fdfind)" "$BIN/fd"; fi
  if ! has bat && has batcat; then run ln -sf "$(command -v batcat)" "$BIN/bat"; fi
}

case "$PKG" in
  brew)
    install_homebrew
    run brew bundle --file="$DOTFILES/packages/Brewfile" --no-upgrade
    ;;
  apt)
    # shellcheck disable=SC2046
    pkg_install $(read_pkg_list "$DOTFILES/packages/apt.txt")
    try_pkgs eza git-delta zoxide
    install_gh_apt
    debian_aliases
    upstream_fallbacks
    ;;
  dnf)
    # shellcheck disable=SC2046
    pkg_install $(read_pkg_list "$DOTFILES/packages/dnf.txt")
    try_pkgs gh eza
    upstream_fallbacks
    ;;
  pacman)
    # shellcheck disable=SC2046
    pkg_install $(read_pkg_list "$DOTFILES/packages/pacman.txt")
    ;;
  *)
    warn "unsupported package manager — install packages manually, then rerun other modules"
    ;;
esac

ok "packages done"
