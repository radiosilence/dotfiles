---
name: cross-review
description: Have a change reviewed by a different model, fix what it finds, and merge it once it passes. The reviewer is a read-only Orca worker whose findings come back to this chat by themselves. Use when the user or a CLAUDE.md says "get it reviewed", "passing review", "get it passing review and automerged" or "automerge", says "/cross-review", or asks for Astra or Neon to review a pull request or branch.
argument-hint: "[astra|neon|both] [pull request, default the current branch's]"
---

This session owns the change from review to merge. Another model reads it, because the one that wrote it repeats its own blind spots.

## Choose the reviewer

- **Astra** is the newest `astra` model in `orca agent models --agent codex`.
- **Neon** is the newest `neon` model in `orca agent models --agent antigravity`, leaving out the orchestrators.

Use what the user named. Otherwise use Astra, and both for a risky change: security, migrations, workflow files, releases or a large feature.

The model that wrote the change, normally this session's, does not review it, even if the user named it. Use the other one, with a fresh Claude session (`--agent claude`) as the second where two are needed.

If a reviewer is signed out, out of quota or missing, at the start or part way through, use the other one, then a fresh Claude session. That is the last resort, so it may review a change Claude wrote. Say which was used and why.

Outside Orca (`ORCA_TERMINAL_HANDLE` is not set), run `/code-review` on the pull request instead of starting a worker, and go on to the findings. An agent without that skill says it cannot get a review and leaves the pull request open.

## Start it

Load the `orchestration` skill first. Its guide matches the installed Orca, so it wins where a command here differs.

1. Push the branch, and open its pull request if it has none.
2. Write the brief to a file outside the checkout and start the reviewer in its own worktree. Start two from one shell command.

   ```sh
   orca orchestration worker-start --environment local --agent <agent> --model <id> --effort high \
     --worktree new-child --name review-<number>-<reviewer> --base-branch origin/<branch> --setup skip \
     --spec-file <brief>
   ```

3. End the turn. Orca wakes this chat with the report, so do not poll, sleep or read the worker's output. With two reviewers, end the turn again after the first report, so that one push answers both.

The brief stands on its own:

- The pull request, its base, the full SHA to review, and `git diff origin/<base>...<sha>` to read it.
- What the change is for, and the pull request's description in full, so that the reviewer need not call GitHub.
- To read the repository's `CLAUDE.md`, which Codex and Antigravity do not load by themselves.
- What to look for: bugs, security holes, data loss, failure paths, and documentation or comments that the code contradicts. Name the parts you are least sure of.
- It is read only: no edits, commits, pushes, merges, GitHub comments, builds or tests, and no agents of its own. `git fetch` and `git switch --detach <sha>` are the only commands that may change its worktree.
- The report is the body of `worker_done`, sent with `--body-file`, and is the whole list rather than a summary. It starts with `PASS` or `BLOCKING` and the SHA. Each finding has a severity (blocking or minor), the file and line, the input or state that goes wrong and what then happens, and what was read to confirm it.

## Settle the findings

Check each finding against the code before acting on it. Fix the real ones in one push, minor ones included, then send the same reviewer the next round and end the turn:

```sh
orca orchestration send --to dispatch:<dispatch_id> --subject 'Review <sha>' --body-file <file>
```

Give it the new SHA, what each fix does, and each finding you rejected with the reason, so that it can drop or press them. On someone else's pull request, report the findings and push nothing unless the user asked for fixes.

Repeat until nothing blocking is left. Two reviewers have to pass the same commit. Leave the minor findings of a passing report and list them for the user, because another push needs another review.

If something is still blocking after three rounds, stop and ask the user, with your view of each open finding.

## Merge

"Get it reviewed" on its own ends here: say the pull request is ready. When the request or the project's rules include merging:

- A risky change goes to the user first, and so does any project whose rules leave the merge to them.
- Otherwise follow the merge rules in `CLAUDE.md`, pinned to the commit that passed: `gh pr merge <number> --squash --match-head-commit <full SHA>`. Where those rules say not to wait for CI, merge at once, with the admin bypass they allow. Elsewhere add `--auto`.
- GitHub checks the pin only when auto-merge is turned on, and leaves auto-merge on when anyone with write access pushes. Before pushing again, run `gh pr merge <number> --disable-auto`, then have the new commit reviewed.
- Report a refusal, whether from a permission check, a branch rule or a repository setting. Do not look for a way around it.

## Report

Say which models reviewed it and in how many rounds, what was fixed, which findings were rejected and why, which minor ones are left, and whether it is merged, set to merge or waiting for the user.

Once nothing more will go to a reviewer, remove its worktree with `orca worktree rm`, which also closes it, and the branch Orca made for it.
