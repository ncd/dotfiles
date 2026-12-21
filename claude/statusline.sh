#!/usr/bin/env bash
# Claude Code status line: model · dir · git branch(+dirty) · context % · cost
# Receives session JSON on stdin. Requires jq.
input=$(cat)
command -v jq >/dev/null || { echo "install jq for statusline"; exit 0; }

j() { jq -r "$1 // empty" <<<"$input" 2>/dev/null; }
model=$(j '.model.display_name')
dir=$(j '.workspace.current_dir'); [ -z "$dir" ] && dir=$PWD
cost=$(j '.cost.total_cost_usd')
ctx=$(j '.context_window.used_percentage')
added=$(j '.cost.total_lines_added'); removed=$(j '.cost.total_lines_removed')

dim=$'\033[2m'; cyan=$'\033[36m'; green=$'\033[32m'; yellow=$'\033[33m'; red=$'\033[31m'; magenta=$'\033[35m'; reset=$'\033[0m'

out="${magenta}${model:-claude}${reset} ${dim}·${reset} ${cyan}${dir/#$HOME/~}${reset}"

if branch=$(git -C "$dir" symbolic-ref --short -q HEAD 2>/dev/null || git -C "$dir" rev-parse --short HEAD 2>/dev/null); then
  dirty=""
  [ -n "$(git -C "$dir" status --porcelain -uno 2>/dev/null | head -1)" ] && dirty="*"
  out+=" ${dim}·${reset} ${green} ${branch}${dirty}${reset}"
fi

if [ -n "$ctx" ]; then
  pct=${ctx%.*}; color=$green
  [ "$pct" -ge 50 ] 2>/dev/null && color=$yellow
  [ "$pct" -ge 80 ] 2>/dev/null && color=$red
  out+=" ${dim}·${reset} ${color}ctx ${pct}%${reset}"
fi
[ -n "$added$removed" ] && out+=" ${dim}·${reset} ${green}+${added:-0}${reset}/${red}-${removed:-0}${reset}"
[ -n "$cost" ] && out+=" ${dim}·${reset} ${dim}\$$(printf '%.2f' "$cost")${reset}"

printf '%s\n' "$out"
