# lig runs the interactive shell inside its pty to draw a completion popup.
# This has to come first: it re-execs the shell, so anything above runs twice.
# mise keeps `global` pointing at the version its config selects, so the path
# works before mise activates, survives upgrades and follows a local build. The
# LIG_TTY check skips the fork in the inner shell, where pre is a no-op.
# >>> lig pre >>>
_lig=~/.local/share/mise/installs/lig/global/lig
if [[ $LIG_TTY != $TTY && -x $_lig ]]; then
  eval "$($_lig init zsh pre)"
fi
# <<< lig pre <<<

# In alphabetical order: the numbered files, then one per tool, then the prompt.
for _file in ~/.config/zsh/conf.d/*.zsh; do
  source $_file
done

# Zed MCP secrets
[[ -f ~/.config/zed/.secrets ]] && source ~/.config/zed/.secrets

# After plugins and prompt, so lig's widgets wrap the final ZLE setup.
# >>> lig post >>>
if [[ -n $LIG_TTY && $LIG_TTY == $TTY && -x $_lig ]]; then
  _cached_eval $_lig $_lig init zsh post
fi
# <<< lig post <<<
unset _lig _file
