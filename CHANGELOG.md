# Changelog

A history of this dotfiles repo from its inception in May 2018 through February 2026. 1421+ commits across 8 years of terminal tinkering, tool-hopping, and eventual convergence on a zsh-first setup.

---

## 2026

### December

**Login shells find Homebrew and mise without `.zshrc`.** `PATH` was only set up in `.zshrc`, which `zsh -lc` and `bash -lc` do not read, so programs that take their environment from a login shell got macOS's order, with `/usr/bin` ahead of Homebrew and no mise. Herdr Core is one, and the agents it starts inherit it, so they ran Xcode's git. `profile.sh` now sets it for both shells, sourced by a managed line in `~/.zprofile` and `~/.profile`. Interactive shells are unchanged, since `mise activate` removes the shims.

**git signs in to GitHub through gh on every machine.** `git.d/credential.conf` makes `gh auth git-credential` the only helper for github.com over HTTPS, which until now only `setup-linux` arranged. On macOS both Homebrew's git and Xcode's read the token from the keychain, each with its own `git-credential-osxkeychain`, and the keychain asks for the login password when one reads what the other saved. A push from a process that finds `/usr/bin/git` first therefore hung on a dialog.

**kakehashi runs bash-ls-rs.** [bash-ls-rs](https://github.com/radiosilence/bash-ls-rs), called bash-lsp until 0.2.0 and a port of bash-language-server to Rust, checks the scripts embedded in other files, and serves shell scripts in Zed and Helix. It runs shellcheck as soon as a script changes, where bash-language-server waits half a second, and checks every script in a file that was open when Zed started. The `dev` role installs it with shellcheck and shfmt, which until then were on the path only in repositories that pin them. bash-language-server is no longer installed; `mise uninstall --all npm:bash-language-server` removes it from a machine that has it.

**Fujifilm's Mac apps.** The `photo` role installs Tether App, which receives photos over USB or Wi-Fi as they are taken, and X RAW Studio, which converts raws with the camera's own processor over USB. PC AutoSave, which copies a card over Wi-Fi from older cameras, has no cask.

**Completions for photowalker.** The completions task generates `_photowalker`. It needs a photowalker that has the `completions` command, which 0.0.1 does not, and is skipped until then.

**`upd` no longer stops at a Homebrew prompt.** Homebrew now asks before `brew upgrade`, so the post-packages hook sets `HOMEBREW_NO_ASK`. It also passes `--greedy-auto-updates` instead of `--greedy`, which leaves out `version :latest` casks: `brew upgrade` does not record the checksum of what it downloaded, so once dither's build changed it was reinstalled on every run. dither and kōan update themselves.

**Zed highlights and checks scripts embedded in other files.** The shell in a workflow's `run:`, a Taskfile, a mise task or a Pulumi `Command` was one long string, since Zed's queries for embedded code are built in and neither settings nor extensions can add to them. [kakehashi](https://github.com/atusy/kakehashi), a language server attached by the `zed-kakehashi` extension, colours it through semantic tokens and gives it completion, hover and shellcheck through bash-language-server. `config.d/kakehashi` holds the queries that say where to look: by key in YAML and TOML, by `Command`, or by what only shell contains, such as `; then` or a heredoc, in JavaScript and TypeScript, and by file extension in ConfigMaps and heredocs. A comment names the language of any other template, as in `/* awk */`. Parsers are installed along with kakehashi, because a file opened while it looks for one can stay plain until it is edited. shellcheck runs behind a wrapper, because the script reaches it with the file's indentation and with `${{ }}` or `${}` that belong to the file around it. A template's `${}` is also kept from the shell parser, which would otherwise lose its place at the first `${server.address}`: `config.d/kakehashi/template` reads the template a second time to take the script out from between them. A heredoc with a `${}` in it stays plain, because kakehashi misplaces colours there.

**Cloudflare's CLI.** The `infra` role installs `cf`, which manages a Cloudflare account's resources from the shell, and the completions task generates `_cf`. It is declared as `npm:cf` because mise's registry gives the short name to Cloud Foundry's CLI.

**NetBird is one cask.** The `netbird` role installs `netbird-app` from homebrew/cask, NetBird's signed package, which contains the app, the CLI and the daemon. The cask in NetBird's own tap has an install step that mise cannot evaluate, which is why the role carried an install task that called `brew`; that task and the login task are gone. A machine set up from the tap has to remove `netbird-ui`, `netbird` and the tap before its next `upd`, as the two installs share a daemon. The login is kept in `/var/lib/netbird`.

**hk replaces lefthook.** hk is in `03-tools.toml`, so every machine has it. Its hooks are installed per clone and shared by every worktree, and one on a branch whose `mise.toml` does not name hk would otherwise be unable to commit. The completions task generates `_hk`. This repository's own hooks move from `lefthook.yml` to `hk.pkl`, which amends the ones shared from repo-tools and so gains the private key and merge conflict checks. shfmt was skipped wherever it was not installed; `mise.toml` now provides it. The RuboCop step is gone, as there is no Ruby here.

**Monokoan, a theme for Zed and Herdr.** Monokai Pro's hues in Monokai Pro's arrangement (red keywords, green functions, yellow strings, purple numbers, cyan types, orange parameters), a little less saturated, on the plain greys of kōan's design. The green is kōan's mint, which is also the accent. `zed/themes/monokoan.json` holds a dark and a light one, and `herdr-app/themes/` has a file for each. Every colour of code has at least 4.5:1 on its ground. Both are published in [monokoan-themes](https://github.com/radiosilence/monokoan-themes), where they are generated; the copies here follow it. Herdr reads a changed theme again after `herdr-app do layout.switch --name main-usage`. Monokai Pro and Zedokai are still installed.

**Sessions do not wait for pull request CI.** The global `CLAUDE.md` said which jobs a personal pull request runs but not that nobody waits for them, so sessions kept watching checks before handing off. It now says so, along with the reason it is safe: `Checks` on `main` gates every release and deploy. Security audits join builds as `main`-only jobs. `PROJECTS.md` and the `guv` skill, which still described a full run on the release pull request, agree.

**CI/CD rules for personal projects.** The global `CLAUDE.md` gains a section on them: a pull request runs the basic checks on Linux, `main` runs the full pipeline with every build, and a release publishes, all from one shared pipeline. Builds on pull requests held the scarce macOS runners and slowed review without replacing the builds on `main`. `PROJECTS.md` states the same for the radiosilence repositories.

**App Store failures no longer fail `upd`.** macOS 27 dropped the private App Store endpoint mas uses to install and update apps, so `mas upgrade` fails with "No bag entry" and took the whole `mise bootstrap --upgrade` run down with it. `converge` now runs the bootstrap with only the brew, brew-cask and apt managers, then installs missing `mas:` entries as a separate step whose failure prints a warning. It no longer upgrades them: the failed upgrade also raised an App Store dialog on every run, and the App Store keeps its own apps updated. A package manager added to `[bootstrap.packages]` later has to be added to that list too.

**Shared mise tasks are refreshed daily.** radiosilence's repositories include repo-tools' `tasks/` from `main` as a git source, which mise fetches once and keeps until its cache is cleared, never refreshing it on its own. `25-mise.zsh` deletes `remote-git-tasks-cache` when it is more than a day old, so a shared task added or fixed in repo-tools reaches this machine within a day. CI starts with an empty cache and always has the current tasks.

**dotfiles tasks are listed.** `dotfiles:completions` and `dotfiles:os-upgrade` are meant to be run by hand, so they are no longer hidden from `mise tasks`. They are global tasks and so appear in every project's list, where the `dotfiles:` prefix marks them as not the project's own. `bootstrap` stays hidden: `mise bootstrap` is its entry point, and running it alone skips the packages, dotfiles and tools steps that come before it.

**leech is now muzamana.** The project and its crates are renamed muzamana and its command is `mza`. `02-aliases.toml` and `03-tools.toml` install `github:radiosilence/muzamana`, `01-settings.toml` excludes it from the release-age delay, and the completions task generates `_mza` and has it call clap's `_clap_dynamic_completer_mza`. The command exists only from the first release under the new name; earlier releases carry the old binary.

**SSH reuses connections.** `ssh.d/multiplex.conf` turns on `ControlMaster auto` for every host, with sockets at `~/.ssh/cm-%C` kept for ten minutes after the last session. leech completes a host's paths with a fresh ssh on every keystroke, which took about five seconds to a tailnet host; reusing the connection brings it to about 0.3 seconds, and repeated git pushes to one remote gain the same way.

**A local lig build comes first.** `.zshrc` launches lig from `installs/lig/local` when a build is linked there with `mise link lig@local <dir>`, and from mise's release otherwise, so a patched lig (the radiosilence fork, whose zsh completion no longer holds up typing while a slow completer runs) can be used on one machine without a release. The link is the switch; pinning `lig = "local"` in the machine's `config.local.toml` as well keeps the `lig` on `PATH` (and `lig ssh`) the same binary, and removing the link returns the shell to the release. The post hook's cache is named after the binary's resolved path and also follows its mtime, because a rebuilt local build keeps its path.

**leech.** leech copies files between machines over BitTorrent, negotiated over SSH. Its completions are clap's dynamic ones: the generated `_leech` calls `leech` at each Tab, so subcommands and local or remote paths complete from the installed binary. clap's zsh script only registers its completer when it is first loaded, so the generated file also calls it, or the first Tab in each shell would complete nothing. lig has no spec for leech, so it asks zsh, which runs the completer in the background (see the radiosilence lig fork) and so lists a host's paths without holding up typing.

**Tools in roles.** `03-tools.toml` keeps only what every machine needs: the shell's plugins and prompt, the git pager and merge driver, aube for mise's `npm:` backend, yq for the bootstrap task, the everyday CLIs and kubectl. Language toolchains and LSPs move to `dev`, pulumi, hcloud and cloudflared to `infra`, the Datadog and Snowflake CLIs to `work`, koan, sift and yt-dlp to `media`, tubele-solver to `gaming`, and the mail, calendar, TfL and folk CLIs to a new `personal` role. A headless box no longer installs toolchains it never runs, and a Linux machine can take roles now that they carry tools. rust and sccache share a role because the cargo config runs every build through sccache. AWS (awscli, aws-sso-util, aws-vault), gcloud, cf-terraforming and qemu are gone, with their zsh files; ios-deploy moves to `dev`.

### November

**askama in Claude Code.** The personal profile enables the `askama` plugin from askama-analyzer's own marketplace, so Claude Code's LSP tool understands Askama templates the way the rust-analyzer plugin covers Rust. The binary itself is a mise tool. `attribution` moves to the top of `settings.json`, where Claude Code writes it, so the file stops showing a diff after Claude Code saves it.

**A map of the radiosilence workspace.** `PROJECTS.md` describes every project under `~/workspace/radiosilence`: what it is, its stack, what it is deployed as and where, and the rules that span them, such as infrastructure living in jaritanet. It is linked there as `CLAUDE.md`, so Claude Code loads it in any session under the workspace and nowhere else, without surveying the repositories each time it is asked about them.

**mise bootstrap replaces the Taskfile and the Brewfile.** mise now installs Homebrew formulae, casks and App Store apps itself, apt packages on Linux, and deploys dotfiles, so the package lists, links and setup steps are declared in `config.d/mise` and one `mise bootstrap` applies them. `Taskfile.yml`, `Brewfile`, `brewfiles.d`, `dotfiles-roles.yml.template` and `packager.d` are gone, and a new Mac never installs Homebrew. `upd` pulls the repo and runs `mise bootstrap --upgrade` from `~`, so a project's own `[bootstrap]` sections and `bootstrap` task stay out of it.

- Packages: `conf.d/04-packages.toml` is what `core.rb` and setup-linux's apt line were. Keys shared by both platforms are unprefixed, so they install through apt on Linux and brew on macOS. Every `brew:` and `brew-cask:` entry carries `os = "macos"`, because mise's brew manager also runs on Linux, where a cask with no Linux build fails instead of being skipped. `postgresql` is now `postgresql@19`, the formula the alias named, since mise cannot track an alias.
- Roles: each Brewfile role is `roles/<role>.toml`, included from the gitignored `config.local.toml`, which also replaces `Brewfile.local`. The first `upd` writes it from `dotfiles-roles.yml` and deletes that file; a machine without one gets the commented template. Config environments were the alternative, but a global environment also loads every project's `mise.<env>.toml` and reaches project tasks as `MISE_ENV`.
- Links: dotfile groups link `config.d` and `.claude-personal`. herdr-app's tracked files are linked one by one, so the `usage-bar` mod becomes a directory of links, and a mod removed from the repo loses its links on the next apply instead of needing the stale-link sweep. The work profile's links move to `config.local.toml`, because mise stops on a missing source. The ssh `Include` line is a line edit; `~/Brewfile` and the herdr TUI's links are `absent` entries. grove is a `[bootstrap.repos]` entry, installed by a post-repos hook.
- Setup steps no section can declare (the PAM edit with its revert, the sudo timeout, Rosetta, git signing, the SSH remote and agent, the gitconfig include, Claude Code) are the `bootstrap` file task, and completions are `dotfiles:completions`. The sudo timeout stayed a guarded step: as a `[bootstrap.files]` entry, checking the root-only file asked for sudo on every run.
- Casks Homebrew installed stay Homebrew's, and mise never upgrades them, so a post-packages hook runs `brew upgrade --cask --greedy` where `brew` exists.
- On Linux `upd` skips packages, so it still never needs root; `mise run dotfiles:os-upgrade` replaces `task os:upgrade`. mise comes from its installer on both platforms, and `upd` self-updates it only there; a Homebrew-installed mise is left to Homebrew. uv is a mise tool on Linux in place of astral's installer.
- Dropped: `secrets:populate`, whose template had no keys left; the beets-to-sift move, a month old; brew's `sheldon` for Intel, since mise's brew manager does not run on Intel Macs; `HOMEBREW_BUNDLE_*` and `bb`.

**No Claude attribution in PR descriptions.** `attribution.pr` is empty in the personal Claude settings, so Claude Code no longer adds its footer or session link to PRs. The rule against them in `CLAUDE.md` moves from coding standards to Git & GitHub and now overrides harness and skill attribution instructions.

**Cmd-K clears the terminal in Herdr.** Herdr has no clear command, so `cmd-k` sends Ctrl-L: zsh clears the screen and full-screen programs redraw.

**Claude TypeScript rules.** The global `CLAUDE.md` bans type assertions and requires zod parsing for non-GraphQL external data, and fixes how the company name is written.

**wt plugins and gh-board removed.** grove covers worktrees, PRs, issues and clean-up in the Herdr app, so the `wt-core` and `wt-herdr` shell plugins (`wt`, `wth`, `wtpr`, `wti`, `wtrm`, `wtclean`) only duplicated it. gh-board was their last caller, through `wtpr-space`, and had stopped being useful, so it goes with its `popup-gh` launcher and `cmd-shift-g` binding.

**lig replaces fzf-tab.** fzf-tab only opened on Tab and could only show what zsh's completers produced; [lig](https://github.com/KevenGoncalves/lig) completes as you type from Fig's specs, with zsh's completers as a fallback. Inside lig, fzf's shell integration is not loaded and Ctrl+R is lig's history, so there is one picker; shells lig does not wrap keep fzf. `ssh` is aliased to `lig ssh`. lig is launched from the mise `latest` path because `.zshrc` re-execs into it before mise activates, and its hook cache is keyed on the resolved version because mise keeps release mtimes. `specs/gh.json` is lig 1.4.0's built-in gh spec with two fixes so repository arguments complete: the GraphQL query was passed with literal shell quotes, and the `--jq` output (one JSON document per line) was read as an array. It can go once lig ships the fix. `specs/just.json` replaces the built-in just spec, whose generator kept only Fig's alias listing and lost the recipe one, so `just <recipe>` matched nothing and fell through to zsh; it lists public recipes with their doc comments, through `jq`.

**Unused tools removed.** herdr-app replaced zellij as the multiplexer, so zellij goes with everything built for it: its config, the `wt-zellij` backend (`wtt`), autoattach, `zj`/`zp`, the socket-dir workaround, and the `zellij-urls` picker. omp (Oh My Pi), the gram editor and the ni retraining aliases go too; each was unused or uninstalled, and git history keeps them if they come back. `docs/new-tools.md` restated upstream usage for tools that have their own `--help`.

**Brew roles match the Brewfiles.** Three taps provided nothing still listed (graphite, mirrord, hashicorp), and `tailscale-app` was in both `networking` and `tailscale`. The role comments in the template described packages long since dropped.

**Android env only with Android Studio.** `17-android.zsh` exported `JAVA_HOME` into the Android Studio bundle unconditionally, which pointed every JVM tool at a missing directory on machines without it.

**Herdr usage bar.** Claude's five-hour and weekly quota sit in the Herdr status bar via a vendored [herdr-usage-bar](https://github.com/berkeatac/herdr-usage-bar), in a `main-usage` clone of the shipped layout. Layouts in `config.d/herdr-app/layouts` are now linked by `task link`. The mod is patched to find the Claude login under a custom `CLAUDE_CONFIG_DIR`; see `docs/herdr-app.md`.

**Herdr pickers move to grove.** The worktree, PR, issue and zoxide popups ran fzf in hidden herdr-core terminals, one mod and one zsh wrapper each, and could show nothing the shell command didn't print. [grove](https://github.com/radiosilence/grove) replaces them, and the duplicated `space-next`/`space-prev` mods, with one native dialog that shows open spaces, uncommitted changes, PR state and a preview, and adds worktree removal and cleanup. It also fixes fork PRs opening the wrong checkout (#117) for the app; `wtpr` in the shell still has it. It is a separate repo so it can be shared on herdr.dev; `task link` clones it to `~/.local/share/grove` and copies its mods in, because the app draws icons only from inside its own folder. `alt-shift-i` opens the issues tab. The `wtpr-pick`, `wth-pick` and `wti-pick` wrappers are gone; `wt`, `wth`, `wtpr` and `wti` stay for the shell.

**mise config trimmed.** `auto_install` and `not_found_auto_install` were set to their defaults. `experimental` gated nothing in use: hook-env output and minimum-release-age resolution are identical without it. The `broot` alias matched the registry entry, and the `fastfetch` alias pinned the GitHub backend where the registry now uses aqua. The `vfox` CLI was installed but never called; mise runs vfox plugins itself.

**Claude persona: Ricky from Trailer Park Boys.** The chat persona in the global `CLAUDE.md` moves from a Cyberpunk 2077 barfly to Ricky. The rule that the persona stays out of anything written for other readers is unchanged.

**mise activate no longer adds shims.** `activate_shims` defaults to true, which puts the shims directory on `PATH` ahead of `/opt/homebrew/bin` alongside the per-prompt hook. node is not a global mise tool, but old project installs leave a `node` shim, so outside a node project every `node` call (including starship's prompt module) went through the shim, which resolves every configured tool before falling through to brew's node. With the setting off, the hook alone manages `PATH`.

**gh-board: GitHub inside the Herdr app.** Reviewing, merging and unblocking PRs across a few dozen repositories meant a browser tab per repository and a page load per action. The `gh-board` mod (`cmd-shift-g`) shows every added repository's PRs and Actions in one place and acts on them without leaving Herdr; its Fix button opens a PR's worktree and starts Claude on what is failing. It uses the `gh` CLI's token and GraphQL, polls within the shared rate budget, and speeds up only for repositories where something is about to change. See `docs/gh-board.md`.

**`wtpr-space` for programs.** The `wt-herdr` backend now records the id of the space it selects or creates, and `wtpr-space <ref> <file>` writes it to a file instead of priming an agent. Programs that open a PR or issue worktree to start their own agent there get the exact space rather than guessing it from a branch name, which collides across repos.

**1Password CLI dropped from mise.** Its entry was limited to Linux with `os = ["linux"]`, but mise still resolves every configured tool on each shim call before applying the OS filter, and the vfox plugin's `available` hook fetched the release list over the network each time. Every shim (`node`, as run by starship's prompt module) took about 1.2 s instead of 0.25 s, past starship's 500 ms command timeout, on macOS and Linux alike. Headless Linux boxes have no 1Password agent to talk to, so the CLI goes rather than moving.

### October

**`/code-review` without `--comment`.** Posting each finding as an inline PR comment, then a reply and a resolve per thread, kept hitting GitHub's rate limit for comments nobody else read. The pair skill's tuning review and CLAUDE.md now keep findings in the session; `--comment` is for reviews whose findings someone else has to act on.

**pair no longer waits for plan sign-off.** The partner still agrees the plan before any code is written, and the driver posts it in the chat, laid out with tables, diagrams and snippets where they help so it can be checked at a glance, but starts coding without waiting for sign-off. The user reviews the PR and can still interrupt when the posted plan looks wrong; an unsettled disagreement goes in the PR body.

**Teammates, fellas and pair partners lose their Herdr layout labels.** Herdr's agent tree already lists every Claude started with `hc run` under the session that started it, so the `herdr.space` and `herdr.tab` labels that gave each one a space, a shared "team" tab or a pane beside its driver only added windows to manage. The skills and CLAUDE.md keep the `hc` commands and the `CLAUDE_CONFIG_DIR` handoff.

**New space from a zoxide pick.** `cmd-n` opens a space in the focused pane's folder, so starting work elsewhere meant a new space and then `zi`. `cmd-shift-n` opens the `popup-space` mod, which runs `zoxide query -i` in a dialog and opens a space in the chosen folder. Herdr's own folder chooser is the system Finder dialog, which has no frecency.

**herdr TUI removed; guv and area use the Herdr app.** With the Herdr app in place the TUI had no remaining users, and keeping both installed meant two `herdr` sessions that the skills and helpers could confuse. Its mise entry, config, Claude agent-state hook, completion, Ghostty `initial-command` and zsh shims are gone; `task link` removes the old links. The guv and area skills checked `HERDR_ENV` and drove the TUI's CLI, so inside the app they fell back to Claude's in-process teammates, which have no pane, no status in the sidebar and no clear-and-reuse. They now check `HC_TERMINAL_ID` and start each fella or guvnor with `hc run` as a child of its manager, labelled into a Herdr space of its own, so it reports with `hc send` and hc notifies the manager when it is blocked or exits; briefs, reads, waits and clears go through `hc` as well, as do `pair`'s partner replies; the partner opens as a pane beside its driver, carrying the driver's space and tab labels, where before it ran hidden. Outside guv mode, CLAUDE.md now describes lightweight teammates started the same way, for an independent task that does not justify a crew; they open as panes in a shared "team" tab of the driver's space, since teammates without Herdr labels run with nothing on screen. Every Claude started with `hc run` is given `CLAUDE_CONFIG_DIR` explicitly: hc starts programs without the caller's environment, so mise's per-directory profile never applies and Claude falls back to the unauthenticated default profile.

**pair skill (experimental).** Review after the PR is open catches problems once the work is done and the context to fix them cheaply has gone. `/pair` keeps a same-model partner subagent alongside the session: it agrees the plan before any code is written and sees each logical chunk as it lands, so the final review should find nothing. The partner is a fresh session rather than a fork so its read is not anchored on the driver's context, and it stays alive for the whole task so it accumulates context across rounds. In the Herdr app it runs as a child terminal started with `hc run`, so the user can watch the exchange and step in; elsewhere it is a subagent. The agreed plan goes to the user for sign-off before work starts. While the prompt is being tuned, each paired PR also gets `/code-review --comment`, and whatever that review finds is treated as a gap in the pairing prompt.

**Faster shell start.** A new shell took one to two seconds to show a prompt. mise treats a `PATH` changed since its last `hook-env` as dirty, and four conf.d files that prepend to `PATH` sorted after `25-mise.zsh`, so the first prompt repeated the full environment evaluation that activation had just done. Those files are now `17-*.zsh`, and `25-mise.zsh` notes that every `PATH` edit must sort before it. Moving them exposed a second fault: `mise activate` output begins with a literal copy of the current `PATH`, so the cached activation reset `PATH` to whatever it was when the cache was written, discarding any earlier edit. Activation now runs live, which costs one ~25 ms fork. On macOS, gcloud and the 1Password CLI now come only from their casks: the vfox plugins mise used for them ran on every `hook-env`, and vfox-gcloud's env hook spawns Python several times per evaluation without its cache ever hitting. Both stay in mise on Linux. A full `compinit` leaves the dump untouched when nothing changed, so once the dump was a day old every shell ran the full audit; it is now touched afterwards. `pnpm.zsh` globs mise's install directory rather than forking `mise where`. `github.zsh` exported `GITHUB_MCP_TOKEN` from `gh auth token` on every start, and nothing reads that variable any more, so it is gone.

**Herdr app keys use cmd.** The herdr TUI's `ctrl-a` prefix and `alt` bindings existed because Ghostty keeps `cmd` for itself. The Herdr app binds `cmd` directly and its defaults already cover nearly every action, so `keys.json` is now the default keymap plus the bindings with no default: close space, the three popups, and `cmd-[`/`]` (in place of agent next/previous) for stepping through spaces in sidebar order (worktrees after their checkout), which the TUI's `alt-[`/`]` did and the app's `space.next` does not. `alt-3` and `alt-2` send `#` and `€` in terminals, because `option_as_alt` otherwise removes them from the British layout, as Ghostty's config already handles. This returns `ctrl-a`, `ctrl-t` and several `alt` keys to the shell. `docs/herdr-app.md` maps each old key to its replacement.

**Herdr app config.** The Herdr desktop app replaces the herdr TUI. Its keys, settings, theme and three popup mods live in `config.d/herdr-app` and are linked per file, because the app writes sockets, state and generated type files into the same folder. The keymap keeps the TUI's bindings where the app has an equivalent command, including the `ctrl-a` prefix as key sequences; TUI-only actions (navigate mode, copy mode, indexed agent focus, native worktree actions) have none and are dropped. The app cannot run a command in a popup from `keys.json`, so `popup-pr`, `popup-shell` and `popup-worktree` each start their command in a hidden herdr-core terminal in the focused pane's folder and show it as a modal dialog that closes when the command exits. `option_as_alt` is on because the British layout would otherwise keep Option for typing characters and every `alt-` binding would be dead. `wth`, `wtpr` and `wti` now open a Herdr app space per worktree and prime it with `hc send`. The app is installed from the `herdr-app` cask; herdr-core has no Homebrew formula or mise backend, and the app updates it itself.

**Taskfile rewritten; `upd` now upgrades Homebrew.** `brew:bundle` was guarded by `brew bundle check`, which only reports whether everything is installed, so once a machine had every formula and cask the bundle never ran again and nothing upgraded; `brew update` was never called either. `brew` now runs `brew update` and `brew bundle` on every converge. The file went from 833 lines to about 420. The bootstrap scripts already install Xcode tools, Homebrew, mise and gh, authenticate gh, wait for the 1Password agent and clone the repo, so the Taskfile's copies of those steps (which could never run, since the Taskfile lives inside the clone) are gone. The seven link and patch tasks are one `link` task, and the 60 per-tool completion tasks are one `completions` task that reads a table and generates in parallel. brew and mise still run concurrently, since they are the only slow steps; uv gets its own task so mise's pipx backend has it without waiting on the whole bundle. `generate:completions` is now `completions`, `link:config` is part of `link`, and `apt:upgrade`/`dnf:upgrade` are `os:upgrade`. `apt:core` duplicated `setup-linux` and was removed.

**just completes recipes before flags.** just's generated completer lists all of its flags alongside the recipes, and they sort first, so completing a recipe meant scrolling past a hundred flags. `conf.d/just.zsh` wraps the same completer and offers flags only once the word starts with `-`.

**sift owns its config; beets is gone.** sift had been reading `~/.config/beets/config.yaml` in beets syntax. The config now lives in `config.d/sift`, converted with `sift migrate-config` to sift's native format (fb2k path templates), and nothing in the repo refers to beets. `task link:config` moves each machine's gitignored `config.yaml` (library `directory` and Discogs token) from `config.d/beets` to `config.d/sift` and removes the dangling `~/.config/beets` link.

**Structured merges with mergiraf.** Line-based merging reports a conflict whenever two branches touch adjacent lines, even when they changed unrelated keys of a JSON or YAML document or unrelated items in source code. mergiraf is now the global merge driver for every format it parses; it merges the syntax trees and falls back to ordinary conflict markers when the change itself conflicts. It runs only in local git: GitHub's conflict check and merge button ignore custom merge drivers, so a PR still reports a conflict until the base is merged in locally. The global attributes live in `git.d/attributes`; `core.attributesfile` previously pointed at a relative `.gitattributes`, which git resolved against each repository and so never loaded. `git.d/.gitattributes` remains a template for new repositories rather than a global file, because its LFS rules would rewrite binaries in repositories that do not use LFS.

**Shared Rust build cache; `~/.cargo` tracked.** Every new worktree recompiled its whole dependency tree, and each kept its own multi-gigabyte `target/`. sccache is now the rustc wrapper for all builds, so a dependency compiled once in any worktree or project is a cache hit everywhere else; workspace crates still build incrementally and are not cached. Dependency debuginfo is off in dev builds, which removes most of a target dir's size without affecting debugging of one's own code. A shared `CARGO_TARGET_DIR` was ruled out: cargo locks the whole directory, so parallel agent sessions would serialise behind each other. Only `~/.cargo/config.toml` links into `config.d/cargo`: an earlier version symlinked the whole of `~/.cargo`, which broke askama's template lookup in uniffi builds, and `link:config` moves such a directory back. mise reads `rust-toolchain.toml`, so a project's pinned toolchain wins over the global `latest`. The per-session job limit went from two to four.

**Reminders inside Claude sessions.** Phone reminders are easy to dismiss during long stretches of focused work, so a UserPromptSubmit hook raises medication doses, meals, water, breaks and chores from `~/REMINDERS.md` in the conversation itself. There is no schedule format: the hook sends the file, the current time and today's state to Haiku in a single call and passes on whatever it says is due. That call takes several seconds, so it runs at most once per 15 minutes across all sessions. State is shared between sessions, so "done" in one session holds everywhere, and the day rolls over at 04:00 so late nights count as the same day.

**area skill: an area manager over several guvnors (experimental).** When several projects in one workspace are being worked on at once, someone has to open each pub (check out the repo, start a guvnor, size its crew from the backlog), hold the user's priorities, and route requests to the guvnor that owns the repo. The area manager does that as the user's deputy rather than the guvnors' boss: its sign carries the priority ranking the guvnors defer by, its brief authorises a guvnor to raise its crew, and it never briefs fellas or overrules a guvnor about its own crew. Context flows up: it asks each guvnor about its project instead of reading repos, issues or PRs itself, so its own context stays small. It is an experiment and may be dropped if a guvnor per project coordinates well enough by itself.

**Beets leftovers removed.** sift reads `config.d/beets` as it stands and keeps its own index under `~/Library/Application Support/sift`, so beets' `library.db`, its migration backups, `state.pickle`, the Discogs OAuth file and the compiled `bestjpeg` plugin had no reader left. The directory keeps its name because sift looks for `~/.config/beets/config.yaml`.

**guv: context lives where it's used.** The guv skill now states the idea behind the whole crew structure: no session holds everything, only enough to decide; fellas, guvnors and the area manager ask the level below for summaries instead of reading detail themselves. Since every turn re-reads a session's whole context, this is what keeps the token spend of a crew close to the work itself.

**guv neighbours and watchdog.** Several guvnors can run crews on one laptop with no manager over them, so the skill gives them a short protocol for being decent neighbours. Each keeps a one-line sign (`watchdog.sh sign`: remit, what the work is worth to the user, crew, what it holds), which disappears with its watchdog, so `watchdog.sh guvs` always shows who is around and what they are doing without anyone sending status messages. Guvnors message each other only to ask for something, and talk it through to a conclusion; in a clash, the work worth more to the user goes first, and what they cannot settle goes to the user. The watchdog is a shell loop rather than a subagent so that quiet minutes cost no tokens: one instance per machine samples memory and disk, and every guvnor's instance exits with the same alert, at most once per cooldown. Load is reported but does not alert, because on macOS it counts threads waiting on disk and a busy machine is not a dying one. `watchdog.sh books` sums CPU and memory per project, so a guvnor can tell whether its own crew is the problem.

**`ticket`, `async-ticket` and `zellij-here` skills removed; octopus mode dropped.** Claude works an issue end to end without a skill now, and a guv fella covers background ticket work with review and clearing that the fire-and-forget subagent lacked. The one rule worth keeping, check whether an issue is already done before starting it, moved into the personal CLAUDE.md. `zellij-here` went with the move to herdr. Octopus mode, the CLAUDE.md section on delegating to cheap subagents, made no observable difference to how sessions behaved, and the guv skill sets its own model routing.

**guv skill: one session runs a crew of worker sessions.** A session told it is the guvnor raises named workers, each in its own worktree and herdr workspace, briefs them with self-contained todos, reviews each PR through a subagent instead of reading diffs itself, and clears workers between tasks, since a session's whole history is re-read on every turn. It merges on a passing review rather than waiting for CI on each PR, and keeps the release PR's full CI run as the hard gate. The brief lives in a skill so it loads only when needed; the personal CLAUDE.md just points at it.

**Claude sessions read 1Password through a service account.** A remote-controlled session stalled whenever `op` wanted Touch ID on a laptop nobody was at. A SessionStart hook (`hooks/op-service-account.sh`) appends a line to `$CLAUDE_ENV_FILE` that reads the token for the `claude-code` service account, which can only read the `Claude` vault, from the login keychain item `op-claude-code` each time a Bash command runs. It works however claude is launched, keeps the token off disk, and leaves other shells on the desktop-app integration. `buf.build` moved to that vault so the `buf` wrapper resolves either way. Commit signing still goes through the 1Password SSH agent.

**Claude pushes before it tests, and never blocks on slow checks.**

- The push-first rule was one bullet among eleven in the Git section, and the release skill told Claude to run tests before committing, so it kept verifying locally before CI had started. The rule now has its own section with the reasoning (CI runs the same suite, so a local run first only delays it), and the release skill pushes the PR before verifying.
- `hooks/push-before-test.sh` is a PreToolUse hook that denies slow checks (tests, typecheck, build, clippy) unless they run in the background, and denies them outright while HEAD has unpushed commits. Uncommitted work is exempt so test-driven debugging still works.
- The personal CLAUDE.md drops its all-caps emphasis, which recent models over-apply, in favour of stating the reason for each rule, and merges the duplicated changelog and workflow lines.

### September

**sift replaces beets.** sift (radiosilence/sift) matches, tags and files albums against MusicBrainz, reads the existing beets `config.yaml`, and is a static binary from GitHub releases, so mise installs it without Python. The broot verb is `sift_import` (`si`); beets' `--flat` variant goes, since sift always treats the directory given as one album. `imp` imports with sift. The `bestjpeg` beets plugin and the `mozjpeg` it used are gone with it.

**herdr's Claude hook ships with the dotfiles.**

- Both profiles' `settings.json` call `hooks/herdr-agent-state.sh`, but the
  script only existed where `herdr integration install claude` had been run, so
  fresh machines and the work profile failed every SessionStart. The script has
  nothing profile-specific in it, so one copy lives in `config.d/herdr` and
  `link:agent-configs` links it into each profile
- Installing via herdr is avoided because it appends a second SessionStart
  entry with an absolute path rather than recognising the existing one. When
  `herdr integration status --outdated-only` flags a new version, copy the
  regenerated script back into `config.d/herdr`

**Claude gets a brief on not sounding like Claude.**

- A "Writing prose" section in the personal CLAUDE.md, built by having Opus
  subagents answer ten cold prompts and dissecting the output rather than copying
  a generic "AI words" list. The classic lexical tells were already gone; the
  tics had migrated into structure (wrappers, contrast framing, kickers, one
  skeleton for every register, uniform sentence length), so the brief targets
  shapes, since word bans just relocate the habit

**A better JPEG encoder for cover art.**

- Beets encodes through Pillow, i.e. libjpeg-turbo. Correct, but a modern encoder
  gets the same fidelity in meaningfully fewer bytes — and art is embedded into
  *every* track of an album, so it multiplies
- `bestjpeg` (local plugin) swaps only the final encode: Pillow still does the
  decode and Lanczos resample, then hands off a lossless PPM so the image is
  compressed exactly once rather than twice
- It probes for `cjpegli` first and falls back to mozjpeg's `cjpeg`, then to
  stock Pillow if neither is installed. jpegli is the better encoder but
  Homebrew's `jpeg-xl` ships `JPEGXL_ENABLE_JPEGLI=OFF`, so the probe is there to
  pick it up for free if it ever lands
- Quality numbers are **not comparable across encoders**. Measured against the
  source pixels on a real 2048px cover: Pillow q95 was 451 KB at 34.50 dB PSNR,
  mozjpeg hit the same fidelity at q88 for 295 KB (-34%), and the configured q95
  now buys 41.36 dB for 593 KB. Same number, substantially better art
- PNG covers are left alone — the plugin declines any non-JPEG target rather than
  quietly making a lossless source lossy

**Beets cover art stops running on luck.**

- `fetchart`/`embedart` were loaded but unconfigured, so every knob sat at its
  permissive default: no size floor, no ceiling, no quality cap. A sample of the
  drive found embedded covers ranging from a 4 KB thumbnail to a single 14.4 MB
  image — and art is duplicated into *every track* of an album
- `minwidth: 500` and `enforce_ratio: 10%` reject thumbnails and wide promo
  banners; `maxwidth: 1200` + `quality: 95` bound what gets written. 95 rather
  than the usual 85 because a 1200px cover is viewed full-bleed on a phone, where
  85 goes visibly mushy
- None of those bounds did anything before: beets needs ImageMagick or Pillow to
  resize and had neither, so it silently skipped. The mise alias now installs
  `pillow` alongside the other beets extras
- `remove_art_file: true` — art lives in the tags, not beside them. The 45
  `cover.*` files already on the drive were checked track-by-track for a matching
  embedded image and then deleted, and stale `artpath` rows cleared
- `auto: true` is stated rather than inherited — it was already the default, but
  the whole point here is that the art path is no longer implicit

**Employer context out of the public repo.**

- This repo is public, so anything naming internal tooling, endpoints or process belongs in a local overlay, not in tracked files. `.claude-work/` is now gitignored in full (the local dir still feeds `~/.claude-work` via `link:agent-configs`, which no-ops when the source is absent), `mcp.json` is gitignored anywhere it appears, and the personal `CLAUDE.md` keeps only rules that generalise
- Hardcoded `/Users/<name>/` paths in the suvadu hooks and zellij config became `$HOME`/`~` — a username is machine state, not config

### August

**Git signing converges.**

- `sign.conf` had the signer wired up but nothing set `user.signingkey`, so every
  machine needed the same three commands typed from memory — and until they were,
  git happily authored commits as `jc@<hostname>.local`, unsigned
- `git:signing` reads the pubkey from the 1Password agent and the email from `op`,
  so the values are derived rather than stored and a new box needs neither
- It also writes `allowed_signers`. Without it git refuses to check an SSH signature
  at all, which reads as "signing is broken" rather than "verification is unconfigured"

**Claude runs in auto mode, not bypass.**

- Both profiles were `defaultMode: bypassPermissions` — every tool call waved through, on the host, with no sandbox. Auto mode still runs read-only and reversible work unprompted; it just stops short of the things worth a second's thought
- `skipDangerousModePermissionPrompt` went with it. Its only job is silencing the warning on `--dangerously-skip-permissions`, so leaving it set means the one launch where you fat-finger that flag is also the one that never tells you
- The lima jail keeps `bypassPermissionsModeAccepted`. Throwaway VM, no host filesystem — that is the entire reason it exists

**Gastown removed.**

- The `gastown-file-changed.sh` hook fired on every Write/Edit and no-op'd the moment it found no `gt` on `$PATH` — a fork per edit to discover it had nothing to do
- Deleting it from `~/.claude-work/settings.local.json` was never enough on its own: `link:claude-hooks` re-injected the same block on the next converge, so the Taskfile entry was the load-bearing one. Anything that writes to the gitignored work overlay has to be removed at the injector, not the overlay
- Graphite stays gone. It was dropped for colliding with gastown's `gt` binary, but stacked PRs live in the `gh-stack` skill now and graphite was annoying anyway

**Three scripts deleted:**

- **`prune-gen`** — a test fixture generator that shipped as a command on `$PATH` and had a shell completion generated for it. It only ever existed to exercise `prune`
- **`git-trigger`** — amend + force push to re-trigger CI, which force pushes, which is blocked on most branches now
- **`git-conf-dir`** — per-directory git config is moving to mise's per-directory `[env]`. Deleting the script removes only the tool: the `includeIf` stanzas in `~/.gitconfig` and the files under `~/.local/git.d/` it already wrote keep working untouched

`GIT_CONFIG_COUNT` with numbered `GIT_CONFIG_KEY_n`/`VALUE_n` pairs sets arbitrary config from the environment, and `GIT_AUTHOR_EMAIL`/`GIT_COMMITTER_EMAIL` override commit identity — both verified on git 2.55. The catch worth knowing before leaning on it: `GIT_CONFIG_GLOBAL` is cleaner than the numbered form but *replaces* the global config rather than layering onto it, so a per-directory file would need to `include` `~/.gitconfig` back. And mise env only reaches processes descended from a mise-activated shell, which `includeIf` does not care about.


**`zarg` and `dt` are the names you autoload:**

```zsh
autoload +X -Uz zarg dt && dt || exit 1

zarg kill-port 'Kill process listening on specified port'
zarg_flag -n --dry-run 'show what would be killed without doing it'
zarg_go "$@"

dt_need lsof || exit 1
dt_head kill-port
```

- The init function *is* the library name, and `&& dt` folds its call into the line that was already there. All three branches checked: both present, zarg missing, dt missing — the last two exit 1
- Individual functions still autoload on their own: `autoload +X -Uz dt_need || exit 1` then `dt_need myapp` works, because each is a self-contained file that declares its own helpers
- That exposed a gap worth closing: skipping `dt` left the colour parameters unset, so a stand-alone helper printed uncoloured. The six output helpers now fall back to calling `dt` themselves — one parameter test, and only on the path where nothing has initialised yet


**One shape for both libraries: `zarg` and `dt`.**

- Each is the single name a consumer autoloads; calling it sets up that library's state and declares the rest of its family. `autoload +X -Uz zarg dt || exit 1` is the whole prelude
- Snake case throughout — `zarg_flag`, `dt_need` — so a name says which library it belongs to. The dispatcher form (`zarg flag`, `dt need`) read fine but severed that link
- `dt` earns the call it costs: colours are computed once there instead of every output helper re-checking them, which is what the old `_dt_colors` guard did on every printed line
- A load-time barrel is not possible, which is what forced the shape. `autoload +X` loads a function's definition without running it, under both `-Uz` and `-Uk`, so declarations inside a barrel never fire — the entry point has to actually be called
- `00-prelude.zsh` now autoloads and calls `dt` for the interactive shell, so conf.d files can use `dt_warn`/`dt_need` instead of hand-rolled printf. Declarations do not cross into child processes, so scripts still autoload it themselves


**zarg is a dispatcher too, matching `dt`:**

- `zarg`, `zarg_flag`, `zarg_opt`, `zarg_arg`, `zarg_go` — one autoloadable name, verb after it, same shape as `dt`
- The two were barrelled differently for a circumstantial reason, not a principled one: `zarg` was always the first call, so it could declare its siblings as a side effect, while `dt` had no such entry point and needed a dispatcher. Making both dispatchers removes the asymmetry
- `zarg_parse` is the verb a shell *function* wants — it returns rather than exiting, where `zarg_go` would take the user's shell down with it


**`dt` — one name for the scripts' toolkit:**

- The output helpers were `_dt_head`, `_dt_ok`, `_dt_fan` and nine more, every one named in every prelude. They are now subcommands of a single `dt`, so a script autoloads two things and gets both libraries: `autoload +X -Uz zarg dt || exit 1`
- It reads better at the call site too. `dt_head kill-port`, `dt_ok "killed PID $pid"`, `dt_need lsof` — the verb carries the meaning, where `_dt_` carried none
- A barrel that merely *declares* the rest cannot work: `autoload +X` loads a function's definition but does not run it, so the declarations inside would never fire. A dispatcher is the shape that does, and it keeps the laziness — each helper is still its own file, loaded on first use
- `extract-exif-from-flac` had a script-local `_dt_pic_desc` squatting on the library's prefix; renamed to `_pic_desc`


**Scripts autoload their libraries — no paths anywhere:**

- `FPATH` is a real environment variable tied to `$fpath`, exactly as `PATH` is to `$path`. A script runs in its own zsh and inherits no *functions*, but it does inherit the environment, so one `export FPATH` after the plugins load hands every script the same libraries the shell has. `conf.d/zzzz-fpath.zsh`, named to sort last, is the entire mechanism
- All 39 relative `source "${0:A:h:h}/..."` lines are gone. A script now says what it wants and nothing about where it lives: `autoload -Uz zarg _dt_head _dt_info`. One name covers zarg — `zarg` is always the first call, so it declares the rest of the API
- Two dead ends on the way. A `~/.zshenv` works but has to hardcode `~/.dotfiles` — `.zshenv` cannot self-locate, `$0` is `zsh` — so a worktree's scripts would silently load main's libraries. And no plugin manager can help: sheldon, antigen and oh-my-zsh all run at `.zshrc` time, which a `#!/usr/bin/env zsh` script never reaches
- `scripts/lib/common.zsh` split into `scripts/lib/functions/`, same treatment. Colours moved into an idempotent `_dt_colors` every output helper calls, since there is no longer a load-time block to set them
- zarg had to survive being autoloaded without its loader: `zarg` now declares the state the rest of the library reads, and `zarg_version` finds the repo through `$functions_source` rather than a `ZARG_HOME` set at source time. Every function declares its own private helpers, so autoloading the public names is enough
- `wtclean` was the last holdout — it needed `WT_CORE_BIN` from the plugin. `autoload +X` loads a function immediately rather than on first call, which populates `$functions_source`, so it derives its sibling `bin/` from where `_wt_root` came from

**What this costs:** a script with no zsh ancestor — cron, a systemd unit, CI — inherits no `FPATH` and must set one. `check-completions.zsh` does that from its own location, which also means a worktree tests its own libraries rather than `~/.dotfiles`'.


**wt-core is a loader plus a function per file:**

- Same shape as zarg: the plugin locates itself with `${0:A:h}`, adds its own `functions/` to `fpath`, and autoloads by globbing, so adding a command needs no edit to the loader. 21 commands that were defined on every shell start are now stubs until something calls them — verified by checking `$functions[wt]` reads `builtin autoload -XU` rather than a body
- **Structure, not speed.** 14.2ms vs 13.9ms per source across 200 runs, which is inside the noise of starting zsh at all. The first attempt to measure this was wrong: `[[ -n $functions[$f] ]]` is true for an unloaded stub too, so it reported all 21 as loaded in both versions
- What has to stay eager stays in the loader: `WT_CORE_BIN`, the `_wt_prs` map, the `compdef` registrations and the fzf-tab `zstyle`s. `_wt_fzf_preview` moved there as an explicit `typeset -g`, still single-quoted — the expansion belongs to fzf's preview shell, not to load time
- `wt-herdr` and `wt-zellij` stay as they are. Thirty lines and five functions each; splitting them would be ceremony


**`wtclean`'s logic moved into the script:**

- The plugin defined `_wt_clean`, `_wt_pr_cache` and `_wt_fan` with `bin/wtclean` as their only caller, so every interactive shell parsed ~150 lines it would never run. The split also meant zarg parsed `--dry-run` into `$dry_run` and the script re-encoded it back into `-n` for the function to parse again — a round trip that existed purely because of the file boundary, and that needed a comment to explain its own gotcha
- Only the helpers `wtrm` and the pickers share stayed behind
- `_wt_prs` deliberately keeps its declaration beside `_wt_pr_state` rather than travelling with the code that fills it. An *undeclared* associative array turns `${_wt_prs[feat/x]}` into an arithmetic subscript, where `feat/x` is a division — so every slashed branch name died with "division by zero". Caught by testing `wtrm`'s path, not by reading
**zarg is a loader plus a function per file:**

- `zarg.plugin.zsh` is now three working lines — it locates itself with `${0:A:h}`, adds its own `functions/` to `fpath`, and autoloads by globbing basenames so adding a function needs no edit to the loader. That is the ordinary plugin convention; `zsh-completions` and `claude-code-zsh-completion` in the sheldon tree both do the same thing, and sheldon itself emits no `fpath` lines at all
- `completions.zsh` is gone. The emitters are autoloaded functions now, so a script that never asks for fish completions never loads the fish emitter — laziness for free, instead of a hand-rolled deferred `source`
- **Not a speed win.** Measured over 30 runs the split made no observable difference: autoload trades parsing 242 lines for a stat per function. The reason to do it is structure and being consumable from outside this repo
- The 39 relative `source "${0:A:h:h:h}/zarg/..."` lines survive. Removing them needs a `~/.zshenv`, because that is the only startup file a `#!/usr/bin/env zsh` script reads — sheldon, antigen and oh-my-zsh all run at `.zshrc` time and cannot help a script. Deliberately not reached for: it runs on every zsh invocation, which is a lot of blast radius for one wart

**zarg refuses to bind zsh's own parameters:**

- The spec drops values straight into the script's namespace, so `--path` would bind `$path` — which zsh ties to `$PATH`. Parsing would empty `PATH` and every command after it would vanish. That exact bug already happened here once in a `prune` loop variable, so the spec is now rejected up front with `zarg: cannot bind 'path' — zsh reserves it for shell state`
- Covers the whole family: `path`, `fpath`, `cdpath`, `manpath`, `argv`, `status`, `dirstack`, `IFS`, `HOME`, `PWD` and friends, plus zarg's own `ZARG_*`

**Autoload function bodies carry neither a shebang nor an extension**, so CI's syntax sweep and the pre-push hook both skipped them silently. Both now name `*/functions/*` explicitly — verified by planting a deliberately broken one and confirming it fails.


**The rest of the wt bins parse with zarg:**

- `wtclean` moved to zarg in #82; the other four were still hand-rolled, which is the drift zarg exists to prevent. All five now derive `--help`, the parser and the completions from one declaration, and unknown flags are refused with a did-you-mean rather than ignored
- Branch arguments declare `complete=_wt_branches`, reusing the function already backing the `wt` and `wtrm` compdefs instead of a second list of worktrees
- Registered in `generate:completions:plugin`, the by-path variant — plugin internals aren't on `PATH`, so the `command -v` gate the ordinary tools use would skip them silently


**`crates/` is gone — 15 binaries become 15 zsh scripts:**

- 3097 lines of Rust and **326 transitive crates** for tools that mostly shuffled argv. Ten of the fifteen shelled out to `ffmpeg`, `metaflac`, `aria2c`, `unzip`, `beet` or `exiftool` anyway, so the Rust was a progress bar wrapped around someone else's program. `git2` vendored libgit2, which is the only reason `setup-linux` installed `build-essential`; `reqwest` + rustls came along for two HTTP GETs that `curl` already does. The replacements total roughly 250 lines and need nothing that wasn't already installed
- **`task reinstall-bins` had not rebuilt anything in a long time.** Its guard was `status: ["test -f {{.DOTFILES}}/bin/clean-dls"]` — true forever after the first install, so every later edit to `crates/` was skipped silently and the cheatsheet's claim that `upd` "rebuilds rust bins" was false. Nobody noticed, which is its own argument
- `clean-exif` was the one binary doing real in-process work (`img-parts` stripping the EXIF chunk) and it still lost to `exiftool -all= -overwrite_original`, which additionally strips XMP, IPTC and ICC. When the best case for a language is beaten by a one-liner, there isn't a case
- `extract-exif-from-flac` parsed `metaflac --list` text output with a hand-rolled state machine. It is now awk, which is what awk is for

**zarg — clap for zsh, in `zsh-plugins/zarg`:**

- Every one of these scripts needs a parser *and* a compdef, and hand-written pairs drift the moment a flag is added: the parser accepts something completion never offers, or completion offers something the parser rejects. zarg takes one declaration and derives parsing, `--help`, `--version` and `--completions zsh|fish|bash` from it, which makes that failure mode unrepresentable rather than merely discouraged
- Handles `--long value`, `--long=value`, `-s value`, attached shorts (`-b192`), clustered flags (`-nk`), `--`, defaults, `env=` fallbacks, `required`, `variadic`, and `values=` sets validated before the script body runs. Unknown flags get a did-you-mean
- Fidelity across shells is uneven and that is the shells' doing: `complete=` names a zsh completion function, so fish and bash fall back to file completion there. Declared value sets work in all three
- The emitters live in a separate `completions.zsh` sourced only on demand — scripts load zarg on every invocation and generate completions about once per converge
- 32 tests in `zsh-plugins/zarg/test.zsh`, plus `zsh-plugins/zarg/check-completions.zsh`, which asserts every script's emitted completion actually parses in zsh, bash and fish. Both run in CI and on pre-push; the old `rust-tests.yml` is now `scripts.yml`

**`wtclean` uses zarg too:**

- It was already a script rather than a function — a GC pass has no reason to mutate the calling shell — so it drops its hand-rolled `[[ $1 == -n ]]` and gains `--help`, `--version`, a typo-correcting parser and the first completion it has ever had
- The rest of `wt-*` deliberately doesn't. `wt` and `wtrm` `cd`, so they must stay functions, and zarg is wrong for functions on two counts: `zarg_go` calls `exit`, which in an interactive function kills the user's shell rather than the command, and `typeset -g` would leak parsed values and the `ZARG_*` spec arrays into the session. They keep `compdef` at load time
- Needed a `generate:completions:plugin` task: `wtclean` is reached through a shell function, so `command -v wtclean` finds nothing from inside a task and the usual generator would have skipped it silently

**Behaviour that deliberately changed:**

- **`to-audio flac|opus` is a positional, not a subcommand.** The two differed by exactly one option (`--bitrate`, meaningless for lossless), so the subcommand machinery was buying nothing. `--bitrate` is now ignored for flac rather than absent
- **`prune` measures blocks, not apparent size.** `du` reports what you get back by deleting, which is the question being asked. This surfaced a matching bug in `prune-gen`, whose fixture files were sparse: a "210MB" directory read as 16KB and the fixture had quietly stopped exercising the threshold it exists to test. It writes real bytes now
- **`extract-exif-from-flac` could never report "Clean".** It substring-matched the sensitive-field list against the whole `exiftool -json` document, and exiftool always emits `"SourceFile"` — which contains `Source`. Every image came back dirty. It now asks exiftool for only the tags that matter, so an answer beyond `SourceFile` *is* the finding. Verified against a scrubbed image and one carrying GPS + Artist
- `kill-port -s` takes signal names only; `-s 9` now errors telling you to use `KILL` instead of being quietly accepted
- The warning glyph was `""` — an empty string in the Rust, so every warning line rendered with colour and no icon. It's `󰀪` now, matching the Material Design set the check and cross already come from

**Fallout:** `link:cargo` and `packager.d/cargo-config.toml` deleted, `rust` dropped from `03-tools.toml`, `~/.dotfiles/bin` off `$PATH`, cargo artefacts out of `.gitignore`. `setup-linux` loses `build-essential` and the `DOTFILES_NO_RUST` escape hatch, and gains `lsof` and `libimage-exiftool-perl` — the two things `kill-port` and `clean-exif` used to do in-process and now delegate.

**`wtclean` fans out the per-worktree work:**

- The two costs that scale with worktree count are `git status` and the removal itself. Both are per-worktree independent, so they go through GNU parallel, or `xargs -P` where it isn't installed. Concurrent `git worktree remove` turns out to be safe — each touches only its own directory under `.git/worktrees`, verified 12-way with a clean `fsck` after
- Branch deletion went the opposite way: **batched**, not parallelised. `git branch -D` takes many refs in one invocation, which is a single `packed-refs` rewrite instead of a pile of processes contending for its lock
- Both fan-out backends pass the path as a real argument rather than substituting it into a command string, so a worktree path with a space in it survives. GNU parallel needs `-q` for that, without which it re-tokenises the snippet and `sh -c` gets only the first word
- Classification now happens before any of it, so the expensive probe only runs on worktrees that are still candidates — the one you're standing in, detached checkouts and agent worktrees never get walked at all


**wt-\* helpers are zsh; `wtclean` is a script:**

- These are zsh plugins, so the `bin/` helpers had no business being bash — zsh is guaranteed present here and macOS still ships bash 3.2. Not purely cosmetic: bash's single-char read in `wt-shell`'s keep/remove prompt is `read -rsn1`, which zsh spells `read -rsk1`, and `${BASH_SOURCE[0]}` becomes `${0:A}`
- `wtclean` moved out of the plugin into `bin/wtclean`; the plugin keeps a one-line shim onto it. A function is only worth defining when it has to mutate the shell — `wt` and `wtrm` cd, a GC pass doesn't. The distinction has teeth: a shell started before an update ran a stale `wtclean` against a `wt-list` that didn't exist on disk yet, silently processed zero worktrees while reporting `removed 0, kept 0`, and still went on to delete seven branches. A script is re-read every invocation, so it cannot half-run


**`setup-linux` — headless Ubuntu/Debian boxes:**

- Everything load-bearing already lived in mise, so the port was mostly gating rather than porting. brew's real job here is casks — ghostty, fonts, 1Password, raycast — none of which a headless box wants
- **`setup-macos` never worked on a genuinely fresh machine**, and this is what surfaced it. `mise install task@latest` leaves a shim that dies with "No version is set for shim: task" — a shim only resolves if some config file *declares* the tool, and at that point in bootstrap `$DOTFILES/mise.toml` declares only lefthook and shellcheck. brew hid it for `gh` and `mise` by installing real binaries at step 4; `task` had no such cover, so the handoff to converge fell over. Both scripts now symlink the mise config before installing anything through it, and drop the `@latest` so versions come from `03-tools.toml`
- `gh` comes from apt, not mise, and auth happens *before* mise touches the network. mise reads gh's `hosts.yml` directly (`github.gh_cli_tokens`, on by default), so every release lookup from then on is authenticated and the anonymous rate limit never enters into it. Ubuntu's `gh` is a year behind, but it only has to survive bootstrap — `03-tools.toml` installs a current one and the shim takes over on `PATH`
- Auth is device flow: gh prints a code you paste on whatever machine you're actually sitting at, which is the only kind that works over SSH with no browser
- `use-ssh` is now darwin-only: the signing key lives in the 1Password desktop agent, so a headless box has nothing to switch *to*. HTTPS via gh's credential helper instead. `secrets:populate` stays darwin-only for the same reason — no desktop agent, no `op`
- `mise:ensure` lost its darwin gate and branches on brew's presence; `gh:ensure` is new, because `gh:auth` reached gh transitively through `brew:bundle` and that whole path is skipped on Linux
- **The divide: bootstrap installs system packages, the Taskfile doesn't.** `apt:upgrade` and `dnf:upgrade` were converge deps and are now manual, joining the new `apt:core`. brew is user-owned and installs formulae without root, so `brew:bundle` staying in converge isn't the same thing — `upd` running unattended is the wrong place to prompt for a sudo password. Everything converge touches on Linux lives under `$HOME`: mise in `~/.local`, tools in `~/.local/share/mise`, configs symlinked into `~`
- The apt list is everything in `core.rb` that mise's registry doesn't cover and a headless box actually wants: `zsh git curl ca-certificates gh rsync gnupg unzip aria2`. `aria2`/`unzip` are there because `parallel-dl-extract` execs `aria2c` and `unzip` rather than linking them. Left behind: `coreutils`, `findutils`, `openssl@3`, `libressl`, `make` and `curl`-the-formula exist to un-BSD macOS and Ubuntu already ships GNU ones; `parallel` turned out to be unused (`to-audio` uses rayon in-process), `fswatch` is superseded by `watchwoman`, and `node` was carrying a global npm for a `npm:` backend that nothing in the config uses
- Verified: `converge --dry` on a fresh Ubuntu 26.04 box reaches no task that shells out to `sudo`. `crates/` also builds with plain `build-essential` — `git2` is vendored and `reqwest` is on rustls, so no `pkg-config`, no `libssl-dev`
- `config.d/btop` is symlinked into `~/.config` on every machine `link:config` touches, but `btop` is a brew formula, so on Linux the config lands pointing at nothing. Left that way deliberately: aqua declares btop `supported_envs ["linux"]` and upstream ships no darwin asset, so moving it to mise would have traded a missing binary on Linux for a broken one on macOS. `tokei`'s latest release is source-only — mise would compile it via the cargo backend. Neither is worth the split; both stay on brew
- `15-brew.zsh` set `BREW_PREFIX=/usr/local` on any machine without `/opt/homebrew`, including ones with no brew at all, and prepended two nonexistent dirs to `PATH`. Returns early now
- `upd` still prompted for a sudo password on Linux after all that. The `converge` shell function pre-warmed sudo before handing off, so the prompt wouldn't get buried in parallel task output — correct while `apt:upgrade` was a converge dep, and pure noise once nothing in the DAG needed root. The audit missed it because it looked at the Taskfile, and this lives in `utils.zsh`

**Worktree cleanup asks GitHub, not git:**

- `git branch --merged` never reclaimed anything, because everything is squash-merged: the local branch shares no commit with what actually landed, so git calls it unmerged forever. `wtclean` now asks `gh` for PR state — merged or closed means the worktree and its branch go, along with orphaned branches whose worktree is already gone. Without `gh` a deleted upstream stands in, which means the same thing in practice
- One `gh pr list` up front instead of a query per branch. A dozen worktrees is a second, not a minute — it's meant to run from cron
- Five verbs collapsed to two. `wtd` was `wtrm` with a different argument, `wtp` was an alias for `git worktree prune`, and `wtpb` skipped every branch it existed to prune, because `-d` refuses on a squash-merged branch
- Dirty worktrees, the one you're standing in, and detached checkouts are never touched. `-n` dry-runs — and did not, on the first cut, which cost two already-merged branches

**wt-\* plugins: dead paths and drifted copies:**

- The plugin split (#76) left `scripts/wt-picker` and `scripts/wt-preview` behind. The zellij `alt+w` binding and the `wtt` completion preview had been pointing at nothing ever since — the latter single-quoted, so `$word` never expanded either
- `wt-shell` counted unpushed commits with `@{upstream}..HEAD`. A branch created with `-b` and never pushed has no upstream, so git errored and the count came back zero — reading as clean in the exact case where commits were about to be lost. `wtt -b foo`, commit, close the tab, gone. Now falls back to the remote default branch
- `wt-picker` carried its own copy of the create path — fetch plus the three-way `worktree add` fallback — and it had drifted from `wt-core`'s. It shells into the plugin functions now. Parsing `worktree list --porcelain` went from four copies to one `wt-list` script
- `wtpr`/`wti` were welded to herdr, so the zellij backend couldn't open a PR at all. Ref parsing, the PR-vs-issue probe, fork fetching via `refs/pull/N/head` and slugging moved to `wt-core`; a backend is now two one-line bindings and gets `wttpr`/`wtti`/`wttpr-pick` for nothing. wt-herdr: 140 lines → 41
- `_wt_repo_root` aborted on an unmatched glob instead of reporting no local checkout, and `wtrm`'s zellij tab close fired on whichever tab was current rather than the worktree's

**Zed worktree scan — `node_modules` excluded:**

- Zed's own diagnostics reported **16,020,592 tracked entries against 15,193 visible** in one monorepo checkout, with the process resident at ~18 GB. Excluding `**/node_modules` took it to 15,265 entries / 0.34 GB — a ~1000× drop in tracked entries and ~40× in memory, and the file picker went back to being instant
- The ratio is the tell: 99.9% of what Zed tracked was gitignored. Zed honours LSP `workspace/didChangeWatchedFiles` requests **regardless of gitignore**, and `tsgo` watches `node_modules` because that is where the type definitions live. So gitignore stopped being load-bearing the moment LSP watch support got good, which is why this repo was fast a year ago at a larger size
- VS Code ships `**/node_modules/**` in `files.watcherExclude` by default; Zed does not. That difference, not repo size, is the whole story
- The cost is real and deliberate: files under `node_modules` can no longer be opened, so go-to-definition into dependency types will not resolve
- `file_scan_exclusions` **replaces** the defaults rather than merging, so every default entry is repeated in the list. It also only applies at worktree scan time — editing it does nothing until Zed fully restarts

**Terminal keys: escape sequences over control bytes:**

- Three separate bugs, one shape. Ghostty translated `alt+backspace` → `\x17` (ctrl+w) and `cmd+left` → `\x01` (ctrl+a); herdr had `close_tab` on ctrl+w and its prefix on ctrl+a. Deleting a word closed a tab; jumping to line start opened prefix mode. Once a control byte leaves the terminal nothing downstream can tell it from a real keypress
- `alt+backspace` remap deleted outright — zsh already bound `^[^?` to `backward-kill-word`, so it was redundant *and* harmful. `cmd+left`/`cmd+right` moved onto `\x1b[H`/`\x1b[F`, which no multiplexer claims
- Symbol remaps (`alt+2` → `€` etc.) stay: they restore printable characters that `macos-option-as-alt` breaks, and produce nothing any tool interprets as a command. The distinction is character-restoration versus key-translation
- `cmd+k` → `\x0c` remains as the last control-byte remap, safe only while nothing binds bare ctrl+l
- Alt+digit `digit-argument` unbound — an emacs repeat count where `alt+4` then a key repeats it 4×, and only some alt-digits reached zsh anyway

**herdr adopted; zellij autoattach guarded:**

- `zellij-autoattach.zsh` now requires an explicit `ZELLIJ_AUTOATTACH=1`. It `exec`s the shell into zellij and gated only on `TERM_PROGRAM`, which children inherit — so herdr's spawned panes matched, replaced themselves with zellij, and died instantly (`exit 1`, no shell left to fall back to)
- herdr config lives in `config.d/herdr/config.toml`, per-file symlinked rather than whole-dir: `~/.config/herdr` also holds sockets, logs and `session.json`, and `link:config` does `rm -rf` on its target
- Keybindings mirror the zellij muscle memory where it transfers. Every action is bound explicitly, including ones never used — leaving one unbound leaves its default live, and one of those defaults sat on `alt+backspace`
- The daemon reads config only at startup and restarts whenever a session dies, so it kept re-reading whatever existed at that instant. `herdr server reload-config` is the only reliable way to apply an edit
- `initial-command = zsh -ic herdr` resumes the persistent session on launch. Must be `-i`, not `-l`: mise activates from `.zshrc`, which only runs for interactive shells

**herdr themed to match Zed:**

- `[theme.custom]` overrides individual slots on top of `name = "terminal"`, so the terminal palette still drives pane contents while herdr's own chrome is explicit
- `struct CustomThemeColors` has 16 slots, but they are *semantic*, not ANSI: nine are UI (`panel_bg`, three surfaces, two overlays, `text`, `subtext0`, `accent`) and only seven are hues. Monokai Pro offers six — red, green, yellow, orange, purple, cyan — and **no blue**; Zedokai itself maps `terminal.ansi.blue` to orange. Since herdr has a separate `peach`, `blue` takes the cyan so it collides with `teal` rather than with orange
- Values come from Zedokai rather than ghostty's theme file: ghostty exposes only the 16 ANSI entries plus background/foreground, so every surface and overlay would have been invented. Zedokai has real ones — `panel.background`, `border`, `border.focused`, `text.muted`
- Greys were then tuned by contrast rather than by eye. `overlay0` carries section labels and branch names, not just borders, and at Zedokai's `#474448` it sat at **1.5:1** — invisible. Settled at `#6a686b`, the OKLCH-L midpoint between that and an over-corrected `#939293`
- `panel_bg` follows the terminal background, not Zedokai's lighter `#333034`: herdr chrome sitting a shade above the terminal reads as a colour bug rather than as layering
- ghostty's `macos-titlebar-style` returned to `transparent`. `tabs` and `transparent` tint the titlebar to the terminal background; `native` does not, which is what made the window look mismatched

**`wtpr` rebuilt on herdr; PR picker popup:**

- `wtpr` takes a PR number, a full URL, or `owner/repo#N`. A URL resolves the local checkout itself, so it works from anywhere rather than only inside the target repo — GitHub owner matches the directory under `~/workspace`
- Workspace lookup is not reimplemented: `herdr worktree open --cwd <root> --branch <b>` lets herdr resolve the repo and own workspace creation, falling back to `worktree create`. That is why this is ~20 lines rather than grovelling through `workspace list` JSON
- Fetches via `refs/pull/N/head`, so fork PRs work without the branch existing on origin
- `alt+shift+p` opens an fzf picker (number / author / branch / title) in a herdr `type = "popup"`. `--print-query` returns what was typed when nothing matches, so a pasted URL falls through to `wtpr` untouched — including for repos other than the one the popup was opened in
- `${${(f)out}[1]}` **indexes characters, not lines** — the nested expansion collapses to a scalar first, yielding `h` and `t` rather than the query and the selected row. Needs `local -a lines=("${(@f)out}")`. Cost an hour; the tell was `t` appearing as a "PR reference"
- A `wt-runcmd` wrapper for vim-style `:!cmd` was written and then deleted — `vared` only imitates what an interactive shell already does, and it could not run a follow-up command. The popup runs plain `zsh -i` instead
- Popups close the moment the command returns, so failures must hold the window open or the error is never seen

**Claude profiles — `.claude/` renamed to `.claude-work/`:**

- `.dotfiles/.claude/` was the work profile source, but Claude Code also treats `.claude/` in any repo as *project* config. One directory doing both jobs meant herdr installed a session hook into the tracked work profile. `.claude/` is now gitignored so tools writing there land somewhere harmless
- Hook paths use `${CLAUDE_CONFIG_DIR:-…}` rather than an absolute path, so they follow the active profile instead of pinning personal sessions at the work directory

### July

**`16-shadows.zsh` — system tools replaced with current Homebrew builds:**

- macOS ships deliberately frozen versions of a handful of CLI tools, and brew refuses to link its replacements (keg-only, or GNU tools installed g-prefixed). Nothing was bridging that gap, so the 2006-era ones were winning. One file now does it for `make`, `coreutils`, `findutils`, `curl` and `libressl` — the point being that shadowing a system binary is a decision, and decisions belong in one place rather than scattered across per-tool conf.d files
- The one that actually bites: Apple's `make` is **3.81**, frozen pre-GPLv3, so no `.ONESHELL`, no `!=`, no `$(file ...)`. Also `curl` 8.7.1 links zlib only — `Content-Encoding: br`/`zstd` fails outright with `Unrecognized content encoding type`
- Stayed on LibreSSL (4.3.2) rather than switching to OpenSSL: `/usr/bin/openssl` being LibreSSL is a macOS assumption that tooling encodes, and the complaint was the 2021 version, not the fork
- Numbered `16-` to land immediately after `15-brew.zsh` — it must beat `/opt/homebrew/bin`, while the alphabetical files that follow keep `~/.dotfiles/bin` on top
- Not via mise: its registry has `coreutils` only as `aqua:uutils/coreutils` (the Rust rewrite, not GNU), `make`/`sqlite` only on the conda backend, and no `findutils`/`curl`/`libressl` at all
- `llvm` left shadowed on purpose — Apple's clang knows the macOS SDK, and displacing it causes link failures

**Agent profiles moved from zsh wrappers to mise env:**

- `~/.config/ai-profiles/*.yaml` + the `_ai_profile` zsh resolver are gone. Profile selection is now just mise `[env]`: `CLAUDE_CONFIG_DIR`/`PI_CONFIG_DIR` default to the personal profiles in `mise/conf.d`, and the work root's `mise.toml` overrides them per-root. mise already walks the directory hierarchy — no reason to reimplement that in shell
- Paths need `{{env.HOME}}`, **not** `~` — mise does not tilde-expand `[env]` values, and a literal `~/…` makes the tool resolve it relative to cwd and silently re-onboard into `./~/`. `PI_CONFIG_DIR` stays HOME-relative (`.omp-personal`) because omp resolves it under `$HOME` itself
- Unsetting a var in a child config is `VAR = false`; `_.unset = [...]` parses as a tool spec and hard-errors on mise 2026.7.15
- Claude behaviour that used to ride on flags now lives in the committed `settings.json` for both profiles: `remoteControlAtStartup: true` replaces `--remote-control`, and `permissions.defaultMode: "bypassPermissions"` replaces `--dangerously-skip-permissions`. `c` is now a bare alias. omp keeps `--auto-approve` on `o` — it has no verified config equivalent, and it doesn't validate unknown config keys, so a guess would fail silently

**Static env vars moved out of mise into zsh:**

- mise `[env]` now carries only what genuinely varies per-directory — `CLAUDE_CONFIG_DIR` and `PI_CONFIG_DIR`, both overridden in work roots. Everything static moved to the conf.d file for its tool (`NI_CONFIG_FILE` → `ni.zsh`, the `CLAUDE_CODE_*` flags → `claude.zsh`) with `env.zsh` for the homeless ones; `00-env.toml` is gone
- Perf was not the reason — measured at ~0.15 ms per var, so the five that moved were worth well under a millisecond of a ~40 ms `hook-env` you pay on every `cd` regardless. The point is that mise is for directory-scoped values and a shell rc is for constants

**Completions now actually wait for `mise up`:**

- `generate:completions` listed `mise:upgrade` as a dep alongside the ~50 `generate:completions:gen` deps — but go-task runs *all* deps in parallel, so completions were generated from pre-upgrade binaries while `mise up` was still running. The ordering was never real
- Fixed by moving the constraint onto `generate:completions:setup`, the single task every gen deps on: `mise:install` → `mise:upgrade`. One choke point orders the whole fan-out without serialising it

**`claude` / `omp` auto-pick their profile by directory:**

- `claude`/`c` and `omp`/`o` are now functions that resolve which profile to launch from `$PWD` — no switcher, no thinking. cwd under a configured work root → the work profile; anywhere else → personal (with `--remote-control` for claude). `c` and `o` are plain aliases to those functions, so both the short and long name do the magic
- Driven by `~/.config/ai-profiles/{claude,omp}.yaml` (longest matching `root` wins, else `default: true`). Shared resolver `_ai_profile` in `ai-profiles.zsh` parses it with `yq`. The real configs are gitignored (private paths); only `*.template` + a deny-all-`*.yaml` `.gitignore` are committed. No config / no yq / no match → the tool's own default dir, so a fresh machine just works
- Work claude is now its own isolated profile `~/.claude-work`, symmetric with `~/.claude-personal`: its `.claude.json` + runtime live there (out of the repo tree), while `CLAUDE.md`/`skills`/`settings.json` are vendored back as per-file symlinks. The old whole-dir `~/.claude` symlink and `$HOME/.claude.json` are **gone** — running `claude` with no wrapper re-onboards a fresh profile, by design (clean cutover, no back-compat shims). The wrapper sets `CLAUDE_CONFIG_DIR=~/.claude-work` for work, `~/.claude-personal` for personal
- Work settings are **split** to keep this *public* repo clean: committed `.claude/settings.json` is minimal and portable (model, theme, editor, notif — no hooks, no marketplaces, no usernames); everything machine- or org-specific (suvadu + gastown hooks, custom marketplaces + their plugins, local permissions) lives in gitignored `~/.claude-work/settings.local.json`, which claude deep-merges at runtime
- omp needs none of this — `~/.omp` is already a clean isolated dir, so the wrapper leaves `PI_CONFIG_DIR` unset for work and sets it (`~/.omp-personal`) only for personal. `cjc` / `ojc` stay as force-personal escape hatches; `cjc` no longer `cp`s the work `CLAUDE.md` over the personal one (both are committed now)

**bat pager fixed — no more one-line-at-a-time / hangs:**

- `PAGER='bat --style=plain'` was the bug: bat as a generic pager receives other tools' output and re-pages through `less`, and `alias cat='bat'` paged big files (a screenful, or with a broken pager a line, at a time — and could hang waiting on `less`). Now `cat` is `bat --paging=never` (dumps), `PAGER`/`BAT_PAGER` are plain `less` with `LESS='-FR'` (raw colours, quit-if-one-screen, no `-X` footgun)
- `MANPAGER` pipes through `col -bx | bat -l man` (+ `MANROFFOPT=-c`) so man's backspace overstrike is stripped instead of rendered as garbage

**Agent configs vendored (omp + claude-personal):**

- `~/.omp`, `~/.omp-personal`, and `~/.claude-personal` now feed committed config into the repo the same spirit as `~/.claude` — but per-file, not whole-dir. Only the safe surface is symlinked in: omp `agent/{config.yml,mcp.json}` and claude-personal `{CLAUDE.md,settings.json}`. Everything else (transcripts, Mnemopi `memories`, `*.db`, sessions, 200M+ of caches/natives) stays put in `~` and never enters the repo tree
- Per-file over `.claude`'s whole-dir symlink for two reasons: the omp dirs host *live daemons* (a `rm -rf`-then-relink of the whole dir would nuke the running harness), and whole-dir would drag hundreds of MB of gitignored runtime junk into the working tree. Each subtree carries a deny-all-then-allowlist `.gitignore` (`*` + `!` the exact files) so a new secret file added by any tool fails safe — stays ignored until explicitly whitelisted
- `task link:dotfiles` skip-lists the three dirs (its destructive whole-dir linker must not touch them); a new idempotent `link:agent-configs` task rebuilds the per-file symlinks on a fresh machine

**PR labels rule:**

- CLAUDE.md Git & GitHub gains: apply the repo's labels when creating PRs, and any label that waives a safety gate must be justified in the PR description — what it permits and why it's OK for this change. A bare waiver label tells the reviewer nothing
- Companion rule: ANY unsafe change (breaking, risky migration, backwards-incompatible) gets justified in the PR description even when no label exists to flag it — the reviewer gets the risk context either way

**Time awareness rule:**

- CLAUDE.md gains a top-of-file rule: on return-from-silence signals ("I'm back", "morning!!") or relative dates ("today", "yesterday"), run `date` and re-anchor before reasoning about time, keeping the previous anchor so relative references resolve against when the last exchange actually happened. Sessions span sleep/weekend breaks; the user shouldn't have to announce that it's the next day

**Coding Standards section:**

- CLAUDE.md `Code Style` renamed to `Coding Standards`

**Octopus Mode 🐙 — CLAUDE.md agent orchestration rewritten:**

- Replaced the tiered subagent routing ("USE TEAMS", Haiku/Sonnet/Opus by task type) with Octopus Mode: one frontier brain holds all context and does all thinking; arms are Haiku agents executing pre-distilled, self-contained todos (exact file, exact change, exact verify). Prompted by stencil.so/blog/prewalk — the bill is O(reads), so plan-then-handoff to a cheaper executor costs *more* than the main thread doing it (the executor re-reads everything the plan summarised away). The Opus-subagent tier was the worst offender: paying to re-ship context to a second frontier model
- Read-only recon fan-out survives as the one delegation that saves money — cheap agents sweep files and return conclusions, keeping raw reads out of main context
- De-rotted the rest of the file while in there: merged Commit/Pushing into Git & GitHub (same rules written twice), deduped resolve-comments and @claude-review (3× each), tore out all Jira references (GitHub Issues everywhere), killed dead `/batch`/teams references, and recorded the no-plan-mode preference (align in chat, tickets created/updated at do-time so they never drift)

**Atuin dropped, suvadu kept — ctrl-r back to fzf:**

- Ended the trial: removed `atuin` (mise tool, `config.d/atuin/`, `zz-atuin.zsh`). The atuin ctrl-r UI overlapped fzf without earning the slot; suvadu stays for its agent-aware recording and MCP read path
- Dropping atuin does **not** hand ctrl-r to fzf on its own — `suv init zsh` also binds `^R` (to `suvadu-search`), and it loads after `fzf.zsh`. `suvadu.zsh` now reclaims ctrl-r with `bindkey '^R' fzf-history-widget` after the init eval, so fzf owns ctrl-r while suvadu keeps the up/down arrows and its recorder hook
- Fixed a silent breakage: `.claude/settings.json` registered the `suv init claude-code` hooks (PostToolUse/PostToolUseFailure/UserPromptSubmit) but the scripts under `config.d/suvadu/hooks/` were never committed — the symlink `~/.config/suvadu → config.d/suvadu` dangled, so agent-command origin tracking no-opped against missing files. Regenerated and committed the hooks; the MCP read path was always fine

**Lift the `brew bundle` parallelism cap:**

- `HOMEBREW_BUNDLE_JOBS` set to `hw.ncpu` in `15-brew.zsh`. Homebrew 6.x ships a real parallel installer for `brew bundle` (dependency-graph scheduled thread pool), but `auto` caps at `min(cores, 4)` — leaving 14 cores idle on the 18-core box. Pinned to core count rather than a literal 18 so it stays correct across machines
- Only lifts the ceiling for formulae; casks stay serialised inside the installer (they fire interactive `sudo`/`Password:` prompts to `/dev/tty` that would otherwise interleave into garbage), so a cask-heavy Brewfile has a floor no amount of jobs can dodge

**Suvadu trial (agent-aware shell history):**

- Reversed the "passed for now" call below — trialling suvadu alongside atuin rather than instead of it. mise-managed via alias (`suvadu = "github:AppachiTech/suvadu"` in `02-aliases.toml`, github backend — not in the mise registry), no curlbash
- Keybind topology is load-order-driven since `suv init zsh` has no flag to opt out of bindings: `suvadu.zsh` sorts after `fzf.zsh` and before `zz-atuin.zsh`, so **ctrl-r = atuin, up/down arrows = suvadu**. Both record every command; the trial ends by deleting whichever conf.d file loses
- `config.d/suvadu/hooks/` holds the `suv init claude-code`-generated Claude Code hooks (PostToolUse/UserPromptSubmit → records agent-run commands with origin tracking), symlinked to `~/.config/suvadu` like any other config dir. The suvadu MCP server in `~/.claude.json` exposes the recorded history to Claude itself

**Atuin shell history:**

- `atuin` added to mise tools (aqua backend, no curlbash) with init in `config.d/zsh/conf.d/zz-atuin.zsh` — the `zz-` prefix is load-bearing: both atuin and `fzf --zsh` bind ctrl-r and last-loaded wins, so atuin must source after `fzf.zsh` (atuin takes ctrl-r; fzf keeps ctrl-t/alt-c). Up-arrow stays native via `--disable-up-arrow`
- `config.d/atuin/config.toml` holds only deviations from defaults: compact inline style, global filter by default (repo-scoped start hid imported history, which has no cwd context — ctrl-r cycling into workspace scope still works), enter-to-run
- Considered suvadu (agent-origin tracking for AI-run commands) — passed for now: 4 months old, single-org, and shell history is too load-bearing a slot for a v0.x bet. Revisit if it matures

**Homebrew via official .pkg installer:**

- `setup-macos` now installs Homebrew from the `Homebrew.pkg` asset on the latest GitHub release (`releases/latest/download/` is a stable URL — no version pinning, no API call) instead of curl-piping `install.sh` into bash. One `sudo installer` invocation, resolved by the Touch ID sudo set up in step 2, replaces a script that shells out to sudo repeatedly — fewer moving parts to race in a piped, non-TTY bootstrap

### June

**Global `uv` for mise's pipx backend:**

- `brewfiles.d/core.rb` declares `brew 'uv'`. The `pipx:` backend (`snowflake-cli` and friends in `tools.toml`) shells out to `uv`/`uvx` to build isolated tool venvs, but neither was installed — `mise install` died with a misleading errno 2 trying to exec a missing binary, blaming the package version. Lives in `core` not `dev` because the `tools.toml` pipx entries are unconditional, so a role-less machine still needs uv; brew runs pre-mise so the binary exists before mise reaches for it. uv fetches its own CPython, so no system interpreter to pollute. mise auto-detects `uvx` — no `pipx.uvx` setting required
- `config.d/zsh/conf.d/sfw.zsh` wraps interactive `uvx` in Socket Firewall alongside `uv`/`cargo`. mise calls the binary directly so pipx-backend installs bypass sfw regardless — not worth chasing, the wrap only covers interactive use

**Lima payload-detonation sandbox (`jail`):**

- `config.d/lima/isolated.yaml` (symlinked to `~/.config/lima/`) — a throwaway arm64 Ubuntu VM for detonating untrusted samples that hit the org (scripts/JS/Python/macros) and running Claude inside as an autonomous triage agent. The point is to box *Claude itself*: an agent with `--dangerously-skip-permissions` on attacker-controlled input is a prompt-injection target, so it runs where a hijack can't reach the host
- Host fs is invisible to the guest except `~/lima-jail` ↔ `/jail` (the one quarantine mount); no home mount, no SSH-agent forwarding, no env passthrough. Egress stays *on* — the sample (and a tricked agent) can reach the web, which is the tradeoff for observing real C2 behaviour. `tcpdump` auto-starts at boot via a systemd unit writing full pcap to `/jail/capture.pcap`, so the capture lands on the host and survives nuking the VM — every exfil/pivot attempt is on the record
- Claude auth is a throwaway `claude setup-token`, injected at runtime into the agent's process env only (`CLAUDE_CODE_OAUTH_TOKEN` via `limactl shell jail -- env …`) — never baked into the committed YAML, never written to the contaminated `/jail` mount. Revoke after each session; blast radius of a scraped token is capped at "some API spend until revoked". The box pre-seeds `hasCompletedOnboarding`/`bypassPermissionsModeAccepted` so an injected token authenticates without tripping interactive gates — agent runs must be headless (`-p`), the TUI still shows a login screen
- `config.d/zsh/conf.d/lima.zsh` — helpers: `jail-rebuild` (delete + fresh box; config changes only land on first boot, so rebuild = recreate not restart), `jail-mint` (runs `setup-token`, greps the bare `sk-ant-oat…` out of its banner noise, caches in `$JAIL_TOKEN`), `jail-claude` (auto-mints on first use then injects), `jail-send`, `jail-shell`, `jail-pcap`, `jail-nuke`. One fresh box per sample — vz has no clean snapshot-revert, so never reuse a contaminated guest
- Known gap: in-guest capture can be tampered by capture-aware malware wiping `/jail`. Host-side capture via `socket_vmnet` would be tamper-proof — deferred
- `brewfiles.d/virtual.rb` declares `lima` under a new `virtual` brew role (documented in `dotfiles-roles.yml.template`), so a fresh machine reinstalls Lima via `brew bundle`

**Secrets off disk — JIT injection over parked env vars:**

- Killed `NODE_AUTH_TOKEN` / `NPM_AUTH_TOKEN` from `packager.d/mise-secrets.tmpl` (both org tokens dead after the GitHub compromise; npmjs installs are anonymous anyway — `.npmrc` no longer references an auth token, only `publish` needs a write-scoped token, injected just-in-time)
- `BUF_TOKEN` moved to JIT: `buf` is now an `op run` wrapper in `20-op.zsh` that resolves `op://Personal/buf.build/token` into the one process that needs it via an inline `<()`'d reference file — nothing on disk, no secrets file to sync or leak. op's session cache makes it a warm lookup, not a Touch ID per call
- `mise-secrets.tmpl` now empty: zero standing secrets in shell env. The `secrets:populate` machinery stays dormant for genuine always-on-env cases, but JIT is the default. Live `~/.config/mise/conf.d/secrets.toml` wiped

**mise GitHub token via `gh auth token`:**

- `[settings.github] credential_command = "gh auth token"` in `config.d/mise/config.toml`. Restores authed GitHub API access after `20-github.zsh` was deleted in `6d43d37` (commit assumed mise's `gh_cli_tokens = true` would read tokens from `~/.config/gh/hosts.yml` — it doesn't in 2026.5.15, mise only consulted `~/.config/mise/github_tokens.toml` and silently fell back to unauthenticated, hitting the 60/hr rate limit). `credential_command` lazy-shells `gh auth token` per fetch, so no token lives in the env

**Zellij socket-path fix + cwd-named `zj`:**

- `ZELLIJ_SOCKET_DIR=/tmp/zellij` exported in `config.d/zsh/conf.d/utils.zsh`. macOS `$TMPDIR` is a ~50-char `/var/folders/...` path; zellij's per-session unix socket lives under it and the whole path must stay ≤103 bytes (`sun_path` limit). Long, stable session names (e.g. `zp`/autoattach naming a session after `app-professional-profiles`) tipped it past 103 and zellij died on attach — while bare `zellij` survived only because its random names were shorter. Pinning the socket dir somewhere short makes any name fit. Not a serialization/resurrection problem; `session_serialization` stays on
- `zj` is now a function, not an alias: bare `zj` attaches to / creates a session named after `$PWD` (same sanitisation as autoattach); `zj <args>` still passes through to `zellij`

### April

**Terminal overhaul — swap from ghostty to wezterm:**

- `font-geist`, `font-geist-mono`, `font-geist-mono-nerd-font` moved from `install:fonts` task (pinned to v1.7.0) to `brewfiles.d/core.rb` casks. Auto-updates via `brew upgrade`. Whole `install:fonts` / `install:fonts:get` Taskfile machinery deleted along with its DAG entry
- `cask 'wezterm'` added; `cask 'ghostty'` removed (`config.d/ghostty/` kept)
- `.wezterm.lua`: `send_composed_key_when_*_alt_is_pressed = false` so Alt forwards as a real modifier (was breaking zellij Alt+hjkl). UK compose keys already explicit overrides so nothing lost. `format-tab-title` handler added so active pane's OSC title propagates live. `default_prog = { 'zsh', '-ic', 'zps' }` — new WezTerm tab drops into the zellij picker, ESC falls through to a plain shell
- `zps` helper in `config.d/zsh/conf.d/utils.zsh` — thin wrapper around `zp` that always `exec zsh` after
- `icon:wezterm` Taskfile task — copies `config.d/wezterm/wezterm.icns` (mikker's design) to `/Applications/WezTerm.app/Contents/Resources/terminal.icns`, nukes Dock icon caches, `killall Dock`. Checksum-based `status:` so it only re-runs when brew upgrade wipes it. Hooked into `converge` after `brew:bundle`

**Editor + multiplexer:**

- Zed `buffer_font_features`: all Geist Mono stylistic sets (`ss01`–`ss11`, minus skipped `ss05`) enabled. Coding ligatures live under `ss11` in Geist Mono (not `calt`/`liga`) — vercel/geist-font#201 context
- Zellij: `Ctrl+Shift+P` enters pane mode (default `Ctrl+P` kept as in-mode escape). Explicit `web_server false` + `web_sharing "disabled"` to harden against future default flips

- New `sudo:reattach` task — prepends `pam_reattach.so` to `sudo_local` so Touch ID works inside tmux. Depends on `brew:pam-reattach` + `sudo:touchid`
- New `brew:pam-reattach` task — installs formula, status checks `.so` presence. `brew:bundle` depends on it to avoid lock races
- `pam-reattach` added to `brewfiles.d/core.rb`
- Removed `min-release-age=7` from `packager.d/npmrc-security` — was causing unwanted writes to `~/.npmrc`

### March

**Package manager supply chain hardening:**

- New `packager.d/` directory for security configs (mirrors `git.d/`, `ssh.d/` pattern)
- `link:npmrc` converge task: ensures `ignore-scripts=true` exists in `~/.npmrc`, enforces `chmod 600` (file contains auth tokens)
- `link:cargo` task: symlinks `~/.cargo/config.toml` with `git-fetch-with-cli = true` (inherits system git's SSH/credential config from `git.d/`)
- `.bunfig.toml`: disable lifecycle scripts (`postinstall`, `preinstall`, `prepare`), existing 7-day release age retained
- Both tasks run as part of `task converge` via `link:` dependency chain

**Move setup-macos into Taskfile DAG:**

- Setup script reduced to ~20 lines: clone dotfiles, bootstrap go-task, `task setup`
- All bootstrap steps are now Taskfile tasks with `status:` checks (idempotent)
- Interactive tasks (xcode, 1password, gh-auth) run sequentially first
- Everything else (rosetta, claude, link, mise, upd) runs in parallel via DAG
- New tasks: `bootstrap:*`, `mise:install`, `bootstrap:sudo-*`, `bootstrap:unquarantine`

**Migrate `upd` pipeline to go-task (Taskfile):**

- Moved system update tasks from mise.toml to Taskfile.yml — proper `platforms` filtering (darwin/linux), `preconditions` for binary checks, prefixed parallel output
- mise.toml retains project-specific tasks (link, reinstall-bins, use-ssh)
- `upd` alias now calls `task --taskfile ~/.dotfiles/Taskfile.yml upd`

**Replace `upd` TUI with mise task DAG (superseded by Taskfile):**

- Ripped out the ratatui TUI dashboard — all update tasks now defined as mise tasks with `depends` for dependency ordering
- `brew-bundle` → `brew` (serialized), `zsh-completions` depends on `brew`, `brew-bundle`, and `mise` (waits for new binaries)
- Everything else (link, auth, fonts, claude, tmux-plugins) runs in parallel via mise's built-in task scheduler
- `upd` is now a zsh alias to `mise run --cd ~/.dotfiles upd` — no more Rust binary
- Removed `ratatui` and `crossterm` dependencies from Cargo.toml
- Deleted `app.rs`, `tasks.rs`, `ui.rs` modules (~400 lines of TUI code)

**Migrated shell-wrapper crates to zsh functions:**

- `install-terminfo` → zsh autoload function (`infocmp -x | ssh host tic -x -`)
- `echo-to-file` → zsh autoload function (`echo "$@" > $TMPDIR/echo-out-$(id -u)`)
- `gen-diff` → zsh autoload function (ImageMagick `magick` wrapper)
- `git-trigger` → zsh function in `git.zsh` (supports `-n`/`--dry-run`)
- All removed from Cargo.toml, dotfiles.toml completions, and crates source

**Ratatui TUI dashboard for `upd` (superseded):**

- Replaced `indicatif` MultiProgress spinners with a ratatui-powered TUI dashboard showing live panels per task
- Responsive grid layout (3-col on wide terminals, 2-col on medium, 1-col on narrow) with bordered panels per task
- Each panel shows current step, scrolling output, spinner while running, and collapses to status icon on completion
- Errors highlighted in red and stay visible; bottom status bar shows overall progress
- Restructured `upd.rs` monolith into `src/bin/upd/` modules: `main.rs`, `app.rs` (state), `ui.rs` (rendering), `tasks.rs` (subprocess spawning)
- Pre-TUI phase (link, auth, fonts, brew bundle) and post-TUI phase (completions, summary) remain interactive/non-TUI
- Press `q` or `Esc` to exit early; TUI auto-exits 800ms after all tasks complete

**Terminal config sync:**

- Synced Ghostty, WezTerm, and Alacritty configs — Monokai Pro theme, Geist Mono 11pt, matching keybinds (alt compose, alt+backspace, shift+enter), 0.85 opacity + blur across all three
- WezTerm: integrated titlebar (no border), fancy top tab bar, Cmd+K clear scrollback
- Alacritty: fixed font (GeistMono Nerd Font), corrected palette black (#3d3a3e), added option_as_alt
- Ghostty: added background-blur, removed stale commented-out pane navigation

**Unified output formatting:**

- Replaced all `/// .SECTION` headers and mixed output styles across the entire repo with nerdfont icons and consistent ANSI colors
- Icon system: `󰄬` success (green), `󰌷` link (green), `→` action (cyan), `󱁤` build (magenta), `󰛖` font (magenta), `󰅖` error (red), ``warning (yellow),`⟢` section header (magenta bold)
- Affected: all 22 crate binaries, shared lib, setup-macos, mise tasks, zsh functions (upd, fonts!), hooks

**Zsh cleanup:**

- `sheldon.zsh`: collapsed 14-line hand-rolled cache to 3 lines using enhanced `_cached_eval`
- `00-prelude.zsh`: added dependency file support to `_cached_eval` for cache invalidation
- `npm-completion.zsh`: stripped dead bash/ancient-zsh codepaths
- `utils.zsh`: added guard clauses for all tool-specific aliases
- `claude.zsh`: added missing guard clause
- `fm`/`fr`: fixed branch selection bugs, added relative dates and column-aligned output
- `take`/`taketmp`: added error handling with nerdfont output
- Moved bat+fzf alias to `fzf.zsh` where it belongs

**Misc:**

- Added Hammerspoon + WezTerm cask to brewfiles (Hammerspoon later removed — quake terminal via macOS window management too janky)
- `.editorconfig`: added baseline quality settings (LF, final newline, trim trailing whitespace)

### February

**Terminal & multiplexing:**

- Ported all Ghostty settings to WezTerm — font size, monokai-pro palette fix, alt keybinds, shift+enter
- Replaced tmux with WezTerm's unix domain multiplexer for local session persistence — no prefix key, native splits persist across restarts
- Modernized `.wezterm.lua` to use `config_builder()` API

**Brewfile roles:**

- Split monolithic Brewfile into role-based system — `brewfiles.d/` with 15 role files (core, browsers, dev, infra, docker, media, photo, audio-hw, networking, vpn, social, work, gaming, terminals, ai)
- `dotfiles-roles` file (gitignored, per-machine) controls which roles are active — defaults to core-only if missing
- `dotfiles-roles.template` committed as reference for available roles
- Taps moved into their respective role files instead of all loading globally
- `Brewfile.local` support for machine-specific one-off packages (also gitignored)
- Fixed duplicate ffmpeg entry, fixed rar (was `brew`, should be `cask`)

**Crate audit & upd improvements:**

- Comprehensive crate audit: deduplicated `home_dir()`, `available_cores()`, `print_results()` into shared lib — removed ~370 lines of duplication across binaries
- Purged unused deps (`regex`, `toml_edit`, `scraper`), standardized all `env::var("HOME")` to `dirs::home_dir()` wrapper
- Fixed `clean-dls` bug where `is_sample_file` missed multi-dot filenames like `track.sample.mp3`
- Added missing `#[command(name)]` to 6 binaries, standardized `check_command` usage, fixed bare unwraps
- Deduplicated `upd` auth checks into reusable `AuthStatus` struct
- `upd` wrapper no longer rebuilds Rust binaries by default — pass `--rebuild` to pull dotfiles + recompile

**Security & bootstrap hardening:**

- Setup now configures TouchID for sudo via `/etc/pam.d/sudo_local` (survives macOS updates)
- Setup now sets 30-min sudo timeout via `/etc/sudoers.d/timeout`
- Dropped OpenSSL dependency entirely, switched to rustls (`e23f321`) — no more system OpenSSL version hell
- Comprehensive crate audit (`6a968b7`) — bug fixes, security hardening, better error handling across all binaries
- Overhauled setup process (`2234f80`) — fresh Mac goes from zero to fully configured with `./setup`, no manual steps beyond `gh auth login`
- Smarter font installation with per-font marker files, graceful sudo fallback (`56ea49a`)
- Sudo keepalive for brew + mise GH token fallback (`8c3cd9c`)

**Repo gardening:**

- Removed `crates/CANDIDATES.md` — all tools fully rewritten to Rust, doc was stale
- Removed dead Ruby configs (`.gemrc`, `.default-gems`, `.rubocop.yml`) — no Ruby managed by mise anymore
- Removed `misc/fb2k/` — Windows foobar2000 configs on a macOS repo
- Removed `config/firefox/policies.json` — not deployed by any script
- Fixed `crates/README.md` — corrected binary count (23 not 26), removed references to nonexistent justfile and banner module, listed all tools
- Renamed `setup` → `setup-macos`, updated README.md to match
- Zed: added codeowners-lsp to Proto language servers

**Maintenance:**

- Dependabot bumps: `time` 0.3.44→0.3.47, `bytes` 1.11.0→1.11.1
- Completion regen error display fix + stale cargo bin cleanup (`fc08283`)
- Zed + mise config updates (`baed0f6`, `0891aed`)
- Added `codeowners` CLI (`d493fcf`)

### January (weeks 3-4)

**Kubernetes & shell polish:**

- Simplified k8s aliases (`6885618`)
- Re-added completion helpers (`1e855ab`)
- Various maintenance (`f890449`, `6308495`)

### January (weeks 1-2) — The Great Mise Migration

A massive push to move tools from Homebrew to mise's `github:` backend. ~40 commits in two days.

**Tool migration (`Jan 9-10`):**

- Migrated gh, ripgrep, and others to mise `github:` backend (`ed6474d`, `b7f9066`, `ffab5a7`)
- Moved npm-based tools (prettier, etc.) from brew to mise (`9fcd37f`)
- Used `ubi:` backend for some edge cases (`b161453`)
- Removed Vercel CLI (`07904ff`), deprecated XLD, uninstalled postgresql@14 (`ae3de8e`)
- Moved btop/terraform back to brew where mise was flaky (`985b8a7`), then to mise core (`c493cc5`)
- Renamed mpv to stolendata-mpv for custom build (`284177b`)
- Documented all mise tool entries with comments (`8a174bc`, `e913a1f`)
- Fixed unicode in starship path truncation (`56b3adb`)

**New tools:**

- `update-ffmpeg` — downloads optimized ffmpeg builds from martin-riedl.de, integrated into `upd` (`f07c2af`, `1d7b586`, `7abbc45`, `917a077`)
- Removed ttfautohint, swiftformat (`63b4a08`, `26e0023`)

**Zed & editor:**

- Preview features enabled, new extensions, ruby formatter (`8a96692`)
- Prefer `zed --wait` as `$EDITOR` (`e7c6d84`)

**Zsh overhaul (`Jan 13`):**

- Renamed `conf.d` files with cleaner numbering scheme and `prelude` prefix (`fad499e`)
- Simplified `.zshrc` — alphabetical ordering instead of hardcoded loads (`43e7c2f`)
- Renamed `performance.zsh` to `shell.zsh`, consolidated completions (`db185a5`)
- Switched aws-vault to ByteNess fork (`e0c511e`)
- Added 1Password plugins (`3d7a3e3`)
- Fixed deprecated config (`34807a8`), switched back to tombi (`84dc901`)
- Evaluated GH token properly (`6cfb913`)

**Kubernetes fzf-tab completions (`Jan 13`):**

- Added fzf-tab pod completion to all k8s commands (`79a6bd6`)
- `klg` with pod preview (`457c9fd`)
- `kkp` — kill pods with fzf multi-select (`99dd076`)
- `kcme` (edit configmap) and `ksv` (view secret) (`1a34f6f`)
- Added k8s commands to cheatsheet (`a0e7a49`)

**Intel Mac support (`Jan 15`):**

- Added `macos-x64` binary target (`8bc4cb7`)
- Sheldon brew fallback for Intel Macs (`cf50916`)
- Link dotfiles FIRST before other steps (`1ce7f77`)
- Removed tesseract, added aria2 (`8191478`)

**Documentation:**

- Comprehensive cheatsheet (`ce1ddff`), command docs, utils aliases (`a78fee0`)
- yt-dlp nightly, gh keyring alias, fzf-tab docs, tokei via brew (`c04b627`)
- Harper-ls dictionary additions (`6e17661`)
- Misc mise tweaks: 30m cache, fastmail tools (`53abbe5`)
- Cargo update, added uv for mise pipx backend (`869ba2e`, `7472431`)
- Added fastmail-cli completions (`2839c45`)

---

## 2025

### December

**Quiet month — polish and fixes:**

- Brew bundle now runs interactively for sudo prompts, fixed output formatting, added cargo progress display (`338be96`, `10e5946`)
- Updated all deps, bumped zip to v7 (`9d9a70b`)
- `--greedy` flag for brew upgrade to update auto_updates casks (`851cbcd`)
- **libgit2 auth workaround**: `git-trigger` and `git-sync` now shell out to git because libgit2's HTTPS auth is broken (`48f8131`, `5ea4538`)
- Less aggressive Rust binary rebuilding (`51370e5`)
- Tried tsgo, added additional ripgrep config (`71f2ea6`, `772e729`)

### November — THE MONTH (Week-by-Week)

The biggest month in the repo's history. ~140 commits. Everything got rewritten in Rust.

#### Nov 25-26 — Cleanup & Completions

- Stripped banner cruft, fixed garbage tests (`99a6748`)
- Hardened Dockerfile security (`5a69b7a`)
- Rewrote `install_fonts` natively in Rust (`f2fe3fd`)
- Removed dead lib modules, killed banner module — inline colored output instead (`44178d5`, `80feab8`)
- Sexy completions: fzf-tab + previews + styling (`39e7f09`)
- Fixed autocomplete and npm-completions (`af3684f`, `91e0af7`)

#### Nov 19-21 — Stabilization

- Massive code deletion — removing old shell scripts replaced by Rust (`23d5070`, `6e4ecbb`)
- Built nice command wrappers (`8e85880`)
- Error handling improvements, clippy fixes (`38fde91`, `1f0d6b4`)
- Fixed parallel output mangling — collect results and print at end (`c44eff9`)
- Inlined everything, fixed stderr stealing (`129ff60`, `f41b9bb`)
- Made clippy a pre-push hook (`82b2f64`)
- Added npm completions (`cfc9033`)
- Fixed `imp`, `gen-diff`, `url2base64` (`63872b3`, `f2cc59c`, `9577c26`)
- Consistent anyhow usage across all binaries (`c25e461`)

#### Nov 17-18 — The Marathon (100+ commits in two days)

**PR #6: Improve dotfiles maintainability** (`49b5e2f`)
**PR #7: Rewrite core utilities in Rust** (`36c85cd`) — the big bang. All custom tools rewritten:

- `upd` — system updater with parallel execution, spinners, structured output
- `prune` / `prune-gen` — directory cleanup with size thresholds
- `git-sync`, `git-trigger`, `git-squash` — git workflow tools
- `kill-port`, `vimv`, `imp`, `to-audio`, `embed-art`, `clean-exif`, `clean-dls`
- `gen-diff`, `url2base64`, `parallel-dl-extract`
- `install-font-macos`, `install-terminfo`, `unfuck-xcode`, `regen-zsh-completions`

**PR #8: Replace CLI wrappers with native Rust** (`bc91818`, `0ce9cdf`)
**PR #9: Port install and setup-macos to Rust** (`2367271`)

**Key technical evolution during the marathon:**

- Fixed clippy warnings, bootstrap function (`e6a3d47`)
- Removed `--quiet` and `--force` from cargo install (`787d51e`, `8d3af1b`)
- Parallel completion generation, smart upd bootstrap (`dceb577`)
- Simplified upd — sequential sudo tasks, no spinners initially (`38d3f10`)
- Self-healing upd, removed brew bundle temporarily (`6aaf6eb`)
- Moved `tooling-rust/` to `crates/` for idiomatic layout (`a61d55a`, `fdb44d0`)
- Added comprehensive test suite (`b6d0875`)
- Consolidated duplicated code, improved patterns (`2be83cf`)
- Removed unused deps: glob, image, serde, sysinfo, thiserror, tokio, tracing (`a06a0ca`)
- Unified setup: single `./setup` command for all platforms (`cf198fe`)
- Merged setup into `upd` — one idempotent command for everything (`8b8f4c9`)
- Replaced mas with casks where possible (`009e486`)
- Built live progress display for brew bundle (`7c4f916`)
- Background thread I/O — never block main thread (`95693e3`)
- "Weebification" phase — cyberpunk aesthetic with colored output and banners (`6c8a4fb`..`b6207a6`)
- Bumped all Rust deps to latest (`776af26`)
- Added Rust test workflow and CI (`cfd3b90`, `17115ff`)

#### Nov 15 — Pre-Rewrite

- Last "dumb" commit before the storm (`6581364`)

### October

**Cleanup and gardening:**

- Various small updates, removed cargo bin thing (`e9febfa`, `b162020`)
- Fixed beets config (`296f734`, `df1acf9`)
- Removed AI-related brew packages (`c2d6ead`), deleted annoying formula (`f38032e`)
- Env tweaks, simplifications (`f4a2290`, `c0ae182`)
- Updated Zed settings (`1084b71`), removed old cruft (`d2eb56e`)
- Removed dumb repos from mise config (`af95913`)

### September

No commits.

### August

No commits.

### July — Tools & Tinkering

**`rip-cd` — Audiophile CD ripping tool (`Jul 5`):**
Built an entire Go-based CD ripping tool with MusicBrainz integration, FLAC encoding, config system, fish completions, Homebrew formula. Went through multiple iterations: Python helper → Go CLI → audiophile enhancements (`#3`). Then deleted the whole thing and moved it to its own repo (`4681d9d`). Classic.

**`browser-schedule` — Time-based default browser switching (`Jul 27`):**
Another tool built, iterated, and eventually extracted. Started as a shell script, became a Go tool, then got rewritten in Swift because native macOS APIs. Went through JSON → TOML config, added night shift support, Package.swift, unified logging. Then removed from dotfiles to become its own package (`9bb9171`).

**Audio tools (`Jul 8`):**

- `clean-exif` — strip EXIF from images (`cc272b8`)
- `embed-art` — embed cover.jpg into FLAC files with parallel processing (`cc272b8`, `50976f7`)
- `extract-exif-from-flac` — pull embedded metadata (`a1c524a`)

**Other:**

- `sleep-report` — macOS sleep/wake analysis in Go (`95d489d`)
- `sudo-ask-pass` — 1Password sudo integration (`199ca6b`), then a full sudo binary override (`e666d71`)
- Harper-ls dictionary for prose linting in Zed (`92390e1`)
- Starship prompt: git committer display, icons, better ordering (`1ad40a6`, `927b9d2`, `67c93c5`)
- Claude Code integration — `.claude/CLAUDE.md` added (`a193ddf`)
- Alacritty config re-added (`5c74e3d`)
- Brewfile AI-assisted reorganization (`55936f5`)
- Added steam cask (`1f24957`)
- Work CLI completions (`6fe3177`)

### July (early) — upd Improvements

- Refactored upd: simplified, removed over-engineering (`be805ee`, `#15`)
- Added `upd doctor` command for system health checks (`e87a9d2`, `#16`)
- Various Perl/Zed updates (`c0288f7`)

### June — Brewfile & Tool Gardening

**Fastmail CLI (`Jun 2`):**
Built `fastmail-cli` in Go — JMAP email search, send, manage identities. Multiple iterations in a single day: initial tool → test script → send functionality → sent folder copying → Homebrew formula/tap → panic fixes. Later moved to own repo (`e65caeb`).

**Brewfile management (`Jun 7` — 20+ commits in one day):**

- Experimented with simpler brewing, more aggressive updates (`56c5f05`, `c268933`)
- Made casks greedy... then discovered greedy only works as upgrade arg (`d30e27b`)
- Migrated tools between brew/mise: starship, buf, rust-analyzer to brew (`f58c5e3`, `a917dba`, `97ae2ba`)
- Made pnpm a node dep not a mise one (`7d39eef`)
- Added/removed solargraph, rubocop fixes (`232350e`, `f518699`, `d50b3a6`)
- Elixir format-on-save with mix because elixir-ls is "fucking terrible" (`e90641e`)
- Removed ruby LSP (`0ec33f4`)
- Added default Go packages file (`0a130a6`)

**Other:**

- Added lefthook for pre-commit hooks (shellcheck, rubocop) (`2d32c58`)
- Added/removed uv (`e8c820d`, `648b584`)
- K9s config added
- Various package management (`318a598`, `9ed369f`)
- Fixed yt-dlp and other scripts (`300f7fa`)

### May — Fish AI & Claude

**Fish AI plugin setup (`May 28`):**

- Configured fish-ai with 1Password API key integration (`f4e0c9c`)
- Bulletproof setup and install scripts (`119f2a6`)
- Switched model, removed old function, added uv (`86e3b36`)

**Other:**

- Added Claude Code (`a2d007d`)
- Various brew tools and alias fixes (`ab20f32`, `463b077`)
- Some AI-related brew search tools (`6067f7c`)

### April — Spring Cleaning

- Added git update command (`ef03032`)
- Added fzf (`9879585`)
- Temporarily disabled mas (`a5f7b13`)
- Moved beets config, fixed it (`bdaceee`, `8c75c5a`)
- Removed Erlang and Elixir from mise — too flaky (`da618ee`, `71b3dac`)

### March

Quiet month — just periodic `update` commits for config tweaks and dependency bumps.

### February

Continued periodic updates. Notable:

- Pinned biome version (`95e0e6e`)
- Various cleanup (`a5a5028`)

### January — The Fish Experiment & Great Purge

**Dec 31 2024 / Jan 1 2025 — Nuclear option** (`a12e4ce`):
Deleted the entire `.zsh.d/` directory (819 lines), `.zshrc`, sheldon config, vimrc, alacritty config, kitty config, terminal.app profile, tmux default config. Massive purge of accumulated cruft.

**Fish shell migration (Jan 1-15):**

- Full fish config under `config/fish/` with `conf.d/` modules
- Fish functions: `upd`, `imp`, `prune`, `opts`, `fonts!`, `fco`, `fm`, `fr`, `taketmp`, `using`
- Fish completions for kubectl, docker, gitleaks
- Broot file manager with custom verbs and dark theme
- Btop config added
- Git config restructured into `git.d/` (core, diff, lfs, merge as separate files)
- SSH config moved to `ssh.d/` (basic, harden)
- Misc snippets moved to `misc/`
- Prune script rewrote: Python → shell (multiple iterations)
- Yazi file manager added (`6e71eaa`, `a8e10f0`)

**Script cleanup (Jan 10):**

- Deleted `dl-opus`, `yt-opus`, `make-cd-quality`, `make-fake-flacs` — dead scripts
- Fixed `to-flac`, `to-opus`, `kill-port`, `install-font`
- Moved `fco` from bin to fish function
- Reimplemented git fzf stuff in fish (`fm`, `fr`)
- Added `set -e` / `set -u` to all shell scripts

**Terminal config (Jan 14):**

- WezTerm keybinding overhaul
- Ghostty config updates, Monokai Pro theme tweaks
- Broot config refined

**Other:**

- Helix config updated, removed efm (`f295449`)
- Parallel flac conversion (`91c0ada`)
- Mise config additions
- README rewritten multiple times

---

## 2024 - Mise Migration & Brewfile Era (270 commits)

Major shift from asdf to mise for runtime management, and from ad-hoc `setup-macos.zsh` to a proper Brewfile.

**Package management revolution:**

- Adopted mise (`08f7820`, May) — replaced asdf entirely
- Created Brewfile (`f43ccf9`, June) — replaced manual `setup-macos.zsh` brew commands
- Migrated alacritty config to TOML format (`fff401e`)
- Removed Vundle/vimrc (`63aab60`) — vim era officially over

**Shell evolution:**

- Sheldon ordering fixed with numbered prefixes (01-brew, 02-sheldon, 03-mise, etc.)
- `upd` script created (`f1a065b`, Dec) — renamed from `updates`, handles everything
- `bin/` directory grew: `kill-port`, `vimv`, `prune`, `imp`, `fco`, and various music scripts
- Zoxide replaced bd for directory jumping

**Editor:**

- Zed config matured throughout the year
- Helix config still maintained

**New tools:**

- `prune-small-dirs` (later `prune`) — find tiny directories to delete
- `yt-aac` / `yt-opus` — youtube-dl wrapper scripts
- Music sync scripts (`pull-music`, `push-music`, `imp`) for SMB/rsync workflows
- `cloud-armour-upsert-ip` — GCP security policy management (later removed)
- Tailscale completions
- 1Password CLI plugin integration

**Brewfile management** became the primary way to track system packages — casks, formulae, Mac App Store apps all declared.

## 2023 - The Great Plugin Manager Migration (38 commits)

**September 20 was chaos** — tried antidote, sheldon, and zephyr all in one day:

- Tried antidote (`6861313`) — replaced zgenom
- Added sheldon config (`216f142`) — liked it better
- Removed antidote (`e52de0e`) — sheldon won
- Cleaned out years of cruft: iterm2 integration, color.sh, ffmpeg notes, weather function, old completions

**Helix editor** entered the picture (`b171eb2`, May):

- Config for helix with language servers
- WezTerm updated for helix keybindings
- Git editor switched away from VS Code

**SSH agent** replaced with 1Password (`b97686f`, July) — removed gpg-agent and ssh-agent scripts.

**Other changes:**

- exa/lsd aliases for ls replacement
- pnpm support added
- Rancher Desktop path
- Java/Android configs broken into separate files
- Bun runtime support

## 2022 - Steady State (32 commits)

Quietest year. The setup was mostly stable.

- Warp terminal explored briefly (`08ba53c`)
- WezTerm color improvements and tmux integration
- GPG agent + Yubikey switching script
- bat, jwt, and cloudflare helper aliases
- Delta diff config refined
- Terraform conditional loading
- pyenv added
- lsd `tgree` alias
- K8s and GKE aliases
- Brew path fixes for M1 vs Intel

## 2021 - M1 Migration & Prompt Overhaul (73 commits)

**Starship prompt** replaced p10k (`79205e6`, Feb) — removed 1500+ lines of p10k config in one commit. Much simpler.

**Plugin manager: zgenom** replaced antibody (`f831820`, Jan):

- Added zsh-autocomplete, forgit, direnv
- History and directory modules
- Comprehensive completion setup

**WezTerm** entered (`b0e9403`, April) alongside kitty and alacritty.

**M1 Apple Silicon migration** (`4597b37`, June):

- Homebrew path changes (`/opt/homebrew` vs `/usr/local`)
- Setup script simplified
- Architecture-conditional paths

**Other notable changes:**

- ffmpeg notes and compress functions
- SSH config refactored (gpg-agent removed in favor of ssh-agent)
- Zoxide and broot adopted
- youtube-dl wrapper scripts
- fcp (fast copy) adopted, removed GNU coreutils ls aliases
- AWS upload helpers
- tmux config enhanced

## 2020 - The Quarantine Year (128 commits)

Lots of activity. Working from home energy.

**Powerlevel10k** adopted (`c538b92`, April):

- Replaced pure prompt with p10k lean theme
- Nerd Font required (switched to Fantasque Sans Mono)
- Transient prompt, k8s context display

**Setup script** introduced (`a46ad3f`, April):

- First `setup.zsh` with brew, asdf, gem installs
- Font installation

**Git delta** adopted for diffs (`323b80c`, October) — syntax-highlighted, side-by-side diffs.

**Major shell restructuring** (Dec 31 marathon session):

- `is_cmd` helper function
- Renamed `00-setup.zsh` to `00-prelude.zsh`
- Install script refactored into `.zsh.d/install.zsh`
- `updates.zsh` function for brew + antibody + asdf updates
- `dotfiles-dir` env var, bin path added
- `gpg-copy-id` utility script

**Other additions:**

- Nix support (conditional)
- GPG agent configuration
- Beets music import pipeline
- LS colors via lsd
- FZF expanded with file preview, git helpers
- Wasmtime, cargo paths
- `.gitattributes` for diff drivers

## 2019 - Modularization & Terminal Hopping (105 commits)

The year of trying every terminal emulator and finally organizing the shell config.

**Shell config split** (`196ae37`, June):

- Monolithic `.zshrc` broken into `.zsh.d/` directory
- Numbered files for load order: `00-setup`, `01-path`, `02-completions`, etc.
- Git aliases got their own file (245 lines!)
- Yarn, fzf, history as separate modules

**Plugin manager journey:**

- Started with prezto (inherited from 2018)
- Switched to zplug (Nov 2018)
- Switched to antibody (`3e89d63`, Feb) — much faster
- Tried spaceship prompt (`a387173`, May) — "no it was slow as shit" (`f249d8f`)
- Adopted powerlevel9k/purepower (`0161322`, May)

**Terminal emulator journey:**

- Alacritty (from day 1, 2018)
- Hyper added (`6fa76ab`, Feb) then removed (`05d0dac`, May) — "goodbye hyper"
- Terminal.app profile added (`fabcf1f`, May)
- iTerm2 profile + shell integration (`c10d8e3`, May)
- Kitty added (`62cea0c`, Aug) with custom config

**Package management:**

- asdf adopted (`04721bc`, Feb) — replaced manual nvm/rbenv/nodenv
- Homebrew became primary installer

**Fonts:**

- Input Mono (original)
- SF Mono (`e01363b`, Jan)
- Monokai Pro colors (`1b2852d`, Mar)

**Other:**

- Rust tooling added to PATH
- SDKMAN for Java
- FZF integration with preview, docker container checkout (`8a37f6c`)
- Git config moved to separate `git.conf`
- VS Code settings maintained
- cheat.sh alias
- tmux copy-paste fixes, plugin manager (tpm)

## 2018 - Genesis (36 commits)

**May 2**: Initial commit (`ca072c4`). The OG files:

- `.alacritty.yml` — GPU-accelerated terminal with Tomorrow Night Bright theme
- `.tmux.conf` — Prefix rebound to Ctrl-A, mouse mode, tpm plugins (resurrect, continuum)
- `.zpreztorc` — Prezto with sorin theme, emacs keybindings, SSH identities
- `.zshrc` — Pure prompt, nodenv, Go, coreutils, basic aliases
- `install.sh` — Simple symlink loop
- `vscode.json` — Input Mono font, tslint, eslint, 80-char ruler

**Key moments:**

- Added gitconfig with `git up` (pull --rebase --autostash) (`73cb160`)
- Added vimrc with Vundle, typescript-vim, fugitive (`f135ba2`)
- Encrypted workspace sparsebundle automount alias
- **November overhaul**: Removed prezto, switched to zplug, added pure prompt port, emacs keybindings, history module. The `.zshrc` went from simple to structured.

---

_Generated from 1421+ commits, May 2018 — February 2026._
