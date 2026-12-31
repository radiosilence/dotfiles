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

# mise, which the check for the role runs, by itself: jq is beside it.
mkdir "$tmp/bin"
ln -s "$(mise which mise 2>/dev/null || command -v mise)" "$tmp/bin/mise"

role() { printf 'include = [\n  "roles/core.toml",\n  "roles/%s.toml",\n]\n' "$2" >"$tmp/$1/.dotfiles/config.d/mise/config.local.toml"; }
new_home() {
  mkdir -p "$tmp/$1/.dotfiles/config.d/mise" "$tmp/$1/tmp"
  cp -R "$repo/config.d/agent-backup" "$tmp/$1/.dotfiles/config.d/"
  cp -R "$repo/config.d/mise/tasks" "$repo/config.d/mise/steps" "$tmp/$1/.dotfiles/config.d/mise/"
  role "$1" personal-machine
}
# task HOME REPOSITORY NAME [ARGUMENT], as mise runs it.
task() {
  env -i HOME="$tmp/$1" TMPDIR="$tmp/$1/tmp" PATH="${first:+$first:}$tmp/bin:$restic_dir:$jq_dir:$sql_dir:/usr/bin:/bin:/usr/sbin:/sbin" \
    RESTIC_REPOSITORY="$tmp/$2" RESTIC_PASSWORD=made-up AGENT_BACKUP_ONLY_ADD="${only_add:-}" \
    usage_check="${check:-false}" usage_snapshot="${4:-}" usage_replace_databases="${replace:-false}" \
    usage_new_machine="${new_machine:-false}" usage_accept_smaller="${accept:-false}" \
    "$tmp/$1/.dotfiles/config.d/mise/tasks/agent-backup/$3" >"$tmp/$1.log" 2>&1
}
run() { task "$@" || {
  printf 'FAIL: %s\n' "$*"
  cat "$tmp/$1.log"
  exit 1
}; }
restic() { RESTIC_REPOSITORY=$tmp/$1 RESTIC_PASSWORD=made-up "$restic_dir/restic" "${@:2}"; }
# An empty repository with the password made-up, whose key was made to be cheap to
# derive. The one that `restic init` makes takes half a second of every command.
new_repository() {
  cp -R "$repo/tests/empty-restic-repository" "$tmp/$1"
  mkdir "$tmp/$1"/{data,index,locks,snapshots}
}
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
  file "$home/.claude-work/projects/-work/chat.jsonl" 'work chat'
  file "$home/.claude-work/projects/-work/memory/fact.md" 'work fact'
  file "$home/.claude-work/history.jsonl" 'work history'
  database "$home/$orca/bot-items.sqlite" item
  database "$home/$orca/agy-sessions/a b/conversations/c.db" conversation
  database "$home/.codex/state_5.sqlite" thread
  chmod 755 "$home/.codex"
  mkdir -p "$home/.local/state/agent-backup"
  touch "$home/.local/state/agent-backup/restored"
}

