# Changelog

What changed and why, newest first, in a sentence or two each. The pull requests and commits have the detail.

## 2026

### December

- **`upd` updates mise on a Mac without Homebrew.** The copy that the role `core` installs came first on `PATH`, and it cannot update itself, so the next rise of `min_version` would have stopped every mise command there. The installer's copy in `~/.local/bin` now comes first.
- **The README starts with a quickstart for a Mac fresh out of the box**, and explains the roles, with ready combinations. The agent backup has [a page of its own](docs/agent-backup.md). `setup-macos` waits until git is installed, not only its directory, and marks the owner's Mac without `jq`, which macOS has only since version 15. On other Macs this repository is pulled over HTTPS even if 1Password's SSH agent is on, because ssh is not told of the agent there and the pull would fail.
- **A removal that was stopped just before it was confirmed no longer keeps its snapshots for good**, nor does an attempt whose cleanup was still waiting when another one was restored.
- **`mise run personal --off` removes the agents' data from the machine**, and `mise run personal` brings it back. It used to leave everything in place. It first makes a backup, reads it back and compares every file with it, and deletes only after a typed confirmation. The snapshots are kept until that machine has all of it back. Screenshots in Claude Code's chats are lost, because the backup never has them.
- **The owner's agent files are only linked on the owner's own machines**, those marked with `mise run personal`, and `CLAUDE_CONFIG_DIR` is only set there. They were on every machine, work machines included. `setup-macos` asks whose Mac it is, and only the owner's gets 1Password and the restore of the agents' data, now in the same run. A machine set up before this keeps its links and its Claude Code profile, and `upd` asks for `mise run personal` or `mise run personal --off`.
- **git refuses to commit without an email address, on every machine, headless Linux included.** It used to make one up from the names of the account and the machine. A machine that has none in its git configuration needs one before its next commit, and `upd` prints the lines to add to `config.local.toml`. A Mac without a signing key makes unsigned commits; they used to fail. The README no longer says to copy the identity to every machine: a work machine has its own.
- **On a machine marked with `mise run personal`, the agents' memory, chats and state are backed up every night**, encrypted, to a private R2 bucket, and `upd` restores them on a new Mac. They were only on one machine. Other machines send and restore nothing. The README says what is kept and for how long.
- **`upd` brings the newest monokōan themes.** The applications read them from a checkout of [monokoan-themes](https://github.com/radiosilence/monokoan-themes) that mise keeps on `main`, so there are no copies here to update, check and commit, and `mise run monokoan` is gone. A theme that is renamed or removed there leaves no link behind.
- **The git identity, the SSH hosts and 1Password's agent are declared**, in `config.local.toml` where they are private, and `upd` applies them on every run. The bootstrap task appended them once, so a changed value never reached a machine that had the former one, and hosts were only on the machine they were typed on. A new Mac no longer takes its identity from 1Password: copy the entries from another machine. A machine set up before can take out what they replace: in `~/.ssh/config`, hosts that are now in mise's region and a `Host *` block outside it with only 1Password's `IdentityAgent`; in Homebrew's `ssh_config`, the `Include` outside the marked block; in `~/.gitconfig`, `tag.gpgsign` and `gpg.ssh.allowedSignersFile`, and on Linux a `commit.gpgsign` of `false`.
- **`mise run monokoan` edits no file with `sed`.** mise sets the pin in `mise.toml`, and merges lig's settings and colours, now separate files, into the configuration lig reads.
- **The Monokai Pro themes are gone** from Ghostty and Herdr, and Zed no longer installs Zedokai. monokōan replaced them.
- **The theme is written monokōan**, in lower case and with its macron, where a person reads it. Ghostty, Herdr, Helix, btop, bat and Codex show a theme's file name, so their files and settings have it too. Identifiers stay `monokoan`. `upd` removes the links under the former names.
- **`mise run monokoan` updates the theme by itself.** It moves the pin to the newest commit, replaces the copies, deletes those with a former name and applies the result. The commit had to be looked up and written by hand, and Orca's plugin was never updated, because Orca keeps to the commit it installed.
- **SSH prefers post-quantum algorithms, and follows OpenSSH's defaults.** `harden.conf` removes what is weak instead of listing what is allowed. The lists had gone out of date and left out ML-KEM, ML-DSA and P-384. A server that offers only finite-field Diffie-Hellman now needs its own `KexAlgorithms` in `~/.ssh/config`.
- **`ssh` comes from Homebrew on macOS**, whose own OpenSSH has no post-quantum signatures. `mise bootstrap` makes it read `/etc/ssh/ssh_config` as well, where macOS and NetBird have their settings.
- **New terminals start without errors from broot.** Its message about the install state was cached with the `br` function and run as shell code. Delete `~/.cache/zsh/init/broot-*` to clear a cache that has it.
- **broot acts on every key press.** With its Kitty keyboard option on, it waits for key releases, so in a terminal that does not send them only every third press of Down worked.
- **The `photo` role no longer installs Fujifilm Tether App.** `mise bootstrap` does not uninstall it from a machine that has it.
- **Every terminal application that takes a theme uses Monokoan**: Helix, k9s, btop, bat, delta, broot, lsd, fd, fzf, zsh-patina, lig, glow, gh, Claude Code and Codex. Most had a different Monokai or fixed colours of their own.
- **The Monokoan themes come from one commit of [monokoan-themes](https://github.com/radiosilence/monokoan-themes)**, named in `mise.toml`, and `hk check` fails when a copy differs. They were copied by hand, so nothing said which version they were or whether one had been edited.
- **The push-before-test hook judges the checkout a check runs in.** It refuses a slow check while that checkout has commits on no remote, and reads the command as the shell does. It used to refuse branches that were already pushed and commands that only mentioned a check, miss forms such as `mise r test`, and send every check to the background. Only a real push of the same checkout excuses a check after it.
- **The `cross-review` skill has another model review a change**, fixes what it finds and merges it, so that asking for a review or an automerge means the same in Claude Code, Codex and Antigravity.
- **A push no longer starts the checks locally.** Each push to a branch started a full run, and several at once overloaded the laptop. The checks are left to CI.
- **Codex and Antigravity read Claude Code's instructions.** Their global `AGENTS.md` files are links to its `CLAUDE.md`, because a separate copy goes out of date.
- **The `ai` role installs the Antigravity CLI**, `agy`, to run Gemini models in Orca. Homebrew has disabled `gemini-cli`, which it replaces. Its `settings.json` is not linked, because the CLI rewrites it and adds trusted folders and permission rules.
- **The usage bar is gone from Herdr.** macOS denied it the Keychain item it read Claude's quota from, so it showed an error, and Claude Code's status line has the plan limits.
- **Claude Code no longer pins a model**, and has an effort level for each: `xhigh` for Opus 5.6 and `high` for Opus 5.5.
- **Ghostty uses Monokoan**, copied from [monokoan-themes](https://github.com/radiosilence/monokoan-themes), at the same text size as Herdr and Orca.
- **Orca is set up like Herdr**, with the same keys where it has the action, Geist Mono and Monokoan. Claude opens in its chat. Its worktree location and app theme can only be set in the app.
- **mr boxington replaces sccache.** It also caches build scripts, C compiles and links, keeps target directories in its cache so those of removed worktrees are collected, and shares the CPU between concurrent builds. A mise wrapper runs plain `cargo` through it; a direct call to rustup's `~/.cargo/bin/cargo` is not cached.
- **[pkls](https://github.com/radiosilence/pkls) is the Pkl language server** in Zed and Helix. The one the Zed extension downloads needs a system-wide Java, so it never started.
- **Claude Code's worktrees go beside the repository**, where grove puts its own, instead of in `.claude/worktrees` inside the checkout. Clean ones left by subagents are removed after a day.
- **hk refuses AI attribution and a title-case company name in commit messages**, in every repository with an `hk.pkl`. As instructions to Claude they were often missed, and did not reach other tools.
- **Claude Code has a status line** with the model, effort, context size, plan limits and how long the prompt cache has left.
- **React and TypeScript rules load only when a session opens such a file.** They were in the instructions of every session.
- **Completions come from mise.** The first Tab on a command asks mise for its tool's own completion, which it caches per version. `upd` used to generate a file for each tool, and `kubectl`, `kubectx` and `procs` completed nothing because theirs were wrong.
- **The zsh-completions pack works**, so `node`, `cmake`, `openssl`, `diskutil` and others complete. sheldon added it after `compinit` had run, too late to be found.
- **Scripts are mise tasks.** `kill-port`, `prune`, `clean-dls` and `xcode:reset` (was `unfuck-xcode`) are global tasks, which gives them `--help` and completion. [zarg](https://github.com/radiosilence/zarg), which did that for them as scripts, has a repository of its own. The other scripts, and about 140 aliases and functions, are gone: they were hardly used, or not at all.
- **`kill-port` only stops what is listening.** It also killed the clients of that port, such as the browser with the page open.
- **`clean-dls` only deletes clutter.** It went on to delete every folder under 3 MB, without saying so.
- **sheldon is gone.** The plugins are clones that `mise bootstrap` updates.
- **`na` completes as the project's package manager**, aube included. It asks ni, which reads the lockfile or `packageManager`.
- **Commits work on Linux.** `sign.conf` signs with 1Password's app, which Linux does not have, so `mise bootstrap` turns signing off there, unless the machine names another program.
- **Helix uses oxfmt, oxlint and tombi**, as Zed does.
- **CI runs `hk check`**, the same checks as the commit hook, and starts zsh with this configuration.
- **Most of the documentation is gone.** It repeated comments and `--help`, or described migrations that are over.
- **Login shells find Homebrew and mise** through `profile.sh`. Only `.zshrc` set `PATH`, so Herdr Core and the agents it starts ran macOS's git.
- **git signs in to GitHub through gh.** The keychain asks for a password when one git reads the token another saved, which left pushes hanging.
- **bash-ls-rs replaces bash-language-server** in Zed and Helix. It runs shellcheck as soon as a script changes.
- **kakehashi highlights and checks scripts inside YAML, TOML and TypeScript** in Zed, whose own queries cannot be extended.
- **Monokoan** is the theme for Zed and Herdr, copied from [monokoan-themes](https://github.com/radiosilence/monokoan-themes).
- **hk replaces lefthook.** It is a tool on every machine, so that a branch whose `mise.toml` does not name it can still commit.
- **`upd` gets past Homebrew and the App Store.** It turns off Homebrew's upgrade prompt, leaves out `version :latest` casks, which were reinstalled on every run, and installs App Store apps separately, because macOS 27 broke `mas upgrade`.
- **NetBird comes from homebrew/cask.** On a machine set up from NetBird's own tap, remove `netbird-ui`, `netbird` and the tap before running `upd`.
- **Shared tasks from repo-tools are fetched daily.** mise keeps the first copy until its cache is cleared.
- **SSH reuses connections** for ten minutes, which takes completing a remote path from five seconds to 0.3.
- **Tools are in roles**, so a headless machine does not install toolchains it never runs.

### November

- **mise bootstrap replaces the Taskfile and the Brewfile.** Packages, links and setup steps are declared in `config.d/mise`, and a new Mac never installs Homebrew.
- **lig replaces fzf-tab**, to complete as you type and from Fig's specs.
- **[grove](https://github.com/radiosilence/grove) replaces the Herdr pickers, the `wt` plugins and gh-board** with one dialog for worktrees, pull requests, issues and folders.
- **Claude's quota shows in Herdr's status bar**, from a vendored herdr-usage-bar.
- **mise's shims are off `PATH` in interactive shells.** They ran ahead of Homebrew and resolved every tool on each call.
- **The 1Password CLI is not a mise tool.** Its plugin fetched a list of releases on every shim call, a second each time.
- **zellij, omp and gram are gone.** The Herdr app replaced the first, and the others were unused.

### October

- **The Herdr app replaces the herdr TUI**, with its default `cmd` keys, which gives `ctrl-a` and `ctrl-t` back to the shell.
- **The shell starts faster.** It took a second or two, because files that edited `PATH` after mise activated made mise evaluate everything twice.
- **mergiraf merges syntax trees**, so changes to neighbouring lines do not conflict.
- **sccache caches every Rust build.** A shared target directory would have made parallel builds wait for each other.
- **Claude sessions** read 1Password through a service account, because Touch ID needs someone at the laptop; push before running slow checks; and raise reminders from `~/REMINDERS.md`.
- **The guv, area and pair skills** run crews and pairs of Claude sessions.

### September

- **sift replaces beets**, as one binary with no Python.
- **Work configuration stays out of this repository**, which is public: `.claude-work/` and `mcp.json` are ignored.

### August

- **`setup-linux`** sets up headless Ubuntu and Debian machines.
- **`upd` sets up git signing** from the 1Password agent.
- **Claude runs in auto mode** instead of bypassing permissions.
- **Zed ignores `node_modules`.** One checkout had 16 million entries, and Zed used 18 GB.

### July

- **Homebrew's make, coreutils, findutils, curl and libressl come before macOS's**, which are years old.
- **Claude's profile follows the directory**, through mise's `[env]`.
- **suvadu records shell history** that agents can query. atuin was tried and dropped.

### June

- **A Lima VM opens untrusted files**, for malware analysis.
- **No tokens are kept in files.** mise asks `gh auth token` for GitHub's.

### January to April

- **Tools moved from Homebrew to mise**, and packages into roles.
- **Touch ID unlocks sudo**, for 30 minutes at a time.

## 2018 to 2025

- **2025:** fish until July, then zsh again. Scripts rewritten in Rust. Claude Code.
- **2024:** mise replaces asdf, and a Brewfile replaces a setup script. vim is gone.
- **2023:** sheldon replaces zgenom, and 1Password becomes the SSH agent. Helix.
- **2021:** Apple Silicon. Starship replaces Powerlevel10k. zoxide, broot and WezTerm.
- **2020:** the first setup script. delta and Powerlevel10k.
- **2019:** `.zshrc` split into numbered files. asdf, antibody and Kitty.
- **2018:** the first commit, on 2 May: Alacritty, tmux and prezto.
