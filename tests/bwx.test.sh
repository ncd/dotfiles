#!/usr/bin/env bash
# Tests for bin/bwx against tests/fake/bw. Run: bash tests/bwx.test.sh
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export HOME="$T/home" XDG_RUNTIME_DIR="$T/run" FAKE_BW_DIR="$T/bw" PATH="$ROOT/tests/fake:$PATH"
# CI runners set XDG_* to the real home: pin them inside the sandbox
export XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$HOME/.local/share" XDG_CACHE_HOME="$HOME/.cache" XDG_STATE_HOME="$HOME/.local/state"
unset BW_SESSION TMPDIR
mkdir -p "$HOME" "$XDG_RUNTIME_DIR/bwx" "$FAKE_BW_DIR"
BWX="$ROOT/bin/bwx"
pass=0; fail=0
check() { # check <name> <expected> <actual>
  if [ "$2" = "$3" ]; then pass=$((pass+1)); printf '  ✓ %s\n' "$1"
  else fail=$((fail+1)); printf '  ✗ %s\n    expected: %q\n    actual:   %q\n' "$1" "$2" "$3"; fi
}
unlock() { echo "$(( $(date +%s) + 600 )) SESSION123" > "$XDG_RUNTIME_DIR/bwx/session-personal"; }

cat > "$FAKE_BW_DIR/items.json" <<'JSON'
[
 {"id":"a1","name":"GitHub","login":{"username":"me","password":"gh-pass","uris":[{"uri":"https://github.com"}],"totp":"x"},"fields":[{"name":"token","value":"ghp_1","type":1}],"notes":null},
 {"id":"a2","name":"GitHub Work","login":{"username":"work","password":"work-pass","uris":[]},"fields":[],"notes":null},
 {"id":"a3","name":"AWS prod","login":{"username":"ops","password":"aws1","uris":[]},"fields":[],"notes":null},
 {"id":"a4","name":"AWS dev","login":{"username":"dev","password":"aws2","uris":[]},"fields":[],"notes":null},
 {"id":"a5","name":"env/demo","type":2,"login":null,"notes":"export FROM_NOTE=\"n o t e\"\nPLAIN=1\n# comment","fields":[{"name":"API_KEY","value":"it's secret","type":1},{"name":"bad name","value":"x","type":0}]}
]
JSON

echo "locked vault, no tty"
out="$("$BWX" get GitHub 2>&1 </dev/null)"; check "asks to unlock" 1 "$(grep -c 'unlock' <<<"$out")"

unlock
echo "read"
check "exact name beats partial match" "gh-pass" "$("$BWX" get GitHub </dev/null)"
check "username"                       "me"      "$("$BWX" get github user </dev/null)"
check "custom field"                   "ghp_1"   "$("$BWX" get GitHub token </dev/null)"
check "otp"                            "123456"  "$("$BWX" get GitHub otp </dev/null)"
check "single partial match"           "work-pass" "$("$BWX" get 'hub work' </dev/null)"
"$BWX" get AWS </dev/null >/dev/null 2>&1; check "ambiguous without tty fails" 1 "$?"
"$BWX" get nope </dev/null >/dev/null 2>&1; check "missing item fails" 1 "$?"
"$BWX" get 'GitHub Work' token </dev/null >/dev/null 2>&1; check "missing field fails" 1 "$?"

echo "env / run"
env_out="$("$BWX" env env/demo </dev/null)"
check "env skips invalid names" 3 "$(grep -c '^export' <<<"$env_out")"
check "env quoting roundtrip" "it's secret|n o t e|1" "$(eval "$env_out"; echo "$API_KEY|$FROM_NOTE|$PLAIN")"
check "pwsh format" "\$env:API_KEY='it''s secret'" "$("$BWX" env env/demo --pwsh </dev/null | head -1)"
check "run injects env" "it's secret" "$("$BWX" run env/demo -- sh -c 'printf %s "$API_KEY"' </dev/null)"

echo "write"
"$BWX" set env/new DB_URL=postgres://x A=1 </dev/null 2>/dev/null
check "set creates secure note" "postgres://x" "$("$BWX" get env/new DB_URL </dev/null)"
"$BWX" set env/new A=2 </dev/null 2>/dev/null
check "set updates field" "2" "$("$BWX" get env/new A </dev/null)"
check "set keeps other fields" "postgres://x" "$("$BWX" get env/new DB_URL </dev/null)"
printf 'export X_TOKEN="abc def"\n# c\nY=\x27q\x27\nbad line\n' > "$T/.env"
"$BWX" import-env env/new "$T/.env" </dev/null 2>/dev/null
check "import-env export+quotes" "abc def" "$("$BWX" get env/new X_TOKEN </dev/null)"
check "import-env single quotes" "q" "$("$BWX" get env/new Y </dev/null)"
"$BWX" add 'New Site' alice https://x.io </dev/null 2>/dev/null
check "add with generated password" "Gen3rated-Pass!" "$("$BWX" get 'New Site' </dev/null)"
check "add stores url" "https://x.io" "$("$BWX" get 'New Site' url </dev/null)"