# Images as Claude Code writes them, twice in a record, and lines to leave alone.
chat_with_images() {
  local png
  png=$({ printf '\211PNG\r\n\032\n' && head -c 30000 /dev/urandom; } | base64 | tr -d '\n')
  jq -nc --arg d "$png" '
    {type: "user", n: 1.5, message: {role: "user", content: [{type: "tool_result", content: [{type: "image", source: {type: "base64", media_type: "image/png", data: $d}}]}]},
      toolUseResult: {type: "image", file: {base64: $d, type: "image/png", originalSize: 30008}}, uuid: "ü"},
    {type: "assistant", message: {content: [{type: "text", text: ("iVBORw0KGgo is how a PNG starts. " * 90)}]}}' >"$1"
  printf '{"cut off": "%s\n' "$png" >>"$1"
}
# ORIGINAL COPY
without_images() {
  local put='(.message.content[]? | .content[]?.source?.data), .toolUseResult.file.base64'
  is 'copy: only the images differ' "$(head -n 1 "$2" | jq -c "($put) = 0")" "$(head -n 1 "$1" | jq -c "($put) = 0")"
  is 'copy: images' "$(head -n 1 "$2" | jq -r "[$put | (length < 200 and (@base64d | contains(\"PNG\")))] | tostring")" '[true,true]'
  is 'copy: other lines' "$(tail -n 2 "$2" | cksum)" "$(tail -n 2 "$1" | cksum)"
  is 'copy: time' "$([ "$1" -nt "$2" ] || [ "$1" -ot "$2" ] || echo same)" same
}

repeated() {
  new_repository r1
  old_mac old
  chat_with_images "$tmp/old/$project/images.jsonl"
  local size
  size=$(wc -c <"$tmp/old/$project/images.jsonl" | tr -d ' ')
  run old r1 backup
  without_images "$tmp/old/$project/images.jsonl" "$tmp/old/.cache/agent-backup/chats/$project/images.jsonl"
  local names
  names=$(
    restic r1 ls latest --tag notes
    restic r1 ls latest --tag chats
    restic r1 ls latest --tag databases
  )
  is 'left out' "$(grep -E 'claude-work|config.local|dump|subagents|tool-results|auth|credentials|\.enc' <<<"$names" || true)" ''
  is 'databases, only as copies' "$(grep -cE '^/\.local/state/agent-backup/databases/.*(sqlite|\.db)$' <<<"$names") $(grep -E '(sqlite|\.db)' <<<"$names" | grep -cv '^/\.local/' || true)" '3 0'
  is 'copies removed' "$(ls "$tmp/old/.local/state/agent-backup/databases" 2>/dev/null || true)" ''

  local before
  before=$(restic r1 stats --mode raw-data --json | jq .total_size)
  rm "$tmp/old/$project/chat.jsonl"
  run old r1 backup
  is 'second backup: snapshots' "$(count r1 notes) $(count r1 chats)" '2 2'
  is 'second backup: little is sent' "$(($(restic r1 stats --mode raw-data --json | jq .total_size) - before < 20000))" 1

  # The chat is gone from this machine, and in the first of the snapshots.
  # The original has an earlier time than its copy in the snapshot, and stays.
  touch -t 202501010000 "$tmp/old/$project/images.jsonl"
  local first
  first=$(restic r1 snapshots --json --tag chats | jq -r 'sort_by(.time)[0].id')
  run old r1 restore "$first"
  is 'the original of a chat' "$(wc -c <"$tmp/old/$project/images.jsonl" | tr -d ' ')" "$size"
  is 'a deleted chat, from a snapshot by ID' "$(cat "$tmp/old/$project/chat.jsonl")" 'a chat'
}

new_machine() {
  new_repository r2
  old_mac source
  file "$tmp/source/$project/both.jsonl" later 202602010000
  run source r2 backup

  # Set up, and backed up at night, before anything was restored.
  new_home new
  file "$tmp/new/.claude-personal/history.jsonl" 'its own history'
  file "$tmp/new/$project/memory/fact.md" 'older fact' 202501010000
  file "$tmp/new/$project/memory/own.md" 'only here'
  file "$tmp/new/$project/both.jsonl" 'with images' 202601010000
  run new r2 backup
  run new r2 restore
  local home=$tmp/new
  is 'missing file' "$(cat "$home/.orca/bots/one/MEMORY.md")" 'bot memory'
  is 'link' "$(readlink "$home/.orca/bots/one/link.md")" MEMORY.md
  is 'older local file' "$(cat "$home/$project/memory/fact.md")" 'a fact'
  is 'newer history: merged' "$(tr '\n' ',' <"$home/.claude-personal/history.jsonl")" 'history,its own history,'
  is 'newer chat in the backup: kept' "$(cat "$home/$project/both.jsonl")" 'with images'
  is 'newer chat in the backup: said' "$(grep -c '^kept.*both.jsonl' "$tmp/new.log")" 1
  is 'file only here' "$(cat "$home/$project/memory/own.md")" 'only here'
  is 'chat' "$(cat "$home/$project/chat.jsonl")" 'a chat'
  is 'databases' "$(rows "$home/$orca/bot-items.sqlite") $(rows "$home/$orca/agy-sessions/a b/conversations/c.db") $(rows "$home/.codex/state_5.sqlite")" '1 1 1'
  is 'mode of a directory with a database' "$(find "$home/.codex" -maxdepth 0 -perm 755)" "$home/.codex"
  is 'no copies left in the home' "$(ls "$home/.local/state/agent-backup/databases" 2>/dev/null || true)" ''
  is 'marked as restored' "$(ls "$home/.local/state/agent-backup/restored")" "$home/.local/state/agent-backup/restored"

  sqlite3 "$home/$orca/bot-items.sqlite" "INSERT INTO t VALUES ('new')"
  # One that fails does not take the databases that are here for another machine's.
  if task new r2 restore 0000000000; then is 'no such snapshot' accepted refused; fi
  is 'no such snapshot: said' "$(grep -c 'no snapshot 0000000000' "$tmp/new.log")" 1
  # A file in the place of a directory is named, and the rest is restored.
  rm -r "$home/.orca/bots/one" "$home/$project/chat.jsonl"
  file "$home/.orca/bots/one" 'a file'
  if task new r2 restore; then is 'file for a directory' accepted refused; fi
  is 'file for a directory: named' "$(grep -c 'not restored: .*/.orca/bots/one is not a directory' "$tmp/new.log")" 1
  is 'file for a directory: the rest' "$(cat "$home/$project/chat.jsonl")" 'a chat'
  is 'after failures: databases' "$(grep -c 'perhaps empty\|replace-databases' "$tmp/new.log")" 0
  rm "$home/.orca/bots/one"
  run new r2 restore

  # Again, with changes made since: they stay, and what was replaced is in a snapshot.
  file "$home/.orca/bots/one/MEMORY.md" 'edited here'
  run new r2 restore
  is 'second restore: edited file' "$(cat "$home/.orca/bots/one/MEMORY.md")" 'edited here'
  is 'second restore: database' "$(rows "$home/$orca/bot-items.sqlite")" 2
  is 'the replaced file' "$(restic r2 dump "$(restic r2 snapshots --json --tag notes,before-restore | jq -r 'sort_by(.time)[1].id')" "/$project/memory/fact.md")" 'older fact'
}

empty_machine() {
  new_repository r3
  old_mac full
  run full r3 backup
  new_home empty
  # An open application: its databases wait, and the restore says that it is not done.
  mkdir -p "$tmp/empty/.codex"
  sleep 300 3>"$tmp/empty/.codex/open" &
  local open=$!
  if task empty r3 restore; then is 'open application' accepted refused; fi
  is 'open application: named' "$(grep -c 'state_5.sqlite: Codex is open' "$tmp/empty.log")" 1
  is 'open application: Codex' "$(ls "$tmp/empty/.codex/state_5.sqlite" 2>/dev/null || true)" ''
  is 'open application: Orca' "$(rows "$tmp/empty/$orca/bot-items.sqlite")" 1
  kill "$open"
  wait "$open" 2>/dev/null || true
  # Opened once before the restore, Codex has a database with nothing in it.
  database "$tmp/empty/.codex/state_5.sqlite" empty
  sqlite3 "$tmp/empty/.codex/state_5.sqlite" 'DELETE FROM t'
  if task empty r3 restore; then is 'empty database' accepted refused; fi
  is 'empty database: named' "$(grep -c 'state_5.sqlite: this machine has one' "$tmp/empty.log")" 1
  is 'empty database: Orca, restored before, is not' "$(grep -c 'bot-items' "$tmp/empty.log")" 0
  is 'empty database: not marked as restored' "$(ls "$tmp/empty/.local/state/agent-backup/restored" 2>/dev/null || true)" ''
  replace=true run empty r3 restore
  is 'replaced database' "$(rows "$tmp/empty/.codex/state_5.sqlite")" 1
  is 'replaced database: put aside' "$(find "$tmp/empty/.local/state/agent-backup/replaced" -name state_5.sqlite | wc -l | tr -d ' ')" 1

  # By itself, only onto a machine without agent data.
  if new_machine=true task full r3 restore; then is 'machine with data' accepted refused; fi
  new_home fresh
  new_machine=true run fresh r3 restore
  is 'machine without data' "$(cat "$tmp/fresh/$project/chat.jsonl")" 'a chat'

  # Too little space.
  mkdir "$tmp/fresh/bin"
  printf '#!/bin/sh\nprintf "x\\nx 1 1 1000 1%%%% /\\n"\n' >"$tmp/fresh/bin/df"
  chmod +x "$tmp/fresh/bin/df"
  if first=$tmp/fresh/bin task fresh r3 restore; then is 'too little space' accepted refused; fi
  is 'too little space: said' "$(grep -c 'too little free space' "$tmp/fresh.log")" 1

  # Nothing to restore from.
  new_repository r4
  new_home alone
  run alone r4 restore
  is 'empty repository' "$(tail -n 1 "$tmp/alone.log")" 'the repository has nothing to restore'
}

busy() {
  new_repository r5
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
  restic r5 dump --tag databases latest /.local/state/agent-backup/databases/.codex/state_5.sqlite >"$copy"
  is 'copy of a busy database' "$(sqlite3 "$copy" 'PRAGMA integrity_check') $(($(rows "$copy") > 200000))" 'ok 1'
}

failures() {
  new_repository r6
  old_mac failing
  is 'not set up' "$(check=true task failing r6 status && cat "$tmp/failing.log")" ''
  run failing r6 backup
  check=true run failing r6 status
  is 'healthy' "$(cat "$tmp/failing.log")" ''
  # A chat that cannot be read: the snapshot is not one to restore from.
  chmod 000 "$tmp/failing/$project/chat.jsonl"
  touch "$tmp/failing/.cache/agent-backup/chats/$project/chat.jsonl"
  if task failing r6 backup; then is 'unreadable chat' unnoticed noticed; fi
  is 'unreadable chat: tag' "$(count r6 chats,incomplete)" 1
  new_home other
  run other r6 restore
  is 'unreadable chat: not chosen' "$(grep -c "restoring snapshot $(restic r6 snapshots --json --tag incomplete | jq -r '.[0].short_id')" "$tmp/other.log")" 0
  is 'unreadable chat: restored' "$(cat "$tmp/other/$project/chat.jsonl")" 'a chat'
  restic r6 forget -q "$(restic r6 snapshots --json --tag chats | jq -r 'map(select(.tags | index("incomplete") or index("before-restore") | not))[0].id')"
  new_home another
  if task another r6 restore; then is 'only incomplete chats' unnoticed noticed; fi
  is 'only incomplete chats: said' "$(grep -c 'chats: every snapshot lacks some' "$tmp/another.log")" 1
  chmod 600 "$tmp/failing/$project/chat.jsonl"
  if task failing none backup; then is 'no repository' accepted refused; fi
  if check=true task failing r6 status; then is 'failed backup' unnoticed noticed; fi
  is 'failed backup: said' "$(grep -c 'did not finish' "$tmp/failing.log")" 1
  run failing r6 backup
  local state=$tmp/failing/.local/state/agent-backup
  touch -t 202601010000 "$state/last-success" "$state/host"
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
  # A deliberate loss is accepted once.
  rm "$tmp/failing/.codex/sessions/2026/large.jsonl"
  if task failing r6 backup; then is 'smaller' unnoticed noticed; fi
  accept=true run failing r6 backup
  run failing r6 backup
}

# Killed at different moments, a restore leaves only whole files.
killed() {
  new_repository r9
  old_mac origin
  local i file delay
  for i in 1 2 3 4 5 6 7 8; do
    head -c 10000000 /dev/urandom >"$tmp/origin/.codex/sessions/2026/$i.jsonl"
    touch -t 202601010000 "$tmp/origin/.codex/sessions/2026/$i.jsonl"
  done
  run origin r9 backup
  new_home stopped
  for delay in 2 3 4; do
    (
      # A group of its own, so that restic is killed with the task.
      export -f task
      export tmp restic_dir jq_dir sql_dir
      exec perl -e 'setpgrp(0, 0); exec @ARGV' bash -c 'task stopped r9 restore'
    ) &
    local group=$!
    sleep "$delay"
    kill -9 -- "-$group" 2>/dev/null || true
    wait "$group" 2>/dev/null || true
    for file in "$tmp/stopped/.codex/sessions/2026"/*.jsonl; do
      [ ! -e "$file" ] || cmp -s "$file" "$tmp/origin/.codex/sessions/2026/${file##*/}" || is "killed after $delay s: ${file##*/}" damaged whole
    done
  done
  run stopped r9 restore
  is 'after the kills' "$(cd "$tmp/stopped/.codex/sessions" && find . -type f -exec cksum {} + | sort)" "$(cd "$tmp/origin/.codex/sessions" && find . -type f -exec cksum {} + | sort)"
  is 'after the kills: databases' "$(rows "$tmp/stopped/$orca/bot-items.sqlite")" 1
}

# The setup, with stand-ins for 1Password, the keychain and the stack. They keep what
# they are given in files, and op fails if a key is among its arguments.
setup() {
  new_home first
  local bin=$tmp/first/bin store=$tmp/first/store
  mkdir -p "$bin" "$store/op" "$store/keychain"
  printf '#!/bin/sh\necho Darwin\n' >"$bin/uname"
  # shellcheck disable=SC2016 # for the stand-in to expand
  printf '#!/bin/sh\n[ "$1" != config ] || exec "%s" "$@"\ncat ~/store/outputs\n' "$tmp/bin/mise" >"$bin/mise"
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

# Without the role: no task runs or reads anything, though everything is there to be
# read and 1Password's stand-in would answer.
no_role() {
  new_repository r8
  old_mac work
  local home=$tmp/work
  role work work
  rm -r "$home/.local"
  mkdir "$home/bin"
  local name
  for name in op security restic sqlite3 lsof osascript caffeinate launchctl; do
    printf '#!/bin/sh\necho "%s $*" >>~/calls\necho "[{}]"\n' "$name" >"$home/bin/$name"
  done
  chmod +x "$home/bin"/*
  touch "$home/calls"
  without_role() {
    # From there, because mise reads the configuration of the directories above.
    (cd "$home" && env -i HOME="$home" TMPDIR="$home/tmp" PATH="$home/bin:$tmp/bin:$jq_dir:/usr/bin:/bin:/usr/sbin:/sbin" \
      usage_jaritanet=/nowhere usage_check=false "$@") >"$tmp/work.log" 2>&1 </dev/null
  }
  for name in setup backup restore status restic; do
    if without_role "$home/.dotfiles/config.d/mise/tasks/agent-backup/$name"; then is "no role: $name" accepted refused; fi
    is "no role: $name says why, in a line" "$(grep -c 'does not have the role personal-machine' "$tmp/work.log") $(wc -l <"$tmp/work.log" | tr -d ' ')" '1 1'
  done
  without_role "$home/.dotfiles/config.d/agent-backup/nightly" || is 'no role: nightly' "failed: $(cat "$tmp/work.log")" ''
  is 'no role: nightly says why' "$(grep -c 'does not have the role personal-machine' "$tmp/work.log")" 1
  # The step of the bootstrap task, without the others.
  {
    echo 'set -uo pipefail; dotfiles=~/.dotfiles; warn() { echo "$*"; }'
    awk '/^agent_backup\(\) \{/, /^\}/' "$repo/config.d/mise/tasks/bootstrap"
    echo agent_backup
  } >"$home/step"
  without_role bash "$home/step"
  is 'no role: bootstrap' "$(cat "$tmp/work.log")" ''
  is 'no role: programs that ran' "$(cat "$home/calls")" ''
  is 'no role: state' "$(ls -d "$home/.local/state/agent-backup" "$home/.cache/agent-backup" 2>/dev/null || true)" ''
  is 'no role: snapshots' "$(restic r8 snapshots --json | jq length)" 0

  # mise accepts a string as well as a list.
  local code
  for name in 'roles/personal-machine.toml 0' 'roles/work.toml 3'; do
    printf 'include = "%s"\n' "${name% *}" >"$home/.dotfiles/config.d/mise/config.local.toml"
    code=0
    without_role "$home/.dotfiles/config.d/agent-backup/enabled" || code=$?
    is "include = \"${name% *}\"" "$code" "${name#* }"
  done
  role work work

  # The command that marks the machine asks, because there is agent data.
  local cfg=$home/.dotfiles/config.d/mise/config.local.toml before
  before=$(cat "$cfg")
  mark() { env -i HOME="$home" MISE_TRUSTED_CONFIG_PATHS="$home" PATH="$tmp/bin:$jq_dir:/usr/bin:/bin" usage_off="$1" "$home/.dotfiles/config.d/mise/tasks/personal" >"$tmp/work.log" 2>&1; }
  for name in '' no; do
    if mark false <<<"$name"; then is "marked with \"$name\"" accepted refused; fi
  done
  if mark false </dev/null; then is 'marked by nobody' accepted refused; fi
  is 'not marked' "$(cat "$cfg")" "$before"
  mark false <<<yes || is 'mark' refused accepted
  mark false </dev/null || is 'second mark' refused accepted
  is 'marked, once' "$(grep -c '"roles/personal-machine.toml"' "$cfg")" 1

  # On, off and on: the backup goes on where it was, without a setup or a restore.
  mkdir -p "$home/.local/state/agent-backup"
  touch "$home/.local/state/agent-backup/restored"
  run work r8 backup
  if mark true </dev/null; then is 'off, nobody there' accepted refused; fi
  is 'off, nobody there: still marked' "$(grep -c personal-machine "$cfg")" 1
  printf '%s\n' "$before" >"$cfg"
  mark true </dev/null || is 'off, not marked' refused accepted
  is 'off, not marked' "$(cat "$cfg") $(grep -c 'no data was removed' "$tmp/work.log")" "$before 1"
  if task work r8 backup; then is 'off: backup' accepted refused; fi
  if task work r8 restore; then is 'off: restore' accepted refused; fi
  is 'off: data and snapshots stay' "$(cat "$home/$project/chat.jsonl") $(count r8 chats)" 'a chat 1'
  touch -t 202601010000 "$home/.local/state/agent-backup/"{host,last-success}
  mark false <<<yes || is 'on again' refused accepted
  check=true run work r8 status
  run work r8 backup
  is 'on again: same installation, not restored' "$(restic r8 snapshots --json | jq -r '[.[] | .hostname] | unique | length') $(grep -c . "$home/.local/state/agent-backup/host")" '1 1'

  # The same step with the role reaches 1Password's stand-in.
  rm -r "$home/.local"
  without_role bash "$home/step"
  is 'role: bootstrap asks 1Password' "$(grep -c '^op account list' "$home/calls")" 1
}

# Answers what `mise run personal --off` asks, on a terminal of its own.
cat >"$tmp/answer" <<'EOF'
import os, pty, signal, sys, time
answers = sys.argv[1].split(",")
pid, terminal = pty.fork()
if pid == 0:
    # A shell starts what runs in the background with this ignored.
    signal.signal(signal.SIGINT, signal.SIG_DFL)
    os.execv(sys.argv[2], sys.argv[2:])
text = b""
while True:
    try:
        chunk = os.read(terminal, 65536)
    except OSError:
        break
    if not chunk:
        break
    text += chunk
    os.write(1, chunk)
    if text.endswith((b"to stop: ", b"put it back: ")):
        text = b""
        answer = answers.pop(0) if answers else ""
        if answer == "hang up":
            os.close(terminal)
            os.waitpid(pid, 0)
            # What it started goes on for a moment, to put everything back.
            for _ in range(200):
                try:
                    os.killpg(pid, 0)
                except OSError:
                    break
                time.sleep(0.1)
            sys.exit(1)
        os.write(terminal, b"\x03" if answer == "interrupt" else answer.encode() + b"\n")
code = os.waitpid(pid, 0)[1]
sys.exit(os.WEXITSTATUS(code) if os.WIFEXITED(code) else 128 + os.WTERMSIG(code))
EOF

# A machine that is set up, with stand-ins for what is outside of its home. 1Password
# and the keychain have the made-up keys, restic goes to the repository of the test
# and has no network while ~/store/offline is there, ps shows ~/store/programs, and
# python3 runs ~/store/hook first.
personal_mac() {
  old_mac "$1"
  local home=$tmp/$1 python name
  local bin=$home/bin store=$home/store
  python=$(python3 -c 'import sys; print(sys.executable)')
  mkdir -p "$bin" "$store/op" "$store/keychain"
  new_repository "$2"
  echo "$tmp/$2" >"$store/repository"
  for name in sudo orca; do printf '#!/bin/sh\necho "%s $*" >>~/store/calls\nexit 1\n' "$name" >"$bin/$name"; done
  # shellcheck disable=SC2016 # for the stand-ins to expand
  {
    printf '#!/bin/sh\necho "$PPID 1 python3"\ncat ~/store/programs 2>/dev/null || true\n' >"$bin/ps"
    printf '#!/bin/sh\n[ ! -e ~/store/offline ] || { echo "no network" >&2; exit 1; }\nRESTIC_REPOSITORY=$(cat ~/store/repository)\nexport RESTIC_REPOSITORY\nexec "%s" "$@"\n' "$restic_dir/restic" >"$bin/restic"
    printf '#!/bin/bash\npython="%s"\n[ ! -e ~/store/hook ] || . ~/store/hook\nexec "$python" "$@"\n' "$python" >"$bin/python3"
    printf '#!/bin/bash\n[ "$1" = read ] || exit 1\ncat ~/store/op/"${2##*/}"\n' >"$bin/op"
    printf '#!/bin/bash\n[ "$1 $2 $5" != "config set --remove" ] || [ ! -e ~/store/kill-role ] || { rm ~/store/kill-role && kill -9 0; }\n# There is no configuration of mise here. tests/machine-config.sh has this command.\n[ "$1 $2" != "dotfiles unapply" ] || exit 0\nexec "%s" "$@"\n' "$tmp/bin/mise" >"$bin/mise"
  }
  cat >"$bin/security" <<'EOF'
#!/usr/bin/env bash
store=$HOME/store/keychain
case $1 in
-i) read -r _ _ _ _ _ account _ value && printf '%s\n' "$value" >"$store/$account" ;;
delete-generic-password)
  [ ! -e ~/store/kill-keychain ] || { rm ~/store/kill-keychain && kill -9 0; }
  rm "$store/$5"
  ;;
find-generic-password) cat "$store/$5" ;;
esac
EOF
  # shellcheck disable=SC2016 # for the stand-in to expand
  printf '#!/bin/sh\nif [ "$*" = list ]; then cat ~/store/services 2>/dev/null; exit; fi\necho "launchctl $*" >>~/store/calls\nexit 1\n' >"$bin/launchctl"
  chmod +x "$bin"/*
  echo https://r2.example.com >"$store/op/endpoint"
  echo b >"$store/op/bucket"
  echo made-up | tee "$store/op/access key id" "$store/op/secret access key" "$store/op/password" >"$store/keychain/password"
  echo s3:https://r2.example.com/b >"$store/keychain/repository"
  echo made-up | tee "$store/keychain/access-key-id" >"$store/keychain/secret-access-key"
  echo "$1-1" >"$home/.local/state/agent-backup/host"

  file "$home/$orca/agy-sessions/a b/brain/plan.md" plan
  file "$home/$orca/agy-sessions/a b/brain/shot.png" image
  file "$home/.claude-personal/file-history/one" 'on no list'
  ln -s "$home/.dotfiles/config.d" "$home/.claude-personal/skills"
  chat_with_images "$home/$project/images.jsonl"
  # A row that is only in the write-ahead log, as after a crash.
  sqlite3 "$home/$orca/bot-items.sqlite" "INSERT INTO t VALUES ('logged')" ".shell cp '$home/$orca/bot-items.sqlite' '$home/copy'; cp '$home/$orca/bot-items.sqlite-wal' '$home/copy-wal'"
  mv "$home/copy" "$home/$orca/bot-items.sqlite"
  mv "$home/copy-wal" "$home/$orca/bot-items.sqlite-wal"
}
# on_mac HOME COMMAND.. with nothing in the environment that leads elsewhere.
on_mac() {
  local home=$tmp/$1
  # From there, because mise reads the configuration of the directories above.
  (cd "$home" && env -i HOME="$home" TMPDIR="$home/tmp" MISE_TRUSTED_CONFIG_PATHS="$home" ${inside:+"$inside"} \
    PATH="$home/bin:$tmp/bin:$jq_dir:$sql_dir:/usr/bin:/bin:/usr/sbin:/sbin" "${@:2}") >"$home.log" 2>&1
}
# off HOME ANSWERS, separated by commas.
off() {
  (
    # shellcheck source=/dev/null
    ! grep -qs . "$tmp/$1/store/shell" || . "$tmp/$1/store/shell"
    on_mac "$1" usage_off=true "$python" "$tmp/answer" "$2" "$tmp/$1/.dotfiles/config.d/mise/tasks/personal"
  )
}
off_done() { off "$1" yes,remove || is "off: $1" "failed: $(cat "$tmp/$1.log")" ''; }
# The files of the applications without the databases, whose files sqlite3 rewrites, and
# the rows of those.
contents() {
  (
    cd "$tmp/$1"
    find .claude-personal .codex .orca .claude-work "$orca" ! -type d ! -name '*.sqlite*' ! -name '*.db' ! -name '*.db-*' -print0 | sort -z |
      while IFS= read -r -d '' name; do printf '%s %s\n' "$name" "$(readlink "$name" | sed "s|^$tmp/$1|~|" | grep . || cksum <"$name")"; done
    for name in "$orca/bot-items.sqlite" "$orca/agy-sessions/a b/conversations/c.db" .codex/state_5.sqlite; do
      [ ! -e "$name" ] || echo "$name $(rows "$name" 2>&1)"
    done
    jq -Rr 'scan("personal-machine")' .dotfiles/config.d/mise/config.local.toml
    ls store/keychain
    [ ! -e .local/state/agent-backup/restored ] || echo restored
    ls .local/state/agent-backup/removing 2>/dev/null || true
  )
}
tagged() { restic "$1" snapshots --json --tag off | jq length; }
python=$(python3 -c 'import sys; print(sys.executable)')

# On, off and on again.
off_and_on() {
  personal_mac mine r10
  local home=$tmp/mine before
  mkdir -p "$home/.orca/bots/two/.git"
  file "$home/.orca/bots/two/code" code
  mkdir -p "$home/.gemini/antigravity-cli" "$home/$orca/../Codex"
  before=$(contents mine)
  # Finder changes one during the backup, which is no reason to stop.
  # shellcheck disable=SC2016 # for the hook to expand
  echo '[ "$2" != read-back ] || touch ~/.orca/bots/one/.DS_Store' >"$home/store/hook"
  off_done mine
  rm "$home/store/hook" "$home/.orca/bots/one/.DS_Store"
  is 'off: files that stay' "$(cd "$home" && find .claude-personal .codex .orca "$orca" ! -type d | sort | tr '\n' ' ')" \
    ".claude-personal/.credentials.json .claude-personal/file-history/one $project/chat/subagents/agent.jsonl $project/chat/tool-results/result.txt .codex/auth.json .orca/bots/one/db.dump .orca/bots/two/code $orca/account.json.enc $orca/agy-sessions/a b/brain/shot.png "
  is 'off: work data' "$(cat "$home/.claude-work/projects/-work/chat.jsonl" "$home/.claude-work/history.jsonl" | tr '\n' ' ')" 'work chat work history '
  is 'off: copies of chats and databases' "$(find "$home/.cache/agent-backup" "$home/.local/state/agent-backup" -type f | sed 's|.*/||' | sort | tr '\n' ' ')" 'host left-behind lock removed.json '
  is 'off: keychain' "$(ls "$home/store/keychain")" ''
  is 'off: 1Password' "$(find "$home/store/op" -type f | wc -l | tr -d ' ')" 5
  is 'off: role' "$(grep -c personal-machine "$home/.dotfiles/config.d/mise/config.local.toml" || true)" 0
  is 'off: directories without a file' "$(ls -d "$home/.codex/sessions" "$home/.orca/bots/one" 2>/dev/null)" "$home/.orca/bots/one"
  is 'off: protected snapshots' "$(tagged r10)" 3
  local said
  # shellcheck disable=SC2088 # what is printed
  for said in 'lost for good' '/.claude-personal/.credentials.json' '/.codex/auth.json' 'file-history' "subagents' chats" 'git repository ~/.orca/bots/two' '~/.gemini/antigravity-cli, ~/Library/Application Support/Codex, ~/.claude-work' '~/.claude-personal/projects/\*/\*.jsonl'; do
    is "off: says $said" "$(grep -c "$said" "$home.log" | sed 's/^[1-9].*/yes/')" yes
  done
  if on_mac mine "$home/.dotfiles/config.d/mise/tasks/agent-backup/restore"; then is 'off: restore' accepted refused; fi

  # Another machine goes on, and the usual retention would drop the snapshots of chats.
  old_mac another-mac
  file "$tmp/another-mac/.codex/sessions/other.jsonl" 'of the other machine'
  run another-mac r10 backup
  # What that machine restores from here keeps its protection.
  run another-mac r10 restore "$(restic r10 snapshots --json --host mine-1 --tag notes,off | jq -r '.[0].id')"
  is 'off: restored on another machine, protected' "$(tagged r10)" 3
  restic r10 forget -q --host mine-1 --tag chats --keep-tag off --keep-last 1
  is 'off: protected from forget' "$(tagged r10)" 3

  # On, without a question, because all that is here stayed behind.
  on_mac mine usage_off=false "$home/.dotfiles/config.d/mise/tasks/personal" </dev/null || is 'on' "$(cat "$home.log")" ''
  touch "$home/store/offline"
  if on_mac mine usage_new_machine=true "$home/.dotfiles/config.d/mise/tasks/agent-backup/restore"; then is 'on, no network' accepted refused; fi
  rm "$home/store/offline"
  is 'on, no network: protected' "$(tagged r10)" 3
  on_mac mine usage_new_machine=true "$home/.dotfiles/config.d/mise/tasks/agent-backup/restore" || is 'on: restore' "$(cat "$home.log")" ''
  # What differs is the chat with images, and the link that upd makes.
  is 'on: all is back' "$(contents mine | grep -v 'images.jsonl\|/skills ')" "$(grep -v 'images.jsonl\|/skills ' <<<"$before")"
  is 'on: chat without images' "$(head -n 1 "$home/$project/images.jsonl" | jq -r .uuid)" ü
  is 'on: nothing of the other machine' "$(ls "$home/.codex/sessions/other.jsonl" 2>/dev/null || true)" ''
  is 'on: the usual retention again' "$(tagged r10)" 0
  on_mac mine "$home/.dotfiles/config.d/mise/tasks/agent-backup/backup" || is 'on: backup' "$(cat "$home.log")" ''
  is 'on: same installation' "$(cat "$home/.local/state/agent-backup/host")" mine-1

  # Off again, then data that came from elsewhere: it is asked about, and not mixed.
  off_done mine
  file "$home/.codex/sessions/new.jsonl" 'made for work'
  if on_mac mine usage_off=false "$home/.dotfiles/config.d/mise/tasks/personal" </dev/null; then is 'on, with new data' accepted refused; fi
  is 'on, with new data: role' "$(grep -c personal-machine "$home/.dotfiles/config.d/mise/config.local.toml" || true)" 0
  on_mac mine usage_off=false "$home/.dotfiles/config.d/mise/tasks/personal" <<<yes || is 'on, with an answer' refused accepted
  if on_mac mine usage_new_machine=true "$home/.dotfiles/config.d/mise/tasks/agent-backup/restore"; then is 'on, with new data: restored by itself' accepted refused; fi
  is 'on, with new data: not connected' "$(ls "$home/store/keychain")" ''
  rm "$home/.codex/sessions/new.jsonl"
  # Off before anything was restored: only the mark goes, and the snapshots stay.
  off mine '' || is 'off, nothing restored' "$(cat "$home.log")" ''
  is 'off, nothing restored: protected' "$(tagged r10) $(grep -c personal-machine "$home/.dotfiles/config.d/mise/config.local.toml" || true)" '3 0'
  is 'programs that must not run' "$(cat "$home/store/calls" 2>/dev/null || true)" ''
}

