#!/usr/bin/env bash
# What `mise bootstrap` writes to git's and ssh's configuration, and the themes it
# links, in throwaway homes: a new machine, one that an earlier version of the bootstrap
# task set up, and one that is marked as the owner's own and not any more.
# The `files` step is left out, because it writes outside the home.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
os=$(uname)
# mise keeps a file's group, which on macOS is wheel under some temporary directories.
chgrp "$(id -g)" "$tmp"

# The post-dotfiles hook must not reach the Orca that is running.
mkdir "$tmp/bin"
ln -s "$(command -v false)" "$tmp/bin/orca"
# Nothing here may ask the person at this machine for anything. mise tries whether sudo
# works without a password, which asks for none.
for name in sudo op; do
  printf '#!/bin/sh\n[ "$1" = -n ] || echo "%s $*" >>"%s"\nexit 1\n' "$name" "$tmp/asked" >"$tmp/bin/$name"
  chmod +x "$tmp/bin/$name"
done
ln -s "$(mise which mise 2>/dev/null || command -v mise)" "$tmp/bin/mise"
ln -s "$(mise which jq 2>/dev/null || command -v jq)" "$tmp/bin/jq"

# From the home, because mise also reads the configuration of the parents of the
# directory it runs in, which can be those of whoever runs this.
in_home() { (cd "$tmp/$1" && env -i HOME="$tmp/$1" PATH="$tmp/bin:/usr/bin:/bin" "${@:2}"); }
bootstrap() { in_home "$1" mise bootstrap --only ssh,dotfiles,settings --yes >"$tmp/$1.log" 2>&1 || {
  cat "$tmp/$1.log"; exit 1
}; }
ssh_setting() { in_home "$1" ssh -T -G -F "$tmp/$1/.ssh/config" "$2" | awk -v name="$3" '$1 == name { $1 = ""; print substr($0, 2); exit }'; }
# mise's own state has links to configuration files that are gone.
dead_links() { find -L "$tmp/$1" -path "$tmp/$1/.local/state" -prune -o -type l -print; }
git_setting() { in_home "$1" git config --global --includes "$2" || true; }

status=0
is() {
  [ "$2" = "$3" ] && return
  printf 'FAIL: %s\n  expected: %s\n  got:      %s\n' "$1" "$3" "$2"
  status=1
}

new_home() {
  local home=$tmp/$1
  mkdir -p "$home/.config" "$home/.ssh"
  chmod 700 "$home/.ssh"
  # The files as they are in the working tree, without what git ignores.
  git clone -q --shared "$repo" "$home/.dotfiles"
  git -C "$repo" ls-files --cached --others --exclude-standard -z |
    (cd "$repo" && while IFS= read -r -d '' file; do [ ! -e "$file" ] || printf '%s\0' "$file"; done | xargs -0 tar cf -) |
    tar xf - -C "$home/.dotfiles"
  git -C "$home/.dotfiles" add -A
  ln -s "$home/.dotfiles/config.d/mise" "$home/.config/mise"
  local_config "$1" 'ssh-ed25519 AAAAone me@example.com'
  # By itself, because `--only repos` also runs the hook that installs grove's mods.
  in_home "$1" mise bootstrap repos update --yes "$home/.local/share/monokoan-themes" >"$tmp/$1.log" 2>&1 || {
    cat "$tmp/$1.log"; exit 1
  }
}

local_config() {
  cat >"$tmp/$1/.dotfiles/config.d/mise/config.local.toml" <<EOF
[bootstrap.settings.git.user]
email = "me@example.com"
signingkey = "$2"

[dotfiles]
"~/.config/git/allowed_signers/me" = { line = "me@example.com $2" }

[bootstrap.ssh.config.box]
hostname = "box.example.com"
user = "me"
EOF
}

