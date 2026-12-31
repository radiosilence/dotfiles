#!/usr/bin/env bash
# The agent-backup tasks, with made-up data in throwaway homes and a repository in a
# temporary directory: no keychain, 1Password or network.
# shellcheck disable=SC2329 # the groups are called by name
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
pids=()
trap '[ "${#pids[@]}" = 0 ] || kill "${pids[@]}" 2>/dev/null; rm -rf "$tmp"' EXIT
restic_dir=$(dirname "$(mise which restic)")
sql_dir=$(dirname "$(command -v sqlite3)")
jq_dir=$(dirname "$(mise which jq 2>/dev/null || command -v jq)")
orca="Library/Application Support/orca"
project=.claude-personal/projects/-work

status=0
is() {
  [ "$2" = "$3" ] && return
  printf 'FAIL: %s\n  expected: %s\n  got:      %s\n' "$1" "$3" "$2"
  status=1
}

new_home() {
  mkdir -p "$tmp/$1/.dotfiles/config.d/mise" "$tmp/$1/tmp"
  cp -R "$repo/config.d/agent-backup" "$tmp/$1/.dotfiles/config.d/"
  cp -R "$repo/config.d/mise/tasks" "$tmp/$1/.dotfiles/config.d/mise/"
}
# task HOME REPOSITORY NAME [ARGUMENT], as mise runs it.
task() {
  env -i HOME="$tmp/$1" TMPDIR="$tmp/$1/tmp" PATH="$restic_dir:$jq_dir:$sql_dir:/usr/bin:/bin:/usr/sbin:/sbin" \
    RESTIC_REPOSITORY="$tmp/$2" RESTIC_PASSWORD=made-up AGENT_BACKUP_ONLY_ADD="${only_add:-}" \
    usage_check="${check:-false}" usage_snapshot="${4:-}" \
    "$tmp/$1/.dotfiles/config.d/mise/tasks/agent-backup/$3" >"$tmp/$1.log" 2>&1
}
run() { task "$@" || {
  printf 'FAIL: %s\n' "$*"
  cat "$tmp/$1.log"
  exit 1
}; }
restic() { RESTIC_REPOSITORY=$tmp/$1 RESTIC_PASSWORD=made-up "$restic_dir/restic" "${@:2}"; }
count() { restic "$1" snapshots --json --tag "$2" | jq length; }
rows() { sqlite3 "$1" 'SELECT count(*) FROM t'; }
database() {
  mkdir -p "$(dirname "$1")"
  sqlite3 "$1" "PRAGMA journal_mode = WAL; CREATE TABLE t (v); INSERT INTO t VALUES ('$2')" >/dev/null
}
# FILE CONTENT TIME
file() {
  mkdir -p "$(dirname "$1")"
  printf '%s\n' "$2" >"$1"
  [ -z "${3:-}" ] || touch -t "$3" "$1"
}

old_mac() {
  local home=$tmp/$1
  new_home "$1"
  file "$home/.orca/bots/one/MEMORY.md" 'bot memory' 202601010000
  file "$home/.orca/bots/one/db.dump" dump
  ln -s MEMORY.md "$home/.orca/bots/one/link.md"
  file "$home/$project/memory/fact.md" 'a fact' 202601010000
  file "$home/$project/chat.jsonl" 'a chat' 202601010000
  file "$home/$project/chat/subagents/agent.jsonl" subagent
  file "$home/$project/chat/tool-results/result.txt" result
  file "$home/.claude-personal/history.jsonl" history 202601010000
  file "$home/.claude-personal/.credentials.json" login
  file "$home/.codex/sessions/2026/rollout.jsonl" session 202601010000
  file "$home/.codex/auth.json" login
  file "$home/$orca/account.json.enc" login
  file "$home/.dotfiles/config.d/mise/config.local.toml" '# private' 202601010000
  database "$home/$orca/bot-items.sqlite" item
  database "$home/$orca/agy-sessions/a b/conversations/c.db" conversation
  database "$home/.codex/state_5.sqlite" thread
  chmod 755 "$home/.codex"
  mkdir -p "$home/.local/state/agent-backup"
  touch "$home/.local/state/agent-backup/restored"
}