# After a removal, a set whose snapshot lost its tag or is gone.
off_incomplete() {
  personal_mac lacking r14
  local home=$tmp/lacking before task=$tmp/lacking/.dotfiles/config.d/mise/tasks
  before=$(contents lacking | grep -v 'images.jsonl\|/skills ')
  on_mac lacking "$task/agent-backup/backup" || is 'incomplete: backup' "$(cat "$home.log")" ''
  off_done lacking
  on_mac lacking usage_off=false "$task/personal" </dev/null || is 'incomplete: on' "$(cat "$home.log")" ''
  copy_of lacking earlier
  copy_of lacking gone
  back() {
    on_mac "$1" usage_new_machine=true "$tmp/$1/.dotfiles/config.d/mise/tasks/agent-backup/restore" || is "$1: restore" "$(cat "$tmp/$1.log")" ''
    is "$1: all is back" "$(contents "$1" | grep -v 'images.jsonl\|/skills ')" "$before"
    is "$1: the usual retention again" "$(tagged "$2")" 0
  }

  # The tag is gone, which gives the snapshot another ID.
  restic r14 tag -q --remove off "$(restic r14 snapshots --json --tag notes,off | jq -r '.[0].id')"
  is 'no tag' "$(tagged r14)" 2
  back lacking r14
  is 'no tag: from the same snapshot' "$(grep -c 'is gone' "$home.log")" 0

  # The snapshot is gone, and the one before it is there.
  restic earlier.repository forget -q "$(restic earlier.repository snapshots --json --tag notes,off | jq -r '.[0].id')"
  back earlier earlier.repository
  is 'earlier: said' "$(grep -c 'the snapshot of notes from the removal is gone' "$tmp/earlier.log")" 1

  # There is only one of another machine, which is not what was removed.
  # shellcheck disable=SC2046 # a list of IDs
  restic gone.repository forget -q $(restic gone.repository snapshots --json --tag notes | jq -r '.[].id')
  old_mac other-notes
  run other-notes gone.repository backup
  if on_mac gone "$tmp/gone/.dotfiles/config.d/mise/tasks/agent-backup/restore"; then is 'gone' accepted refused; fi
  is 'gone: said' "$(grep -c "the backup has no notes of the removal" "$tmp/gone.log")" 1
  is 'gone: nothing restored' "$(ls "$tmp/gone/.codex/sessions" "$tmp/gone/.local/state/agent-backup/restored" 2>/dev/null || true)" ''
  is 'gone: protected' "$(tagged gone.repository)" 2
  on_mac gone usage_without=notes "$tmp/gone/.dotfiles/config.d/mise/tasks/agent-backup/restore" || is 'without notes' "$(cat "$tmp/gone.log")" ''
  is 'without notes: the rest' "$(cat "$tmp/gone/.codex/sessions/2026/rollout.jsonl") $(ls "$tmp/gone/.orca/bots/one/MEMORY.md" 2>/dev/null)" 'session '

  # The nightly job waited for a removal, which took the role away.
  # shellcheck disable=SC2016 # for the stand-ins to expand
  {
    printf '#!/bin/sh\necho "include = []" >~/.dotfiles/config.d/mise/config.local.toml\nexec ~/.dotfiles/config.d/mise/tasks/agent-backup/backup\n' >"$home/bin/caffeinate"
    printf '#!/bin/sh\necho "osascript $*" >>~/store/calls\n' >"$home/bin/osascript"
  }
  chmod +x "$home/bin/caffeinate" "$home/bin/osascript"
  on_mac lacking "$home/.dotfiles/config.d/agent-backup/nightly" || is 'nightly after a removal' "$(cat "$home.log")" ''
  is 'nightly after a removal: no notification' "$(cat "$home/store/calls" 2>/dev/null || true)" ''
  # What cannot be told is not the same as no role.
  echo 'include = [' >"$home/.dotfiles/config.d/mise/config.local.toml"
  on_mac lacking "$home/.dotfiles/config.d/agent-backup/nightly" || is 'nightly, unreadable' "$(cat "$home.log")" ''
  is 'nightly, unreadable: notification' "$(grep -c 'could not be checked' "$home/store/calls")" 1
  if off lacking yes,remove; then is 'off, unreadable' accepted refused; fi
  is 'off, unreadable: said' "$(grep -c 'could not be checked' "$home.log")" 1
  rm "$home/store/calls"
  printf '#!/bin/sh\necho "mise is broken" >&2\nexit 1\n' >"$home/bin/mise"
  on_mac lacking "$home/.dotfiles/config.d/agent-backup/nightly" || is 'nightly, broken mise' "$(cat "$home.log")" ''
  is 'nightly, broken mise: notification' "$(grep -c 'mise is broken' "$home/store/calls")" 1
}

