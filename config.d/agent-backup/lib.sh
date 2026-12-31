# shellcheck shell=bash disable=SC2034 # the tasks use the variables
# What the agent-backup tasks share. They source it.

# The account's service token reads only the vault agents may use.
unset OP_SERVICE_ACCOUNT_TOKEN
# So that the times restic prints sort as text.
export TZ=UTC
umask 077

# shellcheck source=config.d/agent-backup/lists.sh
source ~/.dotfiles/config.d/agent-backup/lists.sh
state=~/.local/state/agent-backup
# Where `remove` puts what it is about to delete.
removing=$state/removing
# The tag of the snapshots that hold what was removed from a machine. No retention
# applies to them until that machine has them back. Those of one removal also share the
# tag `off-TIME`, from which a removal can be restored if the record of it is lost.
protected=off
# The record of the removal that this machine has not taken back. See `removal record`.
removed=$state/removed.json
# Whose protection ends, as `off-TIME SET` a line. `end_protection` does it, and the next
# backup if there was no network. Whatever is not named there stays protected.
ending=$state/unprotect
# Where the copies of databases are in a snapshot, below its root: a path from the home.
stage=.local/state/agent-backup/databases
# Where the chats without their images are, here and in a snapshot.
filtered=.cache/agent-backup/chats
# Bytes. R2's free 10 GB are shared by every bucket of the account.
size_limit=3500000000

vault=Personal
access_item="agent backup access key"
password_item="agent backup password"

say() { printf '%s\n' "$*"; }
die() {
  printf '%s\n' "$*" >&2
  exit 1
}

# Before anything else, so that a machine without the role reads no key.
marked || die "refused: this machine does not have the role personal-machine (mise run personal), and it is never for a work machine"

# Runs the task again under a lock that its end releases, however it ends, so that
# only one at a time uses the copies of the databases and the repository.
one_at_a_time() {
  [ -z "${AGENT_BACKUP_LOCKED:-}" ] || return 0
  mkdir -p "$state"
  export AGENT_BACKUP_LOCKED=1
  if [ -x /usr/bin/lockf ]; then
    exec /usr/bin/lockf -k "$state/lock" "$0" "$@"
  fi
  # In the same process, or it would end at Ctrl-C before the task has cleaned up.
  exec flock --no-fork "$state/lock" "$0" "$@"
}

# What was moved by a removal that was killed is neither lost nor in its place.
refuse_unfinished_removal() {
  [ -z "$(ls "$removing" 2>/dev/null)" ] ||
    die "a removal was interrupted. To put everything back, or to finish it if it was confirmed: mise run personal --off"
}

# Gives what `$ending` names the usual retention.
end_protection() {
  [ -e "$ending" ] || return 0
  local ids
  ids=$(restic snapshots --json --retry-lock 1h --host "$installation" --tag "$protected" |
    jq -r --rawfile ending "$ending" '
      ($ending | split("\n") | map(split(" ") | select(length == 2 and (.[0] | startswith("off-"))))) as $named
      | .[] | select(.tags as $tags | any($named[]; . - $tags == [])).id') || return
  # shellcheck disable=SC2086 # a list of IDs
  [ -z "$ids" ] || restic tag --quiet --retry-lock 1h --remove "$protected" $ids >/dev/null || return
  rm -f "$ending"
}

# The protected snapshots of one removal from this machine: `ID SET TIME` a line.
protected_by() {
  restic snapshots --json --retry-lock 1h --host "$installation" --tag "$protected,$1" |
    jq -r --args 'sort_by(.time)[] | "\(.id) \(.tags - (.tags - $ARGS.positional) | join(",")) \(.time)"' "${sets[@]}"
}

from_keychain() { security find-generic-password -s agent-backup -a "$1" -w 2>/dev/null; }

# `security` takes a value as an argument, which other processes can see, or in a
# command on its standard input.
to_keychain() {
  [[ $2 =~ ^[A-Za-z0-9:/._+=-]+$ ]] || die "the $1 is empty or has a character that is not expected"
  printf 'add-generic-password -U -s agent-backup -a %s -w %s\n' "$1" "$2" | security -i >/dev/null
  [ "$(from_keychain "$1")" = "$2" ] || die "the $1 could not be stored in the keychain"
}

# Whether this machine has what restic needs, in the environment or the keychain.
connected() { [ -n "${RESTIC_REPOSITORY:-}" ] || from_keychain password >/dev/null; }

# Copies the repository's address and keys from 1Password to the keychain, which the
# nightly backup can read while nobody is there.
connect() {
  # Nobody may be there to approve it.
  op() { perl -e 'alarm 120; exec @ARGV' op "$@"; }
  local endpoint bucket id secret password
  if ! { endpoint=$(op read "op://$vault/$access_item/endpoint") &&
    bucket=$(op read "op://$vault/$access_item/bucket") &&
    id=$(op read "op://$vault/$access_item/access key id") &&
    secret=$(op read "op://$vault/$access_item/secret access key") &&
    password=$(op read "op://$vault/$password_item/password"); }; then
    die "1Password has no backup to connect to, or did not answer. The first machine needs: mise run agent-backup:setup"
  fi
  to_keychain repository "s3:$endpoint/$bucket"
  to_keychain access-key-id "$id"
  to_keychain secret-access-key "$secret"
  # Last, because its presence is what `connected` looks for.
  to_keychain password "$password"
}

# Puts what restic reads into the environment.
use_repository() {
  mkdir -p "$state"
  # A name for this installation, so that a machine set up again under the same host
  # name does not push the former one's snapshots out of the history.
  [ -s "$state/host" ] || printf '%s-%s\n' "$(hostname -s)" "$(openssl rand -hex 4)" >"$state/host"
  installation=$(<"$state/host")
  # `better` is 2% larger in a fifth of the time, but a night's changes are small.
  export RESTIC_COMPRESSION=max
  [ -z "${RESTIC_REPOSITORY:-}" ] || return 0
  RESTIC_REPOSITORY=$(from_keychain repository)
  AWS_ACCESS_KEY_ID=$(from_keychain access-key-id)
  AWS_SECRET_ACCESS_KEY=$(from_keychain secret-access-key)
  export RESTIC_REPOSITORY AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_DEFAULT_REGION=auto
  export RESTIC_PASSWORD_COMMAND="security find-generic-password -s agent-backup -a password -w"
  unset AWS_SESSION_TOKEN AWS_PROFILE
}

gigabytes() { jq -rn --argjson bytes "$1" '$bytes / 1e7 | round / 100'; }
