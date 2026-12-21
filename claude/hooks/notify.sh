#!/usr/bin/env bash
# Desktop notification when Claude needs input (Notification) or finishes (Stop).
# Set CLAUDE_NOTIFY=0 to silence, CLAUDE_NOTIFY_ON_STOP=0 to only notify on prompts.
[ "${CLAUDE_NOTIFY:-1}" = 0 ] && exit 0
event="${1:-notification}"
input=$(cat)
[ "$event" = stop ] && [ "${CLAUDE_NOTIFY_ON_STOP:-1}" = 0 ] && exit 0

msg=""
command -v jq >/dev/null && msg=$(jq -r '.message // empty' <<<"$input" 2>/dev/null)
project=$(basename "${CLAUDE_PROJECT_DIR:-$PWD}")
[ -z "$msg" ] && { [ "$event" = stop ] && msg="Finished" || msg="Needs your attention"; }
title="Claude Code · $project"

case "$(uname -s)" in
  Darwin)
    if command -v terminal-notifier >/dev/null; then
      terminal-notifier -title "$title" -message "$msg" -sound default -group "claude-$project" >/dev/null 2>&1
    else
      osascript -e "display notification \"${msg//\"/\\\"}\" with title \"${title//\"/\\\"}\" sound name \"Glass\"" >/dev/null 2>&1
    fi ;;
  Linux)
    if grep -qi microsoft /proc/version 2>/dev/null; then
      powershell.exe -NoProfile -Command "[Console]::Beep(880,200)" >/dev/null 2>&1 &
    elif command -v notify-send >/dev/null; then
      notify-send "$title" "$msg" >/dev/null 2>&1
    fi ;;
  MINGW*|MSYS*|CYGWIN*)
    powershell.exe -NoProfile -WindowStyle Hidden -Command "
      Add-Type -AssemblyName System.Windows.Forms;
      \$n = New-Object System.Windows.Forms.NotifyIcon;
      \$n.Icon = [System.Drawing.SystemIcons]::Information; \$n.Visible = \$true;
      \$n.ShowBalloonTip(5000, '$title', '${msg//\'/}', 'Info'); Start-Sleep 6; \$n.Dispose()" >/dev/null 2>&1 & ;;
esac
exit 0
