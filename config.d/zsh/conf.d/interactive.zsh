# The default without /, so word motions and deletions stop at path separators
WORDCHARS='*?_-.[]~=&;!#$%^(){}<>'

bindkey '^[^?' backward-kill-word # Alt-Backspace
bindkey '^[[1;3D' backward-word   # Alt-Left
bindkey '^[[1;3C' forward-word    # Alt-Right

# Ghostty sends Home for cmd+Left (see its config). Only ^[OH was bound;
# cover the other sequences terminals send.
bindkey '^[[H' beginning-of-line
bindkey '^[[1~' beginning-of-line
bindkey '^[[F' end-of-line
bindkey '^[[4~' end-of-line

# Alt-<digit> defaults to digit-argument, an emacs repeat count: Alt-4 then a
# key repeats it 4x, and successive digits concatenate. Unwanted here, and only
# some Alt-digits reach zsh anyway (ghostty maps 0/2/3 to º/€/#).
for _k in {0..9}; do bindkey -r "^[$_k"; done
unset _k