# damaged NAME SHELL MESSAGE: after a removal, SHELL is run on what the machine knows of
# it. Nothing is restored by itself then, and all of it can be restored by name.
damaged() {
  local mac=damaged-$1 restore state
  copy_of damaged "$mac"
  state=$tmp/$mac/.local/state/agent-backup
  restore=$tmp/$mac/.dotfiles/config.d/mise/tasks/agent-backup/restore
  (cd "$state" && eval "$2")
  local before
  before=$(contents "$mac")
  local new
  for new in true false; do
    # Without left-behind, what stayed counts as data that is here already.
    if [ "$1 $new" = 'both-gone true' ]; then
      if on_mac "$mac" usage_new_machine=true "$restore"; then is "$1: restore" accepted refused; fi
      is "$1: by itself" "$(grep -c 'has agent data already' "$tmp/$mac.log")" 1
      continue
    fi
    if on_mac "$mac" usage_new_machine="$new" "$restore"; then is "$1: restore" accepted refused; fi
    is "$1: said" "$(grep -c "$3" "$tmp/$mac.log") $(grep -c 'restore --removal NAME' "$tmp/$mac.log")" '1 1'
    is "$1: nothing restored" "$(contents "$mac" | grep -vE '^(access-key-id|password|repository|secret-access-key)$')" "$before"
    is "$1: protected" "$(tagged "$mac.repository")" 3
  done
  # A backup does not end the protection either.
  on_mac "$mac" "${restore%restore}backup" || true
  is "$1: protected after a backup" "$(tagged "$mac.repository")" 3
  on_mac "$mac" usage_removal=list "$restore" || is "$1: list" "$(cat "$tmp/$mac.log")" ''
  is "$1: list" "$(grep -c "$damaged_name of damaged-1: chats, databases, notes" "$tmp/$mac.log")" 1
  on_mac "$mac" usage_removal="$damaged_name" "$restore" || is "$1: by name" "$(cat "$tmp/$mac.log")" ''
  is "$1: by name: all is back" "$(contents "$mac" | grep -v 'images.jsonl\|/skills ')" "$damaged_before"
  is "$1: by name: protection" "$(tagged "$mac.repository")" 0
}
off_damaged() {
  personal_mac damaged r15
  local home=$tmp/damaged mac state
  damaged_before=$(contents damaged | grep -v 'images.jsonl\|/skills ')
  off_done damaged
  on_mac damaged usage_off=false "$home/.dotfiles/config.d/mise/tasks/personal" </dev/null || is 'damaged: on' "$(cat "$home.log")" ''
  damaged_name=$(jq -r .removal "$home/.local/state/agent-backup/removed.json")
  is 'record' "$(jq -c '.sets | map_values(.id | length)' "$home/.local/state/agent-backup/removed.json")" '{"notes":64,"chats":64,"databases":64}'

  each damaged missing 'rm removed.json' 'is missing'
  each damaged empty ': >removed.json' 'is damaged'
  each damaged truncated 'head -c 150 removed.json >x; mv x removed.json' 'is damaged'
  each damaged malformed 'jq "del(.sets.chats)" removed.json >x; mv x removed.json' 'is damaged'
  each damaged wrong-id 'jq ".sets.chats.id = \"1\"" removed.json >x; mv x removed.json' 'is damaged'
  each damaged lacks-a-set 'jq ".sets.databases = null" removed.json >x; mv x removed.json' 'lacks the databases'
  each damaged both-gone 'rm removed.json left-behind' 'the record of it is gone'
  each_done

  # The whole directory is gone, so this is a new machine for the backup. It gets the
  # newest of everything, and the protection stays.
  copy_of damaged lost
  rm -r "$tmp/lost/.local/state/agent-backup"
  if on_mac lost usage_new_machine=true "$tmp/lost/.dotfiles/config.d/mise/tasks/agent-backup/restore"; then is 'lost state: by itself' accepted refused; fi
  on_mac lost "$tmp/lost/.dotfiles/config.d/mise/tasks/agent-backup/restore" || is 'lost state' "$(cat "$tmp/lost.log")" ''
  is 'lost state: all is back' "$(contents lost | grep -v 'images.jsonl\|/skills ')" "$damaged_before"
  is 'lost state: said' "$(grep -c "$damaged_name of damaged-1: chats, databases, notes" "$tmp/lost.log")" 1
  on_mac lost "$tmp/lost/.dotfiles/config.d/mise/tasks/agent-backup/backup" || is 'lost state: backup' "$(cat "$tmp/lost.log")" ''
  is 'lost state: protected' "$(tagged lost.repository)" 3
  # As docs/agent-backup.md says.
  restic lost.repository tag -q --remove off --tag "$damaged_name"
  is 'lost state: protection ended by hand' "$(tagged lost.repository)" 0

  # An attempt that was given up without a network, before a restore by name.
  copy_of damaged waiting
  restic waiting.repository tag -q --add off,off-2026-01-01T000000Z "$(restic waiting.repository backup -q --json --host damaged-1 --tag chats "$tmp/answer" | jq -r 'select(.message_type == "summary").snapshot_id')"
  is 'waiting: protected' "$(tagged waiting.repository)" 4
  echo 'off-2026-01-01T000000Z chats' >"$tmp/waiting/.local/state/agent-backup/unprotect"
  on_mac waiting usage_removal="$damaged_name" "$tmp/waiting/.dotfiles/config.d/mise/tasks/agent-backup/restore" || is 'waiting: restore' "$(cat "$tmp/waiting.log")" ''
  is 'waiting: protection of both ended' "$(tagged waiting.repository)" 0

  # A set that is given up stays in the backup, also after later backups and removals.
  copy_of damaged part
  mac=$tmp/part/.dotfiles/config.d/mise/tasks/agent-backup
  if on_mac part usage_without=chat "$mac/restore"; then is 'without an unknown set' accepted refused; fi
  on_mac part usage_without='chats' "$mac/restore" || is 'without chats' "$(cat "$tmp/part.log")" ''
  is 'without chats: said' "$(grep -c "not restored: chats. .* part of $damaged_name" "$tmp/part.log")" 1
  is 'without chats: restored' "$(ls "$tmp/part/.orca/bots/one/MEMORY.md" "$tmp/part/$project/chat.jsonl" 2>/dev/null)" "$tmp/part/.orca/bots/one/MEMORY.md"
  file "$tmp/part/.codex/sessions/later.jsonl" later
  on_mac part "$mac/backup" || is 'without chats: backup' "$(cat "$tmp/part.log")" ''
  is 'without chats: protected' "$(restic part.repository snapshots --json --tag off | jq -c 'map(.tags[0])')" '["chats"]'
  off_done part
  is 'without chats, off again: protected' "$(tagged part.repository)" 4
  on_mac part usage_off=false "${mac%/agent-backup}/personal" </dev/null || is 'without chats: on' "$(cat "$tmp/part.log")" ''
  on_mac part "$mac/restore" || is 'without chats: restore' "$(cat "$tmp/part.log")" ''
  is 'without chats, on again' "$(cat "$tmp/part/.codex/sessions/later.jsonl") $(tagged part.repository)" 'later 1'
}

