#!/usr/bin/env bash
# Tests for `dotfiles onboard/offboard` (bin/dotfiles-company). Run: bash tests/company.test.sh
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export HOME="$T/home" XDG_CONFIG_HOME="$T/home/.config" GIT_CONFIG_GLOBAL="$T/home/.gitconfig" DOTFILES="$ROOT"
unset CLAUDE_CONFIG_DIR
mkdir -p "$HOME/.local/bin" "$HOME/.claude"; git config --global user.name "Me Personal"; git config --global user.email me@personal.dev
C="$ROOT/bin/dotfiles-company"; pass=0; fail=0
check() { if [ "$2" = "$3" ]; then pass=$((pass+1)); printf '  ✓ %s\n' "$1"
  else fail=$((fail+1)); printf '  ✗ %s\n    expected: %q\n    actual:   %q\n' "$1" "$2" "$3"; fi; }
ln -s "$ROOT/claude/bin/claude-profile" "$HOME/.local/bin/claude-profile"

echo "personal profile (created by install, simulated)"
mkdir -p "$XDG_CONFIG_HOME/dotfiles"; echo "claude_profile=default" > "$XDG_CONFIG_HOME/dotfiles/personal.conf"
"$ROOT/claude/bin/claude-profile" shim personal default >/dev/null

echo "onboard (gateway) — Orca profile is created automatically"
ONBOARD_TOKEN=tok-123 "$C" onboard acme --yes --dir "$HOME/Work/acme" --email me@acme.com \
  --claude gateway --gateway-url https://gw.acme.io --no-settings </dev/null 2>/dev/null
mkdir -p "$HOME/Work/acme/repo" "$HOME/Personal/repo"
git -C "$HOME/Work/acme/repo" init -q; git -C "$HOME/Personal/repo" init -q
check "git email inside company folder"  "me@acme.com"     "$(git -C "$HOME/Work/acme/repo" config user.email)"
check "git email elsewhere unchanged"    "me@personal.dev" "$(git -C "$HOME/Personal/repo" config user.email)"
check "claude profile dir created"       "yes" "$([ -d "$HOME/.claude-acme" ] && echo yes)"
check "gateway url in settings.json"     "https://gw.acme.io" "$(jq -r .env.ANTHROPIC_BASE_URL "$HOME/.claude-acme/settings.json")"
check "token in settings.json"           "tok-123" "$(jq -r .env.ANTHROPIC_AUTH_TOKEN "$HOME/.claude-acme/settings.json")"
check "settings.json is private"         "600" "$(stat -c %a "$HOME/.claude-acme/settings.json" 2>/dev/null || stat -f %Lp "$HOME/.claude-acme/settings.json")"
check "orca profile created"             "yes" "$([ -d "$("$ROOT/bin/orca-profile" path acme)" ] && echo yes)"
check "orca acme -> company claude dir"  "$HOME/.claude-acme" "$("$ROOT/bin/orca-profile" claude-dir acme)"
check "orca personal -> personal dir"    "$HOME/.claude" "$("$ROOT/bin/orca-profile" claude-dir personal)"
check "profiles list shows personal"     1 "$("$C" profiles 2>/dev/null | grep -c '^  personal')"
check "shim created"                     "yes" "$([ -x "$HOME/.local/bin/claude-acme" ] && echo yes)"
check "bwx dir rule"                     "acme $HOME/Work/acme" "$(cat "$XDG_CONFIG_HOME/bwx/profiles.conf")"
check "registry"                         "$(printf 'acme\t%s\tacme' "$HOME/Work/acme")" "$(cat "$XDG_CONFIG_HOME/dotfiles/companies.tsv")"

echo "shim runs claude with company profile"
mkdir -p "$T/fake"; printf '#!/bin/sh\necho "$CLAUDE_CONFIG_DIR|$ANTHROPIC_BASE_URL"\n' > "$T/fake/claude"; chmod +x "$T/fake/claude"
check "claude-acme env" "$HOME/.claude-acme|" "$(PATH="$T/fake:$PATH" "$HOME/.local/bin/claude-acme")"

echo "zsh claude() switches by folder"
if command -v zsh >/dev/null; then
  z() { (cd "$1" && PATH="$HOME/.local/bin:$T/fake:$PATH" zsh -fc "source '$ROOT/home/.config/zsh/functions.zsh'; claude"); }
  check "in company folder -> company"  "$HOME/.claude-acme|" "$(z "$HOME/Work/acme/repo")"
  check "outside -> personal"           "$HOME/.claude|" "$(z "$HOME/Personal/repo")"
  check "explicit CLAUDE_CONFIG_DIR wins (Orca window)" "/x|" "$(cd "$HOME/Work/acme/repo" && CLAUDE_CONFIG_DIR=/x PATH="$HOME/.local/bin:$T/fake:$PATH" zsh -fc "source '$ROOT/home/.config/zsh/functions.zsh'; claude")"
