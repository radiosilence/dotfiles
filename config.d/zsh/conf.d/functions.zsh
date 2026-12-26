# Functions that change the shell's directory, which a mise task cannot do.

take() {
  (( $# )) || { print -u2 'usage: take <dir>...'; return 1 }
  mkdir -p "$@" && cd "$@[-1]"
}

taketmp() {
  local dir
  dir=$(mktemp -d) || return
  print -r -- $dir
  cd $dir
}
