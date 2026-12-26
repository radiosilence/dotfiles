command -v kubecolor >/dev/null && command -v kubectl >/dev/null || return

alias kubectl='kubecolor'
_kubecolor() { words[1]=kubectl; _normal }
compdef _kubecolor kubecolor
alias kubectx='kubectl config use-context '
alias kubens='kubectl config set-context --current --namespace '
