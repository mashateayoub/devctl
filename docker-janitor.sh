#!/usr/bin/env bash
# docker-janitor.sh — reclaim Docker disk space, safely and visibly.
#
# Usage:
#   docker-janitor.sh              # report only (docker system df + what would go)
#   docker-janitor.sh --yes        # prune build cache, dangling images, stopped containers
#   docker-janitor.sh --yes --all  # also prune the whole build cache
#   docker-janitor.sh --yes --volumes   # also prune unused volumes (DATA LOSS RISK)
#
# Flags:
#   -y, --yes      actually prune (without it the script is read-only)
#   -a, --all      prune ALL build cache, not just unused
#   -v, --volumes  also prune volumes — can delete database data
#   -q, --quiet    minimal output
#   -h, --help     show this help
set -uo pipefail

. "$(dirname "$(readlink -f "$0")")/lib/common.sh"
DEVCTL_SELF="$0"

ALL=0
VOLUMES=0

while [ $# -gt 0 ]; do
  if devctl_parse_common "$1"; then shift; continue; fi
  case "$1" in
    -a|--all)     ALL=1 ;;
    -v|--volumes) VOLUMES=1 ;;
    *) echo "Unknown flag: $1" >&2; exit 2 ;;
  esac
  shift
done

if ! have docker; then echo "docker not installed" >&2; exit 1; fi
if ! docker info >/dev/null 2>&1; then
  echo "Cannot talk to the Docker daemon (is it running? do you have permission?)" >&2
  exit 1
fi

section "Docker disk usage"
docker system df

section "Before"
before=$(df --output=used -k / 2>/dev/null | tail -1 | tr -d ' ')
echo "Root filesystem used: $(humanize_kb "${before:-0}")"

if [ $DEVCTL_YES -ne 1 ]; then
  echo
  echo "Would prune: stopped containers, dangling images, "
  if [ $ALL -eq 1 ]; then echo "  the ENTIRE build cache"; else echo "  unused build cache"; fi
  [ $VOLUMES -eq 1 ] && echo "  unused volumes (data loss risk)"
  require_yes "nothing pruned" || true
  exit 0
fi

section "Pruning"
docker container prune -f
docker image prune -f
if [ $ALL -eq 1 ]; then
  docker builder prune -af
else
  docker builder prune -f
fi

if [ $VOLUMES -eq 1 ]; then
  section "Volumes"
  docker volume prune -f
fi

section "After"
docker system df
after=$(df --output=used -k / 2>/dev/null | tail -1 | tr -d ' ')
echo "Root filesystem used: $(humanize_kb "${after:-0}")"
freed=0
if [ -n "${before:-}" ] && [ -n "${after:-}" ] && [ "$after" -lt "$before" ]; then
  freed=$((before - after))
  echo "Freed on disk: $(humanize_kb "$freed")"
fi
devctl_log "docker-janitor --yes all=$ALL volumes=$VOLUMES freed=${freed}K"