fi

echo "zsh orca() routes by folder"
if command -v zsh >/dev/null; then
  mkdir -p "$T/fo"; printf '#!/bin/sh\necho "profile:$*"\n' > "$T/fo/orca-profile"; printf '#!/bin/sh\necho "orca:$*"\n' > "$T/fo/orca"; chmod +x "$T/fo/"*
  o() { (cd "$1" && shift && unset ORCA_CLI_COMMAND && PATH="$T/fo:$PATH" zsh -fc "source '$ROOT/home/.config/zsh/functions.zsh'; orca $*"); }
  check "company folder -> company instance"  "profile:acme open --new-window x" "$(o "$HOME/Work/acme/repo" open --new-window x)"
  check "company folder, no args -> launch"   "profile:acme" "$(o "$HOME/Work/acme/repo")"
  check "elsewhere -> plain orca (personal)"  "orca:status" "$(o "$HOME/Personal/repo" status)"
  check "elsewhere, no args -> personal app"  "profile:personal" "$(o "$HOME/Personal/repo")"
  check "inside an Orca terminal -> Orca decides" "orca:status" "$(cd "$HOME/Work/acme/repo" && ORCA_CLI_COMMAND=/x PATH="$T/fo:$PATH" zsh -fc "source '$ROOT/home/.config/zsh/functions.zsh'; orca status")"
fi

echo "re-onboard is idempotent"
ONBOARD_TOKEN=tok-123 "$C" onboard acme --yes --dir "$HOME/Work/acme" --email me@acme.com --claude gateway --gateway-url https://gw.acme.io --no-settings </dev/null 2>/dev/null
check "re-onboard keeps token once"  "tok-123" "$(jq -r .env.ANTHROPIC_AUTH_TOKEN "$HOME/.claude-acme/settings.json")"
check "single includeIf"     1 "$(git config --global --get-regexp '^includeif\.' | wc -l | tr -d ' ')"
check "single registry row"  1 "$(wc -l < "$XDG_CONFIG_HOME/dotfiles/companies.tsv" | tr -d ' ')"
check "single bwx rule"      1 "$(wc -l < "$XDG_CONFIG_HOME/bwx/profiles.conf" | tr -d ' ')"

echo "second company reusing existing profile"
"$C" onboard oldco --yes --dir "$HOME/Work/oldco" --claude existing:default --no-bitwarden --no-orca --no-settings </dev/null 2>/dev/null
check "existing profile shim" "$HOME/.claude|" "$(PATH="$T/fake:$PATH" "$HOME/.local/bin/claude-oldco")"
check "orca oldco -> ~/.claude"  "$HOME/.claude" "$("$ROOT/bin/orca-profile" claude-dir oldco)"

echo "offboard"
"$C" offboard acme </dev/null >/dev/null 2>&1; check "refuses without tty/--yes" 1 "$?"
"$C" offboard acme --yes </dev/null 2>/dev/null
check "git identity gone"      "me@personal.dev" "$(git -C "$HOME/Work/acme/repo" config user.email)"
check "claude profile gone"    "no" "$([ -d "$HOME/.claude-acme" ] && echo yes || echo no)"
check "shim gone"              "no" "$([ -e "$HOME/.local/bin/claude-acme" ] && echo yes || echo no)"
check "orca profile gone"      "no" "$([ -d "$("$ROOT/bin/orca-profile" path acme)" ] && echo yes || echo no)"
check "personal shim kept"     "yes" "$([ -x "$HOME/.local/bin/claude-personal" ] && echo yes)"
check "bwx rule gone"          "" "$(cat "$XDG_CONFIG_HOME/bwx/profiles.conf")"
check "code kept by default"   "yes" "$([ -d "$HOME/Work/acme/repo" ] && echo yes)"
check "other company kept"     "oldco" "$(cut -f1 "$XDG_CONFIG_HOME/dotfiles/companies.tsv")"
"$C" offboard oldco --yes </dev/null 2>/dev/null
check "default ~/.claude never deleted" "yes" "$([ -d "$HOME/.claude" ] && echo yes)"
"$C" onboard 'Bad Name' --yes </dev/null >/dev/null 2>&1; check "rejects bad name" 1 "$?"

echo; echo "passed: $pass  failed: $fail"; [ "$fail" -eq 0 ]
