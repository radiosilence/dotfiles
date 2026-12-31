#!/usr/bin/env bash
# What git needs besides the entries in config.local.toml, which are applied before.
set -euo pipefail
cd ~
unsigned=~/.dotfiles/git.d/unsigned.conf
note() { printf '\033[33m!\033[0m %s\n' "$*" >&2; }
add() {
  note "$1 Add to ~/.dotfiles/config.d/mise/config.local.toml, with this machine's own values, and run upd:"
  printf '    [bootstrap.settings.git.user]\n' >&2
  printf '    %s\n' "${@:2}" >&2
}

if ! git config user.email >/dev/null; then
  add 'git has no email address, so it refuses to commit.' 'name = "Your Name"' 'email = "me@example.com"'
elif ! git config user.name >/dev/null; then
  # user.useConfigOnly also stops git from using the name of the account by itself.
  name=$(id -F 2>/dev/null || getent passwd "$(id -un)" | cut -d: -f5 | cut -d, -f1)
  if [ -n "$name" ]; then
    git config --global user.name "$name"
  else
    add 'git has no name, so it refuses to commit.' 'name = "Your Name"'
  fi
fi

# On Linux [dotfiles] writes the file, because the key is in 1Password.
[ "$(uname)" = Darwin ] || exit 0
if git config user.signingkey >/dev/null; then
  rm -f "$unsigned"
else
  printf '[commit]\ngpgsign = false\n\n[tag]\ngpgsign = false\n' >"$unsigned"
  add 'git has no signing key, so commits are not signed.' 'signingkey = "ssh-ed25519 AAAA..."'
fi
