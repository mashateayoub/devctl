#!/usr/bin/env bash
set -euo pipefail
ctl="$(cd "$(dirname "$0")/.." && pwd)/devctl"
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
export HOME="$fixture" XDG_STATE_HOME="$fixture/state" DEVCTL_LOG="$fixture/state/devctl.log"
cd "$fixture"
mkdir repo mocks
touch "$HOME/.bashrc"
export XDG_CACHE_HOME="$HOME/.cache" DEVCTL_BACKUP_DIR="$HOME/backups"
git init -q --bare remote.git
git init -q repo
cd repo
git config user.name Fixture
git config user.email fixture@example.org
git commit --allow-empty -qm initial
git remote add origin ../remote.git
git push -qu origin HEAD
touch .env .env.example
# Only reporting operations are available on the fixture Docker daemon.
cat > ../mocks/docker <<'MOCK'
#!/bin/sh
case "$1 $2" in
  'info '| 'system df') exit 0 ;;
  *) exit 2 ;;
esac
MOCK
chmod +x ../mocks/docker
export PATH="$fixture/mocks:$PATH"
run() { "$ctl" "$@" >/dev/null; }
[[ $("$ctl" --version) == 'devctl v1.0.1 (https://github.com/mashateayoub/devctl)' ]]
"$ctl" --print-entries > ../entries
[[ $(wc -l < ../entries) == 20 ]]
while IFS=$'\t' read -r alias script description; do
  run "$alias" --help
  run "$script" --help
done < ../entries
if run unknown-command 2>/dev/null; then exit 1; else [[ $? == 2 ]]; fi
run status --short
run doctor --only disk
# Use a reserved invalid host to check diagnostic failure offline.
if run net --timeout 1 fixture.invalid; then exit 1; else [[ $? == 1 ]]; fi
run bench --shell bash -n 3
run big --min 1M
run dupes --min-size 1M
run stale --root "$fixture/repo"
run audit .
run secrets --staged
run guard
run wait --file .env
run env --strict
run proj --root "$fixture" --print repo
run log --summary
run docker
run reclaim
run node --list
run repos
run ports
run backup

# List mode stays read-only even when a caller also passes --yes.
mkdir -p node_modules "$XDG_CACHE_HOME/puppeteer"
touch node_modules/fixture "$XDG_CACHE_HOME/puppeteer/fixture"
run node --list --yes .
run reclaim --only puppeteer --yes --list
[[ -f node_modules/fixture && -f "$XDG_CACHE_HOME/puppeteer/fixture" ]]

# Removing a target must preserve its parent, including unusual path names.
parent=$'multi\nline'
mkdir -p "$parent/node_modules"
touch "$parent/keep"
run node --yes .
[[ ! -e node_modules && ! -e "$parent/node_modules" && -f "$parent/keep" ]]

# Exercise failure reporting without depending on the test runner's privileges.
mkdir -p node_modules "$fixture/refuse-removal"
printf '#!/bin/sh\nexit 1\n' > "$fixture/refuse-removal/rm"
chmod +x "$fixture/refuse-removal/rm"
if PATH="$fixture/refuse-removal:$PATH" run node --yes . 2>/dev/null; then
  exit 1
else
  [[ $? == 1 && -d node_modules ]]
fi
