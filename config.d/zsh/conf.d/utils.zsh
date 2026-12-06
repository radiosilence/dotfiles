# Utility aliases and functions

whatport() { lsof -i :"$1"; }
alias listening='lsof -iTCP -sTCP:LISTEN -P -n'

if command -v fd >/dev/null; then
  recent() { fd --type f --changed-within "${1:-1h}" | head -20; }
fi

if command -v dust >/dev/null; then
  alias sizes='dust -d 2'
fi

if command -v procs >/dev/null; then
  psg() { procs --tree | grep -i "$1"; }
fi

if command -v glow >/dev/null && command -v fd >/dev/null && command -v fzf >/dev/null; then
  gzf() { glow "$(fd -e md | fzf --ansi --reverse --preview 'glow -s dark {}')"; }
fi
