# Every PATH edit comes before this file; 10-path.zsh says why.
command -v mise >/dev/null || return

# Not _cached_eval: activate's output starts with a literal snapshot of PATH, so a
# cached copy resets PATH to whatever it was when the cache was written.
eval "$(mise activate zsh)"

alias m='mise'
alias mi='mise i'
alias mr='mise run '

# The global tasks worth a name of their own; `mise tasks --global` lists the
# rest. Without --global, a project's own task of the same name would run instead,
# and without --skip-tools, mise first installs whatever the project is missing.
alias clean-dls='mise run --global --skip-tools clean-dls'
alias kill-port='mise run --global --skip-tools kill-port'
alias prune='mise run --global --skip-tools prune'

# Tasks a project includes from git (radiosilence's repositories take
# repo-tools' tasks/ from main) are fetched once and kept until the cache is
# cleared; mise never refreshes them itself. Clearing it once a day picks up
# shared tasks added or fixed since. CI starts with an empty cache.
() {
  local cache=${MISE_CACHE_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/mise}
  [[ $OSTYPE == darwin* && -z $MISE_CACHE_DIR ]] && cache=$HOME/Library/Caches/mise
  local stale=($cache/remote-git-tasks-cache(N/mh+23))
  (( $#stale )) && rm -rf $stale
}
