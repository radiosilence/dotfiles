#!/usr/bin/env bash
# WorktreeRemove: removes a worktree that worktree-create.sh made. Claude Code
# asks before this runs on uncommitted changes. The branch goes too when origin
# has its commits, and stays when they exist nowhere else.
set -euo pipefail

path=$(jq -r '.worktree_path')
[ -e "$path/.git" ] || exit 0
common=$(git -C "$path" rev-parse --path-format=absolute --git-common-dir)
branch=$(git -C "$path" symbolic-ref --quiet --short HEAD || true)

git --git-dir="$common" worktree remove --force "$path" >&2
[ -n "$branch" ] || exit 0
if [ -z "$(git --git-dir="$common" rev-list --max-count=1 "$branch" --not --remotes=origin)" ]; then
  git --git-dir="$common" branch -D "$branch" >&2
else
  echo "kept branch $branch, which has commits that are not on origin" >&2
fi
