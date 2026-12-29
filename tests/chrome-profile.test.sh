#!/usr/bin/env bash
# Tests for bin/chrome-profile: profile lookup, switching, opening URLs (Chrome is faked).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export HOME="$T/home" XDG_CONFIG_HOME="$T/home/.config"
export CHROME_PROFILE_DATA_DIR="$T/chrome" CHROME_BIN="$T/fake-chrome" LOG="$T/chrome.log"
unset CHROME_PROFILE_STATE
mkdir -p "$HOME" "$CHROME_PROFILE_DATA_DIR"
CP="$ROOT/bin/chrome-profile"
pass=0 fail=0
check() { if [ "$2" = "$3" ]; then pass=$((pass + 1)); else fail=$((fail + 1)); printf '  ✗ %s\n    expected: %q\n    actual:   %q\n' "$1" "$2" "$3"; fi; }

cat > "$CHROME_BIN" <<'SH'
#!/usr/bin/env bash
printf '%s|' "$@" >> "$LOG"; echo >> "$LOG"
SH
chmod +x "$CHROME_BIN"
cat > "$CHROME_PROFILE_DATA_DIR/Local State" <<'JSON'
{"profile":{"info_cache":{
  "Default":   {"name":"Personal", "user_name":"me@example.com"},
  "Profile 2": {"name":"Acc Two",  "user_name":"acc2@example.com"},
  "Profile 3": {"name":"Acc Three","user_name":"acc3@example.org"},
  "Profile 4": {"name":"Guest-ish","user_name":""}
}}}
JSON
last() { tail -n1 "$LOG" 2>/dev/null; }

echo "list / current"
check "4 profiles listed" 4 "$("$CP" list | wc -l | tr -d ' ')"
check "no current marker" 0 "$("$CP" list | grep -c '^●')"
check "current unset" "" "$("$CP" current 2>/dev/null)"

echo "use"
"$CP" use acc2@example.com 2>/dev/null; check "by email" "Profile 2" "$(cat "$XDG_CONFIG_HOME/chrome-profile/current")"
check "current label" "Acc Two <acc2@example.com> (Profile 2)" "$("$CP" current)"
check "list marks current" 1 "$("$CP" list | grep -c '^● Profile 2 ')"
"$CP" use "acc three" 2>/dev/null; check "by name, any case" "Profile 3" "$(cat "$XDG_CONFIG_HOME/chrome-profile/current")"
"$CP" use "Profile 4" 2>/dev/null; check "by dir with space" "Profile 4" "$(cat "$XDG_CONFIG_HOME/chrome-profile/current")"
"$CP" use default 2>/dev/null; check "by dir, any case" "Default" "$(cat "$XDG_CONFIG_HOME/chrome-profile/current")"
"$CP" use .org 2>/dev/null; check "unique substring" "Profile 3" "$(cat "$XDG_CONFIG_HOME/chrome-profile/current")"
"$CP" use acc >/dev/null 2>&1; check "ambiguous fails" 1 "$?"
check "ambiguous keeps current" "Profile 3" "$(cat "$XDG_CONFIG_HOME/chrome-profile/current")"
"$CP" use nobody >/dev/null 2>&1; check "no match fails" 1 "$?"

echo "open"
"$CP" open https://example.com/a 2>/dev/null; check "open uses current" "--profile-directory=Profile 3|https://example.com/a|" "$(last)"
"$CP" https://example.com/b 2>/dev/null; check "bare url (\$BROWSER)" "--profile-directory=Profile 3|https://example.com/b|" "$(last)"
"$CP" use acc2 2>/dev/null
"$CP" https://example.com/c 2>/dev/null; check "switch then open" "--profile-directory=Profile 2|https://example.com/c|" "$(last)"
n="$(wc -l < "$LOG")"
"$CP" open "--evil" >/dev/null 2>&1; check "non-url rejected" 1 "$?"
"$CP" open "file:///etc/passwd" >/dev/null 2>&1; check "file url rejected" 1 "$?"
check "nothing launched for bad urls" "$n" "$(wc -l < "$LOG")"

echo "clipboard"
mkdir -p "$T/bin"
printf '#!/bin/sh\nprintf "  https://example.com/clip  \\n"\n' > "$T/bin/pbpaste"; chmod +x "$T/bin/pbpaste"
PATH="$T/bin:$PATH" "$CP" open 2>/dev/null; check "open without url reads clipboard" "--profile-directory=Profile 2|https://example.com/clip|" "$(last)"

echo "stale / clear"
echo "Profile 9" > "$XDG_CONFIG_HOME/chrome-profile/current"
"$CP" https://example.com/d 2>/dev/null; check "missing profile -> Chrome default" "https://example.com/d|" "$(last)"
"$CP" use acc2 2>/dev/null; "$CP" clear 2>/dev/null
"$CP" https://example.com/e 2>/dev/null; check "clear -> Chrome default" "https://example.com/e|" "$(last)"

echo "misc"
check "help prints usage" 1 "$("$CP" help | grep -c '^  chrome-profile use <query>')"
"$CP" bogus >/dev/null 2>&1; check "unknown command fails" 1 "$?"
CHROME_PROFILE_DATA_DIR="$T/none" "$CP" use x >/dev/null 2>&1; check "no Chrome data fails" 1 "$?"
check "no Chrome data: empty list" "" "$(CHROME_PROFILE_DATA_DIR="$T/none" "$CP" list 2>/dev/null)"

echo
echo "passed: $pass  failed: $fail"
[ "$fail" -eq 0 ]
