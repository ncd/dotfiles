#!/usr/bin/env bash
# Language runtimes via mise (replaces nvm / pyenv / sdkman).
set -euo pipefail
. "$(dirname "$0")/../lib/common.sh"
export PATH="$HOME/.local/bin:$PATH"
load_brew || true

# conf.d keeps ~/.config/mise/config.toml machine-local (mise use -g writes there)
link_file "$DOTFILES/home/.config/mise/config.toml" "$HOME/.config/mise/conf.d/dotfiles.toml"
if ! has mise; then
  run sh -c "curl -fsSL https://mise.run | sh"
fi
run mise install -y
# corepack ships pnpm/yarn shims with node
run mise exec -- corepack enable >/dev/null 2>&1 || true
ok "runtimes done ($(mise ls --current 2>/dev/null | tr -s ' ' | cut -d' ' -f1,2 | tr '\n' ' '))"
