#!/usr/bin/env bash
# Dotfiles installer for macOS, Linux and WSL. (Windows native: install.ps1)
#
#   ./install.sh                  # run every default module
#   ./install.sh shell claude     # run only selected modules
#   ./install.sh --dry-run        # print what would happen
#   ./install.sh --list           # list modules
#
# One-liner on a fresh machine:
#   bash -c "$(curl -fsSL https://raw.githubusercontent.com/ncd/dotfiles/master/install.sh)"
set -euo pipefail

REPO_URL="${DOTFILES_REPO:-https://github.com/ncd/dotfiles.git}"
DEFAULT_MODULES="packages shell git runtimes secrets remote vscode claude orca"
OPTIONAL_MODULES="vim k8s macos"

# --- bootstrap: when piped from curl there is no repo next to us yet ---
SELF_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || echo "")"
if [ -z "$SELF_DIR" ] || [ ! -f "$SELF_DIR/lib/common.sh" ]; then
  target="${DOTFILES:-$HOME/.dotfiles}"
  command -v git >/dev/null 2>&1 || {
    echo "git is required. macOS: xcode-select --install | Debian: sudo apt install git" >&2; exit 1; }
  [ -d "$target/.git" ] || git clone "$REPO_URL" "$target"
  exec "$target/install.sh" "$@"
fi

export DOTFILES="$SELF_DIR"
# shellcheck source=lib/common.sh
. "$DOTFILES/lib/common.sh"

usage() { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; }

modules=""
while [ $# -gt 0 ]; do
  case "$1" in
    -n|--dry-run) export DRY_RUN=1 ;;
    -y|--yes)     export ASSUME_YES=1 ;;
    -l|--list)    echo "default:  $DEFAULT_MODULES"; echo "optional: $OPTIONAL_MODULES"; exit 0 ;;
    -h|--help)    usage; exit 0 ;;
    -*)           die "unknown flag $1" ;;
    *)            modules="$modules $1" ;;
  esac
  shift
done
[ -z "$modules" ] && modules="$DEFAULT_MODULES"

info "dotfiles: $DOTFILES"
info "platform: $OS (wsl=$IS_WSL) / pkg=$PKG"
[ "$DRY_RUN" = 1 ] && warn "dry-run mode: nothing will be changed"

for m in $modules; do
  script="$DOTFILES/scripts/$m.sh"
  [ -f "$script" ] || die "unknown module: $m (see --list)"
  info "module: $m"
  bash "$script"
done

ok "done. Open a new terminal (or: exec zsh) to load the new shell config."
[ -d "$BACKUP_DIR" ] && info "replaced files were backed up to $BACKUP_DIR"
exit 0