check() {
  local home=$tmp/$1 signing=true
  [ "$os" = Darwin ] || signing=false
  is "$1: email" "$(git_setting "$1" user.email)" me@example.com
  is "$1: key" "$(git_setting "$1" user.signingkey)" "$2"
  is "$1: commit.gpgsign" "$(git_setting "$1" commit.gpgsign)" $signing
  is "$1: tag.gpgsign" "$(git_setting "$1" tag.gpgsign)" $signing
  # shellcheck disable=SC2088 # git expands it
  is "$1: includes of git.d" "$(in_home "$1" git config --global --get-all include.path)" '~/.dotfiles/git.d/core.conf'
  is "$1: signer" "$(grep -cxF "me@example.com $2" "$home/.config/git/allowed_signers")" 1
  is "$1: host name" "$(ssh_setting "$1" box hostname)" box.example.com
  is "$1: host user" "$(ssh_setting "$1" box user)" me
  # Only the role sets an agent for every host, and only on a Mac.
  is "$1: no agent" "$(ssh_setting "$1" other.example.com identityagent)" ''
  is "$1: Include above the region" "$(grep -E '^Include .*ssh\.d|^# >>> mise:ssh' "$home/.ssh/config" | cut -c1-9 | tr '\n' ' ')" 'Include ~ # >>> mis '
  is "$1: mode of ~/.ssh/config" "$(find "$home/.ssh/config" -perm 600)" "$home/.ssh/config"
  is "$1: lig" "$(grep -cE '^(\[colors\]|height = 20)$' "$home/.dotfiles/config.d/lig/config.toml")" 2
  is "$1: dead links" "$(dead_links "$1")" ''
  is "$1: checkout" "$(git -C "$home/.dotfiles" status --porcelain | grep -v '^[AMDR]  ' || true)" ''
}

# The links to the owner's agent files, and what they lead to.
agent_links() {
  (cd "$tmp/$1" && for dir in .claude-personal .codex .gemini .agents .orca workspace; do
    [ ! -d "$dir" ] || find "$dir" -type l -exec sh -c 'for l; do echo "$l $(readlink "$l")"; done' _ {} +
  done | sort)
}
# The agents of a host without one, and of one with its own above and in the region.
ssh_agents() { for host in other.example.com above.example.com inside.example.com; do
  printf '%s ' "$(ssh_setting "$1" "$host" identityagent | sed 's|.*/||')"
done; }
claude_dir() { in_home "$1" mise env --json 2>/dev/null | jq -r '.CLAUDE_CONFIG_DIR // "" | sub(".*/"; "")'; }
# What `upd` does for this: the links, then the steps of the bootstrap task.
upd() {
  # The hook before the packages, whose step is left out here. ssh has the agent after it.
  if grep -qs '^# >>> mise:ssh >>>' "$tmp/$1/.ssh/config"; then
    in_home "$1" mise dotfiles apply --yes "~/.ssh/config" >"$tmp/$1.log" 2>&1
    ssh_agents "$1" >"$tmp/$1.between"
  fi
  bootstrap "$1"
  in_home "$1" "$tmp/$1/.dotfiles/config.d/mise/steps/git-identity.sh" >"$tmp/$1.steps" 2>&1
  in_home "$1" "$tmp/$1/.dotfiles/config.d/mise/steps/owner-files.sh" >>"$tmp/$1.steps" 2>&1 || {
    cat "$tmp/$1.steps"; exit 1
  }
}
personal() { echo yes | in_home "$1" env usage_off="$2" "$tmp/$1/.dotfiles/config.d/mise/tasks/personal" >"$tmp/$1.log"; }

