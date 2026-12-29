# Handoff: Cargo build caching with mr boxington

Written 2026-12-29. Covers the switch from sccache to [mr boxington](https://mr-boxington.jdx.dev/) (mbx) for local builds, the follow-up for CI, and an evaluation of mise's tracked dotfiles. Delete this file once the CI work in radiosilence/koan#2724 is under way.

## Local builds: done

[#146](https://github.com/radiosilence/dotfiles/pull/146) is merged and live. A global `[wrappers.cargo]` entry in `config.d/mise/roles/dev.toml` runs plain `cargo` through mbx, and `config.d/cargo/config.toml` no longer sets `rustc-wrapper`. In a repository with its own `rust` entry, `which cargo` in a login shell prints `~/.local/share/mise/command-wrappers/bin/cargo`.

Left to do: `mise uninstall sccache@0.23.0`. `mise prune` would also remove about 40 other tool versions that no tracked config requires. sccache's cache directory is already gone.

Measured on fresh clones of fastmail-cli, `jobs = 4` throughout:

| Run | Time |
|---|---|
| Plain cargo, no cache | 105.0 s |
| sccache, new checkout, cache warm | 93.6 s |
| mbx, first checkout, empty cache | 112.4 s |
| mbx, second checkout | 4.7 s |
| mbx, `clippy --all-targets`, third checkout | 3.6 s |

### Findings that are not in the docs

- **mise's `rust = { mr_boxington = true }` option does not survive a project's own `rust` entry.** Nearly every repository declares one (STANDARD §15 asks for `rustfmt` and `clippy`), and the project entry replaces the global one with its options. The wrapper applies whatever the project pins, which is why #146 uses it.
- **Any `CARGO_BUILD_JOBS` in the wrapper's `env` stops mbx caching.** The build succeeds with no `mbx[...]` output and no managed target. This is why `jobs = 4` stays in the Cargo config rather than being lifted for wrapped builds.
- **A `cargo` started inside a wrapped one inherits mbx's `RUSTC_WRAPPER`**, so nested builds (askama's tests, tfl-mcp's `xtask`) still compile through mbx, and mise's re-entry guard does not fire.
- **Deleting `~/Library/Caches/mbx` by hand leaves each `target` symlink dangling.** A build outside mbx then fails with `Not a directory`; the next build through mbx repairs it. mbx's own collection leaves the directory in place.
- **`mbx doctor` warns that the Cargo shim is not installed.** That shim is the alternative to the mise wrapper, so the warning is expected.
- **Many C compiles in `*-sys` build scripts bypass mbx** (unmapped absolute paths, unknown flags). On later checkouts mbx restores the whole build-script result, so they do not run.

### Not verified

- cargo-ndk in koan's and groglog's Gradle builds, which calls cargo through `$CARGO`. The nested-cargo test suggests it is cached when Gradle starts it from a wrapped `cargo`.
- Builds started by Xcode or Android Studio from the GUI, whose `PATH` has no mise activation. These run uncached, capped at four jobs.

## CI: next

radiosilence/koan#2724 holds the plan and its open questions: whether a job's `mise run` tasks reach mbx after `jdx/mr-boxington-action`, the `github` backend against a GHCR remote, macOS and ARM runner support, and whether the setup belongs in blit-workflows. Start with fastmail-cli and record timings before and after on its PR.

## Tracked dotfiles: evaluated, not adopted

jdx's [Dotfiles That Save Themselves](https://jdx.dev/posts/2026-09-07-dotfiles-that-save-themselves/) describes `mode = "track"` with a `history-watch` service that autosaves edits to mise's own Git history and can sync it to an origin. It does not suit this repository:

- This checkout already receives application writes through symlinks, and its history is curated, with a changelog. Tracking would turn the links back into regular files and keep a second history beside this one.
- Sync publishes every saved version, so a secret briefly present in a tracked file can persist in history, and this repository is public.

The one part that fits is local-only history, with no origin, as an undo for application edits between commits. It needs a `[bootstrap.services.mise-history]` table with `builtin = "history-watch"` and a `mode = "track"` entry for each file to watch, and has not been added.