repeated() {
  restic r1 init -q
  old_mac old
  run old r1 backup
  local names
  names=$(
    restic r1 ls latest --tag notes
    restic r1 ls latest --tag chats
  )
  is 'left out' "$(grep -E 'dump|subagents|tool-results|auth|credentials|\.enc' <<<"$names" || true)" ''
  is 'databases, only as copies' "$(grep -cE '^/\.local/state/agent-backup/databases/.*(sqlite|\.db)$' <<<"$names") $(grep -E '(sqlite|\.db)' <<<"$names" | grep -cv '^/\.local/' || true)" '3 0'
  is 'copies removed' "$(ls "$tmp/old/.local/state/agent-backup/databases" 2>/dev/null || true)" ''

  local before
  before=$(restic r1 stats --mode raw-data --json | jq .total_size)
  rm "$tmp/old/$project/chat.jsonl"
  run old r1 backup
  is 'second backup: snapshots' "$(count r1 notes) $(count r1 chats)" '2 2'
  is 'second backup: little is sent' "$(($(restic r1 stats --mode raw-data --json | jq .total_size) - before < 20000))" 1

  # The chat is gone from this machine, and in the first of the snapshots.
  local first
  first=$(restic r1 snapshots --json --tag chats | jq -r 'sort_by(.time)[0].id')
  run old r1 restore "$first"
  is 'a deleted chat, from a snapshot by ID' "$(cat "$tmp/old/$project/chat.jsonl")" 'a chat'
}

new_machine() {
  restic r2 init -q
  old_mac source
  run source r2 backup

  # Set up, and backed up at night, before anything was restored.
  new_home new
  file "$tmp/new/.claude-personal/history.jsonl" 'its own history'
  file "$tmp/new/$project/memory/fact.md" 'older fact' 202501010000
  file "$tmp/new/$project/memory/own.md" 'only here'
  run new r2 backup
  run new r2 restore
  local home=$tmp/new
  is 'missing file' "$(cat "$home/.orca/bots/one/MEMORY.md")" 'bot memory'
  is 'link' "$(readlink "$home/.orca/bots/one/link.md")" MEMORY.md
  is 'older local file' "$(cat "$home/$project/memory/fact.md")" 'a fact'
  is 'newer local file' "$(cat "$home/.claude-personal/history.jsonl")" 'its own history'
  is 'file only here' "$(cat "$home/$project/memory/own.md")" 'only here'
  is 'chat' "$(cat "$home/$project/chat.jsonl")" 'a chat'
  is 'databases' "$(rows "$home/$orca/bot-items.sqlite") $(rows "$home/$orca/agy-sessions/a b/conversations/c.db") $(rows "$home/.codex/state_5.sqlite")" '1 1 1'
  is 'mode of a directory with a database' "$(find "$home/.codex" -maxdepth 0 -perm 755)" "$home/.codex"
  is 'no copies left in the home' "$(ls "$home/.local/state/agent-backup/databases" 2>/dev/null || true)" ''
  is 'marked as restored' "$(ls "$home/.local/state/agent-backup/restored")" "$home/.local/state/agent-backup/restored"

  # Again, with changes made since: they stay, and what was replaced is in a snapshot.
  file "$home/.orca/bots/one/MEMORY.md" 'edited here'
  sqlite3 "$home/$orca/bot-items.sqlite" "INSERT INTO t VALUES ('new')"
  run new r2 restore
  is 'second restore: edited file' "$(cat "$home/.orca/bots/one/MEMORY.md")" 'edited here'
  is 'second restore: database' "$(rows "$home/$orca/bot-items.sqlite")" 2
  is 'second restore: says so' "$(grep -c 'left alone.*bot-items' "$tmp/new.log")" 1
  is 'the replaced file' "$(restic r2 dump "$(restic r2 snapshots --json --tag notes,before-restore | jq -r 'sort_by(.time)[1].id')" "/$project/memory/fact.md")" 'older fact'
}

