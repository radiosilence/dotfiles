# dotfiles

zsh, mise, git, editor and Claude Code configuration for macOS and headless Linux.

## Setting up a machine

macOS:

```sh
curl -fsSL https://raw.githubusercontent.com/radiosilence/dotfiles/main/setup-macos | zsh
```

Ubuntu or Debian, headless:

```sh
curl -fsSL https://raw.githubusercontent.com/radiosilence/dotfiles/main/setup-linux | bash
```

Both stop for the steps that need a person, such as signing in to GitHub, then run `mise bootstrap`, which clones this repository to `~/.dotfiles` and applies what `config.d/mise` declares. Both can be run again.

Then choose the machine's roles in `config.d/mise/config.local.toml` and run `upd`.

### Whose machine it is

By default a machine gets nothing of the owner's agents: Claude Code, Codex, Antigravity and Orca use their own defaults, and none of their data leaves the machine or is restored to it. `mise run personal` marks the owner's own machine, never one for work, and `setup-macos` asks for it at the start. The next `upd` then

- links the instructions, settings, skills and themes of Claude Code, Codex, Antigravity and Orca, and sets `CLAUDE_CONFIG_DIR` to `~/.claude-personal`,
- installs 1Password, and
- on a Mac, turns on the [encrypted backup](#agent-backup) of the agents' chats and memory. A new Mac restores them in the same run.

`setup-macos` waits for 1Password's SSH agent and command line tool there. Press `s` to go on without them. To catch up, enable both in 1Password's settings and run `upd` before you open an agent, or `mise run agent-backup:restore` after that.

`mise run personal --off` [removes the agents' data](#taking-the-data-off-a-machine) after a checked backup, and takes the links and the mark away. The next `upd` removes the nightly job, and Claude Code then starts in `~/.claude`. On a machine that is not marked it removes no data, only the links at the next `upd`. If an agent wrote a file of its own in the place of a link meanwhile, `upd` stops and names it, and `upd --force-dotfiles` replaces it and keeps a backup in `~/.local/state/mise`.

A machine that was set up before the links depended on this keeps them and its profile, and `upd` asks for a decision until one of the two commands is run.

The `ai` role installs the Antigravity CLI, which needs `agy login` once, or `agy login --no-browser` over SSH.

On Linux, `upd` never needs root: run `mise bootstrap` after declaring an apt package, and `mise run dotfiles:os-upgrade` to upgrade the system. Commits there are unsigned, because the signing key is in 1Password. To sign them, connect with `ssh -A` from a machine that has it, and add to `config.local.toml`, beside the identity below:

```toml
[bootstrap.settings.git]
commit.gpgsign = true
gpg.ssh.program = "ssh-keygen"
```

### Identity and hosts

This repository is public, so the email address, the signing key and the SSH hosts are in `config.d/mise/config.local.toml`, which git ignores:

```toml
[bootstrap.settings.git.user]
name = "Your Name"
email = "me@example.com"
signingkey = "ssh-ed25519 AAAA..."

[dotfiles]
"~/.config/git/allowed_signers/me" = { line = "me@example.com ssh-ed25519 AAAA..." }

[bootstrap.ssh.config.box]
hostname = "box.example.com"
user = "me"
```

**A work machine has an email address, a key and hosts of its own**; do not copy them from a personal one. Without an address git refuses to commit on any machine, headless Linux included, instead of making one up from the names of the account and the machine. `upd` prints the lines to add. Without a key commits are not signed. A key that is not in 1Password also needs `gpg.ssh.program = "ssh-keygen"` under `[bootstrap.settings.git]`.

The owner's own machines share these entries, so copy them from another of those. `ssh-add -L` prints the key once 1Password's agent is on.

On each run `upd` sets the keys in `~/.gitconfig` and rewrites the region that mise marks in `~/.ssh/config`. The rest of both files belongs to whatever wrote it. ssh takes the first value it finds, and the `Include` of `ssh.d` is above the region on every machine, so `ssh.d` wins over the region, and a line above either wins over it. A host that needs an option mise has no key for goes above the `Include`. A git key taken out of `config.local.toml` stays in `~/.gitconfig`, and a host taken out leaves the region.

They are not read from 1Password, because `op read` asks for approval, fails while the app is locked, and has no app to ask on Linux.

mise stops with an error if it is older than `min_version` in `conf.d/01-settings.toml`. `upd` updates one that its installer put in `~/.local/bin`. One from Homebrew needs `brew upgrade mise` first.

A machine set up before these entries existed keeps working without them. Once it has them and `upd` has run, take out what they replace:

- In `~/.ssh/config`, a `Host *` block outside the marked region that has only 1Password's `IdentityAgent`, which mise now writes to a block of its own at the end, and any host that is now in the marked region.
- In `/opt/homebrew/etc/ssh/ssh_config`, the `Include /etc/ssh/ssh_config` outside the marked block.
- In `~/.gitconfig`, `git config --global --unset tag.gpgsign` and `git config --global --unset gpg.ssh.allowedSignersFile`, which `git.d/sign.conf` sets. On Linux, `git config --global --unset commit.gpgsign` if it is `false`.

## What is where

| Path                       | Contents                                                                  |
| -------------------------- | ------------------------------------------------------------------------- |
| `config.d/`                | Linked into `~/.config`                                                   |
| `config.d/mise/`           | Tools, packages, links and setup steps, some of them by role, and tasks   |
| `config.d/zsh/conf.d/`     | The shell: numbered files for what has to run in order, then one per tool |
| `git.d/`, `ssh.d/`         | Included from `~/.gitconfig` and `~/.ssh/config`                          |
| `.claude-personal/`        | The owner's Claude Code setup, partly shared with Codex and Antigravity   |
| `PROJECTS.md`, `SMELLS.md` | Notes the agents read about the radiosilence projects and about UI        |

The reasons are in comments beside what they explain. [CHANGELOG.md](CHANGELOG.md) has what changed.

## Commands

| Command                              | What it does                                                         |
| ------------------------------------ | -------------------------------------------------------------------- |
| `upd`                                | Pull this repository and bring the machine up to date                |
| `mise bootstrap --dry-run`           | Show what `upd` would change                                         |
| `kill-port <port>`                   | Stop whatever is listening on a TCP port                             |
| `prune [path]...`                    | Delete directories under 3 MB, after listing them                    |
| `clean-dls [path]...`                | Delete release clutter (nfo, sfv, images, samples), after listing it |
| `mise run agent-backup:status`       | Show the agent backup's last success, size and snapshots             |
| `mise run xcode:reset`               | Remove the Xcode command line tools so macOS installs them again     |
| `take <dir>`, `taketmp`              | Create a directory, or a temporary one, and go to it                 |
| `kubectx <context>`, `kubens <name>` | Switch context, or the context's namespace                           |

`kill-port`, `prune` and `clean-dls` take `--dry-run`. The git aliases are in `config.d/zsh/conf.d/git.zsh`.

## Agent backup

On a machine marked as personal, launchd backs up every night at 04:15 what the agents know and cannot make again, to a private R2 bucket, encrypted by [restic](https://restic.net): Orca's bots, items, automations and chats, and Claude Code's and Codex's memory, history and main chats. Login tokens, keys, caches, subagents' chats, tool output and `config.local.toml` are left out, and so is `~/.claude-work`. The lists are in `config.d/agent-backup`.

**Codex and Orca keep everything in one place, with nothing that tells work from personal**, and so does Claude Code's personal profile. All of it is backed up, so mark a machine only if that is acceptable.

| Command                                  | What it does                                                                 |
| ---------------------------------------- | ---------------------------------------------------------------------------- |
| `mise run agent-backup:setup`            | Connect the first machine, and again after the access key is replaced        |
| `mise run agent-backup:backup`           | Back up now                                                                  |
| `mise run agent-backup:restore [id]`     | Bring back what is missing or older here, from the newest snapshot or one ID |
| `mise run agent-backup:status`           | Show the last success, the size and the snapshots                            |
| `mise run agent-backup:restic -- <args>` | Run restic on the repository, for `ls`, `find` or `dump`                     |

**On the first Mac**, run `mise run personal`, `mise run agent-backup:setup`, `mise run agent-backup:backup`, then `upd`, which adds the nightly job. `setup` needs a checkout of jaritanet whose stack has made the bucket, and 1Password's CLI signed in as its owner. It copies the bucket's key from the stack's outputs to the item `agent backup access key` in the Personal vault, has 1Password make the repository's password in `agent backup password`, and stores both in the login keychain, because the nightly run cannot wait for an approval. Any program of the same user can read them there. **Without that password the backups cannot be read**, and nothing here replaces it.

**On a new Mac**, sign in to 1Password's CLI, run `mise run personal`, then `upd`, which restores by itself if there is no agent data yet. Otherwise it prints the command to run. `setup` is not needed. Open Orca and Codex only after that. If one of them was opened before, the restore ends with an error that names its databases: close both and run `mise run agent-backup:restore --replace-databases`, which puts the new ones aside in `~/.local/state/agent-backup/replaced`. Nothing clears that directory: delete it once Orca and Codex work.

A restore says how much free space it needs, backs up what is here first, deletes nothing, and replaces a file only with a newer one. Claude Code's and Codex's histories are merged line by line. It passes over snapshots of a machine that had not been restored yet, and those that lack some chats. After losing files on a machine that went on backing up, give it the ID of an earlier snapshot.

**Screenshots in Claude Code's chats are not backed up.** The backup has copies of the chats, kept in `~/.cache/agent-backup`, in which a tiny grey image takes the place of each. The originals are not changed, and a restore never replaces a chat that is here with such a copy: it names those of which the backup has a later one. Each backup removes the copies of chats that are gone, and the whole directory can be deleted at any time, since the next backup makes it again.

Memory, bots, items and settings are kept in daily snapshots for 14 days, weekly for 8 weeks, monthly for two years and then yearly. Chats are kept daily for a week and weekly for four: Claude Code deletes a chat 30 days after its last message, and it can be restored for about three weeks more. The databases of Orca's and Codex's chats are kept for two days.

A failed run, three days without a successful one, or a repository over 3.5 GB shows a notification, and `upd` says so. Nothing is deleted to get under the limit. If less than a tenth of the data is left on a machine, its old snapshots stay and the run fails; `mise run agent-backup:backup --accept-smaller` accepts that. Each installation keeps its own history, so once a Mac is retired, its snapshots stay until `mise run agent-backup:restic -- forget --host <name> --unsafe-allow-remove-all --prune`, with the name that `status` shows. That also deletes what [was taken off that Mac](#taking-the-data-off-a-machine), so do not run it for one that was switched off and may come back.

### Taking the data off a machine

`mise run personal --off` removes from this machine what the lists cover: the chats, memory and databases of Claude Code, Codex and Orca, and the bots in `~/.orca/bots`. `mise run personal`, then `upd` with 1Password's CLI signed in, brings it all back, and has to come before an agent is opened.

Close Orca and every agent, and run it in an ordinary terminal. It refuses inside Orca or an agent, while one runs or a file is open, without a person to answer, and where the backup is not set up, not restored in full or not reachable. Then it

1. makes a full backup, reads it back from the repository and shows what goes, with sizes,
2. moves those files to one directory in `~/.local/state/agent-backup/removing`, and compares each with the backup there, where no program finds it any more,
3. lists what stays, and deletes the files, by their exact paths, once you type `remove`, then the keys in the keychain, the links and the mark.

Any other answer, an error or a closed terminal before that puts everything back. After a crash the backup and the restore refuse to run, and the same command puts everything back, or finishes if `remove` had been typed.

Orca's terminals, and the agents in them, go on after Orca has quit, because launchd runs them. The command then prints the `launchctl bootout` lines that end them.

**Screenshots in Claude Code's chats are lost for good**, because the backup never has them. What stays is the logins of Claude Code, Codex and Orca, git repositories, `~/.claude`, `~/.claude-work`, `~/.agents`, Antigravity's own directories, the data of the Codex application, and what is on no list or left out of the backup, such as subagents' chats, tool output, caches and logs. Some of that is personal, so read the list. Nothing in 1Password or the bucket is removed.

The snapshots of that moment have the tag `off`, and no retention applies to them until this Mac has them back. Another Mac can restore them too, which does not end that. Coming back, this Mac restores exactly those snapshots. If one is gone, it takes the one before it and says so, and without one it names what is missing and restores nothing. To go on without it, add `--without notes`, `chats` or `databases` to `mise run agent-backup:restore`. A snapshot that is given up like that stays in the backup.

If data of an agent came since, `mise run personal` asks whether it is personal before anything is sent, and the restore does not run by itself.

Which snapshots they are is recorded in `~/.local/state/agent-backup/removed.json`. If that is missing or damaged, nothing is restored and no protection ends. The snapshots of one removal also share a name in the backup, so `mise run agent-backup:restore --removal list` shows the names, and `--removal NAME` restores one. If the whole directory `~/.local/state/agent-backup` is gone, the backup takes this Mac for a new one: `upd` restores nothing by itself, `mise run agent-backup:restore` brings the newest data of any Mac, and `--removal NAME` exactly what was removed here. The snapshots then stay protected for good, because nothing shows that their Mac has them back. Once it has, `mise run agent-backup:restic -- tag --remove off --tag NAME` ends that.

## Theme

Everything that takes a theme uses monokōan, from [monokoan-themes](https://github.com/radiosilence/monokoan-themes). No theme is in this repository: `mise bootstrap` keeps a checkout of `main` in `~/.local/share/monokoan-themes`, and the applications read the files there. What draws only with the terminal's sixteen colours, such as starship and ripgrep, gets monokōan from Ghostty.

`upd` brings the newest themes, rebuilds bat's cache, and installs the same commit as Orca's plugin if Orca is running. To change a colour, change it in monokoan-themes, not in the checkout: `upd` stops when that has changes of its own.

The group `monokoan` in `config.d/mise/conf.d/05-dotfiles.toml` says which directory of the themes each application gets. A theme that is added, renamed or removed there needs no change here, unless a setting names it. lig, lsd and what is given a path use one file each. `upd` stops when lig's or lsd's is gone.

bat and broot follow the terminal between dark and light. The others stay dark.

## Completion

[lig](https://github.com/KevenGoncalves/lig) shows completions in a popup as you type. `Esc` closes it, and `Tab` then uses zsh's own completion; `Ctrl-Space` toggles it; `Ctrl-R` and `Alt-R` search all history, or this directory's. `LIG_DISABLE=1` in the environment the terminal starts its shell with turns it off.

The first `Tab` on a command that zsh cannot complete asks mise for its tool's completion, so none are generated or installed. A tool mise's registry has none for needs a line in `config.d/mise/config.completions.toml`.

The shell keeps its caches in `~/.cache/zsh`. They can be deleted at any time.
