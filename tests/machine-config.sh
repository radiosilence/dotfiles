#!/usr/bin/env bash
# What `mise bootstrap` writes to git's and ssh's configuration, and the themes it
# links, in throwaway homes: a new machine, and one that an earlier version of the
# bootstrap task set up.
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
ln -s "$(mise which mise 2>/dev/null || command -v mise)" "$tmp/bin/mise"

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
  local home=$tmp/$1 signing=true agent='.agent.sock'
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
  agent=$(ssh_setting "$1" other.example.com identityagent)
  if [ "$os" = Darwin ]; then
    is "$1: agent" "${agent##*/}" agent.sock
  else
    is "$1: agent" "$agent" ''
  fi
  is "$1: Include above the region" "$(grep -E '^Include .*ssh\.d|^# >>> mise:ssh' "$home/.ssh/config" | cut -c1-9 | tr '\n' ' ')" 'Include ~ # >>> mis '
  is "$1: mode of ~/.ssh/config" "$(find "$home/.ssh/config" -perm 600)" "$home/.ssh/config"
  is "$1: lig" "$(grep -cE '^(\[colors\]|height = 20)$' "$home/.dotfiles/config.d/lig/config.toml")" 2
  is "$1: dead links" "$(dead_links "$1")" ''
  is "$1: checkout" "$(git -C "$home/.dotfiles" status --porcelain | grep -v '^[AMDR]  ' || true)" ''
}

# The two homes share nothing, so they run at the same time.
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
  is 'renamed theme: links' "$(find "$tmp/new" -type l -name 'renamed.*' | wc -l | tr -d ' ')" 4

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

wait $new || status=1
wait $before || status=1
[ $status = 0 ] && echo 'machine configuration: ok'
exit $status