empty_machine() {
  restic r3 init -q
  old_mac full
  run full r3 backup
  new_home empty
  # An open application: its databases wait, and the restore says that it is not done.
  mkdir -p "$tmp/empty/.codex"
  sleep 300 3>"$tmp/empty/.codex/open" &
  local open=$!
  if task empty r3 restore; then is 'open application' accepted refused; fi
  is 'open application: named' "$(grep -c 'Codex is open: .codex/state_5.sqlite' "$tmp/empty.log")" 1
  is 'open application: Codex' "$(ls "$tmp/empty/.codex/state_5.sqlite" 2>/dev/null || true)" ''
  is 'open application: Orca' "$(rows "$tmp/empty/$orca/bot-items.sqlite")" 1
  kill "$open"
  wait "$open" 2>/dev/null || true
  # A log without its database.
  touch "$tmp/empty/.codex/state_5.sqlite-wal"
  run empty r3 restore
  is 'log without a database' "$(ls "$tmp/empty/.codex/state_5.sqlite" 2>/dev/null || true)" ''
  rm "$tmp/empty/.codex/state_5.sqlite-wal"
  run empty r3 restore
  is 'closed application' "$(rows "$tmp/empty/.codex/state_5.sqlite")" 1

  # Nothing to restore from.
  restic r4 init -q
  new_home alone
  run alone r4 restore
  is 'empty repository' "$(tail -n 1 "$tmp/alone.log")" 'the repository has nothing to restore'
}

busy() {
  restic r5 init -q
  old_mac busy
  local db="$tmp/busy/.codex/state_5.sqlite"
  sqlite3 "$db" "WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < 200000) INSERT INTO t SELECT hex(randomblob(32)) FROM n"
  (while sqlite3 "$db" '.timeout 5000' "INSERT INTO t VALUES ('a')" "INSERT INTO t VALUES ('b')" 2>/dev/null; do :; done) &
  local writer=$!
  # Two at once: the second waits for the first.
  task busy r5 backup &
  local other=$!
  run busy r5 backup
  wait "$other" || is 'other backup' failed succeeded
  kill "$writer"
  wait "$writer" 2>/dev/null || true
  is 'two at once' "$(count r5 notes) $(count r5 chats)" '2 2'
  local copy=$tmp/copy.sqlite
  restic r5 dump --tag chats latest /.local/state/agent-backup/databases/.codex/state_5.sqlite >"$copy"
  is 'copy of a busy database' "$(sqlite3 "$copy" 'PRAGMA integrity_check') $(($(rows "$copy") > 200000))" 'ok 1'
}

failures() {
  restic r6 init -q
  old_mac failing
  is 'not set up' "$(check=true task failing r6 status && cat "$tmp/failing.log")" ''
  run failing r6 backup
  check=true run failing r6 status
  is 'healthy' "$(cat "$tmp/failing.log")" ''
  if task failing none backup; then is 'no repository' accepted refused; fi
  if check=true task failing r6 status; then is 'failed backup' unnoticed noticed; fi
  is 'failed backup: said' "$(grep -c 'did not finish' "$tmp/failing.log")" 1
  run failing r6 backup
  local state=$tmp/failing/.local/state/agent-backup
  touch -t 202601010000 "$state/last-success"
  echo 3600000000 >"$state/size"
  if check=true task failing r6 status; then is 'old and large' unnoticed noticed; fi
  is 'old and large: said' "$(grep -cE 'three days|3\.6 GB' "$tmp/failing.log")" 2

  # Nearly everything is gone here: no snapshot is dropped for it.
  head -c 200000 /dev/zero >"$tmp/failing/.codex/sessions/2026/large.jsonl"
  run failing r6 backup
  local before
  before=$(count r6 chats)
  rm -r "$tmp/failing/.codex" "$tmp/failing/.claude-personal/projects"
  mkdir -p "$tmp/failing/$orca/agy-sessions"
  file "$tmp/failing/.codex/sessions/one.jsonl" x
  rm -r "$tmp/failing/$orca/agy-sessions"
  if task failing r6 backup; then is 'lost data' unnoticed noticed; fi
  is 'lost data: snapshots' "$(count r6 chats)" $((before + 1))
  run failing r6 restore
  is 'lost data: restored' "$(wc -c <"$tmp/failing/.codex/sessions/2026/large.jsonl" | tr -d ' ')" 200000
}

