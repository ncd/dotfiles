#!/usr/bin/env bash
# Tests for bin/dotfiles-theme: every theme generates valid starship / zsh / iTerm files.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export HOME="$T/home" XDG_CONFIG_HOME="$T/home/.config" THEME_ITERM_DIR="$T/iterm" DOTFILES="$ROOT"
mkdir -p "$HOME"
TH="$ROOT/bin/dotfiles-theme" OUT="$XDG_CONFIG_HOME/dotfiles/theme"
pass=0 fail=0
check() { if [ "$2" = "$3" ]; then pass=$((pass + 1)); else fail=$((fail + 1)); printf '  ✗ %s\n    expected: %q\n    actual:   %q\n' "$1" "$2" "$3"; fi; }

echo "defaults"
check "current before any choice" "catppuccin-mocha" "$("$TH" current)"
"$TH" apply >/dev/null; check "apply writes default" "catppuccin-mocha" "$(cat "$OUT/current")"

echo "every theme"
for f in "$ROOT"/themes/*.theme; do
  n="$(basename "$f" .theme)"
  "$TH" "$n" >/dev/null 2>&1; check "$n: switch ok" 0 "$?"
  check "$n: current" "$n" "$("$TH" current)"
  check "$n: one palette block" 1 "$(grep -c '^\[palettes\.theme\]' "$OUT/starship.toml")"
  check "$n: 8 palette colors" 8 "$(sed -n '/^\[palettes\.theme\]/,$p' "$OUT/starship.toml" | grep -cE '^[a-z0-9]+ = "#[0-9a-fA-F]{6}"$')"
  if command -v starship >/dev/null; then
    STARSHIP_CONFIG="$OUT/starship.toml" starship print-config >/dev/null 2>&1; check "$n: starship parses" 0 "$?"
  fi
  if command -v zsh >/dev/null; then
    check "$n: theme.zsh sets fzf/bat" "ok" "$(zsh -fc "FZF_DEFAULT_OPTS=base; source '$OUT/theme.zsh'; [[ \$FZF_DEFAULT_OPTS == base\ --color=* && -n \$BAT_THEME && \$STARSHIP_CONFIG == '$OUT/starship.toml' ]] && echo ok")"
  fi
  if command -v bat >/dev/null; then
    b="$(sed -n "s/^export BAT_THEME='\(.*\)'$/\1/p" "$OUT/theme.zsh")"
    check "$n: bat knows '$b'" 1 "$(bat --list-themes --color=never 2>/dev/null | grep -cxF "$b")"
  fi
  if command -v jq >/dev/null; then
    check "$n: iTerm profile" "dotfiles 16" "$(jq -r '.Profiles[0] | "\(.Name) \([keys[] | select(test("^Ansi [0-9]+ Color$"))] | length)"' "$THEME_ITERM_DIR/dotfiles.json")"
  fi
done

echo "errors"
"$TH" nope >/dev/null 2>&1; check "unknown theme fails" 1 "$?"
check "failed switch keeps current" "$(basename "$(ls "$ROOT"/themes/*.theme | tail -1)" .theme)" "$("$TH" current)"
printf 'name=x\nbg=zzz\n' > "$ROOT/themes/zz-broken-test.theme"
"$TH" zz-broken-test >/dev/null 2>&1; r=$?; rm -f "$ROOT/themes/zz-broken-test.theme"
check "invalid color rejected" 1 "$r"
ln -s /dev/null "$THEME_ITERM_DIR/dotfiles.json.old" 2>/dev/null; rm -f "$THEME_ITERM_DIR/dotfiles.json"; ln -s /etc/hosts "$THEME_ITERM_DIR/dotfiles.json"
"$TH" nord >/dev/null; check "replaces old symlinked profile" "file" "$([ -L "$THEME_ITERM_DIR/dotfiles.json" ] && echo link || echo file)"
check "list marks current" " * nord" "$("$TH" | grep -o '^ \* nord')"

echo "passed: $pass  failed: $fail"; [ "$fail" = 0 ]
