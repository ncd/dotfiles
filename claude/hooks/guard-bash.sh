#!/usr/bin/env bash
# PreToolUse(Bash) guard: hard-block catastrophic commands, force a prompt for
# risky ones even in auto/bypass modes. Exit 2 = block (stderr goes to Claude).
input=$(cat)
command -v jq >/dev/null || exit 0
cmd=$(jq -r '.tool_input.command // empty' <<<"$input")
[ -z "$cmd" ] && exit 0

block() { echo "Blocked by dotfiles guard: $1" >&2; exit 2; }
ask() {
  jq -n --arg r "$1" '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"ask",permissionDecisionReason:$r}}'
  exit 0
}

# --- hard blocks ---
grep -Eq 'rm[[:space:]]+(-[a-zA-Z]*[rR][a-zA-Z]*f|-[a-zA-Z]*f[a-zA-Z]*[rR]|--recursive[[:space:]]+--force|--force[[:space:]]+--recursive)[a-zA-Z]*[[:space:]]+(/|~|\$HOME|/\*|~/\*)([[:space:]]|$)' <<<"$cmd" \
  && block "recursive delete of / or \$HOME"
grep -Eq 'git[[:space:]]+push.*(--force|-f)([[:space:]]|$).*(main|master)([[:space:]]|$)|git[[:space:]]+push.*[[:space:]]\+(main|master)' <<<"$cmd" \
  && block "force-push to main/master"
grep -Eq '(^|[;&|[:space:]])(mkfs(\.[a-z0-9]+)?|dd[[:space:]].*of=/dev/(sd|nvme|disk))' <<<"$cmd" \
  && block "disk formatting / raw disk write"
grep -Eq ':\(\)[[:space:]]*\{[[:space:]]*:\|:&[[:space:]]*\};:' <<<"$cmd" && block "fork bomb"
grep -Eq 'chmod[[:space:]]+-R[[:space:]]+777[[:space:]]+(/|~)' <<<"$cmd" && block "chmod -R 777 on / or ~"

# --- always confirm ---
grep -Eq '(curl|wget)[^|]*\|[[:space:]]*(sudo[[:space:]]+)?(ba|z)?sh' <<<"$cmd" && ask "pipes a remote script into a shell"
grep -Eq 'git[[:space:]]+push.*(--force|-f)([[:space:]]|$)' <<<"$cmd" && ask "force push"
grep -Eq '(DROP|TRUNCATE)[[:space:]]+(TABLE|DATABASE|SCHEMA)' <<<"$cmd" && ask "destructive SQL"
exit 0