# The setup, with stand-ins for 1Password, the keychain and the stack. They keep what
# they are given in files, and op fails if a key is among its arguments.
setup() {
  new_home first
  local bin=$tmp/first/bin store=$tmp/first/store
  mkdir -p "$bin" "$store/op" "$store/keychain"
  printf '#!/bin/sh\necho Darwin\n' >"$bin/uname"
  printf '#!/bin/sh\ncat ~/store/outputs\n' >"$bin/mise"
  cat >"$bin/op" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
case "$*" in *made-up-secret*) echo 'a key in the arguments' >&2 && exit 1 ;; esac
store=$HOME/store/op
case "$1 $2" in
"item list") { cat "$store"/*.json 2>/dev/null || true; } | jq -s 'map({title})' ;;
"item create")
  if [ "${*: -1}" = - ]; then
    item=$(cat)
  else
    item=$(jq -n --arg v "password$RANDOM$RANDOM" '{title: "agent backup password", fields: [{label: "password", value: $v}]}')
  fi
  printf '%s' "$item" >"$store/$(jq -r .title <<<"$item").json"
  ;;
"item get") cat "$store/$3.json" ;;
"item edit") item=$(cat) && printf '%s' "$item" >"$store/$3.json" ;;
"read "*)
  IFS=/ read -r _ _ _ title field <<<"$2"
  jq -er --arg f "$field" '.fields[] | select(.label == $f).value' "$store/$title.json"
  ;;
esac
EOF
  cat >"$bin/security" <<'EOF'
#!/usr/bin/env bash
store=$HOME/store/keychain
if [ "$1" = -i ]; then
  read -r _ _ _ _ _ account _ value && printf '%s\n' "$value" >"$store/$account"
else
  cat "$store/$5"
fi
EOF
  chmod +x "$bin"/*
  outputs() {
    jq -n --arg s "$1" '{agentBackupBucket: "b", agentBackupEndpoint: "https://r2.example.com", agentBackupAccessKeyId: "id", agentBackupSecretAccessKey: $s}' >"$store/outputs"
  }
  # restic takes the repository from the environment, not from the address that the
  # setup stores.
  set_up() {
    env -i HOME="$tmp/first" TMPDIR="$tmp/first/tmp" PATH="$bin:$restic_dir:$jq_dir:/usr/bin:/bin:/usr/sbin:/sbin" \
      RESTIC_REPOSITORY="$tmp/r7" RESTIC_PASSWORD=made-up usage_jaritanet=/nowhere \
      "$tmp/first/.dotfiles/config.d/mise/tasks/agent-backup/setup" >"$tmp/first.log" 2>&1
  }

  outputs made-up-secret-1
  set_up || is 'setup' "failed: $(cat "$tmp/first.log")" ''
  is 'setup: repository' "$(cat "$store/keychain/repository")" s3:https://r2.example.com/b
  is 'setup: key' "$(cat "$store/keychain/secret-access-key")" made-up-secret-1
  is 'setup: nothing to restore' "$(ls "$tmp/first/.local/state/agent-backup/restored")" "$tmp/first/.local/state/agent-backup/restored"
  is 'setup: shows no value' "$(grep -cE 'made-up|password[0-9]' "$tmp/first.log" || true)" 0
  local password
  password=$(cat "$store/keychain/password")
  outputs made-up-secret-2
  set_up || is 'second setup' "failed: $(cat "$tmp/first.log")" ''
  is 'second setup: new key' "$(cat "$store/keychain/secret-access-key")" made-up-secret-2
  is 'second setup: same password' "$(cat "$store/keychain/password")" "$password"
  echo '{}' >"$store/outputs"
  if set_up; then is 'stack without the outputs' accepted refused; fi
}

# They share nothing, so they run at the same time.
for group in repeated new_machine empty_machine busy failures setup; do
  (
    "$group"
    exit $status
  ) &
  pids+=($!)
done
for pid in "${pids[@]}"; do wait "$pid" || status=1; done
pids=()
[ $status = 0 ] && echo 'agent backup: ok'
exit $status
