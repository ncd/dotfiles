# Tool integrations (each guarded so a missing tool never breaks the shell)
command -v zoxide >/dev/null && eval "$(zoxide init zsh)"   # z <dir>, zi (fzf picker)
command -v mise   >/dev/null && eval "$(mise activate zsh)" # node/python/java versions
