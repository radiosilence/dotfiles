command -v claude >/dev/null || return

# Only where the owner's agent files are linked; see 05-dotfiles.toml.
if [[ -L ~/.claude-personal/CLAUDE.md ]]; then
  export CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1
  export CLAUDE_CODE_NO_FLICKER=1
fi

# Permission mode + remote control live in settings.json, not flags.
# CLAUDE_CONFIG_DIR stays in mise — work roots override it per-directory.
alias c='claude '