# copy_of FROM NAME: a machine and its repository, copied, so that cases can run at the
# same time.
copy_of() {
  cp -pR "$tmp/$1" "$tmp/$2"
  cp -pR "$(cat "$tmp/$1/store/repository")" "$tmp/$2.repository"
  echo "$tmp/$2.repository" >"$tmp/$2/store/repository"
  ln -sfn "$tmp/$2/.dotfiles/config.d" "$tmp/$2/.claude-personal/skills"
}
cases=()
# each FUNCTION ARGUMENT..: runs it beside the others, four at a time.
each() {
  (
    status=0
    "$@"
    exit "$status"
  ) &
  cases+=($!)
  [ "${#cases[@]}" -lt 4 ] || each_done
}
each_done() {
  local case
  for case in ${cases[@]+"${cases[@]}"}; do wait "$case" || status=1; done
  cases=()
}

# refused MACHINE NAME ANSWERS MESSAGE [SHELL]: what must stop it leaves all as it was.
# SHELL is run in the home before.
refused() {
  local mac=$1-${2//[^a-z]/-} before protection
  copy_of "$1" "$mac"
  [ -z "${5:-}" ] || (cd "$tmp/$mac" && HOME=$tmp/$mac && eval "$5")
  before=$(contents "$mac")
  if off "$mac" "$3"; then is "$2" accepted refused; fi
  is "$2: said" "$(grep -c "$4" "$tmp/$mac.log" | sed 's/^[1-9].*/yes/')" yes
  is "$2: nothing changed" "$(contents "$mac")" "$before"
  [ -e "$tmp/$mac/store/offline" ] && return
  protection=$(tagged "$mac.repository")
  is "$2: protection" "$protection" 0
  case $2 in before:*) is "$2: snapshots" "$(restic "$mac.repository" snapshots --json | jq length)" 0 ;; esac
}
# shellcheck disable=SC2016 # for the hooks to expand
off_refused() {
  personal_mac refused r11
  local home=$tmp/refused
  if on_mac refused usage_off=true "$home/.dotfiles/config.d/mise/tasks/personal" <<<$'yes\nremove'; then is 'nobody there' accepted refused; fi
  is 'nobody there: said' "$(grep -c 'nobody is there' "$home.log")" 1

  inside=ORCA_TERMINAL_HANDLE=x each refused refused 'before: inside Orca' yes,remove 'ordinary terminal'
  inside=CLAUDECODE=1 each refused refused 'before: inside Claude Code' yes,remove 'ordinary terminal'
  each refused refused 'before: Orca runs' yes,remove 'close these first: Orca (77)' \
    'echo "77 1 /Applications/Orca.app/Contents/MacOS/Orca" >store/programs'
  each refused refused 'before: terminals of Orca run' yes,remove 'launchctl bootout gui/[0-9]*/com.stablyai.orca.terminal.x.v77' \
    'echo "79 1 /Applications/Orca.app/Contents/MacOS/orca-provider-exec" >store/programs; printf "79\t0\tcom.stablyai.orca.terminal.x.v77\n-\t0\tcom.stablyai.orca.terminal.x.v55\n" >store/services'
  each refused refused 'before: Codex runs' yes,remove 'close these first: codex (78)' 'echo "78 1 codex" >store/programs'
  each refused refused 'before: no keys' yes,remove 'not set up on this machine' 'rm store/keychain/*'
  each refused refused 'before: never set up' yes,remove 'not set up on this machine' 'rm store/keychain/* .local/state/agent-backup/*'
  each refused refused 'before: not restored in full' yes,remove 'not restored here in full' 'rm .local/state/agent-backup/restored'
  each refused refused 'before: not restored, by hand' yes,remove 'take only the mark away' 'rm .local/state/agent-backup/restored'
  each refused refused 'before: no network' yes,remove 'cannot be reached' 'touch store/offline'
  each refused refused 'before: first answer' no 'nothing was removed'
  each refused refused 'before: first answer, interrupted' interrupt 'lost for good'
  each refused refused 'last answer' yes,yes 'nothing was removed'
  each refused refused 'last answer, interrupted' yes,interrupt 'nothing was removed'
  each refused refused 'last answer, terminal closed' 'yes,hang up' 'Everything is in the backup'

  # What goes wrong after the backup. The hook runs before a step.
  each refused refused 'agent opened during the backup' yes,remove 'close these first: claude (80)' \
    'echo "[ \"\$2\" != read-back ] || echo 80 1 claude >~/store/programs" >store/hook'
  each refused refused 'open file' yes,remove 'has history.jsonl open' \
    'echo "[ \"\$2\" != read-back ] || { sleep 20 3>>~/.claude-personal/history.jsonl >/dev/null 2>&1 </dev/null & }" >store/hook'
  each refused refused 'open file, moved' yes,remove 'has history.jsonl open' \
    'echo "[ \"\$2\" != compare ] || { sleep 20 3>>\$(echo ~/.local/state/agent-backup/removing/*)/home/.claude-personal/history.jsonl >/dev/null 2>&1 </dev/null & }" >store/hook'
  each refused refused 'damaged backup' yes,remove 'could not be read back' \
    'echo "[ \"\$2\" != read-back ] || for pack in \$(cat ~/store/repository)/data/*/*; do chmod 600 \$pack; dd if=/dev/zero of=\$pack bs=1 count=40 conv=notrunc 2>/dev/null; done" >store/hook'
  each refused refused 'link to a directory' yes,remove 'sessions is a link' \
    'mv .codex/sessions elsewhere; ln -s ../elsewhere .codex/sessions'
  # A file may have 1 MB, so there is no room for a copy of the database.
  local large='sqlite3 .codex/state_5.sqlite "CREATE TABLE large (v); INSERT INTO large VALUES (zeroblob(3000000))"'
  each refused refused 'full disk at the backup' yes,remove 'could not be copied' "$large"'
    echo "ulimit -f 2000" >store/shell'
  each refused refused 'full disk at the comparison' yes,remove 'nothing was removed' "$large"'
    echo "[ \"\$2\" != compare ] || ulimit -f 2000" >store/hook'
  local step
  for step in read-back move unchanged; do
    each refused refused "no network from $step on" yes,remove 'nothing was removed' \
      "echo '[ \"\$2\" != $step ] || touch ~/store/offline' >store/hook"
  done
  each_done

  # Its protection could not be ended without a network. The next backup does it.
  home=$tmp/refused-no-network-from-unchanged-on
  rm "$home/store/offline" "$home/store/hook"
  is 'given up: protection' "$(tagged refused-no-network-from-unchanged-on.repository)" 3
  on_mac refused-no-network-from-unchanged-on "$home/.dotfiles/config.d/mise/tasks/agent-backup/backup" || is 'given up: backup' "$(cat "$home.log")" ''
  is 'given up: no protection' "$(tagged refused-no-network-from-unchanged-on.repository)" 0
}

