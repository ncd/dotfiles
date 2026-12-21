# Minimal plugin loader: plugins are cloned by scripts/shell.sh into $ZPLUGINS.
# Update them with:  dotfiles update
_zplug_load() {
  local name=$1 file=$2
  [[ -r "$ZPLUGINS/$name/$file" ]] && source "$ZPLUGINS/$name/$file"
}

# zsh-completions only extends fpath; must happen before compinit.
[[ -d "$ZPLUGINS/zsh-completions/src" ]] && fpath=("$ZPLUGINS/zsh-completions/src" $fpath)

ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=#949494"
ZSH_AUTOSUGGEST_STRATEGY=(history completion)
