# Cheatsheet

Comprehensive reference for this dotfiles setup - custom scripts, aliases, functions, and tooling.

## Custom Scripts (`~/.dotfiles/scripts/`)

zsh, on `$PATH` directly — nothing to build. Run any with `--help` for full options.

### System & Maintenance

| Command                      | Description                                                            |
| ---------------------------- | ---------------------------------------------------------------------- |
| `upd [-v]`                   | Update everything - pulls dotfiles, runs `mise bootstrap --upgrade`    |
| `kill-port <port> [-n]`      | Kill process on port (`-n` dry-run, `-s` signal)                       |
| `prune [paths] [-s kb] [-y]` | Find and delete small directories (default 3MB threshold)              |
| `unfuck-xcode`               | Reset Xcode CLI tools when they're corrupted                           |

### Git Workflow

| Command                    | Description                                                |
| -------------------------- | ---------------------------------------------------------- |
| `git-sync [-y]`            | Delete local branches already merged to main               |
| `git-squash [parent] [-n]` | Squash commits for clean PR history (default parent: main) |

### Media & Audio

| Command                         | Description                                              |
| ------------------------------- | -------------------------------------------------------- |
| `to-audio flac\|opus [paths]`   | Convert audio (flac=lossless, opus=lossy efficient)      |
| `embed-art [paths]`             | Embed cover.jpg/png into FLAC files                      |
| `clean-exif [paths]`            | Strip EXIF data from images                              |
| `extract-exif-from-flac <file>` | Check FLAC embedded art for EXIF data                    |

### File Operations

| Command                        | Description                                               |
| ------------------------------ | --------------------------------------------------------- |
| `vimv [files]`                 | Batch rename files in $EDITOR - edit names, save to apply |
| `clean-dls [paths] [-n]`       | Remove scene release garbage (nfo, txt, samples)          |
| `gen-diff <img1> <img2> <out>` | Generate visual diff between two images (zsh function)    |
| `url2base64 <url>`             | Fetch URL content and output as base64 data URL           |

### Downloads & Import

| Command                      | Description                                               |
| ---------------------------- | --------------------------------------------------------- |
| `imp <urls>`                 | Download + extract + sift music import (aria2c parallel) |
| `parallel-dl-extract <urls>` | Parallel download and extract archives                    |

Everything above lives in `scripts/` as zsh and takes `--help`, `--version` and
`--completions zsh|fish|bash`. All three come from the same
[zarg](../zsh-plugins/zarg/README.md) declaration the script parses with, so the
completions always match the flags on offer.

**[scripts/README.md](../scripts/README.md)** covers each one properly, with examples.

---

## Shell Functions

Located in `~/.config/zsh/functions/`.

| Function             | Description                                                    |
| -------------------- | -------------------------------------------------------------- |
| `fm`                 | **Fuzzy merge** - fzf select branch to merge                   |
| `fr`                 | **Fuzzy rebase** - fzf select branch to rebase onto            |
| `take <path>`        | Create directory and cd into it                                |
| `taketmp`            | Create temp directory and cd into it                           |
| `using <cmd>`        | Check if command exists (returns 0/1)                          |
| `fonts! [-f] <urls>` | Elegant font installer with progress (`-f` force overwrite)    |
| `install-terminfo <host>` | Install terminfo entries (ghostty, etc) to remote host via SSH |
| `upd`                | Alias for `converge` - the whole system-convergence run          |

---

## Shell Aliases

### Git (`git.zsh`)

80+ aliases. Here are the greatest hits:

**Basics**

```
g          git
gs         git status -sb
gst        git status
gd         git diff
gds        git diff --staged
glog       git log --oneline --graph --decorate
```

**Adding & Committing**

```
gaa        git add --all
gap        git add --patch
gau        git add --update
gcmm <msg> git commit -m <msg>
gc!        git commit --amend
gca!       git commit -a --amend
gcn!       git commit --amend --no-edit
```

**Branches & Checkout**

```
gco <br>   git checkout <branch>
gcb <br>   git checkout -b <branch>
gb         git branch
gba        git branch -a
gbd        git branch -d
gbD        git branch -D
```

**Push & Pull**

```
gp         git push
gpl        git pull
gpf        git push --force-with-lease
gpf!       git push --force
gpsup      git push --set-upstream origin $(current_branch)
gup        git pull --rebase
gupa       git pull --rebase --autostash
```

**Rebase & Merge**

```
grbi       git rebase -i
grba       git rebase --abort
grbc       git rebase --continue
gm         git merge
gma        git merge --abort
```

**Stash**

```
gstaa      git stash apply
gstp       git stash pop
gstl       git stash list
gstall     git stash --all
```

**Reset & Clean**

```
grhh       git reset --hard
groh       git reset origin/$(current_branch) --hard
gpristine  git reset --hard && git clean -dfx
gru        git reset --
```

**Misc**

```
grt        cd to git root
gwip       WIP commit (add all, commit --wip--)
gunwip     undo last WIP commit
glola      log --graph --all
```

### Utilities (`utils.zsh`)

