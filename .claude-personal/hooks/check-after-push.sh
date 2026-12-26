#!/usr/bin/env bash
# PostToolUse(Bash), asyncRewake: after a push, runs the repository's `check` or
# `test` mise task in the background. Exit 2 wakes Claude with the output, so a
# pass says nothing. A newer push from the same checkout replaces the run, and a
# commit already checked is not checked again.
set -uo pipefail

input=$(cat)
cmd=$(jq -r '.tool_input.command // ""' <<<"$input")
dir=$(jq -r '.cwd // ""' <<<"$input")
grep -Eq '(^|[;&|([:space:]])git( +-C +[^ ]+)? +push([[:space:]]|$)' <<<"$cmd" || exit 0

# `cd X && git push` and `git -C X push` push from X, not from the session's
# directory.
named=$(grep -Eo '(^|[;&|([:space:]])(cd|git +-C) +[^;&|[:space:]]+' <<<"${cmd%%push*}" | tail -1 | sed -E "s/.*(cd|-C) +//; s/[\"']//g")
case $named in
"~"*) dir=$HOME${named#\~} ;;
/*) dir=$named ;;
?*) dir=$dir/$named ;;
esac

if ! root=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null); then
  echo "No checks ran after this push: its checkout could not be read from the command. Run the repository's checks in the background." >&2
  exit 2
fi
cd "$root" || exit 0
head=$(git rev-parse HEAD)
# Nothing to check unless the push landed.
[ -n "$(git for-each-ref --points-at HEAD refs/remotes)" ] || exit 0

tasks=$(mise tasks ls --local --no-header 2>/dev/null | awk '{print $1}')
for task in check test ""; do
  grep -qx "$task" <<<"$tasks" && break
done
[ -n "$task" ] || exit 0

state=${XDG_STATE_HOME:-$HOME/.local/state}/claude-checks
mkdir -p "$state"
key=$state/$(shasum <<<"$root" | cut -c1-16)
[ "$head" = "$(cat "$key.head" 2>/dev/null)" ] && exit 0
old=$(cat "$key.pid" 2>/dev/null)
# The pid may have been reused since.
case $(ps -o command= -p "${old:-0}" 2>/dev/null) in
*"mise run"*) kill -TERM -- "-$old" 2>/dev/null ;;
esac
echo "$head" >"$key.head"

# Its own process group, so that a newer push can stop everything it started.
set -m
nice -n 10 mise run "$task" >"$key.log" 2>&1 &
pid=$!
echo "$pid" >"$key.pid"
trap 'kill -TERM -- "-$pid" 2>/dev/null; exit 0' TERM INT
wait "$pid"
status=$?

[ "$head" = "$(cat "$key.head")" ] || exit 0
[ "$status" -eq 0 ] && exit 0
{
  echo "\`mise run $task\` failed in $root after the push of ${head:0:9}. It ran in the working tree, so later edits may be the cause. Fix it forward. Full output: $key.log"
  tail -n 60 "$key.log"
} >&2
exit 2
