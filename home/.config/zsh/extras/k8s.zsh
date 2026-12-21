# Kubernetes helpers. Enable in ~/.zshrc.local:
#   source "$ZCONF/extras/k8s.zsh"

alias k="kubectl"
alias kctx="kubectx"
alias kns="kubens"
command -v kubectl >/dev/null && source <(kubectl completion zsh)

_PF_CONTROL="${XDG_STATE_HOME:-$HOME/.local/state}/k8s-port-forward"

# Keep a port-forward alive in the background until stop_port_forward is called.
#   start_port_forward <service> <remote-port> <local-port> [namespace]
start_port_forward() {
  local service=$1 port=$2 local_port=$3 namespace=${4:-default}
  [[ -z $service || -z $port || -z $local_port ]] && {
    echo "usage: start_port_forward <service> <port> <local-port> [namespace]"; return 1; }
  mkdir -p "${_PF_CONTROL:h}"
  echo running > "$_PF_CONTROL"
  local pattern="kubectl port-forward services/$service $local_port:$port -n $namespace"
  echo "port-forward $service ($namespace) localhost:$local_port -> $port"
  {
    while [[ $(<"$_PF_CONTROL") == running ]]; do
      pgrep -f "$pattern" >/dev/null || kubectl port-forward "services/$service" "$local_port:$port" -n "$namespace" &
      sleep 2
    done
    pkill -f "$pattern"
  } >/dev/null 2>&1 &!
}

stop_port_forward() {
  echo stopped > "$_PF_CONTROL"
  echo "stopping all port-forwards started by start_port_forward..."
}
