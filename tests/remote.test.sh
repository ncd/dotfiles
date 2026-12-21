#!/usr/bin/env bash
# Tests for bin/remote ssh-config handling. Run: bash tests/remote.test.sh
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export HOME="$T/home"; mkdir -p "$HOME/.ssh"
R="$ROOT/bin/remote"; pass=0; fail=0
check() { if [ "$2" = "$3" ]; then pass=$((pass+1)); printf '  ✓ %s\n' "$1"
  else fail=$((fail+1)); printf '  ✗ %s\n    expected: %q\n    actual:   %q\n' "$1" "$2" "$3"; fi; }
touch "$HOME/.ssh/id_ed25519"   # pretend a key exists (skip ssh-keygen)
printf 'Host old\n  HostName 1.2.3.4\n' > "$HOME/.ssh/config"

"$R" add home home-pc.tail1234.ts.net dinh 2>/dev/null
check "Include prepended once"   "Include config.d/*" "$(head -1 "$HOME/.ssh/config")"
check "existing config kept"     1 "$(grep -c '^Host old' "$HOME/.ssh/config")"
check "alias resolves (ssh -G)"  "home-pc.tail1234.ts.net" "$(ssh -F "$HOME/.ssh/config.d/dotfiles-remote" -G home 2>/dev/null | awk '$1=="hostname"{print $2}')"
check "user set"                 "dinh" "$(ssh -F "$HOME/.ssh/config.d/dotfiles-remote" -G home 2>/dev/null | awk '$1=="user"{print $2}')"
"$R" add work-box 100.64.0.9 2>/dev/null
"$R" add home new-name.ts.net dinh 2>/dev/null
check "Include not duplicated"   1 "$(grep -c 'Include config.d' "$HOME/.ssh/config")"
check "re-add replaces block"    1 "$(grep -c '^Host home$' "$HOME/.ssh/config.d/dotfiles-remote")"
check "re-add updates hostname"  "new-name.ts.net" "$(ssh -F "$HOME/.ssh/config.d/dotfiles-remote" -G home 2>/dev/null | awk '$1=="hostname"{print $2}')"
check "other host untouched"     "100.64.0.9" "$(ssh -F "$HOME/.ssh/config.d/dotfiles-remote" -G work-box 2>/dev/null | awk '$1=="hostname"{print $2}')"
check "config is private"        "600" "$(stat -c %a "$HOME/.ssh/config.d/dotfiles-remote" 2>/dev/null || stat -f %Lp "$HOME/.ssh/config.d/dotfiles-remote")"
"$R" rm work-box 2>/dev/null
check "rm removes alias"         "home" "$(awk '/^Host /{print $2}' "$HOME/.ssh/config.d/dotfiles-remote" | tr '\n' ' ' | sed 's/ $//')"
"$R" nosuchthing </dev/null >/dev/null 2>&1; check "unknown host/cmd fails" 1 "$?"
check "help works" 1 "$("$R" help | grep -c '^remote —')"
echo; echo "passed: $pass  failed: $fail"; [ "$fail" -eq 0 ]
