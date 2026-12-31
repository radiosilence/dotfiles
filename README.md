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

The `ai` role installs the Antigravity CLI, which needs `agy login` once, or `agy login --no-browser` over SSH.

On Linux, `upd` never needs root: run `mise bootstrap` after declaring an apt package, and `mise run dotfiles:os-upgrade` to upgrade the system. Commits there are unsigned, because the signing key is in 1Password. To sign them, connect with `ssh -A` from a machine that has it and run:

```sh
git config --global user.signingkey "key::$(ssh-add -L | grep -m1 '^ssh-ed25519')"
git config --global gpg.ssh.program ssh-keygen
git config --global commit.gpgsign true
```

## What is where

| Path                       | Contents                                                                  |
| -------------------------- | ------------------------------------------------------------------------- |
| `config.d/`                | Linked into `~/.config`                                                   |
| `config.d/mise/`           | Tools, packages, links and setup steps, some of them by role, and tasks   |
| `config.d/zsh/conf.d/`     | The shell: numbered files for what has to run in order, then one per tool |
| `git.d/`, `ssh.d/`         | Included from `~/.gitconfig` and `~/.ssh/config`                          |
| `.claude-personal/`        | Claude Code's setup; Codex and Antigravity share instructions and a skill |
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
| `mise run monokoan`                  | Take the newest monokōan themes and apply them                       |
| `mise run xcode:reset`               | Remove the Xcode command line tools so macOS installs them again     |
| `take <dir>`, `taketmp`              | Create a directory, or a temporary one, and go to it                 |
| `kubectx <context>`, `kubens <name>` | Switch context, or the context's namespace                           |

`kill-port`, `prune` and `clean-dls` take `--dry-run`. The git aliases are in `config.d/zsh/conf.d/git.zsh`.

## Theme

Everything that takes a theme uses monokōan, from [monokoan-themes](https://github.com/radiosilence/monokoan-themes). The files here are copies of the commit named in `mise.toml`, and `hk check` fails when one differs. What draws only with the terminal's sixteen colours, such as starship and ripgrep, gets monokōan from Ghostty.

To update it, run `mise run monokoan` in `~/.dotfiles`. It names the newest commit in `mise.toml`, replaces the copies, deletes those with a former name, and applies them to this machine, Orca's plugin included if Orca is running. Commit and push the result, and `upd` applies it on the other machines. To change a colour, change it in monokoan-themes first.

bat and broot follow the terminal between dark and light. The others stay dark.

## Completion

[lig](https://github.com/KevenGoncalves/lig) shows completions in a popup as you type. `Esc` closes it, and `Tab` then uses zsh's own completion; `Ctrl-Space` toggles it; `Ctrl-R` and `Alt-R` search all history, or this directory's. `LIG_DISABLE=1` in the environment the terminal starts its shell with turns it off.

The first `Tab` on a command that zsh cannot complete asks mise for its tool's completion, so none are generated or installed. A tool mise's registry has none for needs a line in `config.d/mise/config.completions.toml`.

The shell keeps its caches in `~/.cache/zsh`. They can be deleted at any time.
