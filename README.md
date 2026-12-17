# dev command center

**One menu and eight small Bash tools to see — and safely reclaim — what your development machine is really using.**

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/platform-linux-lightgrey.svg)](#requirements)
[![Shell](https://img.shields.io/badge/shell-bash-4EAA25.svg)](https://www.gnu.org/software/bash/)

`devctl` gives you a single entry point for the chores that quietly eat a developer's disk and attention: Docker build cache, package manager caches, orphaned `node_modules`, forgotten repositories, listening ports, and configuration backups. Every tool is **read-only by default**, never calls `sudo`, and logs what it did.

```console
$ devstatus --short
disk: 382G used / 469G (86%) · free 63G
docker: 21.5GB images, 46.5GB build cache, 6.1GB volumes
caches: 28GB total (npm 15G, uv 6.6G, pip 3.4G)
repos: 109 total, 45 dirty, 5 unpushed · ports: 35 listening
```

---

## Why

A working dev machine accumulates tens of gigabytes of caches, stopped containers, and stale build output that no single tool shows you. Cleaning them is usually manual, scattered across `docker system prune`, `npm cache clean`, `find -name node_modules`, and guesswork — with a real chance of deleting something you needed.

This project bundles those jobs into a consistent, auditable interface:

- **See first.** Every tool has a read-only mode that reports sizes and paths.
- **Act deliberately.** Deletion requires an explicit `--yes`.
- **Never surprise you.** No `sudo`, no recursive deletes outside known cache paths, no touching `.git` or the Trash.

## Features

- **One dashboard** (`devstatus`) covering disk, Docker, caches, repositories, ports, and recent activity.
- **Interactive menu** (`devctl`) with a live status header — pick a tool, press Enter, review the dry run, then opt in.
- **Docker cleanup** that distinguishes safe prunes (stopped containers, dangling images, unused build cache) from destructive ones (volumes).
- **Package-cache reclaim** for npm, pnpm, uv, pip, Playwright, and Puppeteer.
- **`node_modules` finder** with an optional npm cache target and configurable scan root.
- **Repository overview**: branch, dirty-file count, ahead/behind, and last commit for every repo under a directory.
- **Port inspector**: listening TCP/UDP sockets with owning PID and working directory, plus guarded `--kill`.
- **Dated configuration backups** of your dotfiles with automatic rotation.
- **Consistent interface**: `--help`, `--yes`, `--quiet` everywhere; structured logging to a single file.

## Requirements

- Linux with Bash 4+ (uses `mapfile`, `readlink -f`)
- `git` for `repos.sh`
- `docker` for `docker-janitor.sh` (optional; the tool reports gracefully if absent)
- `fzf` for the interactive `devctl` menu (optional; direct subcommands work without it)
- `iproute2` (`ss`) for `ports.sh`
- `tar` for `backup-config.sh`

## Install

```bash
git clone https://github.com/mashateayoub/devctl.git ~/bin/devctl
```

Or, if you keep personal scripts directly in `~/bin`:

```bash
git clone https://github.com/mashateayoub/devctl.git /tmp/devcc
cp -r /tmp/devcc/* ~/bin/
rm -rf /tmp/devcc
```

Add the directory that contains `devctl` to your `PATH`:

```bash
# ~/.zshrc or ~/.bashrc
export PATH="$HOME/bin:$PATH"
```

The scripts locate `lib/common.sh` relative to their own real path, so the folder can live anywhere as long as its internal layout is preserved.

Reload your shell and run:

```bash
devctl help
```

## Quick start

```bash
devctl                 # interactive menu with live status header
devctl status          # full dashboard
devctl status --short  # compact one-liner summary
devctl docker          # Docker dry run — what could be reclaimed
devctl docker --yes    # prune stopped containers, dangling images, build cache
```

## Commands

| Command | Purpose | Key flags |
|---|---|---|
| `devctl` | Menu and dispatcher for all tools | `devctl <tool> [args]`, `devctl help` |
| `devstatus` | Dashboard: disk, Docker, caches, repos, ports, recent activity | `--short`, `--quiet` |
| `docker-janitor.sh` | Reclaim Docker space | `--yes`, `--all`, `--volumes`, `--quiet` |
| `reclaim.sh` | Clear developer package caches | `--yes`, `--only <list>`, `--list`, `--quiet` |
| `clean-node-modules.sh` | Find and remove `node_modules` directories | `--yes`, `--cache`, `--list`, `--root <dir>` |
| `repos.sh` | Table of every git repository | `--dirty`, `--unpushed`, `--root <dir>`, `--maxdepth N` |
| `ports.sh` | Listening ports with process and cwd | `<port>`, `--kill <port>`, `--json` |
| `backup-config.sh` | Dated dotfile tarball with rotation | `--yes`, `--list`, `--keep <N>` |

### `devctl`

```
devctl                     # fzf menu of all eight tools
devctl <tool> [args...]    # run a tool directly; flags pass straight through
devctl help                # list every tool
```

Aliases: `status`, `docker`, `reclaim`, `node`, `repos`, `ports`, `backup`, `help`. Unknown aliases exit with status `2`.

### `devstatus`

Prints a six-section dashboard and completes in roughly five seconds. `--short` emits three lines suitable for a prompt or status bar.

### `docker-janitor.sh`

Reports `docker system df`, root filesystem usage before/after, and how much space a prune would free.

- Default `--yes`: stopped containers, dangling images, unused build cache.
- `--all`: prunes the entire build cache.
- `--volumes`: additionally prunes unused volumes — **can delete database data** and is intentionally separate from `--all`.

### `reclaim.sh`

Measures and clears npm (`_cacache`), pnpm store, uv, pip, Playwright, and Puppeteer caches. Use `--only npm,pip` to restrict the set, or `--list` for bare paths and sizes. Destructive runs require typed confirmation.

### `clean-node-modules.sh`

Walks a root directory (default `$HOME`) for `node_modules` and reports each path and size. `--cache` adds `~/.npm/_cacache`; `--list` skips `du` for speed.

### `repos.sh`

One line per repository: path, branch, dirty files, ahead/behind counts, and last commit. Filter with `--dirty` or `--unpushed`, or scan elsewhere with `--root`.

### `ports.sh`

Parses `ss -tulpnH`, de-duplicates by protocol/port/PID, and resolves each process's working directory. `--kill <port>` asks for typed confirmation, sends `SIGTERM`, waits three seconds, then escalates to `SIGKILL`.

### `backup-config.sh`

Archives existing dotfiles (`.zshrc`, `.bashrc`, `.profile`, `.gitconfig`, `.config/gh`, `.config/git`, `.config/htop`, and others) plus `~/bin` into `~/backups/config-YYYY-MM-DD.tar.gz`. Keeps the last five archives by default (`--keep N` to change). Set `DEVCTL_BACKUP_DIR` to write elsewhere.

## Roadmap

Twelve more tools are planned across five milestones: machine diagnostics, deeper reclamation, repository protection, and daily workflow helpers. See [ROADMAP.md](ROADMAP.md) and the [milestones](https://github.com/mashateayoub/devctl/milestones).

## Safety model

1. **Dry run by default.** Without `--yes`, every tool only reports — it does not delete, prune, or write.
2. **Explicit opt-in.** `--yes` (or `-y`) is required to act. Docker volumes require the additional `--volumes` flag.
3. **Typed confirmation** guards targeted destruction (`ports.sh --kill`, `reclaim.sh --yes`).
4. **No privilege escalation.** No tool calls `sudo`; everything runs as the current user.
5. **Bounded scope.** Deletion is limited to known cache paths and discovered `node_modules`; `.git` directories and the Trash are never touched.
6. **Auditability.** Every run appends a line to `~/.local/state/devctl.log`.

## Project layout

```
bin/
├── devctl                 # menu + dispatcher
├── devstatus              # dashboard
├── docker-janitor.sh
├── reclaim.sh
├── clean-node-modules.sh
├── repos.sh
├── ports.sh
├── backup-config.sh
└── lib/
    └── common.sh          # flag parsing, help, logging, sizing, dry-run gate
```

## Configuration

| Variable | Effect | Default |
|---|---|---|
| `PATH` | Must contain the directory with `devctl` | — |
| `DEVCTL_BACKUP_DIR` | Destination for `backup-config.sh` archives | `~/backups` |
| `DEVCTL_LOG` | Override the log file | `~/.local/state/devctl.log` |

## Contributing

Issues and pull requests are welcome. Please keep the project's core invariants intact:

- Read-only by default; destructive behavior only behind `--yes`.
- No `sudo`.
- Consistent `--help`, `--yes`, and `--quiet` handling via `lib/common.sh`.
- Log every action to the shared log.

Run `bash -n` on any script you change before opening a PR.

## License

Released under the [MIT License](LICENSE).
