# devctl

[![CI](https://github.com/mashateayoub/devctl/actions/workflows/ci.yml/badge.svg)](https://github.com/mashateayoub/devctl/actions/workflows/ci.yml) · [MIT license](LICENSE)

Twenty Bash tools for a Linux development machine. Start with a disk and repository overview, trace a slow shell, check a staged commit, or find which process holds a port. Run each tool directly or choose it from the `fzf` menu.

## Install

Use Linux with Bash 5+, GNU coreutils, findutils, awk and Git. Individual commands use additional programs including Docker, OpenSSL, curl, tar and iproute2 (`ss`). Install `fzf` for the interactive menu.

```bash
git clone https://github.com/mashateayoub/devctl.git "$HOME/.local/share/devctl"
mkdir -p "$HOME/.local/bin"
ln -s "$HOME/.local/share/devctl/devctl" "$HOME/.local/bin/devctl"
export PATH="$HOME/.local/bin:$PATH"
devctl status --short
```

Add the PATH line to your shell startup file for future sessions. Run `devctl help` to list commands and `devctl <alias> --help` for the full flag reference.

## Commands

| Alias | Executable | Example |
|---|---|---|
| `status` | `devstatus` | `devctl status --short` |
| `doctor` | `devdoctor` | `devctl doctor --only git,docker` |
| `net` | `netcheck` | `devctl net --http registry.npmjs.org` |
| `bench` | `shellbench` | `devctl bench --shell bash --trace` |
| `big` | `bigfiles` | `devctl big --min 500M` |
| `dupes` | `dupes` | `devctl dupes --top 10` |
| `stale` | `stale-repos` | `devctl stale --days 90` |
| `audit` | `git-audit` | `devctl audit --json .` |
| `secrets` | `secretscan` | `devctl secrets --staged` |
| `guard` | `guard` | `devctl guard --max-size 2M` |
| `wait` | `waitfor` | `devctl wait --port 5432 --timeout 10` |
| `env` | `envdiff` | `devctl env --strict` |
| `proj` | `project` | `devctl proj --print devctl` |
| `log` | `devlog` | `devctl log --since 1d --summary` |
| `docker` | `docker-janitor.sh` | `devctl docker --all` |
| `reclaim` | `reclaim.sh` | `devctl reclaim --only npm,pip` |
| `node` | `clean-node-modules.sh` | `devctl node --list .` |
| `repos` | `repos.sh` | `devctl repos --dirty` |
| `ports` | `ports.sh` | `devctl ports --quiet` |
| `backup` | `backup-config.sh` | `devctl backup --list` |

### `devstatus`

Use the compact dashboard to check disk, Docker, cache, repository and port totals before investigating a single category.

```bash
devctl status --short
```

### `devdoctor`

Select checks with `--only`. A failed check exits 1 and includes a suggested fix.

```bash
devctl doctor --only git,docker
```

### `netcheck`

Check DNS, TCP and TLS in order. Add `--http` to see the HTTPS response, especially when comparing direct connections with a proxy.

```bash
devctl net --http registry.npmjs.org
```

### `shellbench`

Compare median and p95 startup time. The extra trace pass ranks sourced files so you can identify a slow shell configuration.

```bash
devctl bench --shell bash --trace
```

### `bigfiles`

List files at least 500 MiB in size. Narrow the report with `--root` or `--older-than 90d`.

```bash
devctl big --min 500M
```

### `dupes`

Rank identical file groups by wasted bytes. The report leaves the choice of which copy to keep to you.

```bash
devctl dupes --top 10
```

### `stale-repos`

Find repositories with old commits, large Git directories or remote problems. Remote reachability checks may use the network.

```bash
devctl stale --days 90
```

### `git-audit`

Audit the current repository for unpushed work, tracked junk and large blobs. High-severity findings exit 1.

```bash
devctl audit --json .
```

### `secretscan`

Check staged changes for recognized secret patterns. Findings identify a file, line and pattern and exit 1.

```bash
devctl secrets --staged
```

### `guard`

Check staged changes for secrets, conflict markers, debug statements and oversized files. Set the file size limit to match the repository.

```bash
devctl guard --max-size 2M
```

### `waitfor`

Wait for PostgreSQL to accept a TCP connection. A timeout exits 1. Use `--http URL` when readiness depends on an HTTP response.

```bash
devctl wait --port 5432 --timeout 10
```

### `envdiff`

Compare key names in the current directory’s `.env` and `.env.example`. Strict mode exits 1 on drift.

```bash
devctl env --strict
```

### `project`

Print the best matching repository path. To jump in your current shell, use `dir=$(devctl proj --print devctl) && cd -- "$dir"`.

```bash
devctl proj --print devctl
```

### `devlog`

Summarize logged activity by tool over the last day. Add `--tool docker` to narrow the report.

```bash
devctl log --since 1d --summary
```

### `docker-janitor.sh`

Preview pruning stopped containers, dangling images and the full builder cache. Add `--yes` to execute. Volume pruning requires the additional `--volumes` flag and can remove database data.

```bash
devctl docker --all
```

### `reclaim.sh`

Measure selected package caches. Remove the filter to include pnpm, uv, Playwright and Puppeteer as well.

```bash
devctl reclaim --only npm,pip
```

### `clean-node-modules.sh`

List dependency directories under the current project. Run without `--list` to estimate their size before choosing whether to delete them with `--yes`.

```bash
devctl node --list .
```

### `repos.sh`

Show repositories with working-tree changes. Use `--unpushed` to focus on commits ahead of their upstream.

```bash
devctl repos --dirty
```

### `ports.sh`

Inspect listening sockets and their owning processes. To stop a listener, use `--kill PORT` and confirm the displayed process.

```bash
devctl ports --quiet
```

### `backup-config.sh`

List dated configuration snapshots. Run without flags to preview the next archive, then use `--yes` to write and rotate backups. Archives can include credentials from your dotfiles.

```bash
devctl backup --list
```

## Recipes

- **New machine.** Run `devctl doctor` to check PATH, Git, SSH, disk and Docker. Recheck an individual result with `devctl doctor --only git`.
- **Disk full.** Run `devctl big --min 500M`, then `devctl reclaim` and `devctl docker`. Review the candidates and rerun the chosen cleanup with `--yes`.
- **Safe commit.** After staging changes, run `devctl guard`. To run the check on future commits in this repository, use `devctl guard --install`. Remove the managed hook with `devctl guard --uninstall`.
- **Flaky network.** Run `devctl net --timeout 3 --http registry.npmjs.org` and inspect the first failing layer. The timeout applies per step.

## Safety and configuration

Cleanup commands preview changes by default. Hook installation and removal take effect through their explicit flags. Port termination prompts before sending a signal. Tools run with your account’s permissions. Activity is recorded in `$XDG_STATE_HOME/devctl.log`, defaulting to `~/.local/state/devctl.log`. Set `DEVCTL_LOG` to override the file or `DEVCTL_BACKUP_DIR` to change the archive directory.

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

Bug reports, new tools and fixes are welcome. The [contribution guide](CONTRIBUTING.md) covers issue reports, local checks and pull requests.

## Security

Report suspected vulnerabilities privately to the maintainer. The [security policy](SECURITY.md) gives the contact address and explains what to include.

## License

devctl is distributed under the [MIT License](LICENSE).
