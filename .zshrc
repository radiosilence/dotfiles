# Zsh configuration

# lig runs the interactive shell inside its pty to draw a completion popup.
# This has to come first: it re-execs the shell, so anything above runs twice.
# A build linked with `mise link lig@local` wins over mise's release; both
# paths work before mise activates and survive upgrades. The LIG_TTY check
# skips the fork in the inner shell, where pre is a no-op.
# >>> lig pre >>>
_lig=~/.local/share/mise/installs/lig/local/lig
[[ -x $_lig ]] || _lig=~/.local/share/mise/installs/lig/latest/lig
if [[ $LIG_TTY != $TTY && -x $_lig ]]; then
  eval "$($_lig init zsh pre)"
fi
# <<< lig pre <<<
# Files in conf.d are loaded in alphabetical order (use numeric prefixes for ordering)

for config in ~/.config/zsh/conf.d/*.zsh; do
  [[ -r "$config" ]] && source "$config"
done

# Zed MCP secrets
[[ -f ~/.config/zed/.secrets ]] && source ~/.config/zed/.secrets

# After plugins and prompt, so lig's widgets wrap the final ZLE setup. The
# cache is named after the resolved version, since mise keeps a release's mtime;
# a local build keeps its name when rebuilt, so the binary's mtime counts too.
# >>> lig post >>>
_lig=~/.local/share/mise/installs/lig/local/lig
[[ -x $_lig ]] || _lig=~/.local/share/mise/installs/lig/latest/lig
if [[ -n $LIG_TTY && $LIG_TTY == $TTY && -x $_lig ]]; then
  _cached_eval "lig-${_lig:A:h:t}" "$_lig init zsh post" $_lig
fi
unset _lig
# <<< lig post <<<
