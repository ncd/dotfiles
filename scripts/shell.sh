#!/usr/bin/env bash
# zsh config, plugins, starship prompt; makes zsh the login shell.
set -euo pipefail
. "$(dirname "$0")/../lib/common.sh"

H="$DOTFILES/home"
link_file "$H/.zshrc"                 "$HOME/.zshrc"
link_file "$H/.config/zsh"            "$HOME/.config/zsh"
link_file "$H/.config/starship.toml"  "$HOME/.config/starship.toml"
link_file "$DOTFILES/bin/dotfiles"      "$HOME/.local/bin/dotfiles"
link_file "$DOTFILES/bin/chrome-profile" "$HOME/.local/bin/chrome-profile"   # $BROWSER, see env.zsh
# color theme (prompt, fzf, bat, iTerm2 profile "dotfiles"): `dotfiles theme <name>`
if [ "$DRY_RUN" = 1 ]; then info "[dry-run] dotfiles theme apply"
else export DOTFILES; "$DOTFILES/bin/dotfiles-theme" apply && ok "theme $("$DOTFILES/bin/dotfiles-theme" current)"; fi

# Plugins: plain git clones, no framework (fast startup, nothing to break).
PLUGIN_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/zsh/plugins"
run mkdir -p "$PLUGIN_DIR"
while read -r name url; do
  [ -z "$name" ] && continue
  git_sync "$url" "$PLUGIN_DIR/$name" && ok "plugin $name"
done <<'PLUGINS'
fzf-tab                  https://github.com/Aloxaf/fzf-tab
zsh-autosuggestions      https://github.com/zsh-users/zsh-autosuggestions
fast-syntax-highlighting https://github.com/zdharma-continuum/fast-syntax-highlighting
zsh-completions          https://github.com/zsh-users/zsh-completions
PLUGINS

# Remember where the repo lives for the `dotfiles` shell function.
if [ ! -f "$HOME/.zshrc.local" ]; then
  run sh -c "printf '%s\n' '# Machine-specific config & secrets (not tracked).' 'export DOTFILES=\"$DOTFILES\"' > '$HOME/.zshrc.local'"
  ok "created ~/.zshrc.local"
elif ! grep -q 'DOTFILES=' "$HOME/.zshrc.local"; then
  run sh -c "printf '\nexport DOTFILES=\"%s\"\n' '$DOTFILES' >> '$HOME/.zshrc.local'"
fi

# Default shell
zsh_path="$(command -v zsh || true)"
if [ -n "$zsh_path" ] && [ "$(basename "${SHELL:-}")" != zsh ]; then
  grep -qx "$zsh_path" /etc/shells || run sh -c "echo '$zsh_path' | $SUDO tee -a /etc/shells >/dev/null"
  if confirm "Change login shell to $zsh_path?"; then run chsh -s "$zsh_path" || warn "chsh failed; run: chsh -s $zsh_path"; fi
fi
ok "shell done"
