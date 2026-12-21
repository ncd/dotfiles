alias vi="vim"
alias c="code ."
alias src="exec zsh"
alias ..="cd .."
alias ...="cd ../.."
alias rmcdir='cd ..; rmdir $OLDPWD || cd $OLDPWD'   # remove current empty dir

if command -v eza >/dev/null; then
  alias ls="eza --group-directories-first"
  alias l="eza -l --git --group-directories-first"
  alias ll="eza -l --git --group-directories-first"
  alias la="eza -la --git --group-directories-first"
  alias lt="eza --tree --level=2"
else
  [[ $OSTYPE == darwin* ]] && alias ls="ls -G" || alias ls="ls --color=auto"
  alias l="ls -l"; alias ll="ls -l"; alias la="ls -la"
fi
command -v bat >/dev/null && alias cat="bat --paging=never --style=plain"
alias grep="grep --color=auto"

# git
alias g="git"
alias gs="git status -sb"
alias ga="git add"
alias gc="git commit"
alias gco="git checkout"
alias gsw="git switch"
alias gd="git diff"
alias gl="git log --oneline --graph --decorate -20"
alias gp="git push"
alias gpl="git pull --rebase"

# claude code
alias cc="claude"
alias ccc="claude --continue"
alias ccr="claude --resume"
