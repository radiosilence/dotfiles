#!/usr/bin/env bash
# WorktreeCreate: puts Claude Code's worktrees where grove puts its own,
# <parent>/worktrees/<repo>/<name>, instead of .claude/worktrees inside the
# checkout. The last line of stdout is the path Claude Code moves to.
set -euo pipefail

input=$(cat)
name=$(jq -r '.name' <<<"$input")
cd "$(jq -r '.cwd' <<<"$input")"

common=$(git rev-parse --path-format=absolute --git-common-dir)
main=${common%/.git}
[ "$main" != "$common" ] || main=$(git rev-parse --show-toplevel)
trees=$(dirname "$main")/worktrees/$(basename "$main")
path=$trees/$name

if [ -e "$path/.git" ]; then
  echo "$path"
  exit 0
fi

# Claude Code leaves a subagent's worktree behind when a hook made it. Those a
# day old go, unless they hold changes or commits that origin does not have.
if [ -d "$trees" ]; then
  find "$trees" -mindepth 1 -maxdepth 1 -name 'agent-*' -mtime +0 | while read -r old; do
    [ -z "$(git -C "$old" status --porcelain 2>&1)" ] || continue
    [ -z "$(git -C "$old" rev-list --max-count=1 HEAD --not --remotes=origin 2>&1)" ] || continue
    jq -n --arg path "$old" '{worktree_path: $path}' | bash "$(dirname "$0")/worktree-remove.sh" >&2 || true
  done
fi

git fetch --quiet origin >&2 || echo "fetch failed; using the last fetched origin" >&2
if git show-ref --verify --quiet "refs/heads/$name"; then
  git worktree add "$path" "$name" >&2
elif git show-ref --verify --quiet "refs/remotes/origin/$name"; then
  git worktree add --track -b "$name" "$path" "origin/$name" >&2
else
  base=$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD || echo HEAD)
  git worktree add --no-track -b "$name" "$path" "$base" >&2
fi
echo "$path"