echo "inject / dotenv"
mkdir -p "$T/proj" && cd "$T/proj" && git init -q . && printf '.env\n' > .gitignore
printf 'API={{bw:env/demo#API_KEY}}\nGH_USER={{ bw:GitHub#user }}\nPW={{bw:GitHub}}\nPW2={{bw:GitHub}}\nPLAIN=keep {{not:this}}\n' > .env.tpl
mkdir -p conf && printf 'db:\n  url: "{{bw:env/new#DB_URL}}"\n' > conf/app.tpl.yaml
"$BWX" inject </dev/null 2>"$T/inject.err"
check "inject .env.tpl -> .env" "API=it's secret|GH_USER=me|PW=gh-pass|PW2=gh-pass|PLAIN=keep {{not:this}}" "$(tr '\n' '|' < .env | sed 's/|$//')"
check "inject nested yaml" '  url: "postgres://x"' "$(sed -n 2p conf/app.yaml)"
check "inject output is private" "600" "$(stat -c %a .env 2>/dev/null || stat -f %Lp .env)"
check "warns when output not gitignored" 1 "$(grep -c 'conf/app.yaml KHÔNG' "$T/inject.err")"
check "inject -o - to stdout" 'url: "postgres://x"' "$("$BWX" inject conf/app.tpl.yaml -o - </dev/null 2>/dev/null | sed -n 2p | sed 's/^ *//')"
printf 'X={{bw:nope#A}}\n' > bad.tpl
"$BWX" inject bad.tpl </dev/null >/dev/null 2>&1; check "inject fails on missing item" 1 "$?"
check "no output written on failure" "no" "$([ -f bad ] && echo yes || echo no)"
check "dotenv format" 'API_KEY="it'"'"'s secret"' "$("$BWX" dotenv env/demo </dev/null | head -1)"
cd "$ROOT" || exit 1

