command -v git >/dev/null || return

alias g='git'

# Add, commit
alias gaa='git add --all'
alias gap='git add --patch'
alias gc='git commit -v'
alias gc!='git commit -v --amend'
alias gcn!='git commit -v --amend --no-edit'
alias gcmm='git commit -m'

# Branch
alias gb='git branch'
alias gbD='git branch -D'
alias gco='git checkout'
alias gcb='git checkout -b'
alias grt='cd "$(git rev-parse --show-toplevel || echo .)"'

# Look
alias gs='git status -sb'
alias gst='git status'
alias gd='git diff'
alias gds='git diff --staged'
alias gsh='git show'
alias glg='git log --stat'
alias glog='git log --oneline --decorate --graph'

# Pull, push. The gg* forms name the branch, for one with no upstream yet.
alias gf='git fetch'
alias gfa='git fetch --all --prune'
alias gl='git pull'
alias gp='git push'
alias gpf='git push --force-with-lease'
ggl()   { git pull origin "${@:-$(git branch --show-current)}" }
ggp()   { git push origin "${@:-$(git branch --show-current)}" }
ggpnv() { git push --no-verify origin "${@:-$(git branch --show-current)}" }

# Merge, rebase, reset, stash
alias gm='git merge'
alias gma='git merge --abort'
alias grbi='git rebase -i'
alias grba='git rebase --abort'
alias grbc='git rebase --continue'
alias grhh='git reset --hard'
alias groh='git reset --hard "origin/$(git branch --show-current)"'
alias gstl='git stash list'
alias gstp='git stash pop'
