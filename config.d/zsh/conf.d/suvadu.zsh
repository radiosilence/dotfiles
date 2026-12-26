# Agent-aware shell history: records every command, for `suv mcp-serve` to
# query. `suv init` binds Ctrl-R to its own search. Inside lig that key never
# reaches the shell; elsewhere it goes back to fzf, which loaded first.
command -v suv >/dev/null || return

_cached_eval suv suv init zsh

[[ -z $LIG_TTY || $LIG_TTY != $TTY ]] && (( $+widgets[fzf-history-widget] )) && bindkey '^R' fzf-history-widget
