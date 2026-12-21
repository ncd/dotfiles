#!/usr/bin/env bash
# Shared helpers for macOS / Linux / WSL installers.
# Must stay bash 3.2 compatible (default bash on macOS).

DOTFILES="${DOTFILES:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
BACKUP_DIR="${BACKUP_DIR:-$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)}"
DRY_RUN="${DRY_RUN:-0}"
export DOTFILES BACKUP_DIR DRY_RUN

# ---------- logging ----------
if [ -t 1 ]; then
  _c_blue=$'\033[34m'; _c_green=$'\033[32m'; _c_yellow=$'\033[33m'; _c_red=$'\033[31m'; _c_reset=$'\033[0m'
else
  _c_blue=""; _c_green=""; _c_yellow=""; _c_red=""; _c_reset=""
fi
info() { printf '%s==>%s %s\n' "$_c_blue" "$_c_reset" "$*"; }
ok()   { printf '%s ✓%s %s\n' "$_c_green" "$_c_reset" "$*"; }
warn() { printf '%s !%s %s\n' "$_c_yellow" "$_c_reset" "$*" >&2; }
die()  { printf '%s ✗%s %s\n' "$_c_red" "$_c_reset" "$*" >&2; exit 1; }

has() { command -v "$1" >/dev/null 2>&1; }

# Run a command, or just print it in dry-run mode.
run() {
  if [ "$DRY_RUN" = 1 ]; then
    printf '   [dry-run] %s\n' "$*"
  else
    "$@"
  fi
}

# ---------- platform detection ----------
OS="unknown"
case "$(uname -s)" in
  Darwin) OS="macos" ;;
  Linux)  OS="linux" ;;
esac
IS_WSL=0
if [ "$OS" = linux ] && grep -qi microsoft /proc/version 2>/dev/null; then IS_WSL=1; fi

PKG=""
if [ "$OS" = macos ]; then PKG="brew"
elif has apt-get; then PKG="apt"
elif has dnf; then PKG="dnf"
elif has pacman; then PKG="pacman"
fi

SUDO=""
if [ "$(id -u)" -ne 0 ] && has sudo; then SUDO="sudo"; fi
export OS IS_WSL PKG SUDO

# Load Homebrew into PATH if installed but not yet on PATH (fresh macOS shell).
load_brew() {
  local b
  for b in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
    if [ -x "$b" ]; then eval "$("$b" shellenv)"; return 0; fi
  done
  return 1
}

# ---------- package installation ----------
_apt_updated=0
pkg_install() {
  [ $# -eq 0 ] && return 0
  case "$PKG" in
    brew)   run brew install "$@" ;;
    apt)
      if [ "$_apt_updated" = 0 ]; then run $SUDO apt-get update -qq; _apt_updated=1; fi
      run $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "$@" ;;
    dnf)    run $SUDO dnf install -y -q "$@" ;;
    pacman) run $SUDO pacman -S --needed --noconfirm "$@" ;;
    *)      warn "No supported package manager; skipping: $*" ; return 1 ;;
  esac
}

# Read a package list file (one per line, '#' comments allowed).
read_pkg_list() {
  sed -e 's/#.*//' -e 's/[[:space:]]*$//' "$1" | grep -v '^$' || true
}

# ---------- file linking ----------
# link_file <source-in-repo> <target-in-home>
# Idempotent: skips correct links, backs up anything else before replacing.
link_file() {
  local src="$1" dst="$2"
  [ -e "$src" ] || { warn "missing source $src"; return 1; }
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    return 0
  fi
  run mkdir -p "$(dirname "$dst")"
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    local rel="${dst#"$HOME"/}"
    run mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
    run mv "$dst" "$BACKUP_DIR/$rel"
    warn "backed up $dst -> $BACKUP_DIR/$rel"
  fi
  run ln -s "$src" "$dst"
  ok "linked ${dst/#$HOME/~}"
}

# Clone or fast-forward a git repo.
git_sync() {
  local url="$1" dir="$2"
  if [ -d "$dir/.git" ]; then
    run git -C "$dir" pull --ff-only --quiet || warn "could not update $dir"
  else
    run git clone --depth 1 --quiet "$url" "$dir"
  fi
}

confirm() {
  [ "${ASSUME_YES:-0}" = 1 ] && return 0
  [ -t 0 ] || return 1
  local reply
  printf '%s [y/N] ' "$1"
  read -r reply
  case "$reply" in [yY]*) return 0 ;; *) return 1 ;; esac
}
