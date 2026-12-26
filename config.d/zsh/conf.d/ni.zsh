command -v ni >/dev/null || return

export NI_CONFIG_FILE=~/.config/ni/nirc # it otherwise reads ~/.nirc

# `na` runs the project's package manager, so it completes as that one, which ni
# names. aube's completer reads the line from BUFFER instead of words, and BUFFER
# is read-only in a completer unless a local hides it.
_na() {
  words[1]=${"$(ni --agent 2>/dev/null)"%%@*} # it can be yarn@berry or pnpm@6
  [[ $words[1] == (|unknown) ]] && words[1]=pnpm
  local -h BUFFER="$words[1,CURRENT-1] $PREFIX"
  local -h CURSOR=$#BUFFER
  _normal
}
compdef _na na
