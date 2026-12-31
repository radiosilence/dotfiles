#!/usr/bin/env bash
# Creates config.local.toml, converting a dotfiles-roles.yml (the Brewfile's role list)
# into includes when there is one. mise loads it from the next run on.
set -euo pipefail
dotfiles=~/.dotfiles
cfg=$dotfiles/config.d/mise/config.local.toml
old=$dotfiles/dotfiles-roles.yml
[ ! -e "$cfg" ] || exit 0

if [ -f "$old" ]; then
  roles=$(yq '.roles[]' "$old")
  cp "$cfg.template" "$cfg"
  for role in $roles; do
    # A missing include breaks every mise command, so unknown roles are dropped.
    if [ -f "$dotfiles/config.d/mise/roles/$role.toml" ]; then
      mise config set -f "$cfg" --append include "roles/$role.toml"
    else
      echo "unknown role '$role' in dotfiles-roles.yml, skipping" >&2
    fi
  done
  rm "$old"
  echo "roles moved from dotfiles-roles.yml to config.local.toml"
else
  cp "$cfg.template" "$cfg"
  [ "$(uname)" != Darwin ] || echo "created config.local.toml: enable this machine's roles there and run upd again" >&2
fi
