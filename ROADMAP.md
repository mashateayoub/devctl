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

- [ ] `devdoctor` — one-shot health check: required binaries, `PATH` order, git identity, SSH keys, Docker daemon, disk thresholds. Non-zero exit when unhealthy.
  → Verify: `./devdoctor` exits 0 on a healthy box; `./devdoctor --json | jq .` parses; a missing tool yields exit 1 and a named fix.
- [ ] `netcheck` — DNS, TCP connect, TLS expiry, and proxy env for a host list; answers "why can't I reach npm?".
  → Verify: `./netcheck github.com registry.npmjs.org` prints per-check OK/FAIL; `--timeout 3` bounds runtime; an unreachable host fails without hanging.
- [ ] `shellbench` — median interactive shell startup over N runs plus the slowest sourced files.
  → Verify: `./shellbench -n 5` prints median ms and the top five sources; `--shell bash` works.

### v0.3 — Reclaim more

- [ ] `bigfiles` — files above a size threshold with age filters and safe excludes.
  → Verify: `./bigfiles --min 500M` lists only larger files; `--older-than 90d` filters; `--json` pipes into `jq`.
- [ ] `dupes` — duplicate groups by size then hash, ranked by wasted bytes. Reports only; never deletes.
  → Verify: two identical seeded files are reported once; `node_modules`, `.git`, and `.cache` are skipped.
- [ ] `stale-repos` — repos untouched for N days, missing remotes, merged branches, oversized `.git` directories.
  → Verify: `./stale-repos --days 60` matches a known old repo; `--json` is valid JSON.

### v0.4 — Protect the repo

- [ ] `git-audit` — per-repo: unpushed commits, detached HEAD, missing upstream, merged branches, large blobs, tracked junk.
  → Verify: `./git-audit ~/bin` reports clean; a scratch repo with one unpushed commit is flagged.
- [ ] `secretscan` — high-signal secret patterns in the working tree and staged files; exit 1 on a hit.
  → Verify: `./secretscan --staged` flags a fake AWS key; a clean tree exits 0; `--help` lists the patterns.
- [ ] `guard` — pre-commit gate: secrets, large files, conflict markers, debug leftovers; `--install` writes the hook.
  → Verify: `./guard --install` creates `.git/hooks/pre-commit`; a staged `console.log` blocks the commit.

### v0.5 — Daily driver

- [ ] `waitfor` — block until a port, host, or URL is ready, with timeout and backoff.
  → Verify: `./waitfor --port 5432 --timeout 5` returns immediately when open and 1 when closed.
- [ ] `envdiff` — compare `.env` with `.env.example`: missing, extra, and empty keys.
  → Verify: a seeded pair reports exactly the missing key; `--strict` exits 1 on drift.
- [ ] `project` — fuzzy jump list of repositories; prints a path for `eval`.
  → Verify: `eval "$(./project --print ~/bin)"` changes directory; the menu lists repos.
- [ ] `devlog` — query the shared log: tail, filter by tool or day, summarize actions.
  → Verify: `./devlog --since 1d --tool docker` filters; `./devlog --summary` counts by tool.

### v1.0 — Ship it

- [ ] Wire every tool into `devctl` menu, `help`, and `resolve_tool`; refresh README and this roadmap.
  → Verify: `devctl --print-entries` lists all tools; `devctl <tool> --help` works for each.
- [ ] CI: shellcheck plus smoke tests on push, and `devctl --version`.
  → Verify: the workflow is green; `shellcheck devctl devstatus *.sh lib/common.sh` is clean.

## Done When

- [ ] All twelve new tools are merged, each with `--help`, dry-run default, and a passing `→ Verify` check.
- [ ] `devctl` exposes all twenty tools; the README documents each with one example.
- [ ] CI runs shellcheck and smoke tests on every push.
- [ ] `v1.0.0` is tagged and released.
