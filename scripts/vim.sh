#!/usr/bin/env bash
set -euo pipefail
. "$(dirname "$0")/../lib/common.sh"

link_file "$DOTFILES/home/.vimrc"         "$HOME/.vimrc"
link_file "$DOTFILES/home/.vimrc.bundles" "$HOME/.vimrc.bundles"
run mkdir -p "$HOME/.vim/undo"
if [ ! -f "$HOME/.vim/autoload/plug.vim" ]; then
  run curl -fsSLo "$HOME/.vim/autoload/plug.vim" --create-dirs \
    https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim
fi
has vim && run vim -E -s -u "$HOME/.vimrc" +PlugInstall +qall </dev/null || true
ok "vim done"
