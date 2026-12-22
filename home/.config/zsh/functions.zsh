# mkdir + cd
mkcd() { mkdir -p "$1" && cd "$1"; }

# fuzzy-open a file in $EDITOR
fo() {
  local file
  file=$(fzf --preview 'bat --color=always --style=numbers {} 2>/dev/null || cat {}') && ${=EDITOR:-vim} "$file"
}

# fuzzy git branch switch
fbr() {
  local b
  b=$(git branch --all --sort=-committerdate | grep -v HEAD | fzf --height 40% | sed 's/^[* ]*//; s#remotes/[^/]*/##') && git switch "$b"
}

# `dotfiles cd` must change this shell's directory; everything else -> bin/dotfiles
dotfiles() {
  if [[ $1 == cd ]]; then cd "$(command dotfiles path)"; else command dotfiles "$@"; fi
}

# ---- ports ----
# port 3000      -> who is listening on :3000
# killport 3000  -> kill it (asks first)
port() { lsof -nP -iTCP:"${1:?port}" -sTCP:LISTEN; }
killport() {
  local pids; pids=$(lsof -t -nP -iTCP:"${1:?port}" -sTCP:LISTEN) || { echo "nothing on :$1"; return 1; }
  lsof -nP -iTCP:"$1" -sTCP:LISTEN
  read -q "?kill these? [y/N] " && echo && kill ${=pids}
}

# ---- files ----
# extract <archive>: one command for every archive format
extract() {
  case "${1:?file}" in
    *.tar.gz|*.tgz)   tar xzf "$1" ;;
    *.tar.bz2|*.tbz2) tar xjf "$1" ;;
    *.tar.xz|*.txz)   tar xJf "$1" ;;
    *.tar.zst)        tar --zstd -xf "$1" ;;
    *.tar)            tar xf "$1" ;;
    *.zip|*.jar)      unzip -q "$1" ;;
    *.gz)             gunzip "$1" ;;
    *.bz2)            bunzip2 "$1" ;;
    *.7z)             7z x "$1" ;;
    *) echo "extract: unknown format: $1"; return 1 ;;
  esac
}
serve() { python3 -m http.server "${1:-8000}"; }   # static server for current dir

# ---- git ----
gundo()  { git reset --soft HEAD~1; }                        # undo last commit, keep changes
gclean() {                                                   # delete local branches merged into main
  local base; base=$(git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | sed 's#origin/##'); base=${base:-main}
  git fetch -p -q
  git branch --merged "$base" | grep -vE "^\*|^\s*($base|master|main|develop)$" | while read -r b; do git branch -d "$b"; done
}
gnew() { git switch -c "${1:?branch}" && git push -u origin "$1"; }   # new branch + publish

# Bitwarden: `bwx load <item>` must run in the current shell; everything else -> script
bwx() {
  if [[ $1 == load ]]; then
    shift
    local out; out="$(command bwx env "$@")" || return 1
    eval "$out" && print -u2 "✓ nạp $(grep -c '^export' <<<"$out") biến từ: ${*:-$(command bwx project 2>/dev/null)}"
  else
    command bwx "$@"
  fi
}

# Claude: inside a company folder (dotfiles onboard) `claude` uses that company's
# profile, everywhere else the personal profile. An explicit CLAUDE_CONFIG_DIR
# (e.g. set by a company Orca window) always wins.
claude() {
  local reg="${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/companies.tsv" n d p best= bl=0 here=${PWD:A}
  if [[ -z $CLAUDE_CONFIG_DIR && -r $reg ]]; then
    while IFS=$'\t' read -r n d p; do
      d=${d:A}
      [[ -n $p && ( $here == $d || $here == $d/* ) && ${#d} -gt $bl ]] && { best=$n; bl=${#d}; }
    done < $reg
  fi
  if [[ -n $CLAUDE_CONFIG_DIR ]]; then command claude "$@"
  elif [[ -n $best ]] && command -v "claude-$best" >/dev/null; then command "claude-$best" "$@"
  elif command -v claude-personal >/dev/null; then command claude-personal "$@"
  else command claude "$@"; fi
}

# Orca: `orca` alone opens the right app (company Orca inside a company folder,
# personal Orca elsewhere); `orca <cmd…>` runs Orca's CLI against that instance,
# starting it if needed. In an Orca terminal (ORCA_CLI_COMMAND set) Orca decides.
orca() {
  local reg="${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/companies.tsv" n d p best= bl=0 here=${PWD:A}
  if [[ -z $ORCA_CLI_COMMAND && -r $reg ]]; then
    while IFS=$'\t' read -r n d p; do
      d=${d:A}
      [[ ( $here == $d || $here == $d/* ) && ${#d} -gt $bl ]] && { best=$n; bl=${#d}; }
    done < $reg
  fi
  if [[ -n $best && $# -gt 0 ]]; then command orca-profile "$best" "$@"
  elif [[ -n $best ]]; then command orca-profile "$best"
  elif [[ $# -eq 0 && -z $ORCA_CLI_COMMAND ]]; then command orca-profile personal
  else command orca "$@"; fi
}

# VS Code: a folder inside a company dir opens with that company's profile (own
# extensions, shared settings — see code-profile). The target is the first existing
# path argument, else $PWD. Any flag (--profile, --list-extensions…) passes through.
code() {
  local reg="${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/companies.tsv" n d p best= bl=0 a target=$PWD
  local ud="${CODE_USER_DIR:-$HOME/Library/Application Support/Code/User}"
  [[ -n $CODE_USER_DIR || $OSTYPE == darwin* ]] || ud="${XDG_CONFIG_HOME:-$HOME/.config}/Code/User"
  if [[ $TERM_PROGRAM != vscode && -r $reg && -z ${(M)@:#-*} ]]; then
    for a in "$@"; do [[ -e $a ]] && { target=$a; break; }; done
    target=${target:A}
    while IFS=$'\t' read -r n d p; do
      d=${d:A}
      [[ ( $target == $d || $target == $d/* ) && ${#d} -gt $bl ]] && { best=$n; bl=${#d}; }
    done < $reg
  fi
  # only profiles created by code-profile (otherwise VS Code would make an empty one)
  if [[ -n $best && -d $ud/profiles/$best ]]; then command code --profile "$best" "$@"
  else command code "$@"; fi
}
