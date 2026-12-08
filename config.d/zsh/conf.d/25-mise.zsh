# Mise (runtime version manager)
# Every PATH edit must sort before this file. mise treats a PATH changed since
# its last hook-env as dirty, so a later edit makes the first prompt redo the
# full environment evaluation (hundreds of ms) instead of taking the fast path.
command -v mise >/dev/null || return

# Not _cached_eval: activate's output starts with a literal snapshot of PATH, so a
# cached copy resets PATH to whatever it was when the cache was written.
eval "$(mise activate zsh)"

alias m='mise'
alias mi='mise i'
alias mr='mise run '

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
