#!/usr/bin/env bash
# reclaim.sh — report and clear developer package caches.
#
# Usage:
#   reclaim.sh                 # report only: size of every cache
#   reclaim.sh --yes           # clean them
#   reclaim.sh --only npm,pip  # restrict to named caches
#   reclaim.sh --list          # one-line per cache, no table
#
# Targets: npm, pnpm, uv, pip, playwright, puppeteer
#
# Flags:
#   -y, --yes        actually clean (without it the script is read-only)
#   -o, --only LIST  comma-separated subset of targets
#   -l, --list       bare paths + sizes
#   -q, --quiet      minimal output
#   -h, --help       show this help
set -uo pipefail

. "$(dirname "$(readlink -f "$0")")/lib/common.sh"
DEVCTL_SELF="$0"

ONLY=""
LIST_ONLY=0

while [ $# -gt 0 ]; do
  if devctl_parse_common "$1"; then shift; continue; fi
  case "$1" in
    -o|--only) ONLY="${2:-}"; shift ;;
    -l|--list) LIST_ONLY=1 ;;
    *) echo "Unknown flag: $1" >&2; exit 2 ;;
  esac
  shift
done

selected() { # selected <name>
  [ -z "$ONLY" ] && return 0
  case ",$ONLY," in *",$1,"*) return 0 ;; esac
  return 1
}

# name|path
TARGETS=(
  "npm|$HOME/.npm/_cacache"
  "pnpm|$HOME/.local/share/pnpm/store"
  "uv|${XDG_CACHE_HOME:-$HOME/.cache}/uv"
  "pip|${XDG_CACHE_HOME:-$HOME/.cache}/pip"
  "playwright|${XDG_CACHE_HOME:-$HOME/.cache}/ms-playwright"
  "puppeteer|${XDG_CACHE_HOME:-$HOME/.cache}/puppeteer"
)

declare -A PATH_OF=() ACTION=()
TOTAL=0

for t in "${TARGETS[@]}"; do
  name="${t%%|*}"; path="${t#*|}"
  selected "$name" || continue
  if [ ! -d "$path" ]; then continue; fi
  kb=$(dir_size_kb "$path")
  PATH_OF[$name]="$path"
  TOTAL=$((TOTAL + kb))
  case "$name" in
    npm)        ACTION[$name]="npm cache clean --force" ;;
    pnpm)       ACTION[$name]="pnpm store prune" ;;
    uv)         ACTION[$name]="uv cache clean" ;;
    pip)        ACTION[$name]="pip cache purge" ;;
    playwright) ACTION[$name]="remove dir (browsers re-download on next run)" ;;
    puppeteer)  ACTION[$name]="remove dir (browsers re-download on next run)" ;;
  esac
  if [ $LIST_ONLY -eq 1 ]; then
    printf '%10s  %-11s %s\n' "$(humanize_kb "$kb")" "$name" "$path"
  else
    printf '  %-11s %10s  %s\n' "$name" "$(humanize_kb "$kb")" "$path"
  fi
done

[ ${#PATH_OF[@]} -eq 0 ] && { echo "No matching caches found."; exit 0; }
[ $LIST_ONLY -eq 0 ] && { echo; printf 'Total reclaimable: %s\n' "$(humanize_kb "$TOTAL")"; }

if [ $LIST_ONLY -eq 1 ]; then exit 0; fi

if [ $DEVCTL_YES -ne 1 ]; then
  [ $LIST_ONLY -eq 0 ] && echo
  require_yes "$(humanize_kb "$TOTAL") left untouched" || true
  exit 0
fi

if [ $LIST_ONLY -eq 0 ]; then
  echo
  for name in "${!PATH_OF[@]}"; do echo "  $name -> ${ACTION[$name]}"; done
  echo
  confirm "Clean all of the above?" || { echo "Cancelled."; exit 1; }
fi

section "Cleaning"
freed=0
for name in "${!PATH_OF[@]}"; do
  path="${PATH_OF[$name]}"
  before=$(dir_size_kb "$path")
  case "$name" in
    npm)
      if have npm; then npm cache clean --force >/dev/null 2>&1; else remove_path "$path" npm-cache; fi ;;
    pnpm)
      if have pnpm; then pnpm store prune >/dev/null 2>&1; else remove_path "$path" pnpm-store; fi ;;
    uv)
      if have uv && uv cache clean >/dev/null 2>&1; then :; else remove_path "$path" uv-cache; fi ;;
    pip)
      if have pip && pip cache purge >/dev/null 2>&1; then :; else remove_path "$path" pip-cache; fi ;;
    playwright|puppeteer)
      remove_path "$path" "$name-cache" ;;
  esac
  after=$(dir_size_kb "$path" 2>/dev/null)
  after=${after:-0}
  delta=$((before - after))
  [ $delta -lt 0 ] && delta=0
  freed=$((freed + delta))
  printf '  %-11s freed %s\n' "$name" "$(humanize_kb "$delta")"
done

echo
echo "Total freed: $(humanize_kb "$freed")"
devctl_log "reclaim --yes freed=${freed}K targets=${!PATH_OF[*]}"
