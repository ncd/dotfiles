# ~/.zshrc — managed by dotfiles (https://github.com/ncd/dotfiles)
# Machine-specific settings and SECRETS go in ~/.zshrc.local (never committed).

ZCONF="${XDG_CONFIG_HOME:-$HOME/.config}/zsh"
ZPLUGINS="${XDG_DATA_HOME:-$HOME/.local/share}/zsh/plugins"

for f in env options plugins completion aliases functions tools; do
  [[ -r "$ZCONF/$f.zsh" ]] && source "$ZCONF/$f.zsh"
done
unset f

# Optional modules, e.g. kubernetes helpers: enable in ~/.zshrc.local with
#   source "$ZCONF/extras/k8s.zsh"

[[ -r "$HOME/.zshrc.local" ]] && source "$HOME/.zshrc.local"

# Prompt last so it sees the final PATH.
command -v starship >/dev/null && eval "$(starship init zsh)"
