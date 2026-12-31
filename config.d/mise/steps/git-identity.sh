#!/usr/bin/env bash
# What git needs besides the entries in config.local.toml, which are applied before.
set -euo pipefail
cd ~
unsigned=~/.dotfiles/git.d/unsigned.conf
note() { printf '\033[33m!\033[0m %s\n' "$*" >&2; }
where='README, "Identity and hosts"'

if ! git config user.email >/dev/null; then
  note "git has no email address, so commits fail: $where"
elif ! git config user.name >/dev/null; then
  # user.useConfigOnly also stops git from using the name of the account by itself.
  name=$(id -F 2>/dev/null || getent passwd "$(id -un)" | cut -d: -f5 | cut -d, -f1)
  if [ -n "$name" ]; then git config --global user.name "$name"; else note "git has no name, so commits fail: $where"; fi
fi

# On Linux [dotfiles] writes the file, because the key is in 1Password.
[ "$(uname)" = Darwin ] || exit 0
if git config user.signingkey >/dev/null; then
  rm -f "$unsigned"
else
  printf '[commit]\ngpgsign = false\n\n[tag]\ngpgsign = false\n' >"$unsigned"
  note "git has no signing key, so commits are not signed: $where"
fi