# Each kind of file changes between the backup and the removal, and a new one comes.
changed() {
  local mac=changed-$1-$2 expected
  copy_of changed "$mac"
  copy_of changed "$mac-expected"
  (cd "$tmp/$mac-expected" && HOME=$tmp/$mac-expected && eval "$3")
  expected=$(contents "$mac-expected")
  # After the move, as by a program that had the file open before.
  printf 'cd ~/.local/state/agent-backup/removing/*/home 2>/dev/null || cd ~\n%s\ncd ~\n' "$3" >"$tmp/$mac/store/change"
  # shellcheck disable=SC2016 # for the hook to expand
  printf '[ "$2" != %s ] || . ~/store/change\n' "$2" >"$tmp/$mac/store/hook"
  if off "$mac" yes,remove; then is "before $2: $3" accepted refused; fi
  is "before $2: $3: said" "$(grep -c 'since the backup' "$tmp/$mac.log" | sed 's/^[1-9].*/yes/')" yes
  is "before $2: $3: all is there" "$(contents "$mac")" "$expected"
}
off_changed() {
  personal_mac changed r12
  local step
  for step in read-back compare unchanged; do
    each changed chat "$step" "echo more >>'$project/chat.jsonl'"
    each changed memory "$step" 'echo more >>.orca/bots/one/MEMORY.md'
    each changed link "$step" 'ln -sf elsewhere .orca/bots/one/link.md'
    each changed database "$step" "sqlite3 '$orca/bot-items.sqlite' \"INSERT INTO t VALUES ('more')\""
    each changed new "$step" 'echo new >~/.codex/sessions/new.jsonl'
  done
  each_done
}

