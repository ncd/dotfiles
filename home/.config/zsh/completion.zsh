# compinit: full security check at most once a day, otherwise use cache.
autoload -Uz compinit
_zcomp="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompdump"
mkdir -p "${_zcomp:h}"
_zold=( $_zcomp(N.mh+24) )
if [[ ! -s $_zcomp || ${#_zold} -gt 0 ]]; then compinit -d "$_zcomp"; else compinit -C -d "$_zcomp"; fi
unset _zcomp _zold

zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'       # case-insensitive
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*:git-checkout:*' sort false
zstyle ':completion:*:descriptions' format '[%d]'
zstyle ':completion:*' menu no                               # fzf-tab takes over

# fzf keybindings (ctrl-r, ctrl-t, alt-c). fzf >= 0.48 supports `fzf --zsh`.
if command -v fzf >/dev/null; then
  if fzf --zsh >/dev/null 2>&1; then source <(fzf --zsh)
  else
    for _f in /usr/share/doc/fzf/examples/key-bindings.zsh /usr/share/fzf/key-bindings.zsh; do
      [[ -r $_f ]] && source $_f && break
    done; unset _f
  fi
fi

# fzf-tab must load after compinit and before autosuggestions/highlighting.
_zplug_load fzf-tab fzf-tab.plugin.zsh
zstyle ':fzf-tab:*' switch-group ',' '.'
if command -v eza >/dev/null; then
  zstyle ':fzf-tab:complete:cd:*' fzf-preview 'eza -1 --color=always --icons $realpath'
else
  zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls -1 $realpath'
fi

_zplug_load zsh-autosuggestions zsh-autosuggestions.zsh
_zplug_load fast-syntax-highlighting fast-syntax-highlighting.plugin.zsh