```
whatport <port>   lsof -i :<port> - find what's using a port
listening         lsof -iTCP -sTCP:LISTEN - all listening ports
psg <pattern>     procs --tree | grep - search processes
recent [time]     fd --changed-within <time> - recently modified (default: 1h)
sizes [path]      dust -d 2 - disk usage breakdown
```

### Package Managers

```
b / ba / bi / bt   bun / bun add / bun install / bun test
m / mi             mise / mise install
```

### Navigation

```
z <partial>   zoxide - smart cd with frecency
..            cd ..
...           cd ../..
```

### Kubernetes (`k8s.zsh`)

```
klg <pod>     kubectl logs -f (follow logs)
ksh <pod>     kubectl exec -it -- /bin/sh (shell into pod)
kgp <pat>     get pods | rg (search pods)
kgpw <pat>    get pods -w | rg (watch pods)
kcme <cm>     edit configmap
ksv <secret>  view secret (base64 decoded)
kkp           kill pods (fzf multi-select with TAB)
```

### Misc

```
cat           bat (syntax-highlighted)
gh            gh with GITHUB_TOKEN unset (uses keyring)
```

---

## Modern CLI Replacements

These are configured as defaults or available directly.

| Old     | New      | Why                                                |
| ------- | -------- | -------------------------------------------------- |
| `cat`   | `bat`    | Syntax highlighting, line numbers, git integration |
| `ls`    | `lsd`    | Icons, colors, tree view                           |
| `cd`    | `zoxide` | Learns frecency, `z partial-match` jumps anywhere  |
| `du`    | `dust`   | Visual bar charts of disk usage                    |
| `ps`    | `procs`  | Color-coded, tree view, searchable                 |
| `grep`  | `rg`     | Ripgrep - fast, respects .gitignore                |
| `find`  | `fd`     | Simpler syntax, fast, respects .gitignore          |
| `diff`  | `delta`  | Syntax highlighting, word-level diffs              |
| `curl`  | `xh`     | HTTPie-like, colorized, sensible defaults          |
| `wrk`   | `oha`    | HTTP load testing with live TUI                    |
| `wc -l` | `tokei`  | Code stats per language                            |

---

## Completion popup (lig)

[lig](https://github.com/KevenGoncalves/lig) wraps the shell in a pty and shows completions in a popup as you type, from Fig's specs or a command's `--help`. Settings are in `~/.config/lig/config.toml`; `lig config` prints every option.

- `Enter` - Accept the suggestion, or run a line that is already complete
- `Tab` / arrows - Move through suggestions
- `Esc` - Close; `Tab` then falls back to zsh's own completion
- `Ctrl-Space` - Toggle the popup
- `Ctrl-R` / `Alt-R` - History, all or this directory

`ssh` runs as `lig ssh`, so the popup works on remote hosts too. fzf's own Ctrl-T, Alt-C and `**` bindings are not loaded.

Setting `LIG_DISABLE=1` in the environment the terminal starts its shell with turns it off; `LIG_DISABLE=1 zsh` from a prompt still runs inside the outer lig.

---

## Tool Management

### Mise (Runtime Versions)

```bash
m             # mise
mi            # mise install (from mise.toml)
mise use node@22   # set version for project
mise ls            # list installed
```

Tools every machine gets are in `config.d/mise/conf.d/03-tools.toml`, and the rest in the roles under `config.d/mise/roles/`; the repo-root `mise.toml` only holds hk and the linters its hooks run for this repo.

### Packages

```bash
mise bootstrap --dry-run        # what upd would change
mise bootstrap status           # every part, and what differs from the config
mise bootstrap packages status  # every declared brew, cask, mas and apt package
```

Core packages are in `config.d/mise/conf.d/04-packages.toml`, roles in `config.d/mise/roles/`, and a machine's roles in its gitignored `config.d/mise/config.local.toml`.

---

## Directory Structure

```
~/.dotfiles/
├── scripts/                # Standalone commands (zsh)
│   └── lib/functions/     # Shared output helpers, autoloaded
├── zsh-plugins/            # Local zsh plugins (zarg)
├── config.d/
│   ├── mise/              # Global mise config: tools, packages, roles, links, tasks
│   └── zsh/
│       ├── conf.d/        # Modular zsh configs, loaded alphabetically
│       ├── functions/     # Custom shell functions
│       └── completions/   # Generated completions
├── docs/                   # Documentation (you are here)
├── docs-local/            # Work-specific docs (gitignored)
├── git.d/                  # Git config
├── ssh.d/                  # SSH config
├── .zshrc                  # Shell entry point
├── mise.toml              # Runtime versions
└── setup-macos             # Bootstrap script
```

---

## Quick Reference

**Update everything:** `upd`

**Kill port 3000:** `kill-port 3000`

**Clean merged branches:** `git-sync`

**Squash before PR:** `git-squash`


**Batch rename:** `vimv *.jpg`

**Convert to opus:** `to-audio opus *.flac`

**Check disk usage:** `sizes` or `dust`

**Find recent files:** `recent` or `recent 2d`

**What's on port 8080:** `whatport 8080`
