#!/usr/bin/env bash
# 1Password's agent for ssh, on the owner's Macs. mise ignores [bootstrap.ssh] in a role,
# so this keeps a block of its own at the end of ~/.ssh/config: ssh takes the first value
# it finds, so a host above it can have another agent. Not in ssh.d, which comes first and
# is read on Linux too, where it would replace the agent that `ssh -A` forwards.
#
# `mise bootstrap` runs it before it writes its hosts, so that ssh always has the agent,
# and at the end, because a first host is written below the block.
set -euo pipefail
[ "$(uname)" = Darwin ] || exit 0
config=~/.ssh/config
begin='# >>> dotfiles: 1password >>> written by steps/ssh-agent.sh'
end='# <<< dotfiles: 1password <<<'

before=
[ ! -e "$config" ] || before=$(<"$config")
# Also without the entry that mise wrote for every host, which it leaves in the file if
# it has no other.
after=$(BEGIN=$begin END=$end perl -0pe '
  s/\n*\Q$ENV{BEGIN}\E.*?\Q$ENV{END}\E\n?/\n/s;
  s/(# >>> mise:ssh.*?)Host \*\n  IdentityAgent "[^"\n]*1password[^"\n]*"\n(?=.*# <<< mise:ssh)/$1/s' <<<"$before")

# A machine set up before the role existed keeps it until there is a decision; see
# steps/owner-files.sh.
if ~/.dotfiles/config.d/agent-backup/enabled ||
  { [ -L ~/.claude-personal/CLAUDE.md ] && [ ! -e ~/.local/state/dotfiles/personal-machine ]; }; then
  after+=${after:+$'\n\n'}"$begin
Host *
  IdentityAgent \"~/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock\"
$end"
fi

[ "$before" != "$after" ] || exit 0
# In place, so that the file keeps its mode.
umask 077
mkdir -p ~/.ssh
printf '%s\n' "$after" >"$config"
