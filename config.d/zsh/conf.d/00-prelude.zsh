# Options, history and the helper that the other files use.

typeset -U path fpath

# Usage: _cached_eval <binary> <command...>
# Sources what the command prints, from a cache kept until the binary changes.
# The cache is named after the binary's resolved path, which holds the version
# of a mise tool, since mise keeps a release's mtime. A local build keeps its
# path when rebuilt, so the mtime counts too. Files are moved into place because
# several terminals can start at once.
_cached_eval() {
  local name=${1:t} bin=${commands[$1]:-$1} dir=~/.cache/zsh/init
  shift
  local cache=$dir/$name${${bin:A}//\//-}.zsh
  if [[ ! -s $cache || $bin -nt $cache ]]; then
    mkdir -p $dir
    "$@" >| $cache.$$ || { rm -f $cache.$$; return 1 }
    mv -f $cache.$$ $cache
    zcompile $cache.$$.zwc $cache && mv -f $cache.$$.zwc $cache.zwc
    rm -f $dir/$name-*.zsh(|.zwc)~$cache*(N)
  fi
  source $cache
}

setopt NO_BEEP
setopt AUTO_CD
setopt GLOB_COMPLETE
setopt ALWAYS_TO_END
setopt COMPLETE_IN_WORD
setopt CORRECT
setopt EXTENDED_GLOB
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_IGNORE_SPACE
setopt HIST_REDUCE_BLANKS
setopt HIST_SAVE_NO_DUPS
setopt HIST_VERIFY
setopt INTERACTIVE_COMMENTS
setopt SHARE_HISTORY

HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
