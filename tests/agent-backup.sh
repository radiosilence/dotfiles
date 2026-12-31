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
  restic r1 init -q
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
  restic r2 init -q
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
  restic r3 init -q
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
  restic r5 dump --tag databases latest /.local/state/agent-backup/databases/.codex/state_5.sqlite >"$copy"
  is 'copy of a busy database' "$(sqlite3 "$copy" 'PRAGMA integrity_check') $(($(rows "$copy") > 200000))" 'ok 1'
}

failures() {
  restic r6 init -q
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
  restic r9 init -q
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
  restic r8 init -q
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
    env -i HOME="$home" TMPDIR="$home/tmp" PATH="$home/bin:$tmp/bin:$jq_dir:/usr/bin:/bin:/usr/sbin:/sbin" \
      usage_jaritanet=/nowhere usage_check=false "$@" >"$tmp/work.log" 2>&1 </dev/null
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
  mark true </dev/null || is 'mark taken away' refused accepted
  is 'mark taken away' "$(cat "$cfg")" "$before"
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

# They share nothing, so they run at the same time.
for group in repeated new_machine empty_machine busy failures setup no_role killed; do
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
