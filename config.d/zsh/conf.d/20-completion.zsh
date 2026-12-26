# The dump has a name of its own because ~/.zcompdump is anyone's: mise's hook
# runs a bare `compinit` in shells that lack one, such as those agents start, and
# that writes ~/.zcompdump from whatever fpath the shell has.
#
# -C trusts the dump instead of listing every directory in fpath, so the dump is
# removed here when fpath, or a directory in it, has changed. Compiled, it loads
# in a tenth of the time.
autoload -Uz compinit
() {
  local dump=~/.cache/zsh/zcompdump-$ZSH_VERSION dir
  [[ -r $dump.fpath && "$(<$dump.fpath)" == "$fpath" ]] || rm -f $dump(|.zwc)(N)
  for dir in $fpath; do
    [[ $dir -nt $dump ]] && { rm -f $dump(|.zwc)(N); break }
  done
  [[ -d ${dump:h} ]] || mkdir -p ${dump:h}
  compinit -C -d $dump
  [[ -f $dump.zwc ]] && return
  print -rn -- "$fpath" >| $dump.fpath
  zcompile $dump.$$.zwc $dump && mv -f $dump.$$.zwc $dump.zwc
}

# A command nothing completes yet asks mise for its tool's completion, on the
# first Tab in each shell, so none are generated, installed or out of date.
# Commands mise has to be told about are in config.d/mise/config.completions.toml.
_mise_tool() {
  local cmd=${words[1]:t} script
  local -a ask=(-E completions completion zsh)
  [[ $cmd == mise ]] || ask+=(--tool $cmd)
  # Asked from ~ too, because everything fails in a project mise does not trust
  if script=$(command mise $ask 2>/dev/null || command mise -C ~ $ask 2>/dev/null); then
    eval "$script"
    if (( $+_comps[$cmd] )); then
      _normal
    else
      # Written to be autoloaded: the script is the completer, and has just run
      functions[_$cmd]=$script
      compdef _$cmd $cmd
    fi
  else
    compdef _default $cmd
    _default
  fi
}
if (( $+commands[mise] )); then
  compdef _mise_tool -default-
  compdef -d delta cf # taken for SCCS's delta and Cloud Foundry's cf
fi

zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|=*' 'l:|=* r:|=*'
zstyle ':completion:*' special-dirs true
zstyle ':completion:*' squeeze-slashes true
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path ~/.cache/zsh/completions
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}

# Group completions by category with descriptions
zstyle ':completion:*' group-name ''
zstyle ':completion:*:descriptions' format $'\e[33m── %d ──\e[0m'
zstyle ':completion:*:messages'     format $'\e[35m── %d ──\e[0m'
zstyle ':completion:*:warnings'     format $'\e[31m── no matches ──\e[0m'

zstyle ':completion:*:*:kill:*:processes' list-colors '=(#b) #([0-9]#)*=0=01;31'
zstyle ':completion:*:*:kill:*' menu yes select
zstyle ':completion:*:kill:*' force-list always

zstyle ':completion:*:(ssh|scp|rsync):*' tag-order 'hosts:-host:host hosts:-domain:domain hosts:-ipaddr:ip\ address *'
zstyle ':completion:*:(ssh|scp|rsync):*:hosts-host' ignored-patterns '*(.|:)*' loopback ip6-loopback localhost ip6-localhost broadcasthost
zstyle ':completion:*:(ssh|scp|rsync):*:hosts-domain' ignored-patterns '<->.<->.<->.<->' '^[-[:alnum:]]##(.[-[:alnum:]]##)##' '*@*'
zstyle ':completion:*:(ssh|scp|rsync):*:hosts-ipaddr' ignored-patterns '^(<->.<->.<->.<->)'

zstyle ':completion:*:manuals' separate-sections true
zstyle ':completion:*:manuals.(^1*)' insert-sections true
zstyle ':completion:*:*:*:users' ignored-patterns '_*'
zstyle ':completion:*:git-checkout:*' sort false