# The homes share nothing, so they run at the same time.
(
  new_home new
  bootstrap new
  check new 'ssh-ed25519 AAAAone me@example.com'
  cp "$tmp/new/.gitconfig" "$tmp/new.gitconfig"
  cp "$tmp/new/.ssh/config" "$tmp/new.sshconfig"
  bootstrap new
  is 'second run: ~/.gitconfig' "$(<"$tmp/new/.gitconfig")" "$(<"$tmp/new.gitconfig")"
  is 'second run: ~/.ssh/config' "$(<"$tmp/new/.ssh/config")" "$(<"$tmp/new.sshconfig")"
  # A changed value reaches a machine that has the former one, and a missing one does
  # not take it away.
  local_config new 'ssh-ed25519 AAAAtwo me@example.com'
  bootstrap new
  check new 'ssh-ed25519 AAAAtwo me@example.com'
  rm "$tmp/new/.dotfiles/config.d/mise/config.local.toml"
  bootstrap new
  is 'no local values: key' "$(git_setting new user.signingkey)" 'ssh-ed25519 AAAAtwo me@example.com'

  # A theme that is renamed takes its links with it.
  themes=$tmp/new/.local/share/monokoan-themes
  mv "$themes/broot/monokoan.hjson" "$themes/broot/renamed.hjson"
  mv "$themes/textmate/monokōan.tmTheme" "$themes/textmate/renamed.tmTheme"
  bootstrap new
  is 'renamed theme: dead links' "$(dead_links new)" ''
  is 'renamed theme: links' "$(find "$tmp/new" -type l -name 'renamed.*' | wc -l | tr -d ' ')" 3

  # Signing turned on by the machine wins over git.d/unsigned.conf.
  cat >>"$tmp/new/.dotfiles/config.d/mise/config.local.toml" <<'EOF'
[bootstrap.settings.git]
commit.gpgsign = true
gpg.ssh.program = "ssh-keygen"
EOF
  bootstrap new
  is 'signing turned on' "$(git_setting new commit.gpgsign)" true

  # Values that cannot be read stop the run before it writes anything.
  cp "$tmp/new/.ssh/config" "$tmp/new.sshconfig"
  echo '[bootstrap.ssh.config' >>"$tmp/new/.dotfiles/config.d/mise/config.local.toml"
  if (bootstrap new) >/dev/null; then is 'broken config.local.toml' accepted refused; fi
  is 'broken config.local.toml: ~/.ssh/config' "$(<"$tmp/new/.ssh/config")" "$(<"$tmp/new.sshconfig")"

  exit $status
) &
new=$!
(
  new_home before
  cat >"$tmp/before/.gitconfig" <<'EOF'

[include]
path = ~/.dotfiles/git.d/core.conf
[user]
	email = old@example.com
	signingkey = ssh-ed25519 AAAAold old@example.com
	name = Someone
EOF
  [ "$os" = Darwin ] || printf '\n[commit]\n\tgpgsign = false\n' >>"$tmp/before/.gitconfig"
  cat >"$tmp/before/.ssh/config" <<'EOF'
# Added by OrbStack
Include ~/.orbstack/ssh/config

Include ~/.dotfiles/ssh.d/*.conf
Host theirs
  User someone
EOF
  chmod 600 "$tmp/before/.ssh/config"
  cp "$tmp/before/.ssh/config" "$tmp/before.sshconfig"
  # The links to k9s's skins that a hook made on macOS, to files that are gone.
  skins="$tmp/before/Library/Application Support/k9s/skins"
  if [ "$os" = Darwin ]; then
    mkdir -p "$skins"
    ln -s "$tmp/before/.dotfiles/config.d/k9s/skins/"monokoan{,-light}.yaml "$skins"
  fi
  bootstrap before
  if [ "$os" = Darwin ]; then
    is 'before: k9s skin' "$(readlink "$skins/monokoan.yaml")" "$tmp/before/.local/share/monokoan-themes/k9s/monokoan.yaml"
  fi
  check before 'ssh-ed25519 AAAAone me@example.com'
  is 'before: name' "$(git_setting before user.name)" Someone
  is 'before: other host' "$(ssh_setting before theirs user)" someone
  is 'before: own lines of ~/.ssh/config' "$(head -n "$(wc -l <"$tmp/before.sshconfig")" "$tmp/before/.ssh/config")" "$(<"$tmp/before.sshconfig")"

  exit $status
) &
before=$!

(
  new_home owner
  home=$tmp/owner
  # Nothing in it applies: neither an identity nor the role.
  cp "$home/.dotfiles/config.d/mise/config.local.toml.template" "$home/.dotfiles/config.d/mise/config.local.toml"
  upd owner
  is 'no role: links' "$(agent_links owner)" ''
  is 'no role: directories' "$(cd "$home" && ls -d .claude* .codex .gemini .agents .orca workspace 2>/dev/null || true)" ''
  is 'no role: CLAUDE_CONFIG_DIR' "$(claude_dir owner)" ''
  is 'no role: output' "$(grep "owner's" "$tmp/owner.steps" || true)$(grep 'claude-work' "$tmp/owner.log" || true)" ''
  is 'no role: said once' "$(grep -c 'no email address' "$tmp/owner.steps")" 1
  is 'no role: lines to add' "$(grep -c '^    email = "me@example.com"$' "$tmp/owner.steps")" 1
  is 'no role: ssh' "$(ssh_agents owner)" '   '

  git init -q "$home/repo"
  commit() { (cd "$home/repo" && env -i HOME="$home" PATH="$tmp/bin:/usr/bin:/bin" HK=0 git commit -q --allow-empty -m x 2>&1); }
  is 'no identity: commit' "$(commit | grep -c 'auto-detection is disabled')" 1
  printf '[bootstrap.settings.git.user]\nname = "Someone"\nemail = "me@example.com"\n' >>"$home/.dotfiles/config.d/mise/config.local.toml"
  upd owner
  is 'no key: commit' "$(commit)$(git -C "$home/repo" log --format='%an %ae %G?')" 'Someone me@example.com N'

  # A host that is only added after the first run.
  printf '%s\n' '[bootstrap.ssh.config."inside.example.com"]' 'identity_agent = "~/inside.sock"' >>"$home/.dotfiles/config.d/mise/config.local.toml"
  printf 'Host above.example.com\n  IdentityAgent ~/above.sock\n' | cat - "$home/.ssh/config" >"$tmp/owner.ssh"
  cp "$tmp/owner.ssh" "$home/.ssh/config"
  every=
  [ "$os" != Darwin ] || every=agent.sock

  personal owner false
  # A machine that has only just been marked.
  is 'marked: CLAUDE_CONFIG_DIR' "$(claude_dir owner)" .claude-personal
  mkdir -p "$home/.codex" "$home/.claude-personal/projects/-work"
  printf 'model = "m"\n' >"$home/.codex/config.toml"
  echo chat >"$home/.claude-personal/projects/-work/chat.jsonl"
  upd owner
  agent_links owner >"$tmp/owner.links"
  is 'role: links' "$(cut -d ' ' -f 1 "$tmp/owner.links" | grep -v '/themes/' | tr '\n' ' ')" '.agents/skills/cross-review .claude-personal/CLAUDE.md .claude-personal/hooks/op-service-account.sh .claude-personal/hooks/push-before-test.sh .claude-personal/hooks/reminders.sh .claude-personal/hooks/worktree-create.sh .claude-personal/hooks/worktree-remove.sh .claude-personal/settings.json .claude-personal/skills .claude-personal/statusline.sh .codex/AGENTS.md .gemini/AGENTS.md .orca/keybindings.json .orca/settings.json workspace/radiosilence/CLAUDE.md '
  is 'role: themes' "$(grep -cE '^\.(codex|claude-personal)/themes/' "$tmp/owner.links" | sed 's/^[1-9].*/some/')" some
  is 'role: mode of ~/.ssh/config' "$(find "$home/.ssh/config" -perm 600)" "$home/.ssh/config"
  is 'role: ssh' "$(ssh_agents owner)" "$every above.sock inside.sock "
  cp "$home/.ssh/config" "$tmp/owner.ssh"
  is 'role: dead links' "$(dead_links owner)" ''
  is 'role: rules' "$(cmp "$home/.claude-personal/rules/react.md" "$home/.dotfiles/.claude-personal/rules/react.md" && echo same)" same
  is "role: Codex's theme" "$(grep -c 'monokōan' "$home/.codex/config.toml")" 1

  # Set up before the links followed the role: they stay, and so does the profile.
  rm "$home/.local/state/dotfiles/personal-machine"
  cp "$home/.dotfiles/config.d/mise/config.local.toml" "$tmp/owner.toml"
  in_home owner mise config set -f "$home/.dotfiles/config.d/mise/config.local.toml" --remove include roles/personal-machine.toml
  upd owner
  is 'before the role: links' "$(agent_links owner)" "$(<"$tmp/owner.links")"
  is 'before the role: CLAUDE_CONFIG_DIR' "$(claude_dir owner)" .claude-personal
  is 'before the role: ssh' "$(ssh_agents owner)" "$every above.sock inside.sock "
  upd owner
  is 'before the role, again: ssh' "$(ssh_agents owner) $(grep -c '^Host \*$' "$home/.ssh/config" || true)" "$every above.sock inside.sock  $([ -z "$every" ] && echo 0 || echo 1)"
  is 'before the role: said' "$(grep -c 'is not marked' "$tmp/owner.steps")" 1

  # As `main` wrote it, with the agent in mise's region, and the same decision to make.
  if [ "$os" = Darwin ]; then
    cat >"$home/.ssh/config" <<'EOF'
Include ~/.dotfiles/ssh.d/*.conf
# >>> mise:ssh >>> managed by mise — do not edit between markers
Host inside.example.com
  IdentityAgent ~/inside.sock

Host *
  IdentityAgent "~/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"

# what follows applies to every host again
Match all
# <<< mise:ssh <<<
EOF
    upd owner
    is 'older region: ssh, during upd' "$(<"$tmp/owner.between")" 'agent.sock agent.sock inside.sock '
    is 'older region: ssh' "$(ssh_agents owner) $(grep -c '^Host \*$' "$home/.ssh/config")" 'agent.sock agent.sock inside.sock  1'
    cp "$tmp/owner.ssh" "$home/.ssh/config"
  fi

  # Off, with a file and a link of the machine's own in the places of two links.
  cp "$tmp/owner.toml" "$home/.dotfiles/config.d/mise/config.local.toml"
  if personal owner true 2>/dev/null; then is 'off, without a backup' accepted refused; fi
  is 'off, without a backup: still marked' "$(<"$home/.dotfiles/config.d/mise/config.local.toml")" "$(<"$tmp/owner.toml")"
  # tests/agent-backup.sh has the removal. Without it, the mark is taken out by hand.
  in_home owner mise config set -f "$home/.dotfiles/config.d/mise/config.local.toml" --remove include roles/personal-machine.toml
  personal owner true
  is 'off, before upd: links' "$(agent_links owner)" "$(<"$tmp/owner.links")"
  rm "$home/.orca/settings.json" "$home/.orca/keybindings.json"
  echo own >"$home/.orca/settings.json"
  ln -s ../elsewhere "$home/.orca/keybindings.json"
  upd owner
  is 'off: links' "$(agent_links owner)" '.orca/keybindings.json ../elsewhere'
  is 'off: ssh' "$(ssh_agents owner)" ' above.sock inside.sock '
  is 'off: own file' "$(cat "$home/.orca/settings.json")" own
  is 'off: chat' "$(cat "$home/.claude-personal/projects/-work/chat.jsonl")" chat
  is 'off: rules' "$(find "$home/.claude-personal" -name react.md)" ''
  is "off: Codex's configuration" "$(grep -c 'model = "m"' "$home/.codex/config.toml") $(grep -c 'monokōan' "$home/.codex/config.toml" || true)" '1 0'
  is 'off: CLAUDE_CONFIG_DIR' "$(claude_dir owner)" ''
  upd owner
  is 'off, again: nothing is said' "$(grep -c "owner's" "$tmp/owner.steps" || true)" 0

  # On again: a file in the place of a link stops it, and is not replaced.
  personal owner false
  if (bootstrap owner) >/dev/null; then is 'on, own file' replaced refused; fi
  is 'on: own file' "$(cat "$home/.orca/settings.json")" own
  rm "$home/.orca/settings.json" "$home/.orca/keybindings.json"
  upd owner
  is 'on again: ssh' "$(<"$home/.ssh/config")" "$(<"$tmp/owner.ssh")"
  is 'on again: links' "$(agent_links owner)" "$(<"$tmp/owner.links")"

  exit $status
) &
owner=$!

wait $new || status=1
wait $before || status=1
wait $owner || status=1
is 'sudo or op was called' "$(cat "$tmp/asked" 2>/dev/null || true)" ''
[ $status = 0 ] && echo 'machine configuration: ok'
exit $status
