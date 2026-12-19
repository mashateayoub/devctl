# devctl

**Inspect and maintain a Linux development machine from your terminal.**

[![Latest release](https://img.shields.io/github/v/release/mashateayoub/devctl)](https://github.com/mashateayoub/devctl/releases/latest)
[![CI](https://github.com/mashateayoub/devctl/actions/workflows/ci.yml/badge.svg)](https://github.com/mashateayoub/devctl/actions/workflows/ci.yml)
[![MIT license](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

[Install](#install) · [Common tasks](#common-tasks) · [All commands](#command-reference) · [Contributing](#contributing)

Run `devctl status` to see where disk space is going and what is running. Use the same CLI to diagnose a failing connection, scan staged changes, or preview a cleanup.

For example, run `devctl node .` from a workspace to size its dependency directories before removing them. This output comes from a disposable workspace.

```console
$ devctl node .
      25MB  [node_modules]  /tmp/devctl-demo/api/node_modules
      49MB  [node_modules]  /tmp/devctl-demo/web/node_modules

Found 2 node_modules dir(s), 73MB total.
Dry run — nothing deleted. Re-run with --yes to remove them.
```

## Install

Use Linux with Bash 5+, GNU coreutils, findutils, awk and Git. Individual commands use additional programs including Docker, OpenSSL, curl, tar and iproute2 (`ss`). Install `fzf` for the interactive menu.

```bash
git clone --branch v1.0.1 https://github.com/mashateayoub/devctl.git "$HOME/.local/share/devctl"
mkdir -p "$HOME/.local/bin"
ln -s "$HOME/.local/share/devctl/devctl" "$HOME/.local/bin/devctl"
export PATH="$HOME/.local/bin:$PATH"
devctl --version
```

Add the PATH line to your shell startup file for future sessions. The example installs the v1.0.1 tag. Use the tag from the [releases page](https://github.com/mashateayoub/devctl/releases) to select a different version.

## Common tasks

### Find what filled the disk

```bash
devctl status --short
devctl big --min 500M
devctl reclaim
devctl docker
```

The first two commands show disk usage and large files. The last two preview package-cache and Docker cleanup. Add `--yes` to the cleanup command you choose after reviewing its candidates.

### Diagnose a broken dev environment

```bash
devctl doctor
devctl net --timeout 3 --http registry.npmjs.org
```

Start with the machine checks, then compare DNS, TCP, TLS and HTTPS results for the host that fails. The timeout applies to each step.

### Check a commit before pushing

```bash
devctl guard
```

Run this after staging changes. To run the same checks at every commit, install the repository hook with `devctl guard --install`. Remove it with `devctl guard --uninstall`.

## Command reference

Run `devctl help` to list all 20 tools or `devctl <alias> --help` to see options. With `fzf` installed, run `devctl` and select a tool from the menu.

### Machine and network

| Alias | Executable | Example | Purpose |
| --- | --- | --- | --- |
| `status` | `devstatus` | `devctl status --short` | Disk, Docker, caches, repositories and listening ports. |
| `doctor` | `devdoctor` | `devctl doctor --only git,docker` | Check machine readiness and get a suggested fix for failed checks. |
| `net` | `netcheck` | `devctl net --http registry.npmjs.org` | Diagnose DNS, TCP and TLS. Add HTTP status with `--http`. |
| `bench` | `shellbench` | `devctl bench --shell bash --trace` | Measure median and p95 shell startup and identify slow sourced files. |
| `ports` | `ports.sh` | `devctl ports --quiet` | Identify listening sockets and their owning processes. |

### Disk and cleanup

| Alias | Executable | Example | Purpose |
| --- | --- | --- | --- |
| `big` | `bigfiles` | `devctl big --min 500M` | Find large files by size, age or scan root. |
| `dupes` | `dupes` | `devctl dupes --top 10` | Rank duplicate files by wasted space. |
| `docker` | `docker-janitor.sh` | `devctl docker --all` | Preview reclaimable Docker containers, images and build cache. |
| `reclaim` | `reclaim.sh` | `devctl reclaim --only npm,pip` | Preview npm, pnpm, uv, pip, Playwright and Puppeteer cache sizes. |
| `node` | `clean-node-modules.sh` | `devctl node --list .` | List dependency directories under a given path. |
| `backup` | `backup-config.sh` | `devctl backup --list` | List dated snapshots of shell and tool configuration. |

### Git and staged changes

| Alias | Executable | Example | Purpose |
| --- | --- | --- | --- |
| `repos` | `repos.sh` | `devctl repos --dirty` | Inspect branch and working-tree status across repositories. |
| `stale` | `stale-repos` | `devctl stale --days 90` | Find old repositories, large Git directories and unreachable remotes. |
| `audit` | `git-audit` | `devctl audit --json .` | Audit unpushed work, tracked junk and large Git objects. |
| `secrets` | `secretscan` | `devctl secrets --staged` | Detect known secret patterns in staged changes. Findings omit secret values. |
| `guard` | `guard` | `devctl guard --max-size 2M` | Check staged files for secrets, oversized files, conflict markers and debug statements. |

### Daily workflow

| Alias | Executable | Example | Purpose |
| --- | --- | --- | --- |
| `wait` | `waitfor` | `devctl wait --port 5432 --timeout 10` | Wait for a port, HTTP endpoint or file before continuing. |
| `env` | `envdiff` | `devctl env --strict` | Compare environment key names. Strict mode exits 1 when files drift. |
| `proj` | `project` | `devctl proj --print devctl` | Find a repository and print its path. |
| `log` | `devlog` | `devctl log --since 1d --summary` | Summarize recorded activity by tool and time range. |

To change directories to a matching Git repository in your current shell:

```bash
dir=$(devctl proj --print devctl) && cd -- "$dir"
```

## Safety and configuration

- **Cleanup.** Review the preview before using `--yes`. The node and cache cleaners keep `--list` read-only. Docker volume pruning requires `--volumes` and can delete unused database volumes.
- **Hooks and processes.** `guard --install` and `guard --uninstall` modify the repository’s pre-commit hook. `ports --kill PORT` asks for confirmation before signaling the selected process.
- **Backups.** `backup --yes` creates a dated archive and rotates older backups. Archives can contain credentials from dotfiles. Set `DEVCTL_BACKUP_DIR` to change the destination from `~/backups`.
- **Activity log.** Commands that log activity use `$XDG_STATE_HOME/devctl.log`, with `~/.local/state/devctl.log` as the default. Set `DEVCTL_LOG` to override the log location.

## Project layout

```text
devctl                   command dispatcher
<tool> and *.sh          twenty executables listed above
lib/common.sh            shared shell helpers
tests/smoke.sh           temporary-home integration checks
.github/workflows/ci.yml push and pull request checks
ROADMAP.md               milestones and issue links
LICENSE                  MIT license
```

## Development

Run `bash tests/smoke.sh` from the checkout. CI also runs Bash syntax checks and ShellCheck on every tracked Bash script. ShellCheck errors fail CI. Style, informational and warning diagnostics are advisory.

## Contributing

Bug reports, new tools and fixes are welcome. The [contribution guide](CONTRIBUTING.md) covers issue reports, local checks, pull requests and [release versioning](CONTRIBUTING.md#release-strategy).

## Security

Report suspected vulnerabilities privately to the maintainer. The [security policy](SECURITY.md) gives the contact address and explains what to include.

## License

devctl is distributed under the [MIT License](LICENSE).
