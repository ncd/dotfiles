#!/usr/bin/env bash
# Tests for `dotfiles onboard/offboard` (bin/dotfiles-company). Run: bash tests/company.test.sh
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export HOME="$T/home" XDG_CONFIG_HOME="$T/home/.config" GIT_CONFIG_GLOBAL="$T/home/.gitconfig" DOTFILES="$ROOT"
unset CLAUDE_CONFIG_DIR ANTHROPIC_BASE_URL ANTHROPIC_AUTH_TOKEN ANTHROPIC_API_KEY
mkdir -p "$HOME/.local/bin" "$HOME/.claude"; git config --global user.name "Me Personal"; git config --global user.email me@personal.dev
C="$ROOT/bin/dotfiles-company"; pass=0; fail=0
check() { if [ "$2" = "$3" ]; then pass=$((pass+1)); printf '  ✓ %s\n' "$1"
  else fail=$((fail+1)); printf '  ✗ %s\n    expected: %q\n    actual:   %q\n' "$1" "$2" "$3"; fi; }
ln -s "$ROOT/claude/bin/claude-profile" "$HOME/.local/bin/claude-profile"

# fake VS Code CLI: logs calls, never touches a real VS Code
export CODE_USER_DIR="$T/codeuser" CODE_PROFILE_ASSUME_CLOSED=1 CODE_LOG="$T/code.log"
mkdir -p "$T/fakecode"; printf '#!/bin/sh\necho "$*" >> "$CODE_LOG"\n' > "$T/fakecode/code"; chmod +x "$T/fakecode/code"
export PATH="$T/fakecode:$PATH"
STORE="$CODE_USER_DIR/globalStorage/storage.json"; mkdir -p "$(dirname "$STORE")"
# folders opened before onboarding are associated with the Default profile
jq -n --arg a "file://$HOME/Work/acme/repo" --arg b "file://$HOME/Personal/repo" \
  '{profileAssociations: {workspaces: {($a): "__default__profile__", ($b): "__default__profile__"}}}' > "$STORE"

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

echo "VS Code profile"
nbase="$(sed -e 's/#.*//' -e 's/[[:space:]]*$//' "$ROOT/vscode/extensions.txt" | grep -vc '^$')"
check "profile registered"            "acme" "$(jq -r '.userDataProfiles[].name' "$STORE")"
check "shares settings with Default"  "true" "$(jq -r '.userDataProfiles[0].useDefaultFlags.settings' "$STORE")"
check "profile folder created"        "yes" "$([ -d "$CODE_USER_DIR/profiles/acme" ] && echo yes)"
check "base extensions into profile"  "$nbase" "$(grep -c -- '--profile acme --install-extension' "$CODE_LOG")"
check "old company folder -> acme"    "acme" "$(jq -r --arg k "file://$HOME/Work/acme/repo" '.profileAssociations.workspaces[$k]' "$STORE")"
check "personal folder untouched"     "__default__profile__" "$(jq -r --arg k "file://$HOME/Personal/repo" '.profileAssociations.workspaces[$k]' "$STORE")"
check "list shows profile"            "acme" "$(CODE_USER_DIR="$CODE_USER_DIR" "$ROOT/bin/code-profile" list | sed -n 2p | tr -d ' ')"

echo "shim runs claude with company profile"
mkdir -p "$T/fake"; printf '#!/bin/sh\necho "$CLAUDE_CONFIG_DIR|$ANTHROPIC_BASE_URL"\n' > "$T/fake/claude"; chmod +x "$T/fake/claude"
check "claude-acme env" "$HOME/.claude-acme|" "$(PATH="$T/fake:$PATH" "$HOME/.local/bin/claude-acme")"

echo "zsh claude() switches by folder"
if command -v zsh >/dev/null; then
  z() { (cd "$1" && PATH="$HOME/.local/bin:$T/fake:$PATH" zsh -fc "source '$ROOT/home/.config/zsh/functions.zsh'; claude"); }
  check "in company folder -> company"  "$HOME/.claude-acme|" "$(z "$HOME/Work/acme/repo")"
  check "outside -> personal (default = unset)" "|" "$(z "$HOME/Personal/repo")"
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

echo "zsh code() picks the profile by folder"
if command -v zsh >/dev/null; then
  mkdir -p "$T/fc"; printf '#!/bin/sh\necho "code:$*"\n' > "$T/fc/code"; chmod +x "$T/fc/code"
  vc() { (cd "$1" && shift && unset TERM_PROGRAM && PATH="$T/fc:$PATH" zsh -fc "source '$ROOT/home/.config/zsh/functions.zsh'; code $*"); }
  check "company folder -> profile"       "code:--profile acme ." "$(vc "$HOME/Work/acme/repo" .)"
  check "company root, no args -> profile" "code:--profile acme" "$(vc "$HOME/Work/acme")"
  check "elsewhere -> default"            "code:." "$(vc "$HOME/Personal/repo" .)"
  check "company path given from elsewhere" "code:--profile acme $HOME/Work/acme/repo" "$(vc "$HOME/Personal/repo" "$HOME/Work/acme/repo")"
  check "flags pass through"              "code:--list-extensions" "$(vc "$HOME/Work/acme/repo" --list-extensions)"
  check "inside VS Code terminal -> as is" "code:." "$(cd "$HOME/Work/acme/repo" && TERM_PROGRAM=vscode PATH="$T/fc:$PATH" zsh -fc "source '$ROOT/home/.config/zsh/functions.zsh'; code .")"
