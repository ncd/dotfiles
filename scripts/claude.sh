#!/usr/bin/env bash
# Claude Code: CLI, settings (merged), CLAUDE.md, statusline, hooks, plugins, profiles.
#   CLAUDE_PROFILES="$HOME/.claude $HOME/.claude-personal" ./install.sh claude
set -euo pipefail
. "$(dirname "$0")/../lib/common.sh"
export PATH="$HOME/.local/bin:$PATH"
load_brew || true
has mise && eval "$(mise activate bash --shims)"

C="$DOTFILES/claude"
MARKETPLACE="claude-plugins-official"

# 1. CLI (native installer, auto-updates itself)
if ! has claude; then
  info "installing Claude Code"
  run bash -c "curl -fsSL https://claude.ai/install.sh | bash"
  export PATH="$HOME/.local/bin:$PATH"
fi
has jq || pkg_install jq || die "jq is required"

# 2. Which config dirs to manage. Default: ~/.claude + any existing ~/.claude-* profiles.
if [ -z "${CLAUDE_PROFILES:-}" ]; then
  CLAUDE_PROFILES="$HOME/.claude"
  for d in "$HOME"/.claude-*; do
    [ -d "$d" ] && { [ -f "$d/settings.json" ] || [ -f "$d/.claude.json" ]; } && CLAUDE_PROFILES="$CLAUDE_PROFILES $d"
  done
fi

merge_settings() {
  local dst="$1/settings.json" tmp
  run mkdir -p "$1"
  [ -s "$dst" ] || { [ "$DRY_RUN" = 1 ] || echo '{}' > "$dst"; }
  if [ "$DRY_RUN" = 1 ]; then echo "   [dry-run] merge $C/settings.json -> $dst"; return; fi
  if [ -L "$dst" ]; then warn "$dst is a symlink; leaving it alone"; return; fi
  tmp="$(mktemp)"
  if jq -s -f "$C/merge.jq" "$dst" "$C/settings.json" > "$tmp"; then
    if ! cmp -s "$tmp" "$dst"; then
      mkdir -p "$BACKUP_DIR"; cp "$dst" "$BACKUP_DIR/$(basename "$1")-settings.json"
      mv "$tmp" "$dst"; ok "merged settings -> ${dst/#$HOME/~}"
    else rm -f "$tmp"; fi
  else
    rm -f "$tmp"; warn "could not parse $dst; skipped merge"
  fi
}

install_plugins() {
  local p
  CLAUDE_CONFIG_DIR="$1" run claude plugin marketplace add anthropics/claude-plugins-official >/dev/null 2>&1 || true
  for p in $(read_pkg_list "$C/plugins.txt"); do
    CLAUDE_CONFIG_DIR="$1" run claude plugin install "$p@$MARKETPLACE" >/dev/null 2>&1 \
      && ok "plugin $p" || warn "plugin $p failed (try /plugin inside Claude)"
  done
}

for dir in $CLAUDE_PROFILES; do
  info "profile ${dir/#$HOME/~}"
  merge_settings "$dir"
  link_file "$C/CLAUDE.md"               "$dir/CLAUDE.md"
  link_file "$C/statusline.sh"           "$dir/statusline.sh"
  link_file "$C/hooks/guard-bash.sh"     "$dir/hooks/guard-bash.sh"
  link_file "$C/hooks/notify.sh"         "$dir/hooks/notify.sh"
  [ "${SKIP_PLUGINS:-0}" = 1 ] || install_plugins "$dir"
done

# 3. Language servers used by the LSP plugins
if has npm; then
  for pkg in typescript typescript-language-server pyright; do
    npm ls -g "$pkg" >/dev/null 2>&1 || run npm install -g --silent "$pkg" || warn "npm $pkg failed"
  done
  has mise && run mise reshim >/dev/null 2>&1 || true
else
  warn "npm not found — run './install.sh runtimes' first for LSP servers"
fi

# 4. Helpers + the default "personal" profile
link_file "$C/bin/claude-profile" "$HOME/.local/bin/claude-profile"
# personal = ~/.claude on a fresh machine; machines that already keep the personal
# account in ~/.claude-personal keep using it. Stored in ~/.config/dotfiles/personal.conf
PCONF="${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/personal.conf"
if [ -f "$PCONF" ]; then pprof="$(sed -n 's/^claude_profile=//p' "$PCONF")"
elif [ -d "$HOME/.claude-personal" ]; then pprof=personal
else pprof=default; fi
if [ "$DRY_RUN" != 1 ]; then
  mkdir -p "$(dirname "$PCONF")"; echo "claude_profile=${pprof:-default}" > "$PCONF"
  "$C/bin/claude-profile" shim personal "${pprof:-default}" >/dev/null && ok "profile personal -> claude-personal (${pprof:-default})"
fi
[ "$OS" = macos ] && ! has terminal-notifier && run brew install terminal-notifier >/dev/null 2>&1 || true

if [ "$DRY_RUN" != 1 ] && ! claude auth status >/dev/null 2>&1; then
  info "next: run 'claude' and log in (or 'claude-profile <name>' for a separate account)"
fi
ok "claude done"
