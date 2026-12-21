#!/usr/bin/env bash
# Shared git config + per-machine identity in ~/.gitconfig.
set -euo pipefail
. "$(dirname "$0")/../lib/common.sh"

link_file "$DOTFILES/home/.config/git/config" "$HOME/.config/git/config"
link_file "$DOTFILES/home/.config/git/ignore" "$HOME/.config/git/ignore"

# ~/.gitconfig overrides ~/.config/git/config — keep identity there.
if ! git config --global user.email >/dev/null 2>&1; then
  if [ -t 0 ] && [ "$DRY_RUN" != 1 ]; then
    printf 'git user.name: ';  read -r gname
    printf 'git user.email: '; read -r gmail
    [ -n "$gname" ] && git config --global user.name "$gname"
    [ -n "$gmail" ] && git config --global user.email "$gmail"
  else
    warn "git identity not set: git config --global user.name/user.email"
  fi
fi

has delta && ! git config --global core.pager >/dev/null 2>&1 && {
  run git config --global core.pager delta
  run git config --global interactive.diffFilter "delta --color-only"
  run git config --global delta.navigate true
}
[ "$OS" = macos ] && ! git config --global credential.helper >/dev/null 2>&1 && \
  run git config --global credential.helper osxkeychain

has gh && ! gh auth status >/dev/null 2>&1 && info "run 'gh auth login' to authenticate GitHub CLI"
ok "git done"