# Killed at each step, or at a call in it. Before the last answer the next run puts all
# back, and after it the next run goes on.
killed_at() {
  local mac=cut-${1//:/-} at=$1 home step function number
  home=$tmp/$mac
  copy_of cut "$mac"
  # shellcheck disable=SC2016 # for the hook to expand
  case $at in
  keychain | role) touch "$home/store/kill-$at" ;;
  *:*:*) IFS=: read -r step function number <<<"$at" && printf '[ "$2" != %s ] || set -- "%s" %s %s "$@"\n' "$step" "$tmp/kill-at" "$function" "$number" >"$home/store/hook" ;;
  *) printf '[ "$2" != %s ] || kill -9 0\n' "$at" >"$home/store/hook" ;;
  esac
  local answers=yes,remove code=0
  [ "${at%%:*}" != back ] || answers=yes,no
  off "$mac" "$answers" || code=$?
  is "killed at $at" "$code" 137
  rm -f "$home/store/hook"
  if [ "$2" = finished ]; then
    off "$mac" '' || is "killed at $at: next run" "$(cat "$home.log")" ''
    is "killed at $at: finished" "$(contents "$mac")" "$3"
    is "killed at $at: protection" "$(tagged "$mac.repository")" 3
    return
  fi
  if [ -n "$(ls "$home/.local/state/agent-backup/removing" 2>/dev/null)" ]; then
    for step in backup restore; do
      if on_mac "$mac" "$home/.dotfiles/config.d/mise/tasks/agent-backup/$step"; then is "killed at $at: $step" accepted refused; fi
    done
    is "killed at $at: status" "$(on_mac "$mac" usage_check=true "$home/.dotfiles/config.d/mise/tasks/agent-backup/status" || grep -c 'was interrupted' "$home.log")" 1
  fi
  if off "$mac" no; then is "killed at $at: first answer" accepted refused; fi
  is "killed at $at: all is back" "$(contents "$mac")" "$3"
  # The last one is between the list of what loses its protection and the confirmation.
  case $at in compare | record | confirm)
    on_mac "$mac" "$home/.dotfiles/config.d/mise/tasks/agent-backup/backup" || is "killed at $at: backup" "$(cat "$home.log")" ''
    is "killed at $at: no protection" "$(tagged "$mac.repository")" 0
    ;;
  esac
}
off_killed() {
  personal_mac cut r13
  local home before after at
  cat >"$tmp/kill-at" <<'PYTHON'
# kill-at FUNCTION N SCRIPT ARGUMENT..: kills the whole group at the Nth call.
import os, runpy, sys
name, left, function = sys.argv[1], int(sys.argv[2]), getattr(os, sys.argv[1])
def counted(*arguments, **options):
    global left
    left -= 1
    if left == 0:
        os.kill(0, 9)
    return function(*arguments, **options)
setattr(os, name, counted)
sys.argv = sys.argv[3:]
runpy.run_path(sys.argv[0], run_name="__main__")
PYTHON
  before=$(contents cut)
  copy_of cut finished
  off_done finished
  after=$(contents finished)
  for at in now read-back read-back:replace:1 read-back:replace:2 move move:rename:1 move:rename:4 compare left unchanged record record:replace:1 confirm back:rename:3 back:unlink:9 back:rmdir:2; do
    each killed_at "$at" back "$before"
  done
  for at in delete delete:replace:1 delete:unlink:1 delete:unlink:4 delete:rmdir:2 keychain role; do
    each killed_at "$at" finished "$after"
  done
  each_done
  home=$tmp/cut-delete-unlink-4
  on_mac cut-delete-unlink-4 usage_off=false "$home/.dotfiles/config.d/mise/tasks/personal" </dev/null || is 'after a kill: on' "$(cat "$home.log")" ''
  on_mac cut-delete-unlink-4 "$home/.dotfiles/config.d/mise/tasks/agent-backup/restore" || is 'after a kill: restore' "$(cat "$home.log")" ''
  is 'after a kill: all is back' "$(contents cut-delete-unlink-4 | grep -v 'images.jsonl\|/skills ')" "$(grep -v 'images.jsonl\|/skills ' <<<"$before")"
}

# They share nothing, so they run at the same time. Arguments name the only ones to run.
[ $# -gt 0 ] || set -- repeated new_machine empty_machine busy failures setup no_role killed off_and_on off_refused off_changed off_killed off_incomplete off_damaged
for group in "$@"; do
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
