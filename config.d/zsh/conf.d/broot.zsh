command -v broot >/dev/null || return

# Defines `br`, which can change the shell's directory. Unless told that this is
# done, broot offers on every start to do it itself, by editing .zshrc. Telling
# it can print a line that is not shell code, which must stay out of the cache.
_broot_init() {
  broot --set-install-state installed >/dev/null && broot --print-shell-function zsh
}
_cached_eval broot _broot_init
unfunction _broot_init
