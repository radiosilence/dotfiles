#!/usr/bin/env bash
# Takes the links to the owner's agent files away once a machine no longer has the role
# personal-machine. mise makes them, but leaves the links of a group that is no longer
# selected. No chat, no file and no link to anywhere else is touched.
set -euo pipefail
dotfiles=~/.dotfiles
# There once the role was applied, or `mise run personal --off` was run.
mark=~/.local/state/dotfiles/personal-machine

if "$dotfiles/config.d/agent-backup/enabled"; then
  mkdir -p "$(dirname "$mark")"
  touch "$mark"
  exit
fi
if [ ! -e "$mark" ]; then
  # Set up before the links followed the role. conf.d/99-claude.toml sets
  # CLAUDE_CONFIG_DIR while the link is there, so that no chat seems to be gone.
  [ ! -L ~/.claude-personal/CLAUDE.md ] ||
    printf '\033[33m!\033[0m %s\n' "This machine has the owner's agent files, but is not marked as the owner's own, so they stay and are no longer updated. On the owner's own machine: mise run personal. Otherwise: mise run personal --off. Then upd." >&2
  exit
fi

if grep -qs '^[^#]*roles/personal-machine\.toml' "$dotfiles/config.d/mise/config.local.toml"; then
  echo "config.local.toml has the role personal-machine, but it could not be read" >&2
  exit 1
fi

# Also removes the rules, which are copies, unless they were changed.
mise dotfiles unapply --group claude-personal --yes
find ~/.claude-personal ~/.codex ~/.gemini ~/.agents/skills ~/.orca ~/workspace/radiosilence/CLAUDE.md \
  -maxdepth 2 -type l 2>/dev/null | while IFS= read -r link; do
    case $(readlink "$link") in
    "$dotfiles"/* | ~/.local/share/monokoan-themes/*) rm "$link" ;;
    esac
  done || true
# mise only edits a file that is trusted, which this one is for these commands.
codex=~/.codex/config.toml
export MISE_TRUSTED_CONFIG_PATHS=$codex
if [ -e "$codex" ] && [ "$(mise config get -f "$codex" tui.theme 2>/dev/null)" = monokōan ]; then
  mise config unset -f "$codex" tui.theme
fi
rm "$mark"
echo "The owner's agent files are no longer linked. From the next shell on, Claude Code uses ~/.claude. What is left in ~/.claude-personal stays there."