fi

echo "re-onboard is idempotent"
ONBOARD_TOKEN=tok-123 "$C" onboard acme --yes --dir "$HOME/Work/acme" --email me@acme.com --claude gateway --gateway-url https://gw.acme.io --no-settings </dev/null 2>/dev/null
check "re-onboard keeps token once"  "tok-123" "$(jq -r .env.ANTHROPIC_AUTH_TOKEN "$HOME/.claude-acme/settings.json")"
check "single includeIf"     1 "$(git config --global --get-regexp '^includeif\.' | wc -l | tr -d ' ')"
check "single registry row"  1 "$(wc -l < "$XDG_CONFIG_HOME/dotfiles/companies.tsv" | tr -d ' ')"
check "single bwx rule"      1 "$(wc -l < "$XDG_CONFIG_HOME/bwx/profiles.conf" | tr -d ' ')"
check "single VS Code profile" 1 "$(jq '.userDataProfiles | length' "$STORE")"

echo "personal Orca gets its Claude dir when it isn't ~/.claude"
mkdir -p "$T/fopen"; printf '#!/bin/sh\necho "$*" >> "$T/open.log"\n' | sed "s|\$T|$T|" > "$T/fopen/open"; chmod +x "$T/fopen/open"
if [ "$(uname -s)" = Darwin ] && [ -d /Applications/Orca.app ]; then
  PATH="$T/fopen:$PATH" "$ROOT/bin/orca-profile" open personal 2>/dev/null
  check "personal = ~/.claude -> no env"  "-a /Applications/Orca.app" "$(tail -1 "$T/open.log")"
  echo "claude_profile=personal" > "$XDG_CONFIG_HOME/dotfiles/personal.conf"
  PATH="$T/fopen:$PATH" "$ROOT/bin/orca-profile" open personal 2>/dev/null
  check "personal = ~/.claude-personal -> env" "-a /Applications/Orca.app --env CLAUDE_CONFIG_DIR=$HOME/.claude-personal" "$(tail -1 "$T/open.log")"
  echo "claude_profile=default" > "$XDG_CONFIG_HOME/dotfiles/personal.conf"
fi

echo "second company reusing existing profile"
"$C" onboard oldco --yes --dir "$HOME/Work/oldco" --claude existing:default --no-bitwarden --no-orca --no-settings </dev/null 2>/dev/null
check "existing:default shim leaves dir unset" "|" "$(PATH="$T/fake:$PATH" "$HOME/.local/bin/claude-oldco")"
check "orca oldco -> ~/.claude"  "$HOME/.claude" "$("$ROOT/bin/orca-profile" claude-dir oldco)"
if [ "$(uname -s)" = Darwin ] && [ -d /Applications/Orca.app ]; then
  PATH="$T/fopen:$PATH" "$ROOT/bin/orca-profile" open oldco 2>/dev/null
  check "company on ~/.claude -> Orca without env" "-n -a /Applications/Orca.app --args --user-data-dir=$("$ROOT/bin/orca-profile" path oldco)" "$(tail -1 "$T/open.log")"
fi
"$C" onboard nocode --yes --dir "$HOME/Work/nocode" --claude none --no-bitwarden --no-orca --no-vscode </dev/null 2>/dev/null
mkdir -p "$HOME/Work/nocode/r"
if command -v zsh >/dev/null; then
  check "no VS Code profile -> plain code" "code:." "$(vc "$HOME/Work/nocode/r" .)"
fi

echo "offboard"
"$C" offboard acme </dev/null >/dev/null 2>&1; check "refuses without tty/--yes" 1 "$?"
"$C" offboard acme --yes </dev/null 2>/dev/null
check "git identity gone"      "me@personal.dev" "$(git -C "$HOME/Work/acme/repo" config user.email)"
check "claude profile gone"    "no" "$([ -d "$HOME/.claude-acme" ] && echo yes || echo no)"
check "shim gone"              "no" "$([ -e "$HOME/.local/bin/claude-acme" ] && echo yes || echo no)"
check "orca profile gone"      "no" "$([ -d "$("$ROOT/bin/orca-profile" path acme)" ] && echo yes || echo no)"
check "VS Code profile gone"   "" "$(jq -r '.userDataProfiles[]?.name | select(. == "acme")' "$STORE")"
check "VS Code associations gone" "0" "$(jq '[.profileAssociations.workspaces[] | select(. == "acme")] | length' "$STORE")"
check "VS Code profile folder gone" "no" "$([ -d "$CODE_USER_DIR/profiles/acme" ] && echo yes || echo no)"
check "personal shim kept"     "yes" "$([ -x "$HOME/.local/bin/claude-personal" ] && echo yes)"
check "bwx rule gone"          "" "$(cat "$XDG_CONFIG_HOME/bwx/profiles.conf")"
check "code kept by default"   "yes" "$([ -d "$HOME/Work/acme/repo" ] && echo yes)"
check "other company kept"     "oldco nocode" "$(cut -f1 "$XDG_CONFIG_HOME/dotfiles/companies.tsv" | xargs)"
"$C" offboard oldco --yes </dev/null 2>/dev/null
check "default ~/.claude never deleted" "yes" "$([ -d "$HOME/.claude" ] && echo yes)"
"$C" onboard 'Bad Name' --yes </dev/null >/dev/null 2>&1; check "rejects bad name" 1 "$?"

echo; echo "passed: $pass  failed: $fail"; [ "$fail" -eq 0 ]
