# dotfiles

The configuration of a Mac or a headless Linux box, from zsh, git and editors to applications and coding agents, applied by [mise](https://mise.jdx.dev) and kept current with one command, `upd`.

## Quickstart

### A new Mac

It needs Apple silicon, an administrator account and a GitHub account. Nothing has to be installed first: the script installs Apple's Command Line Tools, which bring git, and then mise. Homebrew is not needed, because mise installs its packages itself.

1. **Sign in to the App Store**, if a role you want has applications from it. Only `browsers` does.

2. **Open Terminal and run**

   ```sh
   curl -fsSL https://raw.githubusercontent.com/radiosilence/dotfiles/main/setup-macos | zsh
   ```

   It stops for a person in this order:

   | It asks for                                  | What to do                                                                                                                                            |
   | -------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------- |
   | Whose Mac it is                              | `y` only on [the owner's own](#the-owners-own-machine), never one for work. It does what `mise run personal` does                                     |
   | The Command Line Tools, in a window          | Confirm it and accept the licence. If you closed the window, press `Ctrl-C` and start again                                                           |
   | Your password                                | Type it. From then on Touch ID confirms `sudo`, where there is one                                                                                    |
   | GitHub                                       | Agree that git uses the login, and enter the code it shows in the browser. The tools are GitHub releases, and without a login its rate limit runs out |
   | 1Password, on the owner's Mac                | Sign in to the application, and under Settings → Developer turn on the SSH agent and the connection with the CLI. `s` goes on without                 |
   | 1Password's approval at the end, on that Mac | Approve it. The agents' chats and memory are restored                                                                                                 |

   In between it installs the packages and tools every machine gets, which takes a while and can ask for the password again. If a step fails, run it again: it goes on from what is there.

3. **Say what the machine is for.** In a new terminal, open the machine's own file, which git ignores, and take the `#` away from the [roles](#roles) it needs:

   ```sh
   hx ~/.config/mise/config.local.toml
   ```

   Enter the [git identity](#identity-and-hosts) there too. Without an email address git refuses to commit.

4. **On the owner's own machine**, run `mise run personal`, unless you answered `y` in step 2.

5. **Apply it**

   ```sh
   upd
   ```

   On the owner's Mac the first run asks whether to trust GitHub's host key, because this repository is then pulled over SSH. Compare it with [the ones GitHub publishes](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/githubs-ssh-key-fingerprints).

6. **Sign in** to the agents and applications. On the owner's Mac, open Claude Code, Codex and Orca only after the restore. If `upd` said at its end that the agents' data was not restored, see to that first: an agent that is opened makes empty databases, and the restore does not replace them by itself.

### A headless Linux box

It needs Ubuntu 24.04 or Debian 12, or newer, with `curl` and an account that may use `sudo`.

```sh
curl -fsSL https://raw.githubusercontent.com/radiosilence/dotfiles/main/setup-linux | bash
```

It asks for the `sudo` password, if there is one, and for GitHub, with a code to enter on any other device. Log in again, which starts zsh, and go on with steps 3 to 5 above. The backup of the agents' data is only for Macs.

## Everyday commands

| Command                    | What it does                                                         |
| -------------------------- | -------------------------------------------------------------------- |
| `upd`                      | Pull this repository and bring the machine up to date                |
| `mise bootstrap --dry-run` | Show what is declared and not applied yet                            |
| `kill-port <port>`         | Stop whatever is listening on a TCP port                             |
| `prune [path]...`          | Delete directories under 3 MB, after listing them                    |
| `clean-dls [path]...`      | Delete release clutter (nfo, sfv, images, samples), after listing it |
| `take <dir>`, `taketmp`    | Create a directory, or a temporary one, and go to it                 |

`kill-port`, `prune` and `clean-dls` take `--dry-run`. `mise tasks --global` lists the other tasks, and the git aliases are in `config.d/zsh/conf.d/git.zsh`.

## Roles

A role is a file in `config.d/mise/roles` with the packages, tools and settings for one use of a machine. `~/.config/mise/config.local.toml` lists those of this machine:

| Role               | What it installs                                                                                                     |
| ------------------ | -------------------------------------------------------------------------------------------------------------------- |
| `core`             | mise from Homebrew. In the list from the start                                                                       |
| `personal-machine` | The owner's agent files, 1Password and the agent backup. [Set by a command](#the-owners-own-machine), never for work |
| `ai`               | Claude's desktop application, Antigravity's CLI, which needs `agy login` once                                        |
| `audio-hw`         | Focusrite Control 2                                                                                                  |
| `browsers`         | Zen, Dia, Helium, browser-schedule; 1Password and uBlock Origin Lite for Safari, from the App Store                  |
| `dev`              | Zed, Fork, Lens, PostgreSQL; Rust, Deno, Bun, Ruby, pnpm; language servers, formatters and linters                   |
| `docker`           | OrbStack                                                                                                             |
| `gaming`           | Steam, tubele-solver                                                                                                 |
| `infra`            | Pulumi, and the CLIs of Hetzner Cloud and Cloudflare                                                                 |
| `media`            | FFmpeg, FLAC, SoX, ExifTool; foobar2000, IINA, kōan, sift, yt-dlp                                                    |
| `netbird`          | NetBird                                                                                                              |
| `networking`       | nmap, iperf3, telnet, unbound                                                                                        |
| `personal`         | CLIs and MCP servers for mail, calendars, TfL and folk music                                                         |
| `photo`            | Adobe Creative Cloud, Fujifilm X RAW Studio, photowalker                                                             |
| `sharing`          | Syncthing                                                                                                            |
| `social`           | Discord, Signal, Telegram, WhatsApp                                                                                  |
| `tailscale`        | Tailscale                                                                                                            |
| `virtual`          | Lima, the sandbox for opening untrusted files                                                                        |
| `vpn`              | sbr                                                                                                                  |
| `work`             | Notion, Notion Calendar, Slack, Figma, AWS VPN Client; the CLIs of Datadog and Snowflake                             |

On Linux a role installs its tools and leaves out its applications and Homebrew packages.

**Without any role** a machine has the shell, git with its identity and signing, the prompt, completion, SSH settings, Helix, and command line tools such as `rg`, `fd`, `fzf`, `jq` and `kubectl`, and Claude Code. A Mac also has Ghostty, Herdr, Orca, Raycast, BetterDisplay, fonts and build tools. These are in `03-tools.toml` and `04-packages.toml` in `config.d/mise/conf.d`.

### Ready combinations

Your own Mac, with `personal-machine` added by `mise run personal` if you are the owner:

```toml
include = [
  "roles/core.toml",
  "roles/ai.toml",
  "roles/browsers.toml",
  "roles/dev.toml",
  "roles/docker.toml",
  "roles/media.toml",
  "roles/personal.toml",
  "roles/social.toml",
]
```

A work laptop:

```toml
include = [
  "roles/core.toml",
  "roles/ai.toml",
  "roles/browsers.toml",
  "roles/dev.toml",
  "roles/docker.toml",
  "roles/work.toml",
]
```

A headless box to develop on. One that only runs services needs `core` alone:

```toml
include = ["roles/core.toml", "roles/ai.toml", "roles/dev.toml"]
```

### Switching a role on or off

Edit the list and run `upd`. The same from a script:

```sh
mise config set -f ~/.config/mise/config.local.toml --append include roles/dev.toml
mise config set -f ~/.config/mise/config.local.toml --remove include roles/dev.toml
```

A role that is off is no longer updated, and its tools leave `PATH` in the next shell, but nothing is uninstalled, because an application may hold data. `mise prune` removes the tools, and `mise bootstrap packages prune` the Homebrew formulae, or with `--manager brew-cask` the applications, that nothing declares any more. **Run that with `--dry-run` first:** it also takes formulae that you installed yourself.

### Adding an application or a role

For this machine only, add it to `~/.config/mise/config.local.toml`:

```toml
[bootstrap.packages]
"brew-cask:vlc" = { os = "macos" } # an application
"brew:wget" = { os = "macos" } # a Homebrew formula
"mas:497799835" = "latest" # an App Store ID, here Xcode's

[tools]
hugo = "latest" # a command line tool from mise's registry
```

For every machine with a certain use, put the same lines in the role's file and commit it. For a role of your own, make `config.d/mise/roles/<name>.toml`, add its line to `config.local.toml.template`, so that new machines offer it, and to the list of this machine. Keep `os = "macos"` on Homebrew's entries, or mise tries to install them on Linux too. A role cannot declare SSH hosts: mise reads those only from `config.local.toml`.

### Work settings

This repository is public, so whatever belongs to an employer stays on the work machine:

- Packages, tools, variables, hosts and the git identity go in `~/.config/mise/config.local.toml`.
- A Claude Code profile for work goes in `~/.dotfiles/.claude-work`, which git ignores. These lines in `config.local.toml` link its files into `~/.claude-work`:

  ```toml
  [dotfile_groups.claude-work]
  root = ".claude-work"
  target = "~/.claude-work"
  ```

  Claude Code uses it where `CLAUDE_CONFIG_DIR` says so, which the `mise.toml` of the directory with the work projects can set to `"{{env.HOME}}/.claude-work"`. The agent backup never reads that profile.

## Where things are

| Path                         | Contents                                                                  |
| ---------------------------- | ------------------------------------------------------------------------- |
| `setup-macos`, `setup-linux` | The steps before mise can take over, most of which need a person          |
| `config.d/`                  | Linked into `~/.config`                                                   |
| `config.d/mise/`             | Tools, packages, links, setup steps, roles and tasks                      |
| `config.d/zsh/conf.d/`       | The shell: numbered files for what has to run in order, then one per tool |
| `git.d/`, `ssh.d/`           | Included from `~/.gitconfig` and `~/.ssh/config`                          |
| `.claude-personal/`          | The owner's Claude Code setup, partly shared with Codex and Antigravity   |
| `docs/`                      | The [agent backup](docs/agent-backup.md)                                  |
| `PROJECTS.md`, `SMELLS.md`   | Notes the agents read about the radiosilence projects and about UI        |

The reasons are in comments beside what they explain. [CHANGELOG.md](CHANGELOG.md) has what changed.

## Reference

### Identity and hosts

The email address, the signing key and the SSH hosts are in `~/.config/mise/config.local.toml`:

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

### The owner's own machine

By default a machine gets nothing of the owner's agents: Claude Code, Codex, Antigravity and Orca use their own defaults, and none of their data leaves the machine or comes to it. `mise run personal` marks a machine as the owner's own, and the next `upd`

- links the instructions, settings, skills and themes of those agents, and sets `CLAUDE_CONFIG_DIR` to `~/.claude-personal`,
- on a Mac, installs 1Password and makes ssh use its agent, and
- on a Mac, turns on the [encrypted nightly backup](docs/agent-backup.md) of the agents' chats and memory, and restores them if there are none yet.

**Never mark a work machine.** Codex and Orca keep everything in one place, so work done there would be backed up with the rest, and personal chats would be restored to it.

1Password has to be signed in for the restore, with its SSH agent and CLI turned on. If it was not, turn them on and run `upd` before you open an agent, or `mise run agent-backup:restore` after that.

### Backup and restore

A new Mac restores by itself, as above. `mise run agent-backup:status` shows the last backup, `mise run agent-backup:backup` makes one now, and `mise run agent-backup:restore` brings back what is missing or older here. [docs/agent-backup.md](docs/agent-backup.md) has the setup of the first Mac, what is kept and for how long, and every other case.

### Switching personal off

`mise run personal --off` removes the agents' chats, memory and databases from this Mac after a checked backup, then the mark, and the next `upd` takes the nightly job and the remaining links away. Claude Code then starts in `~/.claude`. Close Orca and every agent first, and read [what is lost and what stays](docs/agent-backup.md#taking-the-data-off-a-machine). `mise run personal`, then `upd`, brings everything back.

On a machine that is not marked it removes no data, only the links at the next `upd`. If an agent has put a file of its own in the place of a link when personal is switched on again, `upd` stops and names it, and `upd --force-dotfiles` replaces it and keeps a copy in `~/.local/state/mise`.

### Linux

`upd` never needs root there: run `mise bootstrap` after declaring an apt package, and `mise run dotfiles:os-upgrade` to upgrade the system. Commits are unsigned, because the signing key is in 1Password. To sign them, connect with `ssh -A` from a machine that has it, and add to `config.local.toml`, beside the identity:

```toml
[bootstrap.settings.git]
commit.gpgsign = true
gpg.ssh.program = "ssh-keygen"
```

### mise's version

mise stops with an error if it is older than `min_version` in `conf.d/01-settings.toml`. `upd` updates one that its installer put in `~/.local/bin`. One from Homebrew needs `brew upgrade mise` first.

### Theme

Everything that takes a theme uses monokōan, from [monokoan-themes](https://github.com/radiosilence/monokoan-themes). No theme is in this repository: `mise bootstrap` keeps a checkout of `main` in `~/.local/share/monokoan-themes`, and the applications read the files there. What draws only with the terminal's sixteen colours, such as starship and ripgrep, gets monokōan from Ghostty.

`upd` brings the newest themes, rebuilds bat's cache, and installs the same commit as Orca's plugin if Orca is running. To change a colour, change it in monokoan-themes, not in the checkout: `upd` stops when that has changes of its own.

The group `monokoan` in `config.d/mise/conf.d/05-dotfiles.toml` says which directory of the themes each application gets. A theme that is added, renamed or removed there needs no change here, unless a setting names it. lig, lsd and what is given a path use one file each. `upd` stops when lig's or lsd's is gone.

bat and broot follow the terminal between dark and light. The others stay dark.

### Completion

[lig](https://github.com/KevenGoncalves/lig) shows completions in a popup as you type. `Esc` closes it, and `Tab` then uses zsh's own completion; `Ctrl-Space` toggles it; `Ctrl-R` and `Alt-R` search all history, or this directory's. `LIG_DISABLE=1` in the environment the terminal starts its shell with turns it off.

The first `Tab` on a command that zsh cannot complete asks mise for its tool's completion, so none are generated or installed. A tool mise's registry has none for needs a line in `config.d/mise/config.completions.toml`.

The shell keeps its caches in `~/.cache/zsh`. They can be deleted at any time.
