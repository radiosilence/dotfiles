command -v lsd >/dev/null || return

# Colours and icons are left on auto, so a pipe gets plain names.
alias lsd='lsd -A --hyperlink=auto'
alias l='lsd'
alias ls='lsd'
alias ll='lsd -l'
alias tree='lsd --tree'
