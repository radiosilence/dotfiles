# radiosilence workspace

Every repository under `~/workspace/radiosilence/` belongs to radiosilence heavy industries ltd (GitHub org `radiosilence`). This file describes what each one is and how they fit together, so a question about the workspace does not start with a survey of it. Each repository's own `CLAUDE.md`, README and ARCHITECTURE are authoritative for its internals; this file stays at the level of what a project is, what it is built from and where it runs.

Linked here from `~/.dotfiles/PROJECTS.md` by `config.d/mise/conf.d/05-dotfiles.toml`. Edit it there.

## Workspace rules

- **Infrastructure work goes in jaritanet.** Hostnames, DNS, TLS, secrets, cluster and node configuration, which version of an app is deployed, OAuth clients, network policy, backups and monitoring are all declared in `jaritanet`. An app repository ships an image and a Pulumi package describing how it runs; it never deploys itself or holds environment-specific configuration.
- **Deploys follow pins.** jaritanet's `update-apps` workflow (on a schedule, or `gh workflow run update-apps.yml -R radiosilence/jaritanet`) reads `.github/tracked-versions.yml`, bumps each pin that moved and pushes the bump to main, and jaritanet's CI/CD runs `pulumi up`. Pins are an app's `@radiosilence/<app>-pulumi` npm version, an image tag in a `versions.ts`, or the MCP backend image versions in `packages/infra/src/mcps.ts`. A release of an app is not live until that has run.
- **Worktrees** live under `~/workspace/radiosilence/worktrees/<repo>/<branch>` (grove opens them as Herdr spaces), never inside a checkout.
- **Shared conventions** across the active Rust repos: mise for tools and tasks, changelog fragments under `changelog.d/`, `just release` opening a release PR, CI alone tagging and publishing (crates.io through trusted publishing), signed commits, squashed PRs. A repository with versioned releases tests on `main`: a PR runs the basic checks on Linux and is merged once reviewed, and every build runs on `main`, which publishes a main channel (koan's STANDARD §16, §18). No PR in any repository takes a macOS runner. Reusable CI lives in `blit-workflows`.
- **A shared kit change goes into the kit.** Web UI controls missing from koan-kit-web are added to koan-kit-web in the koan repo; GPUI components missing from koan-kit are added to koan-kit; GPUI fixes are commits on the zed fork. Apps do not patch around them locally.

## The shared stacks

**Server-rendered web apps** are built as séanced's is: axum, askama, `askama_datastar` (Datastar over SSE), the koan-kit-web components and stylesheet, Tailwind v4 for layout, and SQLite where they keep state. séanced is the model the others were reworked after; generic parts move into the crates rather than being copied. Apps on this stack: koan (its web UI), séanced, dïther, mariastew, mcp-gateway, tubele-rs (Datastar and Tailwind without koan-kit-web).

**GPUI apps** are drawn through koan-kit, the design system in the koan repo, on GPUI from the `radiosilence/zed` fork (crates `gpui-koan*`). Consumers pin koan by git revision: koan-gui itself, sbr's GUI, llama-alarms.

**MCP servers** expose a GraphQL API (async-graphql) through two MCP tools, `schema_sdl` and a query tool, over stdio and streamable HTTP (rmcp), with GraphiQL in the browser. They ship as static musl binaries in `FROM scratch` images and run behind mcp-gateway, which holds each user's credentials and injects them per request. fastmail-cli is the template the others follow.

**Static sites** are served by nano-web: an image `FROM ghcr.io/radiosilence/nano-web` with the built files copied in. Sites that are not deployed to the cluster go to GitHub Pages.

**Native apps on a Rust core** use uniffi for Swift and Kotlin: koan (koan-ffi), groglog (`core/`).

**Releases as binaries** go to GitHub releases (static musl on Linux, signed and notarised on macOS), the Homebrew tap `radiosilence/tap`, and mise.

## Projects

### koan and its satellites

| Repo                    | What it is                                                                                                                 | Language                | Parts                                                                                                                                                                                                                                                                                                                                                                                                                                                              |
| ----------------------- | -------------------------------------------------------------------------------------------------------------------------- | ----------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| **koan**                | Bit-perfect music player and OpenSubsonic-compatible server on one Rust core; the hub of the workspace                     | Rust, Swift, Kotlin, TS | GPUI desktop app (macOS, Linux) and the same app on iOS; SwiftUI tvOS app; Compose Android app; Ratatui TUI; CLI; server with web UI, GraphQL, Subsonic and MCP (`/mcp`, behind koan's own OAuth); koan.rocks site. Also home to **koan-kit** (GPUI design system), **koan-kit-web** (web kit: askama components and stylesheet, crate and npm `@radiosilence/koan-kit-web`, released on its own version) and **koan-auth** (MIT accounts library, used by dïther) |
| **koan-push-relay**     | APNs relay that holds the Apple key and forwards pushes for self-hosted koan servers                                       | Rust                    | Server; `koan-relay-client` crate that koan depends on                                                                                                                                                                                                                                                                                                                                                                                                             |
| **sift**                | Music tagger and library organiser matching against MusicBrainz and Discogs; replaces beets                                | Rust                    | Library `sift-music` (koan and séanced depend on it) and CLI. koan's format strings are re-exported from it                                                                                                                                                                                                                                                                                                                                                        |
| **zed** (fork)          | Zed with koan's GPUI commits on the `koan` branch: iOS backend, presentation, shader quads, keyframe tracks, accessibility | Rust                    | GPUI library for koan-kit consumers. Every commit is meant to be upstreamable                                                                                                                                                                                                                                                                                                                                                                                      |
| **koan-server-backups** | Not a repository: SQLite snapshots of the koan server's database taken around a migration                                  | —                       | Data only                                                                                                                                                                                                                                                                                                                                                                                                                                                          |

### Server apps (deployed by jaritanet)

| Repo                                     | What it is                                                                                       | Parts                                                                                                                                       |
| ---------------------------------------- | ------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------- |
| **seanced** (séanced, formerly slsk-mcp) | Soulseek client and music library manager: finds, downloads, tags (via sift) and files albums    | Server, web UI, GraphQL, MCP; crates `slsk-proto`, `slsk-engine`, `slsk-testserver`. The model web app                                      |
| **dither** (dïther)                               | Invite-only image and video host with unlisted share links; strips metadata                      | Server, web UI, a worker for image copies and ffmpeg; S3 (Garage) for images, SQLite for state; uses koan-auth and askama-gettext           |
| **mariastew**                            | Paste a magnet link on a phone and the download lands in the media library: a front for aria2    | Server, web UI, OIDC sign-in, Telegram notices, no database; aria2 as a sidecar, so its image is Alpine                                     |
| **mcp-gateway**                          | OAuth front door making self-hosted single-tenant MCP servers usable as Claude remote connectors | Server, dashboard, MCP reverse proxy; Hydra as the authorization server with GitHub as identity; per-user credentials encrypted in Postgres |
| **tubele-rs**                            | Server-driven port of the Tubele station-guessing game, so answers never reach the browser early | Server, web UI, SQLite                                                                                                                      |

### MCP servers (behind mcp-gateway)

| Repo                  | What it wraps                                                                              | Notes                                                     |
| --------------------- | ------------------------------------------------------------------------------------------ | --------------------------------------------------------- |
| **fastmail-cli**      | Fastmail over JMAP: mail, contacts (CardDAV), masked email, attachment text, live watching | Also a CLI. The template for the other MCP repos          |
| **caldav-cli**        | CalDAV calendars (iCloud by default)                                                       | Also a CLI                                                |
| **tfl-mcp**           | TfL Unified API                                                                            | Client crate generated from TfL's OpenAPI spec by `xtask` |
| **spoons-mcp**        | Wetherspoon's order-and-pay API, payment included                                          | Also a CLI and a client library                           |
| **mainlynorfolk-mcp** | The Mainly Norfolk and Waterways Songs folk archives, scraped                              | Binary `folk`; no credentials                             |

séanced's MCP is served by the cluster directly rather than from a separate image. koan serves its own MCP behind its own OAuth.

### Web toolkit and editor tooling

| Repo                  | What it is                                                                                                                                                                          |
| --------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **askama** (fork)     | Upstream askama plus an opt-in `tooling` feature that runs the code generator outside a proc macro; exists for askama-analyzer                                                      |
| **askama-datastar**   | Glue between askama, Datastar and axum: HTML patches, SSE streams, signals, `reopen_on`, the vendored datastar.js, CSP headers, and the escaping test guard. Published crate        |
| **askama-gettext**    | gettext for askama templates (CLDR plurals through ICU4X, `.po` via polib). Published crate, extracted from blit, which still carries a copy                                        |
| **askama-analyzer**   | Language server for askama templates: runs askama's generator, maps generated code back to template positions and asks rust-analyzer. Also a GitHub Action and a Claude Code plugin |
| **zed-askama**        | Zed extension for askama: tree-sitter grammar, highlighting, and askama-analyzer as the language server                                                                             |
| **extensions** (fork) | Zed's extension registry, forked to submit zed-askama upstream                                                                                                                      |
| **sando**             | Vite-like toolchain for askama/axum sites: the `sdo` CLI serves, builds, prerenders into `dist/` and fingerprints assets                                                            |
| **theme**             | Superseded by koan-kit-web; no app uses it. Do not add to it                                                                                                                        |

### Infrastructure and tools

| Repo                 | What it is                                                                                                                                              |
| -------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **jaritanet**        | All infrastructure, as Pulumi (TypeScript): the k3s cluster, DNS, TLS, OIDC, VPN, metrics and every deployed app. See below                             |
| **nano-web**         | In-memory static file server that pre-compresses everything at start-up; the base image for every static site in the cluster. Published crate and image |
| **blit-workflows**   | Shared GitHub Actions: multi-arch container build and publish, macOS notarisation, AMI builds                                                           |
| **repo-tools**       | Scripts acting on every repository in a workspace directory, such as `bump.sh` opening `Cargo.lock` update PRs across all Rust repos                    |
| **grove**            | Herdr mod opening worktrees, PRs, issues and folders as Herdr spaces; installed by dotfiles                                                             |
| **watchwoman**       | Drop-in, wire-compatible watchman replacement with a smaller footprint and a jj-aware index. Homebrew and crates.io                                     |
| **browser-schedule** | macOS app that registers as the default browser and routes links to a work or personal browser by time and URL pattern. SwiftUI; Homebrew cask          |

### Other apps

| Repo              | What it is                                                                                                                                                                | Parts                                                                                                                                                           |
| ----------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **sbr**           | sing-box-compatible proxy core in Rust, built to embed in iOS and macOS packet-tunnel extensions                                                                          | CLI, library crates, C ABI staticlib, tunnel extension, GPUI GUI on koan-kit, Swift package and app, sbr.blit.cc site                                           |
| **groglog**       | Local-first drink tracker for cutting down (UK units and prices)                                                                                                          | SwiftUI iOS app with widgets, Compose Android app, shared Rust core over uniffi, groglog.io site                                                                |
| **blit**          | The personal site blit.cc: homepage and a CV in many locales, no JavaScript                                                                                               | axum app prerendered by sando to static files, served by nano-web; askama, Tailwind, Typst for the CV PDF                                                       |
| **tubele-solver** | Terminal solver for the live Tubele game, with a write-up                                                                                                                 | Rust TUI, GitHub Pages paper, Homebrew tap                                                                                                                      |
| **muzamana**      | File transfer over BitTorrent, negotiated over SSH: copies a path to or from a host as rsync does, with the data moving as a private torrent over several TCP connections | Rust workspace of four crates and the `mza` command; `share` and `get` for public torrents with the DHT; an MCP server; static musl releases on GitHub and mise |

### Throwaway and finished projects

Small one-offs, mostly built in a day or two. They take fixes when asked and are otherwise left alone; none is a dependency of anything.

| Repo                                                                                           | What it is                                                                                                                  | Where                      |
| ---------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------- | -------------------------- |
| **bpp-sun**, **rushey-sun**                                                                    | 3D sun and shadow maps (three.js, LIDAR and OSM) for Beckenham Place Park, and for Catford, Lewisham and nearby pub gardens | GitHub Pages               |
| **gentleman-top-trumps** (`gentlemen`), **silo-quiz** (`silo`), **slow-horses** (`slowhorses`) | Fan card games and quizzes sharing one layout and quiz engine; vanilla JS                                                   | GitHub Pages               |
| **rickyisms**                                                                                  | Searchable Ricky malapropisms, and a `rickyism` CLI for a shell greeting                                                    | GitHub Pages, Homebrew tap |
| **Ham**                                                                                        | A 2015 PHP microframework, modernised for PHP 8.5                                                                           | —                          |

Several directories differ from their GitHub names: `gentleman-top-trumps` is `gentlemen`, `silo-quiz` is `silo`, `slow-horses` is `slowhorses`, `pa` is `filthy-assistant`.

## jaritanet: where things run

**Nodes.** A k3s cluster with Cilium, its nodes joined over Tailscale:

- **sympathy**: a Hetzner VPS. It runs the control plane, Traefik (Let's Encrypt through Cloudflare DNS-01), the VPN entry points, metrics, auth and most public apps.
- **lady**: the home server behind NAT. It holds the btrfs RAID1 media pool at `/mnt/kontent`, Garage S3, samba and the media-facing apps, and is the VPN's exit.

**DNS** for blit.cc, radiosilence.dev, koan.rocks, groglog.io, dither.win and buttholes.live is in Cloudflare, declared in jaritanet. Records are unproxied except dither.win, which uses Cloudflare's cache.

**Sign-in.** Restricted apps sign in through the cluster's own OIDC: Ory Hydra plus jaritanet's `apps/auth` login provider at auth.blit.cc, with GitHub as the identity and an allowlist of accounts. There is no Cloudflare Access.

**Secrets** are Pulumi secrets in `packages/infra/Pulumi.main.yaml`, checked in `secrets.ts`.

**Metrics.** vmagent on each node writes to VictoriaMetrics on sympathy; Grafana is at dash.blit.cc. There is no log aggregation.

**Backups.** Nightly read-only btrfs snapshots of the music and a monthly scrub, with Telegram alerts. Everything is on one machine in one house, so it is not an off-site backup.

| Hostname                  | App                                                                | Access                                           |
| ------------------------- | ------------------------------------------------------------------ | ------------------------------------------------ |
| koan.blit.cc              | koan server (web UI, Subsonic, GraphQL, MCP)                       | koan accounts; koan's OAuth for `/mcp`           |
| demo.koan.rocks           | koan demo (`apps/koan-demo` in jaritanet, reset daily)             | public                                           |
| koan.rocks, ui.koan.rocks | koan's site and the koan-kit-web storybook                         | public                                           |
| push.koan.rocks           | koan-push-relay                                                    | public, rate-limited, App Attest                 |
| slsk.blit.cc              | séanced                                                            | OIDC                                             |
| dl.blit.cc                | mariastew                                                          | OIDC                                             |
| dither.win                | dïther                                                             | its own invite-only accounts; public share links |
| mcp.blit.cc               | mcp-gateway and its MCP backends                                   | OAuth (Hydra, GitHub)                            |
| auth.blit.cc              | Hydra and the login provider                                       | —                                                |
| dash.blit.cc              | Grafana                                                            | OIDC                                             |
| tubele.blit.cc            | tubele-rs                                                          | public                                           |
| transmetropolitan.blit.cc | transmet, a comic reader from a private image (pin bumped by hand) | password or OIDC                                 |
| blit.cc                   | blit                                                               | public                                           |
| sbr.blit.cc               | sbr's site                                                         | public                                           |
| groglog.io                | groglog's site                                                     | public                                           |
| files.radiosilence.dev    | static files over a read-only mount (`apps/files`)                 | public                                           |
| p.radiosilence.dev        | VPN subscription profiles (`apps/serve-from-env`)                  | secret path                                      |

The VPN entry points (Xray REALITY and Hysteria2) share port 443 on sympathy, and samba is LAN and tailnet only on lady. Apps built inside jaritanet live under its `apps/`: auth, files, koan-demo, serve-from-env and hysteria.
