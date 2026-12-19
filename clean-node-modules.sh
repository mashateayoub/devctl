#!/usr/bin/env bash
# clean-node-modules.sh — find and remove node_modules directories, plus
# (optionally) the npm cache.
#
# Usage:
#   clean-node-modules.sh                 # dry run over $HOME (reports only)
#   clean-node-modules.sh --yes           # actually delete
#   clean-node-modules.sh --yes ~/Desktop # limit the scan to a directory
#   clean-node-modules.sh --list          # just list, no sizes
#   clean-node-modules.sh --cache         # also include ~/.npm/_cacache
#
# Flags:
#   -y, --yes     delete for real (without it the script is read-only)
#   -c, --cache   include the npm cache (~/.npm/_cacache)
#   -l, --list    only print paths (fast, no du)
#   -q, --quiet   don't print the header/summary
#   -h, --help    show this help
set -uo pipefail

. "$(dirname "$(readlink -f "$0")")/lib/common.sh"
DEVCTL_SELF="$0"

LIST_ONLY=0
WITH_CACHE=0
ROOTS=()

while [ $# -gt 0 ]; do
  if devctl_parse_common "$1"; then shift; continue; fi
  case "$1" in
    -c|--cache) WITH_CACHE=1 ;;
    -l|--list)  LIST_ONLY=1 ;;
    *)          ROOTS+=("$1") ;;
  esac
  shift
done

[ ${#ROOTS[@]} -eq 0 ] && ROOTS=("$HOME")

for i in "${!ROOTS[@]}"; do
  r="${ROOTS[$i]}"
  [ -d "$r" ] || { echo "Not a directory: $r" >&2; exit 2; }
  ROOTS[$i]="$(cd "$r" && pwd)"
done

PRUNE=( -name .git -o -name .Trash -o -name Trash -o -name .cache -o -name .npm )

mapfile -d '' -t DIRS < <(
  for root in "${ROOTS[@]}"; do
    find "$root" \( "${PRUNE[@]}" \) -prune -o \
      \( -type d -name node_modules -prune -print0 \) 2>/dev/null
  done | sort -zu
)

# Optional npm cache target.
EXTRA=()
if [ $WITH_CACHE -eq 1 ] && [ -d "$HOME/.npm/_cacache" ]; then
  EXTRA+=("$HOME/.npm/_cacache")
fi

if [ ${#DIRS[@]} -eq 0 ] && [ ${#EXTRA[@]} -eq 0 ]; then
  [ $DEVCTL_QUIET -eq 0 ] && echo "No node_modules directories found."
  exit 0
fi

total_kb=0 removed=0 failed=0

report_one() {
  local d="$1" label="${2:-node_modules}"
  if [ $LIST_ONLY -eq 1 ]; then
    echo "$d"
    return 0
  else
    local kb; kb=$(dir_size_kb "$d")
    total_kb=$((total_kb + kb))
    printf '%10s  %s  %s\n' "$(humanize_kb "$kb")" "[$label]" "$d"
  fi
  if [ $DEVCTL_YES -eq 1 ]; then
    if remove_path "$d" "$label"; then removed=$((removed+1)); else failed=$((failed+1)); fi
  fi
}

for d in "${DIRS[@]}"; do report_one "$d" node_modules; done
for d in "${EXTRA[@]}"; do report_one "$d" npm-cache; done

if [ $DEVCTL_QUIET -eq 0 ] && [ $LIST_ONLY -eq 0 ]; then
  echo
  printf 'Found %d node_modules dir(s)' "${#DIRS[@]}"
  [ ${#EXTRA[@]} -gt 0 ] && printf ' + npm cache'
  printf ', %s total.\n' "$(humanize_kb "$total_kb")"
  if [ $DEVCTL_YES -eq 1 ]; then
    echo "Removed: $removed   Failed: $failed"
    devctl_log "clean-node-modules --yes: $removed removed, $failed failed, $(humanize_kb "$total_kb")"
  else
    echo "Dry run — nothing deleted. Re-run with --yes to remove them."
  fi
fi

(( failed == 0 ))
