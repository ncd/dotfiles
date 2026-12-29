export LANG="${LANG:-en_US.UTF-8}"
# VS Code locally, vim over SSH or when `code` is missing.
if [[ -z $SSH_CONNECTION ]] && command -v code >/dev/null; then
  export EDITOR="code --wait"
else
  export EDITOR="vim"
fi
export VISUAL="$EDITOR"
export PAGER="less"
export LESS="-R -F -X"

# Homebrew (macOS arm/intel, Linuxbrew)
for _b in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
  [[ -x $_b ]] && { eval "$($_b shellenv)"; break; }
done
unset _b

typeset -U path PATH   # de-duplicate
path=("$HOME/.local/bin" "$HOME/bin" $path)
# Orca's own CLI (`orca open`, `orca status`…) — appended so it never shadows anything
for _o in /Applications/Orca.app/Contents/Resources/bin /opt/Orca/resources/bin; do
  [[ -d $_o ]] && path+=("$_o")
done; unset _o

# Browser logins (gh auth login, gcloud, aws sso…) open in the Chrome profile picked
# with `chrome-profile use …`; over SSH leave $BROWSER alone.
if [[ -z $BROWSER && -z $SSH_CONNECTION ]] && (( $+commands[chrome-profile] )); then
  export BROWSER=chrome-profile
fi

export FZF_DEFAULT_OPTS='--height 50% --layout=reverse --border'
# colors for starship / fzf / bat: `dotfiles theme`
_t=${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/theme/theme.zsh
[[ -r $_t ]] && source $_t; unset _t
if command -v fd >/dev/null; then
  export FZF_DEFAULT_COMMAND='fd --type f --hidden --follow --exclude .git'
  export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
  export FZF_ALT_C_COMMAND='fd --type d --hidden --follow --exclude .git'
fi
command -v bat >/dev/null && export MANPAGER="sh -c 'col -bx | bat -l man -p'"