echo "project item (env/<repo>)"
mkdir -p "$T/clones/my-app-copy/sub" "$T/plain/my-tool" "$T/nogit"
git -C "$T/clones/my-app-copy" init -q && git -C "$T/clones/my-app-copy" remote add origin git@github.com:me/my-app.git
git -C "$T/plain/my-tool" init -q
P="$T/clones/my-app-copy/sub"
check "name from origin remote, from a subfolder" "env/my-app" "$(cd "$P" && "$BWX" project </dev/null 2>/dev/null)"
check "name from folder without remote" "env/my-tool" "$(cd "$T/plain/my-tool" && "$BWX" project </dev/null 2>/dev/null)"
check "BWX_PROJECT overrides" "env/other" "$(cd "$P" && BWX_PROJECT=other "$BWX" project </dev/null 2>/dev/null)"
(cd "$T/nogit" && "$BWX" set A=1 </dev/null >/dev/null 2>&1); check "outside git: set without item fails" 1 "$?"
(cd "$P" && "$BWX" env </dev/null >/dev/null 2>&1); check "missing project item fails clearly" 1 "$?"
check "missing project item hint" 1 "$(cd "$P" && "$BWX" env </dev/null 2>&1 | grep -c 'bwx set KEY=VALUE')"
(cd "$P" && "$BWX" set DB_URL=postgres://app 'API_KEY=sk-1=2' </dev/null 2>/dev/null)
check "set without item -> env/my-app" "postgres://app" "$("$BWX" get env/my-app DB_URL </dev/null)"
check "value may contain =" "sk-1=2" "$("$BWX" get env/my-app API_KEY </dev/null)"
check "explicit item still works" "postgres://x" "$(cd "$P" && "$BWX" set env/new B=1 </dev/null 2>/dev/null; "$BWX" get env/new DB_URL </dev/null)"
check "env without item" "export DB_URL='postgres://app'" "$(cd "$P" && "$BWX" env </dev/null | grep DB_URL)"
check "run -- without item" "sk-1=2" "$(cd "$P" && "$BWX" run -- sh -c 'printf %s "$API_KEY"' </dev/null)"
check "dotenv without item" 'DB_URL="postgres://app"' "$(cd "$P" && "$BWX" dotenv </dev/null | grep DB_URL)"
printf 'X=1\nexport Y="two"\n' > "$T/p.env"
(cd "$P" && "$BWX" import-env "$T/p.env" </dev/null 2>/dev/null)
check "import-env <file> -> project item" "two" "$("$BWX" get env/my-app Y </dev/null)"
printf 'LAST_LINE=no-newline' > "$T/one.env"     # single line, no trailing newline
(cd "$P" && "$BWX" import-env "$T/one.env" </dev/null 2>/dev/null)
check "import-env reads last line without newline" "no-newline" "$("$BWX" get env/my-app LAST_LINE </dev/null)"
printf 'A=1\r\nB=two\r\n' > "$T/crlf.env"
(cd "$P" && "$BWX" import-env "$T/crlf.env" </dev/null 2>/dev/null)
check "import-env handles CRLF" "two" "$("$BWX" get env/my-app B </dev/null)"
printf '# only a comment\n\n' > "$T/empty.env"
(cd "$T/plain/my-tool" && "$BWX" import-env "$T/empty.env" </dev/null >/dev/null 2>&1); check "0 variables -> error" 1 "$?"
check "0 variables -> nothing created" 0 "$("$BWX" find env/my-tool </dev/null 2>/dev/null | grep -c 'env/my-tool')"
printf 'DB={{bw:#DB_URL}}\nK={{ bw:#API_KEY }}\nGH={{bw:GitHub#user}}\n' > "$P/.env.tpl"
check "template {{bw:#KEY}} = project item" "DB=postgres://app|K=sk-1=2|GH=me" "$(cd "$P" && "$BWX" inject .env.tpl -o - </dev/null 2>/dev/null | tr '\n' '|' | sed 's/|$//')"
check "no fuzzy fallback to similar item" 1 "$(cd "$P" && BWX_PROJECT=my "$BWX" env </dev/null 2>&1 | grep -c "chưa có item 'env/my'")"
if command -v zsh >/dev/null; then
  check "zsh: bwx load without item" "postgres://app" "$(cd "$P" && PATH="$ROOT/bin:$PATH" zsh -fc "source '$ROOT/home/.config/zsh/functions.zsh'; bwx load 2>/dev/null; print -r -- \$DB_URL" </dev/null)"
fi

echo "profiles"
echo "$(( $(date +%s) + 600 )) SESSION123" > "$XDG_RUNTIME_DIR/bwx/session-work"
mkdir -p "$HOME/.config/bwx/data/work"
echo '[{"id":"w1","name":"Jira","login":{"username":"corp","password":"corp-pass","uris":[]},"fields":[],"notes":null}]' > "$HOME/.config/bwx/data/work/items.json"
check "-p work reads work vault"      "corp-pass" "$("$BWX" -p work get Jira </dev/null)"
"$BWX" get Jira </dev/null >/dev/null 2>&1; check "personal vault can't see work items" 1 "$?"
"$BWX" --work get GitHub </dev/null >/dev/null 2>&1; check "work vault can't see personal items" 1 "$?"
mkdir -p "$T/company/repo" "$HOME/.config/bwx"; echo "work $T/company" > "$HOME/.config/bwx/profiles.conf"
check "dir rule on last line without newline" "corp-pass" "$(printf 'work %s' "$T/company" > "$HOME/.config/bwx/profiles.conf"; cd "$T/company/repo" && "$BWX" get Jira </dev/null)"
check "profile chosen by directory" "corp-pass" "$(cd "$T/company/repo" && "$BWX" get Jira </dev/null)"
check "BWX_PROFILE overrides dir rule" "gh-pass" "$(cd "$T/company/repo" && BWX_PROFILE=personal "$BWX" get GitHub </dev/null)"
check "exported BW_SESSION not reused across profiles" "corp-pass" "$(BW_SESSION=other BWX_SESSION_PROFILE=personal "$BWX" -p work get Jira </dev/null)"
"$BWX" -p 'x/../y' status </dev/null >/dev/null 2>&1; check "rejects bad profile name" 1 "$?"
"$BWX" -p work forget </dev/null >/dev/null 2>&1; check "forget refuses without tty" 1 "$?"
check "forget left data intact" "yes" "$([ -f "$HOME/.config/bwx/data/work/items.json" ] && echo yes || echo no)"

echo "session"
echo "1 SESSION123" > "$XDG_RUNTIME_DIR/bwx/session-personal"
"$BWX" get GitHub </dev/null >/dev/null 2>&1; check "expired session is rejected" 1 "$?"
check "expired session file removed" "no" "$([ -f "$XDG_RUNTIME_DIR/bwx/session-personal" ] && echo yes || echo no)"
nobw="$T/nobw"; mkdir -p "$nobw"; ln -s "$(command -v bash)" "$nobw/bash"
check "help works without bw" 1 "$(PATH="$nobw:/usr/bin:/bin" "$BWX" help | grep -c '^bwx')"

echo; echo "passed: $pass  failed: $fail"
[ "$fail" -eq 0 ]
