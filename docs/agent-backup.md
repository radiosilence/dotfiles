# Agent backup

On a Mac [marked as the owner's own](../README.md#the-owners-own-machine), launchd backs up every night at 04:15 what the agents know and cannot make again, to a private R2 bucket, encrypted by [restic](https://restic.net): Orca's bots, items, automations and chats, and Claude Code's and Codex's memory, history and main chats. Login tokens, keys, caches, subagents' chats, tool output and `config.local.toml` are left out, and so is `~/.claude-work`. The lists are in `config.d/agent-backup`.

**Codex and Orca keep everything in one place, with nothing that tells work from personal**, and so does Claude Code's personal profile. All of it is backed up, so mark a machine only if that is acceptable.

## Commands

| Command                                  | What it does                                                                 |
| ---------------------------------------- | ---------------------------------------------------------------------------- |
| `mise run agent-backup:setup`            | Connect the first machine, and again after the access key is replaced        |
| `mise run agent-backup:backup`           | Back up now                                                                  |
| `mise run agent-backup:restore [id]`     | Bring back what is missing or older here, from the newest snapshot or one ID |
| `mise run agent-backup:status`           | Show the last success, the size and the snapshots                            |
| `mise run agent-backup:restic -- <args>` | Run restic on the repository, for `ls`, `find` or `dump`                     |

## Setting it up

**On the first Mac**, run `mise run personal`, `mise run agent-backup:setup`, `mise run agent-backup:backup`, then `upd`, which adds the nightly job. `setup` needs a checkout of jaritanet whose stack has made the bucket, and 1Password's CLI signed in as its owner. It copies the bucket's key from the stack's outputs to the item `agent backup access key` in the Personal vault, has 1Password make the repository's password in `agent backup password`, and stores both in the login keychain, because the nightly run cannot wait for an approval. Any program of the same user can read them there. **Without that password the backups cannot be read**, and nothing here replaces it.

**On a new Mac**, sign in to 1Password's CLI, run `mise run personal`, then `upd`, which restores by itself if there is no agent data yet. Otherwise it prints the command to run. `setup` is not needed. Open Orca and Codex only after that. If one of them was opened before, the restore ends with an error that names its databases: close both and run `mise run agent-backup:restore --replace-databases`, which puts the new ones aside in `~/.local/state/agent-backup/replaced`. Nothing clears that directory: delete it once Orca and Codex work.

A restore says how much free space it needs, backs up what is here first, deletes nothing, and replaces a file only with a newer one. Claude Code's and Codex's histories are merged line by line. It passes over snapshots of a machine that had not been restored yet, and those that lack some chats. After losing files on a machine that went on backing up, give it the ID of an earlier snapshot.

**Screenshots in Claude Code's chats are not backed up.** The backup has copies of the chats, kept in `~/.cache/agent-backup`, in which a tiny grey image takes the place of each. The originals are not changed, and a restore never replaces a chat that is here with such a copy: it names those of which the backup has a later one. Each backup removes the copies of chats that are gone, and the whole directory can be deleted at any time, since the next backup makes it again.

## Retention

Memory, bots, items and settings are kept in daily snapshots for 14 days, weekly for 8 weeks, monthly for two years and then yearly. Chats are kept daily for a week and weekly for four: Claude Code deletes a chat 30 days after its last message, and it can be restored for about three weeks more. The databases of Orca's and Codex's chats are kept for two days.

A failed run, three days without a successful one, or a repository over 3.5 GB shows a notification, and `upd` says so. Nothing is deleted to get under the limit. If less than a tenth of the data is left on a machine, its old snapshots stay and the run fails; `mise run agent-backup:backup --accept-smaller` accepts that. Each installation keeps its own history, so once a Mac is retired, its snapshots stay until `mise run agent-backup:restic -- forget --host <name> --unsafe-allow-remove-all --prune`, with the name that `status` shows. That also deletes what [was taken off that Mac](#taking-the-data-off-a-machine), so do not run it for one that was switched off and may come back.

## Taking the data off a machine

`mise run personal --off` removes from this machine what the lists cover: the chats, memory and databases of Claude Code, Codex and Orca, and the bots in `~/.orca/bots`. `mise run personal`, then `upd` with 1Password's CLI signed in, brings it all back, and has to come before an agent is opened.

Close Orca and every agent, and run it in an ordinary terminal. It refuses inside Orca or an agent, while one runs or a file is open, without a person to answer, and where the backup is not set up, not restored in full or not reachable. If the machine was only marked by mistake, the message says how to take the mark away and leave all data. Then it

1. makes a full backup, reads it back from the repository and shows what goes, with sizes,
2. moves those files to one directory in `~/.local/state/agent-backup/removing`, and compares each with the backup there, where no program finds it any more,
3. lists what stays, and deletes the files, by their exact paths, once you type `remove`, then the keys in the keychain, the links and the mark.

Any other answer, an error or a closed terminal before that puts everything back. After a crash the backup and the restore refuse to run, and the same command puts everything back, or finishes if `remove` had been typed.

Orca's terminals, and the agents in them, go on after Orca has quit, because launchd runs them. The command then prints the `launchctl bootout` lines that end them.

**Screenshots in Claude Code's chats are lost for good**, because the backup never has them. What stays is the logins of Claude Code, Codex and Orca, git repositories, `~/.claude`, `~/.claude-work`, `~/.agents`, Antigravity's own directories, the data of the Codex application, and what is on no list or left out of the backup, such as subagents' chats, tool output, caches and logs. Some of that is personal, so read the list. Nothing in 1Password or the bucket is removed.

### Getting it back

The snapshots of that moment have the tag `off`, and no retention applies to them until this Mac has them back. Another Mac can restore them too, which does not end that. Coming back, this Mac restores exactly those snapshots. If one is gone, it takes the one before it and says so, and without one it names what is missing and restores nothing. To go on without it, add `--without notes`, `chats` or `databases` to `mise run agent-backup:restore`. A snapshot that is given up like that stays in the backup.

If data of an agent came since, `mise run personal` asks whether it is personal before anything is sent, and the restore does not run by itself.

Which snapshots they are is recorded in `~/.local/state/agent-backup/removed.json`. If that is missing or damaged, nothing is restored and no protection ends. The snapshots of one removal also share a name in the backup, so `mise run agent-backup:restore --removal list` shows the names, and `--removal NAME` restores one. If the whole directory `~/.local/state/agent-backup` is gone, the backup takes this Mac for a new one: `upd` restores nothing by itself, `mise run agent-backup:restore` brings the newest data of any Mac, and `--removal NAME` exactly what was removed here. The snapshots then stay protected for good, because nothing shows that their Mac has them back. Once it has, end that by hand, with the name from the list:

```sh
mise run agent-backup:restic -- tag --remove off --tag NAME
```
