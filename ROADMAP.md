# devctl roadmap

## Goal

Turn `devctl` from eight cleanup tools into a complete, safety-first dev command
center: **diagnose** the machine, **reclaim** more space, **protect** repositories,
and smooth **daily work** — without ever surprising the user.

Every new tool keeps the same contract: read-only by default, `--yes` to act, no
`sudo`, logs to `~/.local/state/devctl.log`, `--help` on everything. Tools source
`lib/common.sh` and stay small enough to read in one sitting.

## Tasks

### v0.2 — Know your machine

- [x] `devdoctor` — one-shot health check: required binaries, `PATH` order, git identity, SSH keys, Docker daemon, disk thresholds. Non-zero exit when unhealthy. → [#1](https://github.com/mashateayoub/devctl/issues/1)
  → Verify: `./devdoctor` exits 0 on a healthy box; `./devdoctor --json | jq .` parses; a missing tool yields exit 1 and a named fix.
- [x] `netcheck` — DNS, TCP connect, TLS expiry, and proxy env for a host list; answers "why can't I reach npm?". → [#2](https://github.com/mashateayoub/devctl/issues/2)
  → Verify: `./netcheck github.com registry.npmjs.org` prints per-check OK/FAIL; `--timeout 3` bounds runtime; an unreachable host fails without hanging.
- [x] `shellbench` — median interactive shell startup over N runs plus the slowest sourced files. → [#3](https://github.com/mashateayoub/devctl/issues/3)
  → Verify: `./shellbench -n 5` prints median ms and the top five sources; `--shell bash` works.

### v0.3 — Reclaim more

- [x] `bigfiles` — files above a size threshold with age filters and safe excludes. → [#4](https://github.com/mashateayoub/devctl/issues/4)
  → Verify: `./bigfiles --min 500M` lists only larger files; `--older-than 90d` filters; `--json` pipes into `jq`.
- [x] `dupes` — duplicate groups by size then hash, ranked by wasted bytes. Reports only; never deletes. → [#5](https://github.com/mashateayoub/devctl/issues/5)
  → Verify: two identical seeded files are reported once; `node_modules`, `.git`, and `.cache` are skipped.
- [x] `stale-repos` — repos untouched for N days, missing remotes, merged branches, oversized `.git` directories. → [#6](https://github.com/mashateayoub/devctl/issues/6)
  → Verify: `./stale-repos --days 60` matches a known old repo; `--json` is valid JSON.

### v0.4 — Protect the repo

- [x] `git-audit` — per-repo: unpushed commits, detached HEAD, missing upstream, merged branches, large blobs, tracked junk. → [#7](https://github.com/mashateayoub/devctl/issues/7)
  → Verify: `./git-audit ~/bin` reports clean; a scratch repo with one unpushed commit is flagged.
- [x] `secretscan` — high-signal secret patterns in the working tree and staged files; exit 1 on a hit. → [#8](https://github.com/mashateayoub/devctl/issues/8)
  → Verify: `./secretscan --staged` flags a fake AWS key; a clean tree exits 0; `--help` lists the patterns.
- [x] `guard` — pre-commit gate: secrets, large files, conflict markers, debug leftovers; `--install` writes the hook. → [#9](https://github.com/mashateayoub/devctl/issues/9)
  → Verify: `./guard --install` creates `.git/hooks/pre-commit`; a staged `console.log` blocks the commit.

### v0.5 — Daily driver

- [x] `waitfor` — block until a port, host, or URL is ready, with timeout and backoff. → [#10](https://github.com/mashateayoub/devctl/issues/10)
  → Verify: `./waitfor --port 5432 --timeout 5` returns immediately when open and 1 when closed.
- [x] `envdiff` — compare `.env` with `.env.example`: missing, extra, and empty keys. → [#11](https://github.com/mashateayoub/devctl/issues/11)
  → Verify: a seeded pair reports exactly the missing key; `--strict` exits 1 on drift.
- [x] `project` — fuzzy jump list of repositories; prints a path for `eval`. → [#12](https://github.com/mashateayoub/devctl/issues/12)
  → Verify: `eval "$(./project --print ~/bin)"` changes directory; the menu lists repos.
- [x] `devlog` — query the shared log: tail, filter by tool or day, summarize actions. → [#13](https://github.com/mashateayoub/devctl/issues/13)
  → Verify: `./devlog --since 1d --tool docker` filters; `./devlog --summary` counts by tool.

### v1.0 — Ship it

- [x] Wire every tool into `devctl` menu, `help`, and `resolve_tool`; refresh README and this roadmap. → [#14](https://github.com/mashateayoub/devctl/issues/14)
  → Verify: `devctl --print-entries` lists all tools; `devctl <tool> --help` works for each.
- [x] CI: shellcheck plus smoke tests on push, and `devctl --version`. → [#15](https://github.com/mashateayoub/devctl/issues/15)
  → Verify: the workflow is green; `shellcheck devctl devstatus *.sh lib/common.sh` is clean.

- [x] Document each tool and four troubleshooting recipes. → [#16](https://github.com/mashateayoub/devctl/issues/16)

## Done When

- [ ] All thirteen new tools are merged, each with `--help`, dry-run default, and a passing `→ Verify` check.
- [x] `devctl` exposes all twenty tools; the README documents each with one example.
- [ ] CI runs shellcheck and smoke tests on every push.
- [ ] `v1.0.0` is tagged and released.
